"""Tests of heifpack.py on small pictures made here, in the os3-heif container:
the sun table, a solar, a time and an appearance file (read back by
pillow-heif and by the package's tests/heif-probe.pl), the map window and the
previews (the primary picture of a file of jpeg items too), and the inputs it
refuses.

  python -I test_heifpack.py <heifpack.py> <heif-probe.pl> <empty work folder>
"""
import base64
import json
import os
import plistlib
import random
import re
import struct
import subprocess
import sys

import pillow_heif
from PIL import Image

TOOL, PROBE, WORK = sys.argv[1:4]
PASSED, FAILED = [], []
COLORS = {"day": (250, 200, 40), "dawn": (240, 120, 60), "dusk": (120, 40, 140), "night": (10, 10, 40)}


def check(label, ok, detail=""):
    (PASSED if ok else FAILED).append(label)
    print(("  ok   - " if ok else "  FAIL - ") + label + ("" if ok else f": {detail}"))


def run(*args, env=None):
    e = dict(os.environ, **(env or {}))
    return subprocess.run([sys.executable, "-I", TOOL, *args], capture_output=True, text=True, env=e)


def probe(path):
    out = subprocess.run(["perl", PROBE, path], capture_output=True, text=True)
    return dict(line.split("=", 1) for line in out.stdout.splitlines() if "=" in line)


def w(name):
    return os.path.join(WORK, name)


def picture(name, color, size=(64, 36)):
    Image.new("RGB", size, color).save(w(name))
    return w(name)


def near(a, b, tol=12):
    return all(abs(x - y) <= tol for x, y in zip(a, b))


def mean(im):
    small = im.convert("RGB").resize((1, 1), Image.BOX)
    return small.getpixel((0, 0))


def xmp_plist(im, key):
    xmp = (im.info.get("xmp") or b"").decode()
    m = re.search(r'apple_desktop:%s="([A-Za-z0-9+/=]+)"' % key, xmp)
    return plistlib.loads(base64.b64decode(m.group(1))) if m else None


os.makedirs(WORK, exist_ok=True)
assert not os.listdir(WORK), "the work folder must be empty"

print("== the sun table")
r = run("suntable", w("t.json"))
check("suntable writes the table", r.returncode == 0, r.stderr)
t = json.load(open(w("t.json")))
e = t["entries"]
check("24 entries, one per hour from midnight", [x["hour"] for x in e] == list(range(24)))
check("each entry names one of the four frames", all(t["frames"][x["i"]] == x["frame"] for x in e))
check("every frame named", sorted({x["i"] for x in e}) == [0, 1, 2, 3])
check("altitudes and azimuths in range", all(-90 <= x["a"] <= 90 and 0 <= x["z"] <= 360 for x in e))
check("the sun is highest at noon, due south", max(e, key=lambda x: x["a"])["hour"] in (11, 12) and 165 < e[12]["z"] < 195)
check("the azimuth turns east to west through the day", all(e[h]["z"] < e[h + 1]["z"] for h in range(23)))
frames_by_hour = [x["frame"] for x in e]
check("night, dawn, day, dusk, night in that order",
      [k for k, _ in __import__("itertools").groupby(frames_by_hour)] == ["night", "dawn", "day", "dusk", "night"],
      frames_by_hour)
check("dawn and dusk are low suns (-12 to 20 degrees)",
      all(-12 <= x["a"] < 20 for x in e if x["frame"] in ("dawn", "dusk")))
check("day is 20 degrees up or more, night below -12",
      all(x["a"] >= 20 for x in e if x["frame"] == "day") and all(x["a"] < -12 for x in e if x["frame"] == "night"))
r = run("suntable", w("t.json"))
check("suntable never writes over a file", r.returncode != 0)

print("== a solar file")
named = [f"{n}={picture(n + '.png', c)}" for n, c in COLORS.items()]
r = run("solar", w("s.heic"), w("t.json"), *named)
check("solar writes the file", r.returncode == 0, r.stderr)
h = pillow_heif.open_heif(w("s.heic"))
check("four frames, the first primary", len(h) == 4 and h.primary_index == 0, f"{len(h)} {h.primary_index}")
check("the frames in the table's order (day, dawn, dusk, night)",
      all(near(mean(h[k].to_pillow()), COLORS[n]) for k, n in enumerate(t["frames"])),
      [mean(h[k].to_pillow()) for k in range(len(h))])
check("each frame 64x36", all(im.size == (64, 36) for im in h))
check("the XMP on the primary frame only", bool(h[0].info.get("xmp")) and not any(h[k].info.get("xmp") for k in (1, 2, 3)))
si = (xmp_plist(h[0], "solar") or {}).get("si")
check("the XMP's table is the sun table", si == [{"i": x["i"], "a": float(x["a"]), "z": float(x["z"])} for x in e], si)
check("no EXIF on any frame", not any(im.info.get("exif") for im in h))
p = probe(w("s.heic"))
check("heif-probe: four images, the primary first",
      re.fullmatch(r"4 ids=(\d+) \d+ \d+ \d+ pitm=\1", p.get("images", "")) is not None, p)
