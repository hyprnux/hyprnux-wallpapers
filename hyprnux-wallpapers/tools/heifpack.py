"""Builds dynamic HEIC wallpapers in Apple's format from plain pictures, with
their preview JPEGs and contact sheets. Runs in the os3-heif container
(pillow-heif); every input is outside data, opened by Pillow only.

  python -I heifpack.py suntable <out.json>
  python -I heifpack.py solar <out.heic> <table.json> <name>=<picture>...
  python -I heifpack.py h24 <out.heic> <HH:MM>=<picture>...
  python -I heifpack.py appearance <out.heic> <dark picture> <light picture>
  python -I heifpack.py crop <night map> <day map> <out dir> <west lon> <north lat> <width deg> <W>x<H>
  python -I heifpack.py preview <heic> <frame>|primary <out.jpg> [<W>x<H>]
  python -I heifpack.py sheet <out.png> <title> <label>=<heic>:<frame>|<label>=<picture.png>...
  python -I heifpack.py frames <heic>

A solar file holds its frames in the table's "frames" order (frame 0 is the
primary image and the one a still wallpaper shows) and, in the primary image's
XMP, apple_desktop:solar: a binary property list {si: [{i, a, z}]}, one entry
per hour from midnight, each the frame for the sun's altitude a and azimuth z
in degrees. A time file holds the pictures in the order given (the first is
the primary image) and apple_desktop:h24 = {ti: [{i, t}]}, one entry per
picture in the order of the day: picture i shows from t, the time it was given
as a fraction of the day from midnight, until the next entry's t; the last one
until the first one's, past midnight. An appearance file holds the dark
picture, then the light one, and apple_desktop:apr = {d: 0, l: 1}.

HEIFPACK_QUALITY sets the encoder's quality (70 by default); -1 is lossless:
RGB kept as is, with no YCbCr matrix and no chroma subsampling, so every
pixel decodes back as given.
"""
import base64
import io
import json
import math
import os
import plistlib
import struct
import sys

import pillow_heif
from PIL import Image, ImageDraw, ImageFont

QUALITY = int(os.environ.get("HEIFPACK_QUALITY", "70"))
# Quality -1 alone still converts to YCbCr 4:2:0. save() sets the encoder's
# chroma, but gives the matrix to the primary image only: each image carries it.
LOSSLESS = {"chroma": 444, "matrix_coefficients": 0} if QUALITY == -1 else {}
JPEG_QUALITY = 88
XMP = ('<x:xmpmeta xmlns:x="adobe:ns:meta/">'
       '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">'
       '<rdf:Description rdf:about="" xmlns:apple_desktop="http://ns.apple.com/namespace/1.0/"'
       ' apple_desktop:{key}="{value}"/></rdf:RDF></x:xmpmeta>')

# The sun table: the frames, the latitude and the sun's declination it is
# computed for (an equinox at 45 degrees north), and the altitudes that part
# them: day from DAY_FROM up, night below NIGHT_BELOW, dawn and dusk between,
# before and after noon.
FRAMES = ["day", "dawn", "dusk", "night"]
LATITUDE = 45.0
DECLINATION = 0.0
DAY_FROM = 20.0
NIGHT_BELOW = -12.0


def fail(msg):
    sys.exit("heifpack: " + msg)


def sun(hour):
    """Altitude and azimuth (from north, clockwise) in degrees at local solar time `hour`."""
    phi, dec = math.radians(LATITUDE), math.radians(DECLINATION)
    h = math.radians(15.0 * (hour - 12.0))
    alt = math.asin(math.sin(phi) * math.sin(dec) + math.cos(phi) * math.cos(dec) * math.cos(h))
    az = math.atan2(math.sin(h), math.cos(h) * math.sin(phi) - math.tan(dec) * math.cos(phi))
    return math.degrees(alt), (math.degrees(az) + 180.0) % 360.0


def frame_for(alt, hour):
    if alt >= DAY_FROM:
        return "day"
    if alt < NIGHT_BELOW:
        return "night"
    return "dawn" if hour < 12.0 else "dusk"


