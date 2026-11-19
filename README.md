# hyprnux-wallpapers

Installs the default wallpaper under `/usr/share/backgrounds/hyprnux/`: the
desktop, the lock screen and the login screen show it. The login screen runs
as its own user and only reads pictures under `/usr/share/backgrounds/`, so
the pictures live there. `hyprnux-shell` and `hyprnux-desktop` depend on this
package; it depends on nothing, so the pictures install alone. Without it, the
shell and the login screen show a plain color.

Outside the shell, a calendar wallpaper stays still: the shell is what turns
it with the date and the time of day. A shell before 0.1.0-14 does not, so
this package conflicts with it. pacman never sets it beside such a shell:
-Syu upgrades the shell in the same transaction; installing this package
alone asks to remove the old shell, and stops if anything depends on it.

The package is in `hyprnux-wallpapers/`, and the paths below are in that
folder. `LICENSE-MIT`, at the top of this repository, covers its tools and
tests; `LICENSE-CC-BY-4.0`, beside it, is the license of the pictures made
for Hyprnux, and `NOTICE` gives each set its author and terms.

The JPEG pictures and the index are in `collections/hyprnux/`; with the five
HEIF files (see [Where the HEIF files are](#where-the-heif-files-are)) they
install as that folder. Settings lists each folder under `/usr/share/backgrounds/` as a
collection: another collection would go beside it as
`collections/hyprnux-<name>/`, installed as
`/usr/share/backgrounds/hyprnux-<name>/`.

Until build 12 this package was called `hyprnux-backgrounds`. It replaces it:
an upgrade swaps one for the other and the pictures stay where they are.

## Add the Hyprnux repository

Hyprnux has its own pacman repository, named `hyprnux-testing`. It is signed, so pacman can check every package. You add it once per machine, in three steps:

1. **Show the key and check the fingerprint.** Get the repository key and look at it:

   ```bash
   curl -fsSLO https://www.hyprnux.org/hyprnux.gpg
   gpg --show-keys hyprnux.gpg
   ```

   `pub` is the first line of the key's description; the line under it must read:

   ```text
   BF3FA18AE63F226028A83A2E3DA59F85B9821E2C
   ```

   That line is the key's fingerprint, its identifier. If yours is different, stop.

2. **Trust the key.** Tell pacman to trust it:

   ```bash wrap
   sudo pacman-key --add hyprnux.gpg
   sudo pacman-key --lsign-key BF3FA18AE63F226028A83A2E3DA59F85B9821E2C
   ```

3. **Add the repository to `pacman.conf`.** Add this to `/etc/pacman.conf`, above the line `[core]`. Hyprnux's own packages are found first, because pacman takes a package from the first repository that has it.

   ```ini
   [hyprnux-testing]
   SigLevel = Required DatabaseRequired
   Server = https://repo.hyprnux.org/$repo/os/$arch
   ```

## The pictures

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

## The index

`collection.json` tells the shell and Settings how to list this folder. This
section describes its format; `schema/collection.schema.json` is the same
format as a JSON Schema (draft 2020-12), and `tests/index-check.pl` reads that
file to know the keys and the kinds. The schema is a development file:
PKGBUILD does not install it.

**What Settings reads today.** Settings does not follow this format yet. It
does not know the kind `calendar`: it ignores that kind and warns. It still
takes a plain string as a name. The header of its reader,
`src/library/index.rs` in `hyprnux-settings`, still describes its own format.
Where Settings differs from this section, Settings is the one to change.

**The file.** One JSON object, in a regular file that is not a link, of at
most 262,144 bytes (256 KiB). A reader takes anything else as no index and
lists the folder without it.

**Keys of the collection**, all four required:

| Key | What it holds |
|---|---|
| `name` | The collection's name: an object of language tags to text, with `en` always given, such as `{ "en": "Hyprnux", "fr": "Hyprnux" }`. Never a plain string, although Settings still accepts one today. |
| `preview` | The collection's own thumbnail: the name of a picture in the folder. |
| `items` | The wallpapers, in the order they are listed. |
| `hidden` | The files that are not listed as wallpapers, such as thumbnails. A hidden file stays usable as a thumbnail. |

**Keys of an item**, all required but `previewLight`:

| Key | What it holds |
|---|---|
| `file` | The name of the wallpaper's file in the folder: a picture with the extension png, jpg, jpeg, webp, bmp, heic or heif. |
| `name` | The wallpaper's name, an object of language tags to text with `en` always given, like the collection's. A plain string is not a name: the shell ignores it and shows the file name without its extension; Settings shows the string. |
| `dynamic` | `true` or `false`: whether the picture changes by itself. The format requires it; when given it wins over the extension. If it is missing, a reader falls back on the extension (HEIC and HEIF are dynamic, the others are not). |
| `kind` | How the picture changes: `appearance` (a dark and a light picture), `solar` (pictures for the sun's position), `time` (pictures for the time of day), `calendar` (pictures for the season, the date and the time of day) or `static` (one picture). Only Settings reads it; the shell does not. Settings does not know `calendar` yet (see above). |
| `preview` | The thumbnail, or the dark thumbnail of an `appearance` wallpaper: the name of a picture in the folder. |
| `author`, `license` | Who made the picture and the SPDX identifier of its license, such as `CC-BY-4.0`. Required, although no reader reads them: they carry the credit. |
| `previewLight` | The light thumbnail of an `appearance` wallpaper. |

A file name in the index is a plain name in the folder: not empty, not `.` or
`..`, and with no `/`. A picture of the folder that no item names is still
listed, after the items.

**Rules of the readers, not of the schema.** The schema only asks for a plain
name. That `file` has one of the extensions above, does not start with a dot
and is not `collection.json` itself are rules of the readers: an item that
breaks them passes the schema and the readers drop it. The schema keeps it so
because changing it would mean changing the Perl check too.

**Unknown keys.** A reader ignores a key it does not know, so a misspelled one
would be lost without a word. The schema forbids unknown keys, at the top and
in an item, and the package's check refuses them.

**What this collection adds.** The format allows more than this folder
uses; `tests/index-check.pl` also checks these rules of the Hyprnux collection:

- The items are the five HEIF files, the default one first, each with `dynamic`
  true: none is `static`. Its `kind` is the kind of its HEIF file.
- The first two are `appearance`: `preview` is the dark thumbnail,
  `previewLight` the light one (its name ends in `-light.jpg`), each of the HEIF
  file's size. The globe (`solar`), the town (`time`) and the temple
  (`calendar`) have `preview` only, of the HEIF file's shape and no bigger, and
  no `previewLight`.
- A JPEG is the thumbnail of one item at most, and the collection's `preview`
  is the first item's.
- `hidden` lists the seven JPEGs, each once, and nothing else: they do not show
  as wallpapers of their own, they are the thumbnails, and the pictures the
  shell, the lock screen and the login screen read as JPEG files.
- Each `license` is the one of its HEIF file. A `CC-BY-4.0` picture has the
  author `Hyprnux`, and a picture made for Hyprnux is never under MIT.

## Where the HEIF files are

Git keeps the JPEG pictures and the index, not the five HEIF files. Each is
an asset of a release of the `hyprnux/hyprnux-wallpapers` repository on
GitHub, one release tag per file (`hyprnux-globe-1` for the globe). PKGBUILD
sources it by its URL,
`https://github.com/hyprnux/hyprnux-wallpapers/releases/download/<tag>/<file>`,
with its sha256: PKGBUILD's sums are the reference, the table above repeats
them, and `tests/run-tests.sh` refuses a difference.

Until the releases exist, the files come from a mirror: a folder that holds
each one as `hyprnux-wallpapers/<tag>/<file>`. `tests/run-tests.sh` reads the
mirror at `HYPRNUX_MIRROR` (an absolute path), else at `mirror/` of the
meta-repository when this repository is its `components/hyprnux-wallpapers`.
`tools/fetch-assets.sh <mirror>` fills a mirror from the releases, checking
each sha256. A checkout of the meta-repository also keeps the files in
`collections/hyprnux/` for the tools that read them there
(`tools/run.sh thumbs`), linked to its mirror by its
`scripts/release-assets.sh`; `.gitignore` keeps them out of git.

A new or changed HEIF file gets a new release tag (`hyprnux-globe-2`), the
file as its asset, and its URL and sha256 in PKGBUILD and here. An asset is
never replaced under the same name, and a release that a PKGBUILD names is
never deleted.

## Check

Run this in `collections/hyprnux/`, with the HEIF files beside the JPEGs, or
in `/usr/share/backgrounds/hyprnux/` once installed, and compare with the
table:

```
sha256sum *.jpg *.heic *.heif
```

`tests/run-tests.sh` (needs Docker, the `archlinux:base-devel` image and the
mirror) does it in a container, with the install
names, modes, picture sizes and formats, checks that the index follows the
schema and names each picture once, each wallpaper with its kind, and that
`NOTICE` names each picture from another project.
It also runs pacman on small stand-in packages: from a shell 0.1.0-13, -Syu
upgrades it and this package together (the new shell stands in at 0.1.0-14,
the first one this package accepts), and -U of this package alone is refused.

## How is a contribution checked?

Each pull request runs `.github/workflows/contributions.yml`, at the top of
this repository, with no secret and read-only access:

- `tests/check-tree.sh`: git holds no HEIF file and no file over 10 MiB;
- `tools/fetch-assets.sh`: the HEIF files from the releases, each checked
  against its sha256 in PKGBUILD;
- `tests/run-tests.sh`: every check above.

## Changing a picture

Commit a new JPEG in `collections/hyprnux/`, or publish a new HEIF file as
above, with its sha256 here, name it in `collection.json`, and raise
`pkgver`. `prerelease-bump`
gives the folder a new `pkgrel` when it changes, and two different pictures
must never ship under the same version.

## How is it built?

From an export of a commit, never in a checkout: the PKGBUILD refuses to
build under a folder that holds a `.git`, so no uncommitted change ships.
From the top of this repository, with `out` an empty folder outside any
checkout:

```bash
git archive HEAD | tar -x -C "$out"
cd "$out/hyprnux-wallpapers"
BUILDDIR="$out/build" makepkg
```

makepkg downloads the five HEIF files from the releases; it takes one already
in `SRCDEST` instead, once its sha256 matches.