check("heif-probe: the XMP describes the primary", p.get("xmp_for") == p.get("images", "").rsplit("pitm=", 1)[-1], p)
check("heif-probe: 24 entries in range, naming the four images",
      (p.get("solar"), p.get("solar_range"), p.get("solar_images")) == ("24", "ok", "4"), p)

print("== a time file")
# Given out of the day's order on purpose: the frames keep the order given,
# the table runs through the day.
timed = ["13:00=" + w("day.png"), "21:30=" + w("dusk.png"), "02:00=" + w("night.png"), "06:15=" + w("dawn.png")]
r = run("h24", w("h.heic"), *timed)
check("h24 writes the file", r.returncode == 0, r.stderr)
h = pillow_heif.open_heif(w("h.heic"))
check("four frames, the first primary", len(h) == 4 and h.primary_index == 0, f"{len(h)} {h.primary_index}")
check("the frames in the order given (day, dusk, night, dawn)",
      all(near(mean(h[k].to_pillow()), COLORS[n]) for k, n in enumerate(["day", "dusk", "night", "dawn"])),
      [mean(h[k].to_pillow()) for k in range(len(h))])
check("the XMP on the primary frame only", bool(h[0].info.get("xmp")) and not any(h[k].info.get("xmp") for k in (1, 2, 3)))
ti = (xmp_plist(h[0], "h24") or {}).get("ti")
check("the table runs through the day: night 02:00, dawn 06:15, day 13:00, dusk 21:30",
      ti == [{"i": 2, "t": 120 / 1440}, {"i": 3, "t": 375 / 1440}, {"i": 0, "t": 780 / 1440}, {"i": 1, "t": 1290 / 1440}], ti)
check("no solar or apr table beside it", xmp_plist(h[0], "solar") is None and xmp_plist(h[0], "apr") is None)
p = probe(w("h.heic"))
check("heif-probe: four images, the primary first, the XMP on it",
      re.fullmatch(r"4 ids=(\d+) \d+ \d+ \d+ pitm=\1", p.get("images", "")) is not None and p.get("xmp_for") == p["images"].rsplit("pitm=", 1)[-1], p)
check("heif-probe: 4 entries in range, naming the four images",
      (p.get("h24"), p.get("h24_range"), p.get("h24_images"), p.get("solar")) == ("4", "ok", "4", "none"), p)
r = run("h24", w("m.heic"), "00:00=" + w("night.png"), "23:59=" + w("day.png"))
ti = (xmp_plist(pillow_heif.open_heif(w("m.heic"))[0], "h24") or {}).get("ti") if r.returncode == 0 else None
check("midnight is 0, 23:59 is 1439/1440", ti == [{"i": 0, "t": 0.0}, {"i": 1, "t": 1439 / 1440}], (r.stderr, ti))

print("== lossless (HEIFPACK_QUALITY=-1)")
# Noise: any colour conversion or chroma subsampling changes some pixels.
rng = random.Random(1166)
for k in range(2):
    Image.frombytes("RGB", (64, 36), rng.randbytes(64 * 36 * 3)).save(w(f"noise{k}.png"))
noise = ["09:00=" + w("noise0.png"), "21:00=" + w("noise1.png")]


def same_pixels(heic):
    h = pillow_heif.open_heif(heic)
    return len(h) == 2 and all(h[k].to_pillow().convert("RGB").tobytes() == Image.open(w(f"noise{k}.png")).convert("RGB").tobytes()
                               for k in range(2))


r = run("h24", w("l.heic"), *noise, env={"HEIFPACK_QUALITY": "-1"})
check("HEIFPACK_QUALITY=-1: every pixel of every frame decodes back as given", r.returncode == 0 and same_pixels(w("l.heic")), r.stderr)
r = run("h24", w("q.heic"), *noise, env={"HEIFPACK_QUALITY": "100"})
check("quality 100 does not (the check above can fail)", r.returncode == 0 and not same_pixels(w("q.heic")), r.stderr)

print("== an appearance file")
r = run("appearance", w("a.heic"), w("night.png"), w("day.png"))
check("appearance writes the file", r.returncode == 0, r.stderr)
h = pillow_heif.open_heif(w("a.heic"))
check("two frames, the first primary", len(h) == 2 and h.primary_index == 0)
check("the dark picture first, the light one second",
      near(mean(h[0].to_pillow()), COLORS["night"]) and near(mean(h[1].to_pillow()), COLORS["day"]))
