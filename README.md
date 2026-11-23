# Dynamic wallpapers

A collection of five dynamic wallpapers: HEIF files whose picture follows the
time of day, the position of the sun, the season or the light and dark
appearance. Use them with any tool that reads dynamic HEIF wallpapers, or
install them as an Arch Linux package.

## Preview

<table>
  <tr>
    <td align="center"><img src="collections/hyprnux/default.jpg" width="250" alt="Hyprnux, the default wallpaper"><br>Hyprnux</td>
    <td align="center"><img src="collections/hyprnux/hyprnux-dusk-sunrise.jpg" width="250" alt="Dusk and Sunrise"><br>Dusk and Sunrise</td>
    <td align="center"><img src="collections/hyprnux/hyprnux-globe.jpg" width="250" alt="Earth"><br>Earth</td>
  </tr>
  <tr>
    <td align="center"><img src="collections/hyprnux/hyprnux-futur-town.jpg" width="250" alt="Future Town"><br>Future Town</td>
    <td align="center"><img src="collections/hyprnux/hyprnux-temple-forest.jpg" width="250" alt="Temple Forest"><br>Temple Forest</td>
    <td></td>
  </tr>
</table>

## The wallpapers

| Wallpaper | Pictures | Changes with | Author, license |
|---|---|---|---|
| **Hyprnux**, the default (`hyprnux-default-wallpaper.heic`) | 2, 5504×3072: a dark one and a light one | the dark or light appearance | Hyprnux, CC BY 4.0 |
| **Dusk and Sunrise** (`hyprnux-dusk-sunrise.heic`): dusk violet in dark, sunrise in light | 2, 5504×3072 | the dark or light appearance | Hyprnux, CC BY 4.0 |
| **Earth** (`hyprnux-globe.heic`) | 16, 5120×2880 | the position of the sun: the picture whose sun is nearest shows | the wallpapper project, see [Licenses](#licenses) |
| **Future Town** (`hyprnux-futur-town.heic`): a town of the future | 6, 6336×2688 | the time of day: from 1:00, 5:00, 9:00, 13:00, 17:00 and 21:00, each until the next | Hyprnux, CC BY 4.0 |
| **Temple Forest** (`hyprnux-temple-forest.heif`): a forest temple | 21, 2752×1536 | the calendar: dawn, day, dusk and night in each of the four seasons, and at Christmas and New Year | Hyprnux, CC BY 4.0 |

Each wallpaper comes with JPEG thumbnails in `collections/hyprnux/`, and the
folder has a `collection.json` index ([format](docs/index-format.md)).

The first four files follow Apple's dynamic wallpaper format. The temple's
calendar is a schedule in the XMP of its primary picture, which common
wallpaper tools do not read: they show one picture. The Hyprnux desktop turns
it with the date and the time of day.

## Get them

**Arch Linux package.** `hyprnux-wallpapers` installs the five HEIF files, their
thumbnails and `collection.json` under `/usr/share/backgrounds/hyprnux/`, and
the licenses under `/usr/share/licenses/hyprnux-wallpapers/`. It depends on
nothing. The package comes from Hyprnux's pacman repository: [add it
first](docs/install.md), then `sudo pacman -S hyprnux-wallpapers`.

**The HEIF files alone.** Each is an asset of a GitHub release:

- https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-default-wallpaper-1/hyprnux-default-wallpaper.heic
- https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-dusk-sunrise-1/hyprnux-dusk-sunrise.heic
- https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-globe-1/hyprnux-globe.heic
- https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-futur-town-1/hyprnux-futur-town.heic
- https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-temple-forest-1/hyprnux-temple-forest.heif

Their sha256 are in [docs/pictures.md](docs/pictures.md), with how each picture
was made.

## Build and test

PKGBUILD refuses a git checkout, so build from an export of a commit:

```
dir=$(mktemp -d) && git archive HEAD | tar -x -C "$dir" && cd "$dir" && makepkg
```

Tests need Docker and the `archlinux:base-devel` image; they read the HEIF files
from a mirror, an absolute path that `tools/fetch-assets.sh` fills from the
releases:

```
tools/fetch-assets.sh /path/to/mirror
HYPRNUX_MIRROR=/path/to/mirror tests/run-tests.sh
```

The checks, how a contribution is checked and how to change a picture are in
[docs/contributing.md](docs/contributing.md).

## Licenses

The pictures made for Hyprnux, which are all but the Earth, are by Hyprnux under
the Creative Commons Attribution 4.0 International license
([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), text in
`LICENSE-CC-BY-4.0`): reuse them with the credit « Hyprnux ».

The Earth comes from another project, under the terms `NOTICE` gives. Source:
the example dynamic wallpapers of the wallpapper project,
https://github.com/mczachurski/wallpapper. Changes: the HEIF file is renamed and
otherwise unchanged, byte for byte; the JPEG is the first picture of the HEIF
file, scaled down to 1920x1080. Terms: the wallpapper project is published
under the MIT license. No other licence is known for these pictures.

The code (the tools, the tests and PKGBUILD) is under the MIT license
(`LICENSE-MIT`). It does not cover the pictures.
