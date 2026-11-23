# The index

`collection.json` tells the shell and Settings how to list this folder. This
page describes its format; `schema/collection.schema.json` is the same
format as a JSON Schema (draft 2020-12), and `tests/index-check.pl` reads that
file to know the keys and the kinds. The schema is a development file:
PKGBUILD does not install it.

**What Settings reads today.** Settings does not follow this format yet. It
does not know the kind `calendar`: it ignores that kind and warns. It still
takes a plain string as a name. The header of its reader,
`src/library/index.rs` in `hyprnux-settings`, still describes its own format.
Where Settings differs from this page, Settings is the one to change.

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
- `hidden` lists the seven JPEGs, each once, and nothing else: they do not
  show as wallpapers of their own, they are the thumbnails, and the pictures the
  shell, the lock screen and the login screen read as JPEG files.
- Each `license` is the one of its HEIF file. A `CC-BY-4.0` picture has the
  author `Hyprnux`, and a picture made for Hyprnux is never under MIT.