def suntable():
    entries = []
    for h in range(24):
        alt, az = sun(h + 0.5)
        name = frame_for(alt, h + 0.5)
        entries.append({"hour": h, "frame": name, "i": FRAMES.index(name),
                        "a": round(alt, 1), "z": round(az, 1)})
    return {"frames": FRAMES, "latitude": LATITUDE, "declination": DECLINATION,
            "day_from": DAY_FROM, "night_below": NIGHT_BELOW, "entries": entries}


def picture(path):
    """`path` as plain RGB pixels, nothing else kept (no EXIF, XMP or ICC)."""
    with Image.open(path) as im:
        im.load()
        rgb = im.convert("RGB")
    w, h = rgb.size
    if w % 2 or h % 2:
        fail(f"{path}: {w}x{h} is not even on both sides")
    return Image.frombytes("RGB", rgb.size, rgb.tobytes())


def packet(key, plist):
    value = base64.b64encode(plistlib.dumps(plist, fmt=plistlib.FMT_BINARY, sort_keys=True)).decode()
    return XMP.format(key=key, value=value).encode()


def write_heif(out, images, xmp):
    sizes = {im.size for im in images}
    if len(sizes) != 1:
        fail("the pictures are not all the same size: " + " ".join(f"{w}x{h}" for w, h in sorted(sizes)))
    if os.path.exists(out):
        fail(f"{out} exists")
    heif = pillow_heif.HeifFile()
    for im in images:
        heif.add_from_pillow(im).info.update(LOSSLESS)
    heif.primary_index = 0
    heif.save(out, quality=QUALITY, xmp=xmp, save_all=True, primary_index=0, **LOSSLESS)


def solar(out, table_path, named):
    with open(table_path) as f:
        table = json.load(f)
    frames = table["frames"]
    given = dict(n.split("=", 1) for n in named)
    if sorted(given) != sorted(frames):
        fail(f"the table's frames are {frames}, given {sorted(given)}")
    si = []
    for e in table["entries"]:
        i, a, z = e["i"], float(e["a"]), float(e["z"])
        if not (isinstance(i, int) and 0 <= i < len(frames) and -90 <= a <= 90 and 0 <= z <= 360):
            fail(f"bad entry {e}")
        si.append({"i": i, "a": a, "z": z})
    if sorted({e["i"] for e in si}) != list(range(len(frames))):
        fail("a frame no entry names")
    write_heif(out, [picture(given[n]) for n in frames], packet("solar", {"si": si}))


def clock(value):
    """Minutes from midnight of `value`, HH:MM from 00:00 to 23:59."""
    h, sep, m = value.partition(":")
    if not (sep and len(h) == 2 and len(m) == 2 and h.isdigit() and m.isdigit()
            and int(h) < 24 and int(m) < 60):
        fail(f"{value} is not a time HH:MM")
    return int(h) * 60 + int(m)


def h24(out, timed):
    starts, paths = [], []
    for spec in timed:
        when, sep, path = spec.partition("=")
        if not sep or not path:
            fail(f"{spec} is not HH:MM=<picture>")
        starts.append(clock(when))
        paths.append(path)
    if len(paths) < 2:
        fail("a time file needs two pictures or more")
    if len(set(starts)) != len(starts):
        fail("two pictures start at the same time")
    ti = [{"i": i, "t": starts[i] / 1440} for i in sorted(range(len(starts)), key=starts.__getitem__)]
    write_heif(out, [picture(p) for p in paths], packet("h24", {"ti": ti}))


def appearance(out, dark, light):
    write_heif(out, [picture(dark), picture(light)], packet("apr", {"d": 0, "l": 1}))