check("apr is {d: 0, l: 1}", xmp_plist(h[0], "apr") == {"d": 0, "l": 1})
p = probe(w("a.heic"))
check("heif-probe: apr=d0l1", p.get("apr") == "d0l1", p)
check("heif-probe: two images, the primary first, the XMP on it",
      re.fullmatch(r"2 ids=(\d+) \d+ pitm=\1", p.get("images", "")) is not None and p.get("xmp_for") == p["images"].rsplit("pitm=", 1)[-1], p)
check("heif-probe: no solar or time table", (p.get("solar"), p.get("h24")) == ("none", "none"), p)

print("== what it refuses")
picture("big.png", (1, 2, 3), (66, 36))
picture("odd.png", (1, 2, 3), (65, 36))
r = run("solar", w("x1.heic"), w("t.json"), *named[:3], f"night={w('big.png')}")
check("frames of two sizes", r.returncode != 0 and "not all the same size" in r.stderr and not os.path.exists(w("x1.heic")), r.stderr)
r = run("solar", w("x2.heic"), w("t.json"), *named[:3])
check("a frame of the table not given", r.returncode != 0 and "table's frames" in r.stderr, r.stderr)
r = run("solar", w("x3.heic"), w("t.json"), *named, f"noon={w('day.png')}")
check("a frame the table does not have", r.returncode != 0 and "table's frames" in r.stderr, r.stderr)
bad = dict(t, entries=t["entries"] + [{"hour": 24, "frame": "day", "i": 4, "a": 1, "z": 1}])
json.dump(bad, open(w("bad.json"), "x"))
r = run("solar", w("x4.heic"), w("bad.json"), *named)
check("an entry naming frame 4 of four", r.returncode != 0 and "bad entry" in r.stderr, r.stderr)
lone = dict(t, entries=[x for x in t["entries"] if x["frame"] != "dusk"])
json.dump(lone, open(w("lone.json"), "x"))
r = run("solar", w("x5.heic"), w("lone.json"), *named)
check("a frame no entry names", r.returncode != 0 and "no entry names" in r.stderr, r.stderr)
r = run("appearance", w("x6.heic"), w("odd.png"), w("odd.png"))
check("a picture of an odd width", r.returncode != 0 and "not even" in r.stderr, r.stderr)
r = run("appearance", w("a.heic"), w("night.png"), w("day.png"))
check("never writes over a file", r.returncode != 0 and "exists" in r.stderr, r.stderr)
for k, (args, says) in enumerate([
        (["24:00=" + w("day.png"), "06:00=" + w("dawn.png")], "not a time"),
        (["6:00=" + w("day.png"), "18:00=" + w("dusk.png")], "not a time"),
        (["06:60=" + w("day.png"), "18:00=" + w("dusk.png")], "not a time"),
        (["06:00=" + w("day.png"), "06:00=" + w("dusk.png")], "same time"),
        (["06:00=" + w("day.png")], "two pictures or more"),
        (["06:00", "18:00=" + w("dusk.png")], "is not HH:MM"),
        (["06:00=" + w("day.png"), "18:00=" + w("big.png")], "not all the same size")]):
    r = run("h24", w(f"y{k}.heic"), *args)
    check(f"h24 refuses {' '.join(a.replace(WORK + '/', '') for a in args)}",
          r.returncode != 0 and says in r.stderr and not os.path.exists(w(f"y{k}.heic")), r.stderr)

print("== the map window")
# Two whole-world maps, 1 and 2 pixels a degree, each with a white dot at 10 E 50 N.
for name, ppd in (("nmap.png", 1), ("dmap.png", 2)):
    im = Image.new("RGB", (360 * ppd, 180 * ppd), (0, 0, 0))
    x, y = (10 + 180) * ppd, (90 - 50) * ppd
    for dx in range(ppd):
        for dy in range(ppd):
            im.putpixel((x + dx, y + dy), (255, 255, 255))
    im.save(w(name))
r = run("crop", w("nmap.png"), w("dmap.png"), w("win"), "-22", "68", "64", "64x36")
check("crop writes both pictures", r.returncode == 0 and os.path.exists(w("win/night.png")) and os.path.exists(w("win/day.png")), r.stderr)


def brightest(path):
    im = Image.open(path).convert("L")
    px = list(im.getdata())
    k = max(range(len(px)), key=px.__getitem__)
    return k % im.size[0], k // im.size[0]


bn, bd = brightest(w("win/night.png")), brightest(w("win/day.png"))
check("the dot at the same place in both, 32 E of the window's west side and 18 S of its top",
      bn == (32, 18) and abs(bd[0] - 32) <= 1 and abs(bd[1] - 18) <= 1, f"{bn} {bd}")
