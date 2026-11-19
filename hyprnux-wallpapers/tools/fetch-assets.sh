#!/usr/bin/env bash
# Fills a mirror with the release assets PKGBUILD sources: each HEIF file at
# <mirror>/hyprnux-wallpapers/<tag>/<file>, where tests/run-tests.sh reads it.
# A file already there with PKGBUILD's sha256 stays as it is, one with another
# sha256 is an error and stays too; a missing one is downloaded from its URL
# and kept only when its sha256 is PKGBUILD's. Exits non-zero when one is
# wrong or missing.
#
#   tools/fetch-assets.sh <mirror, an absolute path>
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PKGBUILD=$HERE/../PKGBUILD
ASSET_RE='^https://github\.com/hyprnux/(hyprnux-wallpapers)/releases/download/'
ASSET_RE+='([A-Za-z0-9._+-]+)/([A-Za-z0-9._+-]+)$'

if [[ $# != 1 || $1 != /* ]]; then
    echo "usage: tools/fetch-assets.sh <mirror, an absolute path>" >&2
    exit 2
fi
mirror=$1

# "<url> <sha256>" per source, the file sourced in a subshell (startdir unset:
# its guard against a checkout reads startdir).
list=$( (
    unset startdir
    # shellcheck source=/dev/null
    source "$PKGBUILD" >/dev/null || exit 1
    (( ${#source[@]} == ${#sha256sums[@]} )) || exit 1
    for i in "${!source[@]}"; do printf '%s %s\n' "${source[$i]#*::}" "${sha256sums[$i]}"; done
) ) || { echo "fetch-assets: cannot read source and sha256sums of $PKGBUILD" >&2; exit 1; }

sum() { sha256sum -- "$1" | cut -d' ' -f1; }

bad=0
while read -r url want; do
    [[ -n $url ]] || continue
    if [[ ! $url =~ $ASSET_RE ]]; then
        echo "fetch-assets: not a release asset of this repository: $url" >&2
        bad=1; continue
    fi
    f=$mirror/${BASH_REMATCH[1]}/${BASH_REMATCH[2]}/${BASH_REMATCH[3]}
    if [[ -e $f ]]; then
        got=$(sum "$f")
        if [[ $got != "$want" ]]; then
            echo "fetch-assets: $f: sha256 $got, PKGBUILD says $want: left as it is" >&2
            bad=1; continue
        fi
        echo "ok $want $f"
        continue
    fi
    mkdir -p -- "${f%/*}"
    if ! curl -fsSL --proto '=https' --retry 3 -o "$f.part" -- "$url"; then
        echo "fetch-assets: download failed: $url" >&2
        rm -f -- "$f.part"; bad=1; continue
    fi
    got=$(sum "$f.part")
    if [[ $got != "$want" ]]; then
        echo "fetch-assets: $url: sha256 $got, PKGBUILD says $want: not kept" >&2
        rm -f -- "$f.part"; bad=1; continue
    fi
    mv -- "$f.part" "$f"
    echo "fetched $want $f"
done <<<"$list"
exit "$bad"