def crop(night_path, day_path, out_dir, west, north, width_deg, size):
    """The same window of two plate carree world maps (longitude -180 at the left
    edge, latitude 90 at the top), each scaled to `size`."""
    Image.MAX_IMAGE_PIXELS = 250_000_000
    W, H = (int(v) for v in size.split("x"))
    west, north, width_deg = float(west), float(north), float(width_deg)
    height_deg = width_deg * H / W
    if not (-180 <= west and west + width_deg <= 180 and north <= 90 and north - height_deg >= -90):
        fail("the window leaves the map")
    os.makedirs(out_dir, exist_ok=True)
    for name, path in (("night", night_path), ("day", day_path)):
        with Image.open(path) as im:
            mw, mh = im.size
            if mw != 2 * mh:
                fail(f"{path}: {mw}x{mh} is not a whole-world map")
            ppd = mw / 360.0
            box = (round((west + 180) * ppd), round((90 - north) * ppd),
                   round((west + width_deg + 180) * ppd), round((90 - north + height_deg) * ppd))
            part = im.crop(box).convert("RGB")
        if part.size != (W, H):
            part = part.resize((W, H), Image.LANCZOS, reducing_gap=3.0)
        clean = Image.frombytes("RGB", part.size, part.tobytes())
        clean.save(os.path.join(out_dir, name + ".png"), optimize=False)
        print(f"{name}: {mw}x{mh} box {box} -> {W}x{H}")


def frames(path):
    heif = pillow_heif.open_heif(path, convert_hdr_to_8bit=True)
    return heif


def boxes(data, start, end):
    """The ISO-BMFF boxes in data[start:end], as (type, body start, body end)."""
    while start < end:
        if end - start < 8:
            fail("a box is cut short")
        size, kind = struct.unpack(">I4s", data[start:start + 8])
        head = 8
        if size == 1:
            if end - start < 16:
                fail("a box is cut short")
            size = struct.unpack(">Q", data[start + 8:start + 16])[0]
            head = 16
        elif size == 0:
            size = end - start
        if size < head or start + size > end:
            fail(f"box {kind!r} runs past its parent")
        yield kind.decode("latin-1"), start + head, start + size
        start += size


def primary_jpeg(path):
    """The primary item's bytes when it is a `jpeg` item (a calendar wallpaper of
    hyprnux-wallpaper-pack holds its pictures so, which this libheif cannot
    decode), else None. Only the meta box's pitm, iinf and iloc are read."""
    with open(path, "rb") as f:
        data = f.read()
    meta = next((b for b in boxes(data, 0, len(data)) if b[0] == "meta"), None)
    if meta is None:
        fail("no meta box")
    children = {k: (s, e) for k, s, e in boxes(data, meta[1] + 4, meta[2])}
    if not {"pitm", "iinf", "iloc"} <= children.keys():
        fail("no pitm, iinf or iloc box")
    s, e = children["pitm"]
    primary = struct.unpack(">H" if data[s] == 0 else ">I", data[s + 4:s + (6 if data[s] == 0 else 8)])[0]
    s, e = children["iinf"]
    pos = s + (6 if data[s] == 0 else 8)
    kind = None
    for k, bs, be in boxes(data, pos, e):
        if k != "infe" or data[bs] < 2:
            continue
        wide = data[bs] >= 3
        item = struct.unpack(">I" if wide else ">H", data[bs + 4:bs + (8 if wide else 6)])[0]
        if item == primary:
            at = bs + (10 if wide else 8)
            kind = data[at:at + 4].decode("latin-1")
    if kind != "jpeg":
        return None
    s, e = children["iloc"]
    version = data[s]
    off_size, len_size = data[s + 4] >> 4, data[s + 4] & 15
    base_size, index_size = data[s + 5] >> 4, (data[s + 5] & 15) if version in (1, 2) else 0
    pos = s + 6

    def num(n):
        nonlocal pos
        if n not in (0, 2, 4, 8):
            fail(f"iloc field of {n} bytes")
        v = int.from_bytes(data[pos:pos + n], "big") if n else 0
        pos += n
        return v

    count = num(2 if version < 2 else 4)
    for _ in range(count):
        item = num(2 if version < 2 else 4)
        method = num(2) & 15 if version in (1, 2) else 0
        num(2)  # data_reference_index
        base = num(base_size)
        parts = []
        for _ in range(num(2)):
            num(index_size)
            offset, length = num(off_size), num(len_size)
            parts.append((base + offset, length))
        if item != primary:
            continue
        if method != 0:
            fail("the primary jpeg item is not in the file's own bytes")
        out = b"".join(data[o:o + n] for o, n in parts)
        if not out.startswith(b"\xff\xd8"):
            fail("the primary jpeg item is not a JPEG")
        return out
    fail("the primary item has no location")


