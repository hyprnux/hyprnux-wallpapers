# The pictures

Five dynamic wallpapers. Two sets of three files: a dark picture, its light
twin, and both in one HEIF file. The default set (`default.jpg`,
`hyprnux-default-light.jpg`, `hyprnux-default-wallpaper.heic`) and the
previous set, kept under the `hyprnux-dusk-sunrise` names, both hold 5504×3072
pictures. `hyprnux-globe.heic` (the Earth) holds
sixteen pictures that follow the sun, with a 1920×1080 thumbnail beside it.
`hyprnux-futur-town.heic` (a town of the future) holds six pictures, one for
every four hours of the day, with a 1584×672 thumbnail beside it.
`hyprnux-temple-forest.heif` (a forest temple) holds twenty-one pictures that
follow the calendar, with a 1376×768 thumbnail beside it.

| File | What it is | sha256 |
|---|---|---|
| `default.jpg` | The dark picture of the default set, 5504×3072 JPEG. The shell, the lock screen and the login screen name this path. | `31093df3b7a0970e3a0df4b43fad151103f64a1401c57cb0b3f0410e9242175e` |
| `hyprnux-default-light.jpg` | The light picture of the default set, 5504×3072 JPEG. | `6acf64160801f39ad9546c2ffc55d79596b85d0c1b1dc52f1b1e86c106a71bef` |
| `hyprnux-default-wallpaper.heic` | Both pictures of the default set in one 5504×3072 HEIF file, the dark one first, with the appearance information that tells a viewer which one goes with a dark or a light theme. The shell's default dynamic wallpaper names this path. | `43120c2c348ef1a57aa2c843f61957aed0c3c4e6f05f69a24def3d01d046a3fd` |
| `hyprnux-dusk-sunrise.jpg` | The dark picture of the previous set (dusk violet), 5504×3072 JPEG. | `e7d6807214400a389ca2887aeb40cf9c0183df840ccceff62d2e794e1e844863` |
| `hyprnux-dusk-sunrise-light.jpg` | The light picture of the previous set (sunrise), 5504×3072 JPEG. | `c1897c5b159f9f14e9fffa647b349cf51f321fc5bdf161c03aae94579c8339f3` |
| `hyprnux-dusk-sunrise.heic` | Both pictures of the previous set in one 5504×3072 HEIF file, laid out like the default one. | `7360c037e873a6558db00cf639fa6adc192b537ec95ac78810df8d8943cbc410` |
| `hyprnux-globe.jpg` | The first picture of the globe, 1920×1080 JPEG: its thumbnail. | `b581d78f1809dde3c3bb6bdc3f11f46081728ecc18516e401d11c0c1f7cb74c8` |
| `hyprnux-globe.heic` | Sixteen 5120×2880 pictures of the Earth in one HEIF file, with a table of the sun's positions that says which one shows. | `b561f6a49f942c57c27b2637a8e7da39310d38e639a18d2121abadd7e89b9130` |
| `hyprnux-futur-town.jpg` | The first picture of the town, the one from 9:00 to 13:00, 1584×672 JPEG: its thumbnail. | `af43f300bcfe8e1a2b80ad18501affaaca053c93858acf57614b02bb06cbb2b1` |
| `hyprnux-temple-forest.jpg` | The primary picture of the temple, summer by day, 1376×768 JPEG: its thumbnail. | `d71b13204f1aca4f31f5a89fc289025dab09c0f78f7d2111e3ab54b8145c37e0` |
| `hyprnux-temple-forest.heif` | Twenty-one 2752×1536 pictures of the temple in one HEIF file, with a schedule that says which one shows: dawn, day, dusk and night in each of the four seasons, and at Christmas and New Year. | `cc2fb38898183d22fa74fe0bdce855590b30f29af07a70f1c86a1c2ef5e1a7df` |
| `hyprnux-futur-town.heic` | Six 6336×2688 pictures of the town in one HEIF file, with a table of times that says which one shows: from 1:00, 5:00, 9:00, 13:00, 17:00 and 21:00, each until the next. | `42047561b53097dfe14590ba74b5e11903e6b84458ea2080ef018508cf301571` |

