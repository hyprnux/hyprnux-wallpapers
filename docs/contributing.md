# The package, its checks and how it is built

## The package

The package installs the default wallpaper under `/usr/share/backgrounds/hyprnux/`:
the desktop, the lock screen and the login screen show it. The login screen
runs as its own user and only reads pictures under `/usr/share/backgrounds/`,
so the pictures live there. `hyprnux-shell` and `hyprnux-desktop` depend on
this package; it depends on nothing, so the pictures install alone. Without
it, the shell and the login screen show a plain color.

Outside the shell, a calendar wallpaper stays still: the shell is what turns
it with the date and the time of day. A shell before 0.1.0-14 does not, so
this package conflicts with it. pacman never sets it beside such a shell:
-Syu upgrades the shell in the same transaction; installing this package
alone asks to remove the old shell, and stops if anything depends on it.

`LICENSE-MIT` covers the tools and tests; `LICENSE-CC-BY-4.0` is the license
of the pictures made for Hyprnux, and `NOTICE` gives each set its author and
terms.

The JPEG pictures and the index are in `collections/hyprnux/`; with the five
HEIF files (see [Where the HEIF files are](#where-the-heif-files-are)) they
install as that folder. Settings lists each folder under `/usr/share/backgrounds/` as a
collection: another collection would go beside it as
`collections/hyprnux-<name>/`, installed as
`/usr/share/backgrounds/hyprnux-<name>/`.

Until build 12 this package was called `hyprnux-backgrounds`. It replaces it:
an upgrade swaps one for the other and the pictures stay where they are.

## Where the HEIF files are

Git keeps the JPEG pictures and the index, not the five HEIF files. Each is
an asset of a release of the `hyprnux/hyprnux-wallpapers` repository on
GitHub, one release tag per file (`hyprnux-globe-1` for the globe). PKGBUILD
sources it by its URL,
`https://github.com/hyprnux/hyprnux-wallpapers/releases/download/<tag>/<file>`,
with its sha256: PKGBUILD's sums are the reference, the table of
[pictures.md](pictures.md) repeats them, and `tests/run-tests.sh` refuses a
difference.

Until the releases exist, the files come from a mirror: a folder that holds
each one as `hyprnux-wallpapers/<tag>/<file>`. `tests/run-tests.sh` reads the
mirror at `HYPRNUX_MIRROR` (an absolute path); without it, the tests are
skipped, saying so, except in CI, where that is an error.
`tools/fetch-assets.sh <mirror>` fills a mirror from the releases, checking
each sha256. A checkout of the meta-repository also keeps the files in
`collections/hyprnux/` for the tools that read them there
(`tools/run.sh thumbs`), linked to its mirror by its
`scripts/release-assets.sh`; `.gitignore` keeps them out of git.

A new or changed HEIF file gets a new release tag (`hyprnux-globe-2`), the
file as its asset, and its URL and sha256 in PKGBUILD and in
[pictures.md](pictures.md). An asset is never replaced under the same name,
and a release that a PKGBUILD names is never deleted.

## Check

Compare the sha256 of the files with the table of [pictures.md](pictures.md)
(the command is just under it).

`tests/run-tests.sh` (needs Docker, the `archlinux:base-devel` image and the
mirror) does it in a container, with the install
names, modes, picture sizes and formats, checks that the index follows the
schema and names each picture once, each wallpaper with its kind, and that
`NOTICE` names each picture from another project.
It also runs pacman on small stand-in packages: from a shell 0.1.0-13, -Syu
upgrades it and this package together (the new shell stands in at 0.1.0-14,
the first one this package accepts), and -U of this package alone is refused.

## How is a contribution checked?

Each pull request runs `.github/workflows/contributions.yml`, with no secret
and read-only access:

- `tests/check-tree.sh`: git holds no HEIF file and no file over 10 MiB;
- `tools/fetch-assets.sh`: the HEIF files from the releases, each checked
  against its sha256 in PKGBUILD;
- `tests/run-tests.sh`: every check above.

## Changing a picture

Commit a new JPEG in `collections/hyprnux/`, or publish a new HEIF file as
above, with its sha256 in [pictures.md](pictures.md), name it in
`collection.json`, and raise `pkgver`. `prerelease-bump`
gives the folder a new `pkgrel` when it changes, and two different pictures
must never ship under the same version.

## How is it built?

PKGBUILD refuses to run in a git checkout, whose working tree can hold
uncommitted work that would ship in the package: it builds from an export of
one commit. The Hyprnux meta-repository, which pins this repository as
`components/hyprnux-wallpapers`, builds it with
`scripts/build-package.sh hyprnux-wallpapers` from such an export, where this
repository is the folder `packages/hyprnux-wallpapers/`. PKGBUILD reads
`LICENSE-MIT` in its own folder; `README.md` and `docs/` are not installed.