def preview(path, index, out, size=None):
    """Frame `index` of `path` as a JPEG of its own size, or of `size` (WxH, the
    same shape, no bigger), with nothing but the pixels. A file whose pictures
    are `jpeg` items gives its primary picture only (frame `primary`), read
    from its own bytes and decoded by Pillow."""
    if index == "primary":
        coded = primary_jpeg(path)
        if coded is None:
            fail("frame primary is for a file of jpeg items")
        with Image.open(io.BytesIO(coded)) as src:
            im = src.convert("RGB")
    else:
        im = frames(path)[int(index)].to_pillow().convert("RGB")
    if size:
        W, H = (int(v) for v in size.split("x"))
        w, h = im.size
        if W > w or H > h or W * h != H * w:
            fail(f"{size} is not of {w}x{h}'s shape and no bigger")
        im = im.resize((W, H), Image.LANCZOS, reducing_gap=3.0)
    clean = Image.frombytes("RGB", im.size, im.tobytes())
    if os.path.exists(out):
        fail(f"{out} exists")
    clean.save(out, "JPEG", quality=JPEG_QUALITY, optimize=True, progressive=True)


def font(size):
    return ImageFont.load_default(size=size)


def sheet(out, title, specs):
    tiles = []
    for spec in specs:
        label, rest = spec.split("=", 1)
        if rest.endswith(".png"):
            with Image.open(rest) as src:
                im = src.convert("RGB")
        else:
            path, index = rest.rsplit(":", 1)
            im = frames(path)[int(index)].to_pillow().convert("RGB")
        im.thumbnail((960, 540), Image.LANCZOS)
        tiles.append((label, im))
    cols = 2 if len(tiles) > 2 else len(tiles)
    rows = (len(tiles) + cols - 1) // cols
    tw = max(t.size[0] for _, t in tiles)
    th = max(t.size[1] for _, t in tiles)
    pad, top, cap = 24, 72, 44
    W = pad + cols * (tw + pad)
    H = top + rows * (th + cap + pad)
    canvas = Image.new("RGB", (W, H), (24, 24, 28))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 20), title, fill=(240, 240, 240), font=font(30))
    for k, (label, im) in enumerate(tiles):
        x = pad + (k % cols) * (tw + pad)
        y = top + (k // cols) * (th + cap + pad)
        canvas.paste(im, (x, y))
        d.text((x, y + th + 8), label, fill=(220, 220, 220), font=font(24))
    canvas.save(out, optimize=True)


def show(path):
    heif = frames(path)
    print(f"frames={len(heif)} primary={heif.primary_index}")
    for k, im in enumerate(heif):
        xmp = im.info.get("xmp") or b""
        print(f"frame {k}: {im.size[0]}x{im.size[1]} mode={im.mode} xmp={len(xmp)} exif={len(im.info.get('exif') or b'')}")


def main(argv):
    if not argv:
        fail(__doc__)
    cmd, args = argv[0], argv[1:]
    if cmd == "suntable" and len(args) == 1:
        with open(args[0], "x") as f:
            json.dump(suntable(), f, indent=1)
            f.write("\n")
    elif cmd == "solar" and len(args) >= 4:
        solar(args[0], args[1], args[2:])
    elif cmd == "h24" and len(args) >= 2:
        h24(args[0], args[1:])
    elif cmd == "appearance" and len(args) == 3:
        appearance(*args)
    elif cmd == "crop" and len(args) == 7:
        crop(*args)
    elif cmd == "preview" and len(args) in (3, 4):
        preview(*args)
    elif cmd == "sheet" and len(args) >= 3:
        sheet(args[0], args[1], args[2:])
    elif cmd == "frames" and len(args) == 1:
        show(args[0])
    else:
        fail(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