Check them with `sha256sum`, in `collections/hyprnux/` with the HEIF files
beside the JPEGs, or in `/usr/share/backgrounds/hyprnux/` once installed, and
compare with the table:

```
sha256sum *.jpg *.heic *.heif
```

## Where the pictures come from

The default set was generated with Google Gemini and chosen for Hyprnux. The
previous set was generated with an AI image tool and chosen for Hyprnux too.
The town's six pictures were generated with Google's generative AI and chosen
for Hyprnux. The default set and the town were then enlarged (see [How the
pictures are enlarged](#how-the-pictures-are-enlarged)): their files do not
keep the C2PA provenance manifest of the original pictures, which marked them
as AI-generated.
The temple's twenty-one pictures were generated with Google's generative AI
and chosen for Hyprnux.
These four sets are by Hyprnux, under the Creative Commons Attribution 4.0
International license (CC BY 4.0,
https://creativecommons.org/licenses/by/4.0/): reuse them with the credit
« Hyprnux ». `NOTICE` gives each set its author and terms; `collection.json`
gives each wallpaper its `author` and `license`. The MIT license of the
tools and tests does not cover them.

The globe comes from the example wallpapers of the wallpapper project
(https://github.com/mczachurski/wallpapper), renamed. `NOTICE` says what is
known of its terms (installed as
`/usr/share/licenses/hyprnux-wallpapers/NOTICE`).

## How the temple is made

`hyprnux-wallpaper-pack` (shipped with `hyprnux-shell`) wrote
`hyprnux-temple-forest.heif` from twenty-one pictures generated with Google's
generative AI, kept outside this repository: each picture stays as it was
generated, a JPEG item of the HEIF file, with the C2PA provenance manifest
taken out. `sources/hyprnux-temple-forest/` holds what it was made from:
`temple-forest.json`, the pack's manifest (the name, the seasons, the two
holidays and the picture of each frame), and `orig.sha256`, the sha256 of the
twenty-one pictures. The schedule sits in the primary picture's XMP
(`hnxdw:version` and `hnxdw:schedule`); the shell's wallpaper helper reads it
(in `hyprnux-shell` from 0.1.0-14). Check that
every picture reads back with the sha256 its schedule gives:

```
hyprnux-wallpaper-pack verify collections/hyprnux/hyprnux-temple-forest.heif
```

## Where the globe comes from

`hyprnux-globe.heic` is one of the wallpapper project's example files, byte
for byte, under a new name: the table above gives its sha256. The shell shows
the picture whose sun is nearest the sun now, as macOS does.

## How the pictures are enlarged

The default set and the town were generated at 2752×1536 and 3168×1344. Each
picture was enlarged four times with Real-ESRGAN (`realesrgan-ncnn-vulkan`
0.2.5.0, model `realesrgan-x4plus`), then brought back to twice its generated
size with a Lanczos filter: 5504×3072 in 16 bits, 6336×2688 in 8 bits. Both
HEIF files are lossless: RGB with no chroma subsampling, every pixel decoded
back as encoded. The default set's file holds its two pictures in 10 bits
(`heif-enc --lossless`), with the appearance information; its JPEGs are at
quality 100, with no chroma subsampling.

## How the town is made

`tools/heifpack.py` writes HEIF files in Apple's dynamic wallpaper format from
plain pictures (its first lines say how). Its `h24` command wrote
`hyprnux-futur-town.heic` from the six enlarged pictures, lossless
(`HEIFPACK_QUALITY=-1`), the 9:00 one first: a still wallpaper and the
thumbnail show it. The shell shows the picture whose time has come.

Each thumbnail is the first picture of its HEIF file (the temple's is its
primary picture, summer by day), which
`tools/run.sh thumbs` writes in a container (`tools/Dockerfile`, versions
pinned):

```
tools/run.sh thumbs <empty folder>
tools/run.sh test
```
