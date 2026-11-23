#!/usr/bin/env bash
# Refuses what git must not hold in this repository: a HEIF file (each one is
# a release asset, see Where the HEIF files are in docs/contributing.md), whatever its
# name, and any file over 10 MiB. Reads the files of HEAD in the repository
# this script is in; prints one line per refused file.
#
#   tests/check-tree.sh
set -euo pipefail

LIMIT=$((10 * 1024 * 1024))
top=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)

bad=0 n=0 total=0
while IFS= read -r -d '' line; do
    meta=${line%%$'\t'*} path=${line#*$'\t'}
    read -r _ type obj size <<<"$meta"
    [[ $type == blob ]] || continue
    n=$((n + 1)) total=$((total + size))
    shopt -s nocasematch
    if [[ $path == *.heic || $path == *.heif ]]; then
        echo "check-tree: $path is a HEIF file by its name: release assets stay out of git" >&2
        bad=1
    fi
    shopt -u nocasematch
    # A HEIF file of any name: an ISO media file, "ftyp" at byte 4.
    if cmp -s -i 4:0 -n 4 <(git -C "$top" cat-file blob "$obj") <(printf ftyp); then
        echo "check-tree: $path is an ISO media file (HEIF?): release assets stay out of git" >&2
        bad=1
    fi
    if ((size > LIMIT)); then
        echo "check-tree: $path weighs $size bytes, over $LIMIT" >&2
        bad=1
    fi
done < <(git -C "$top" ls-tree -r -l -z HEAD)

echo "check-tree: $n files, $total bytes"
exit "$bad"