r = run("crop", w("nmap.png"), w("dmap.png"), w("win2"), "150", "68", "64", "64x36")
check("a window that leaves the map", r.returncode != 0 and "leaves the map" in r.stderr, r.stderr)

print("== previews")
r = run("preview", w("a.heic"), "1", w("light.jpg"))
check("preview writes a JPEG", r.returncode == 0, r.stderr)
with Image.open(w("light.jpg")) as im:
    check("of the frame's size, the light frame", im.format == "JPEG" and im.size == (64, 36) and near(mean(im), COLORS["day"]), (im.format, im.size, mean(im)))
    check("with no EXIF, XMP or ICC", not any(k in im.info for k in ("exif", "xmp", "icc_profile")), sorted(im.info))
r = run("preview", w("s.heic"), "0", w("small.jpg"), "32x18")
with Image.open(w("small.jpg")) as im:
    check("a smaller preview of the same shape", r.returncode == 0 and im.size == (32, 18), r.stderr)
r = run("preview", w("s.heic"), "0", w("x7.jpg"), "32x20")
check("a preview of another shape is refused", r.returncode != 0 and not os.path.exists(w("x7.jpg")), r.stderr)
r = run("preview", w("s.heic"), "0", w("x8.jpg"), "128x72")
check("a preview bigger than the frame is refused", r.returncode != 0 and not os.path.exists(w("x8.jpg")), r.stderr)

print("== the primary picture of a file of jpeg items")


def bx(kind, body):
    return struct.pack(">I4s", 8 + len(body), kind.encode()) + body


def full(kind, version, body):
    return bx(kind, bytes([version, 0, 0, 0]) + body)


def jpeg_items(name, pictures, primary, primary_kind="jpeg"):
    """A HEIF file whose items 1..N are the JPEG files `pictures` (item
    `primary` of type `primary_kind`, the others jpeg), placed by an iloc of
    version 1 after the meta box: hyprnux-wallpaper-pack's layout."""
    coded = []
    for path in pictures:
        with open(path, "rb") as f:
            coded.append(f.read())
    infe = b"".join(full("infe", 2, struct.pack(">HH4s", i, 0, (primary_kind if i == primary else "jpeg").encode()) + b"\0")
                    for i in range(1, len(coded) + 1))

    def meta(at):
        locs = b""
        for i, c in enumerate(coded, 1):
            locs += struct.pack(">HHHHII", i, 0, 0, 1, at, len(c))
            at += len(c)
        return full("meta", 0, full("hdlr", 0, struct.pack(">I4s12x", 0, b"pict") + b"\0")
                    + full("pitm", 0, struct.pack(">H", primary))
                    + full("iinf", 0, struct.pack(">H", len(coded)) + infe)
                    + full("iloc", 1, bytes([0x44, 0x00]) + struct.pack(">H", len(coded)) + locs))

    head = bx("ftyp", b"mif1" + struct.pack(">I", 0) + b"mif1heic")
    size = len(head) + len(meta(0)) + 8
    with open(w(name), "wb") as f:
        f.write(head + meta(size) + bx("mdat", b"".join(coded)))
    return w(name)


jd = Image.new("RGB", (64, 36), COLORS["day"]); jd.save(w("jday.jpg"), quality=95)
jn = Image.new("RGB", (64, 36), COLORS["night"]); jn.save(w("jnight.jpg"), quality=95)
ji = jpeg_items("j.heif", [w("jnight.jpg"), w("jday.jpg")], 2)
r = run("preview", ji, "primary", w("jprimary.jpg"))
check("preview primary reads a file of jpeg items", r.returncode == 0, r.stderr)
if r.returncode == 0:
    with Image.open(w("jprimary.jpg")) as im:
        check("of the primary item, not the first one", im.size == (64, 36) and near(mean(im), COLORS["day"]), (im.size, mean(im)))
r = run("preview", ji, "primary", w("jsmall.jpg"), "32x18")
if r.returncode == 0:
    with Image.open(w("jsmall.jpg")) as im:
        check("a smaller primary preview of the same shape", im.size == (32, 18), im.size)
else:
    check("a smaller primary preview of the same shape", False, r.stderr)
r = run("preview", jpeg_items("jh.heif", [w("jnight.jpg"), w("jday.jpg")], 2, "hvc1"), "primary", w("jx1.jpg"))
check("primary is refused when the primary item is not a jpeg one", r.returncode != 0 and not os.path.exists(w("jx1.jpg")), r.stderr)
r = run("preview", w("a.heic"), "primary", w("jx2.jpg"))
check("primary is refused on a file of hvc1 images", r.returncode != 0 and not os.path.exists(w("jx2.jpg")), r.stderr)

print(f"== {len(PASSED)} passed, {len(FAILED)} failed ==")
sys.exit(1 if FAILED else 0)
