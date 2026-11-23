#!/bin/bash
# hyprnux-wallpapers tests: one throwaway archlinux container (unique --name,
# removed on exit, no network: --network none) sees the repository, which is
# the package folder (README.md, LICENSE-MIT and docs/ are in it), and the
# mirror of release assets, all read-only, and checks the
# shipped pictures. The five HEIF files are not in the folder: PKGBUILD
# sources each one, an asset of a GitHub release, with its sha256, and the
# tests take it from the mirror (HYPRNUX_MIRROR, an absolute path; unset, they
# are skipped, but in CI), at the path of its URL,
# as the build commands do. Each source is such an asset, one per HEIF file,
# and its sha256 in PKGBUILD is the one docs/pictures.md lists; makepkg refuses a
# file of another sha256. The pictures: two sets of three
# files (the default one and the previous dusk-sunrise one: a dark picture, a
# light one and a HEIF file of both), the globe (a solar HEIF file and its
# thumbnail), the future town (a time HEIF file and its thumbnail) and the
# temple forest (a calendar HEIF file and its thumbnail). The
# sha256 of the twelve files equal the ones
# docs/pictures.md lists, PKGBUILD's package() installs each of them from
# collections/hyprnux/ (a HEIF file from $srcdir) under /usr/share/backgrounds/hyprnux/ with mode 644 (it is run into a fake pkgdir),
# with the licence and NOTICE, the JPEGs and the images of the HEIF files have
# their size (SIZE), each appearance HEIF file holds two top-level images with
# the appearance information (dark first, light second), the solar one its
# images and a table of sun positions naming each of them, and the time one its
# images and a table of times naming each of them, and the calendar one its
# images and a schedule naming each of them (read by tests/heif-probe.pl).
# PKGBUILD depends on nothing: the shell, whose wallpaper helper reads that
# schedule, depends on this package, never the other way. PKGBUILD conflicts
# with the old name and with a shell before 0.1.0-14, which does not turn the
# calendar wallpaper; a PKGBUILD that does not source fails both checks.
# NOTICE names each picture with its author and terms: CC BY 4.0,
# author Hyprnux, for the pictures made for Hyprnux, never MIT; PKGBUILD's
# license lists CC-BY-4.0. collection.json gives each wallpaper its author and
# license. collection.json, the index the shell and Settings read to list the
# folder, is installed beside them with mode 644 and names the five HEIF files
# as the wallpapers, each of its kind, and the seven JPEGs as hidden
# (tests/index-check.pl, which takes the keys and kinds of the format from
# schema/collection.schema.json, not installed). Then it breaks copies of the package one way at a
# time and checks each check refuses its breakage, and that the index lets a
# solar item through with one thumbnail. The solar, time and calendar checks also run on
# small files tests/make-heif.pl writes here, right ones and one per breakage.
# Last,
# the upgrade from
# hyprnux-backgrounds, this package's name until build 12: it builds the
# package, an "old" one (the same folder under the old name, without the three
# arrays that name it) and a probe that depends on the old name, installs them
# into throwaway roots under /work with pacman (never into the
# container's own system), and checks that pacman -Syu from a file repository and pacman -U
# with "y" answered both leave hyprnux-wallpapers alone, owning the pictures,
# with the probe still satisfied; each of the three arrays, taken out, breaks
# one of them. The built package runs nothing when it installs (no install
# script, no unit, no hook: the pictures, the index, the licence and NOTICE only), so the
# upgrade restarts no session. Then pacman plays the conflict with a shell
# before 0.1.0-14 on tiny unsigned stand-ins built here (the wallpapers with
# PKGBUILD's version and relations, a new shell at 0.1.0-14, the first one
# PKGBUILD's conflicts lets beside them): from a shell 0.1.0-13 and the
# old wallpapers, pacman -Syu upgrades both together and removes nothing, and
# pacman -U --noconfirm of the new wallpapers alone is refused, nothing
# changing; without conflicts=, -U goes through, and a conflict with every
# shell, or with the new one too, stops -Syu. It never touches the host.
#
#   HYPRNUX_MIRROR=<absolute path> tests/run-tests.sh
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="$(cd "$HERE/.." && pwd)"
IMAGE="archlinux:base-devel"
TOKEN_FILE=/run/hyprnux-wallpapers-test.token
JPEGS=(default.jpg hyprnux-default-light.jpg hyprnux-dusk-sunrise.jpg hyprnux-dusk-sunrise-light.jpg
    hyprnux-globe.jpg hyprnux-futur-town.jpg hyprnux-temple-forest.jpg)
HEIFS=(hyprnux-default-wallpaper.heic hyprnux-dusk-sunrise.heic hyprnux-globe.heic hyprnux-futur-town.heic
    hyprnux-temple-forest.heif)
NAMES=("${JPEGS[@]}" "${HEIFS[@]}")
# The size of the picture(s) of each file: a HEIF file holds two images of it
# or more.
declare -A SIZE=(
    [default.jpg]=5504x3072
    [hyprnux-default-light.jpg]=5504x3072
    [hyprnux-default-wallpaper.heic]=5504x3072
    [hyprnux-dusk-sunrise.jpg]=5504x3072
    [hyprnux-dusk-sunrise-light.jpg]=5504x3072
    [hyprnux-dusk-sunrise.heic]=5504x3072
    [hyprnux-globe.jpg]=1920x1080
    [hyprnux-globe.heic]=5120x2880
    [hyprnux-futur-town.jpg]=1584x672
    [hyprnux-futur-town.heic]=6336x2688
    [hyprnux-temple-forest.jpg]=1376x768
    [hyprnux-temple-forest.heif]=2752x1536
)
# The kind of each HEIF file, as collection.json gives it: appearance (a dark
# and a light picture), solar (pictures for the sun's position), time
# (pictures for the time of day) or calendar (pictures for the season, the
# moment of the day and holidays).
declare -A KIND=(
    [hyprnux-default-wallpaper.heic]=appearance
    [hyprnux-dusk-sunrise.heic]=appearance
    [hyprnux-globe.heic]=solar
    [hyprnux-futur-town.heic]=time
    [hyprnux-temple-forest.heif]=calendar
)
# The pictures from other projects, which NOTICE names with their terms, and
# the licence each set is under there.
THIRD_PARTY=(hyprnux-globe.heic hyprnux-globe.jpg)
NOTICE_TERMS=('https://github.com/mczachurski/wallpapper' 'No other licence is known for these pictures.')
# The pictures made for Hyprnux: by Hyprnux, under CC BY 4.0 (never MIT, which
# keeps no author). NOTICE names each with these terms.
HYPRNUX_MADE=(default.jpg hyprnux-default-light.jpg hyprnux-default-wallpaper.heic
    hyprnux-dusk-sunrise.jpg hyprnux-dusk-sunrise-light.jpg hyprnux-dusk-sunrise.heic
    hyprnux-futur-town.jpg hyprnux-futur-town.heic hyprnux-temple-forest.jpg hyprnux-temple-forest.heif)
HYPRNUX_TERMS=('  Author: Hyprnux' '  Terms: Creative Commons Attribution 4.0 International (CC BY 4.0),'
    '  https://creativecommons.org/licenses/by/4.0/')
# The SPDX identifier collection.json gives each HEIF file, and PKGBUILD's
# license array.
declare -A LICENSE=(
    [hyprnux-default-wallpaper.heic]=CC-BY-4.0
    [hyprnux-dusk-sunrise.heic]=CC-BY-4.0
    [hyprnux-globe.heic]=LicenseRef-wallpapper-examples
    [hyprnux-futur-town.heic]=CC-BY-4.0
    [hyprnux-temple-forest.heif]=CC-BY-4.0
)
PKG_LICENSES='CC-BY-4.0 MIT LicenseRef-wallpapper-examples'
INSTALL_DIR=usr/share/backgrounds/hyprnux
# The package's folder of the pictures and the index, installed as INSTALL_DIR.
COLL=collections/hyprnux
INDEX=collection.json
# Every file installed under INSTALL_DIR, and under the package's licence folder.
SHIPPED=("${NAMES[@]}" "$INDEX")
LICENCE_DIR=usr/share/licenses/hyprnux-wallpapers
LICENCES=(LICENSE NOTICE)
# Where a HEIF file is published (a release of the repository, one tag per
# file and version of it), and where the container sees the mirror of those
# assets: <tag>/<file> under its hyprnux-wallpapers/.
ASSETS_URL=https://github.com/hyprnux/hyprnux-wallpapers/releases/download
MIRROR_DIR=/src/mirror

if [[ "${1:-}" != --in-container ]]; then
    # The package folder is the repository's top: README.md, LICENSE-MIT and
    # docs/ are in it. Checked here, as the mirror below, so that a missing
    # one is said at once.
    for f in README.md LICENSE-MIT docs/pictures.md; do
        [[ -f $PKG_DIR/$f ]] \
            || { echo "no $f in the package folder, $PKG_DIR" >&2; exit 1; }
    done
    # The mirror: HYPRNUX_MIRROR, an absolute path as for the build commands
    # (a relative one would depend on the folder this runs from). Unset, the
    # tests are skipped, saying how to fill one, but in CI, which fills it
    # first: there a skip would pass for a success.
    if [[ -z ${HYPRNUX_MIRROR:-} && -n ${CI:-} ]]; then
        echo "HYPRNUX_MIRROR is not set: in CI the tests need the mirror" >&2
        exit 1
    elif [[ -z ${HYPRNUX_MIRROR:-} ]]; then
        echo "== skipped: HYPRNUX_MIRROR names no mirror of the release assets =="
        echo "   fetch them: tools/fetch-assets.sh <mirror, an absolute path>"
        echo "   then run:   HYPRNUX_MIRROR=<mirror> tests/run-tests.sh"
        exit 0
    elif [[ $HYPRNUX_MIRROR == /* ]]; then
        MIRROR=$HYPRNUX_MIRROR
    else
        echo "HYPRNUX_MIRROR must be an absolute path, not $HYPRNUX_MIRROR" >&2
        exit 1
    fi
    if [[ ! -d $MIRROR/hyprnux-wallpapers ]]; then
        echo "no mirror of the release assets at $MIRROR/hyprnux-wallpapers:" \
            "set HYPRNUX_MIRROR (see Where the HEIF files are in docs/contributing.md)" >&2
        exit 1
    fi
    MIRROR=$(cd "$MIRROR/hyprnux-wallpapers" && pwd)
    CONTAINER="hyprnux-wallpapers-test-$$-$(date +%s)"
    echo "== container: $CONTAINER (image $IMAGE, no network) =="
    # shellcheck disable=SC2329 # run by the trap below
    cleanup() { docker rm -f "$CONTAINER" >/dev/null 2>&1 || true; }
    trap cleanup EXIT
    docker run -d --network none --name "$CONTAINER" \
        -v "$PKG_DIR:/src/pkg:ro" -v "$MIRROR:$MIRROR_DIR:ro" \
        "$IMAGE" sleep infinity >/dev/null || exit 1
    # The checks refuse to run without this token: it only exists in here.
    docker exec "$CONTAINER" sh -c 'printf "%s" "$1" > "$2"' _ "$CONTAINER" "$TOKEN_FILE" || exit 1
    docker exec -e HYPRNUX_WALLPAPERS_TEST_TOKEN="$CONTAINER" "$CONTAINER" \
        bash /src/pkg/tests/run-tests.sh --in-container
    exit $?
fi

if [[ ! -f /.dockerenv || -z "${HYPRNUX_WALLPAPERS_TEST_TOKEN:-}" \
      || "$(cat "$TOKEN_FILE" 2>/dev/null)" != "$HYPRNUX_WALLPAPERS_TEST_TOKEN" ]]; then
    echo "refusing to run: hyprnux-wallpapers tests only run inside the container run-tests.sh creates" >&2
    exit 2
fi

PASSED=0
FAILED=0
pass() { PASSED=$((PASSED + 1)); echo "  ok   - $*"; }
fail() { FAILED=$((FAILED + 1)); echo "  FAIL - $*"; }
say() { echo "       $*" >&2; }

# BASE: the package folder, the repository's top, copied once without its .git
# (PKGBUILD's guard refuses a folder in a git checkout, as the mounted one
# may be), where the tests read PKGBUILD's source before any tree exists.
BASE=/work/base

# tree <name>: a fresh copy of the package folder at
# /work/<name>/packages/hyprnux-wallpapers, where the build view of the
# meta-repository puts it (README.md, LICENSE-MIT and docs/ are in it), and
# the HEIF files, from the mirror, in <name>/src, as makepkg's $srcdir holds
# them (none in the copy of the folder: a checkout may keep them there, git
# does not); prints the package folder.
# Copies, so a test breaks its own copy and never the mounted original.
tree() {
    local root="/work/$1" n
    mkdir -p "$root/packages" "$root/src" || return 1
    cp -a "$BASE" "$root/packages/hyprnux-wallpapers" || return 1
    for n in "${HEIFS[@]}"; do
        rm -f "$root/packages/hyprnux-wallpapers/$COLL/$n" || return 1
        [[ -n ${ASSET[$n]:-} ]] || { say "PKGBUILD sources no release asset $n"; return 1; }
        cp --reflink=auto "$MIRROR_DIR/${ASSET[$n]}" "$root/src/$n" \
            || { say "$n is not in the mirror at ${ASSET[$n]}"; return 1; }
    done
    echo "$root/packages/hyprnux-wallpapers"
}

# srcdir_of <dir>: the folder tree put the HEIF files in, for the copy <dir>.
srcdir_of() { echo "${1%/packages/hyprnux-wallpapers}/src"; }

# pictures_of <dir>: the file of docs/ in the copy <dir> that lists the
# pictures with their sha256.
pictures_of() { echo "$1/docs/pictures.md"; }

# pic <dir> <name>: where the copy <dir> has the picture <name>: a HEIF file
# in its srcdir_of, any other in COLL.
pic() {
    if [[ " ${HEIFS[*]} " == *" $2 "* ]]; then echo "$(srcdir_of "$1")/$2"; else echo "$1/$COLL/$2"; fi
}

# asset_of <url>: <tag>/<file> of a release asset's URL (ASSETS_URL/<tag>/<file>);
# fails for any other URL.
asset_of() {
    [[ $1 =~ ^${ASSETS_URL//./\\.}/([a-z0-9][a-z0-9.-]*-[0-9]+)/([a-z0-9][a-z0-9.-]*)$ ]] || return 1
    echo "${BASH_REMATCH[1]}/${BASH_REMATCH[2]}"
}

# readme_sha <dir> <name>: the sha256 docs/pictures.md (pictures_of <dir>)
# lists on the row of <name>
# (`| `name` | ... | `<64 hex>` |`); fails unless there is one row and one digest.
readme_sha() {
    local rows digests
    rows=$(grep -F -e "| \`$2\` |" "$(pictures_of "$1")") \
        || { say "docs/pictures.md has no row for $2"; return 1; }
    [[ $(wc -l <<<"$rows") == 1 ]] || { say "docs/pictures.md has several rows for $2"; return 1; }
    digests=$(grep -oE '`[0-9a-f]{64}`' <<<"$rows" | tr -d '`')
    [[ $(wc -l <<<"$digests") == 1 && -n "$digests" ]] || { say "docs/pictures.md's row for $2 has not exactly one sha256"; return 1; }
    echo "$digests"
}

# check_digests <dir>: each file's sha256 is the one docs/pictures.md lists.
check_digests() {
    local n want got rc=0
    for n in "${NAMES[@]}"; do
        [[ -f "$(pic "$1" "$n")" ]] || { say "$n is missing"; rc=1; continue; }
        want=$(readme_sha "$1" "$n") || { rc=1; continue; }
        got=$(sha256sum "$(pic "$1" "$n")" | cut -d' ' -f1)
        [[ "$got" == "$want" ]] || { say "$n: sha256 $got, docs/pictures.md says $want"; rc=1; }
    done
    return $rc
}

# check_install <dir>: package() of <dir>/PKGBUILD, run into a fake pkgdir,
# installs exactly the licence, NOTICE, the pictures and the index, each mode
# 644 and equal to its source, in a folder of mode 755.
check_install() {
    local dir=$1 out rc=0 got want n
    out=$(mktemp -d /work/pkgdir.XXXXXX) || return 1
    ( set -e; startdir=$dir; srcdir=$(srcdir_of "$dir"); pkgdir=$out; source "$dir/PKGBUILD"; package ) >/dev/null 2>&1 \
        || { say "package() failed"; return 1; }
    got=$(cd "$out" && find . ! -type d | sort)
    want=$({ for n in "${SHIPPED[@]}"; do echo "./$INSTALL_DIR/$n"; done; for n in "${LICENCES[@]}"; do echo "./$LICENCE_DIR/$n"; done; } | sort)
    [[ "$got" == "$want" ]] || { say "installed files differ: [$(tr '\n' ' ' <<<"$got")] want [$(tr '\n' ' ' <<<"$want")]"; rc=1; }
    for n in "${SHIPPED[@]}"; do
        [[ $(stat -c %a "$out/$INSTALL_DIR/$n" 2>/dev/null) == 644 ]] || { say "$n is not installed with mode 644"; rc=1; }
        cmp -s "$(pic "$dir" "$n")" "$out/$INSTALL_DIR/$n" || { say "$n is not installed as it is in the package"; rc=1; }
    done
    [[ $(stat -c %a "$out/$INSTALL_DIR" 2>/dev/null) == 755 ]] || { say "the folder is not mode 755"; rc=1; }
    for n in "${LICENCES[@]}"; do
        [[ $(stat -c %a "$out/$LICENCE_DIR/$n" 2>/dev/null) == 644 ]] || { say "$n is not installed with mode 644"; rc=1; }
    done
    cmp -s "$dir/NOTICE" "$out/$LICENCE_DIR/NOTICE" || { say "NOTICE is not installed as it is in the package"; rc=1; }
    return $rc
}

# check_jpeg <dir>: the JPEG files are JPEG files, each of its own size
# (SIZE).
check_jpeg() {
    local n rc=0
    for n in "${JPEGS[@]}"; do
        file -b "$1/$COLL/$n" | grep -qE "^JPEG image data.*, ${SIZE[$n]}, " || { say "$n is not a ${SIZE[$n]} JPEG: $(file -b "$1/$COLL/$n" 2>&1)"; rc=1; }
    done
    return $rc
}

# heif_ok <probe> <file> <kind> <WxH>: what heif-probe.pl <probe> reads in the
# HEIF file <file> is what a file of that kind holds, the XMP on the primary
# image:
#   appearance: two top-level images of WxH only, the first one the primary
#     (whatever their item numbers), and the appearance mapping d=0 l=1;
#   solar: two images or more, of WxH (beside the tiles they are made of), and a
#     table of sun positions whose every entry names one of the images with a
#     sun in the sky's range, each image named at least once;
#   time: as solar, with a table of times instead, each in the day, no two the
#     same;
#   calendar: as solar, with a schedule of version 1 instead, each frame naming
#     an image, a variant and a moment of the day, no (variant, moment) twice.
heif_ok() {
    local probe=$1 f=$2 kind=$3 size=$4 name=${2##*/} out n pitm ids want rc=0
    local -a wants
    file -b "$f" | grep -q 'HEIF' || { say "$name is not a HEIF file: $(file -b "$f" 2>&1)"; return 1; }
    out=$(perl "$probe" "$f" 2>&1) || { say "$name: heif-probe: $out"; return 1; }
    n=$(sed -n 's/^images=\([0-9][0-9]*\) .*/\1/p' <<<"$out")
    pitm=$(sed -n 's/^images=.* pitm=\([0-9][0-9]*\)$/\1/p' <<<"$out")
    case $kind in
        appearance)
            ids=$(sed -n 's/^images=[0-9]* ids=\([0-9 ]*\) pitm=[0-9]*$/\1/p' <<<"$out")
            [[ ${n:-0} == 2 && -n $pitm && ${ids%% *} == "$pitm" ]] \
                || { say "$name: not two images, the first one primary: $(tr '\n' '|' <<<"$out")"; rc=1; }
            wants=("xmp_for=$pitm" "ispe=$size" 'apr=d0l1') ;;
        solar)
            (( ${n:-0} >= 2 )) || { say "$name: fewer than two images: $(tr '\n' '|' <<<"$out")"; return 1; }
            grep -qE "^ispe=(.* )?$size( .*)?\$" <<<"$out" || { say "$name: no image of $size: $(tr '\n' '|' <<<"$out")"; rc=1; }
            wants=("xmp_for=$pitm" 'solar_range=ok' "solar_images=$n") ;;
        time)
            (( ${n:-0} >= 2 )) || { say "$name: fewer than two images: $(tr '\n' '|' <<<"$out")"; return 1; }
            grep -qE "^ispe=(.* )?$size( .*)?\$" <<<"$out" || { say "$name: no image of $size: $(tr '\n' '|' <<<"$out")"; rc=1; }
            wants=("xmp_for=$pitm" 'h24_range=ok' "h24_images=$n") ;;
        calendar)
            (( ${n:-0} >= 2 )) || { say "$name: fewer than two images: $(tr '\n' '|' <<<"$out")"; return 1; }
            grep -qE "^ispe=(.* )?$size( .*)?\$" <<<"$out" || { say "$name: no image of $size: $(tr '\n' '|' <<<"$out")"; rc=1; }
            wants=("xmp_for=$pitm" 'hnxdw_version=1' 'hnxdw_range=ok' "hnxdw_images=$n") ;;
        *) say "$name: unknown kind $kind"; return 1 ;;
    esac
    for want in "${wants[@]}"; do
        grep -qxF "$want" <<<"$out" || { say "$name: heif-probe has no line [$want]: $(tr '\n' '|' <<<"$out")"; rc=1; }
    done
    grep -qE '^xmp_len=[1-9][0-9]*$' <<<"$out" || { say "$name: no XMP packet"; rc=1; }
    return $rc
}

# check_heif <dir>: each HEIF file holds what its kind (KIND) needs, at its own
# size (SIZE): heif_ok.
check_heif() {
    local n rc=0
    for n in "${HEIFS[@]}"; do
        heif_ok "$1/tests/heif-probe.pl" "$(pic "$1" "$n")" "${KIND[$n]}" "${SIZE[$n]}" || rc=1
    done
    return $rc
}

# check_index <dir>: <dir>/collection.json names each of the pictures once,
# the HEIF files as the wallpapers, each of its kind (KIND), and the JPEGs as
# hidden (index-check.pl says what else it checks). IDX_SIZES and IDX_KINDS,
# set for one call, change the size of a picture or the kind of a HEIF file
# (name=value ...), for the cases a shipped picture cannot show.
check_index() {
    local out sizes='' kinds='' licences='' n
    for n in "${NAMES[@]}"; do sizes+="$n=${SIZE[$n]} "; done
    for n in "${HEIFS[@]}"; do kinds+="$n=${KIND[$n]} "; licences+="$n=${LICENSE[$n]} "; done
    out=$(HEIFS="${HEIFS[*]}" JPEGS="${JPEGS[*]}" SIZES="$sizes${IDX_SIZES:-}" KINDS="$kinds${IDX_KINDS:-}" LICENSES="$licences" \
        perl "$1/tests/index-check.pl" "$1/$COLL/$INDEX" 2>&1) \
        || { say "$INDEX: $(tr '\n' '|' <<<"$out")"; return 1; }
}

# pkgbuild_array <dir> <name>: the entries of the array <name> of
# <dir>/PKGBUILD, one per line, the file sourced in a subshell. Fails, saying
# so, when PKGBUILD is missing or does not source (a syntax error, a command
# that fails): an array that could not be read proves nothing.
pkgbuild_array() {
    local out
    [[ -f "$1/PKGBUILD" ]] || { say "PKGBUILD is missing"; return 1; }
    out=$( ( startdir=$1; source "$1/PKGBUILD" >/dev/null 2>&1 || exit 1
        declare -n arr_=$2
        for d in "${arr_[@]+"${arr_[@]}"}"; do printf '%s\n' "$d"; done ) ) \
        || { say "PKGBUILD does not source, so its $2 cannot be read"; return 1; }
    printf '%s' "$out"
}

# check_depends <dir>: <dir>/PKGBUILD depends on nothing, so the pictures
# install alone: the shell depends on them, never the other way (IND-34).
check_depends() {
    local got
    got=$(pkgbuild_array "$1" depends) || return 1
    [[ -z $got ]] || { say "depends is [$(tr '\n' ' ' <<<"$got")], want nothing"; return 1; }
}

# check_conflicts <dir>: <dir>/PKGBUILD conflicts with exactly CONFLICTS: the
# old name, and a shell before 0.1.0-14, which does not turn the calendar
# wallpaper, so a partial upgrade cannot pair the two (IND-76). OLD_NAME is
# also the upgrade's, at the end. The last cases have pacman itself play the
# shell's bound, on stand-in packages (IND-77).
OLD_NAME=hyprnux-backgrounds
CONFLICTS=("$OLD_NAME" 'hyprnux-shell<0.1.0-14')
check_conflicts() {
    local got
    got=$(pkgbuild_array "$1" conflicts) || return 1
    [[ $(sort <<<"$got") == "$(printf '%s\n' "${CONFLICTS[@]}" | sort)" ]] \
        || { say "conflicts is [$(tr '\n' ' ' <<<"$got")], want [${CONFLICTS[*]}]"; return 1; }
}

check_no_stale_claim() { ! grep -q 'wallpaper\.py' "$1/PKGBUILD" "$1/README.md" "$1"/docs/*.md; }

# check_licence <dir>: PKGBUILD's license is PKG_LICENSES, and neither it,
# README.md, docs/ nor NOTICE gives the pictures made for Hyprnux the MIT
# license.
check_licence() {
    local got rc=0
    got=$( ( startdir=$1; source "$1/PKGBUILD" >/dev/null 2>&1; echo "${license[*]}" ) )
    [[ $got == "$PKG_LICENSES" ]] || { say "license is [$got], want [$PKG_LICENSES]"; rc=1; }
    if grep -qE 'Hyprnux \(MIT\)|same license as the package \(MIT\)|under its own license \(MIT\)' \
        "$1/PKGBUILD" "$1/README.md" "$1"/docs/*.md "$1/NOTICE"; then
        say "the pictures made for Hyprnux are said to be MIT"; rc=1
    fi
    return $rc
}

# check_sources <dir>: <dir>/PKGBUILD sources the HEIF files and nothing else,
# each one a release asset (ASSETS_URL/<tag>/<its name>), with the sha256
# docs/pictures.md lists for it: PKGBUILD's sums are the reference, the table
# of docs/pictures.md must not differ.
check_sources() {
    local src sums n i a want rc=0
    local -a s h
    src=$(pkgbuild_array "$1" source) && sums=$(pkgbuild_array "$1" sha256sums) || return 1
    mapfile -t s <<<"$src"
    mapfile -t h <<<"$sums"
    [[ -n $src && ${#s[@]} == "${#HEIFS[@]}" && ${#h[@]} == "${#s[@]}" ]] \
        || { say "source has ${#s[@]} entries and sha256sums ${#h[@]}, want one per HEIF file (${#HEIFS[@]})"; return 1; }
    for n in "${HEIFS[@]}"; do
        a=''
        for i in "${!s[@]}"; do [[ ${s[$i]##*/} == "$n" ]] && a=$i; done
        [[ -n $a ]] || { say "no source for $n"; rc=1; continue; }
        asset_of "${s[$a]}" >/dev/null || { say "the source of $n is not a release asset of $ASSETS_URL: ${s[$a]}"; rc=1; }
        want=$(readme_sha "$1" "$n") || { rc=1; continue; }
        [[ ${h[$a]} == "$want" ]] || { say "$n: PKGBUILD's sha256 ${h[$a]}, docs/pictures.md says $want"; rc=1; }
    done
    return $rc
}

# check_notice <dir>: <dir>/NOTICE names each picture from another project
# (THIRD_PARTY) and gives each set's terms (NOTICE_TERMS), and each picture
# made for Hyprnux (HYPRNUX_MADE) with its author and CC BY 4.0, once per set.
check_notice() {
    local n t rc=0
    [[ -s "$1/NOTICE" ]] || { say "no NOTICE"; return 1; }
    for n in "${THIRD_PARTY[@]}"; do
        grep -qE "(^| )${n//./\\.}(,|\$)" "$1/NOTICE" || { say "NOTICE does not name $n"; rc=1; }
    done
    for t in "${NOTICE_TERMS[@]}"; do
        grep -qF -- "$t" "$1/NOTICE" || { say "NOTICE does not say [$t]"; rc=1; }
    done
    for n in "${HYPRNUX_MADE[@]}"; do
        grep -qE "(^| )${n//./\\.}(,|\$)" "$1/NOTICE" || { say "NOTICE does not name $n"; rc=1; }
    done
    for t in "${HYPRNUX_TERMS[@]}"; do
        [[ $(grep -cxF -- "$t" "$1/NOTICE") -eq 4 ]] || { say "NOTICE does not say [$t] for each of the four sets"; rc=1; }
    done
    return $rc
}

# refused <label> <check> <dir>: <check> must fail on the broken copy in <dir>.
# Fails closed: a copy that is missing or empty (tree failed) is a FAIL, never
# a "refused", since every check fails on a path that is not there.
refused() {
    if [[ -z "${3:-}" || ! -e "$3" ]] || { [[ -d "$3" ]] && [[ -z "$(ls -A "$3")" ]]; } || { [[ -f "$3" ]] && [[ ! -s "$3" ]]; }; then
        fail "mutant copy missing: $1"
        return 0
    fi
    if "$2" "$3" >/dev/null 2>&1; then fail "mutant not refused: $1"; else pass "mutant refused: $1"; fi
}

# refused_for <label> <why> <check> <dir>: as refused, and the check must say
# <why>: a mutant refused for another reason proves nothing.
refused_for() {
    local label=$1 why=$2 out; shift 2
    if [[ -z "${2:-}" || ! -d "$2" || -z "$(ls -A "$2")" ]]; then fail "mutant copy missing: $label"; return 0; fi
    if out=$("$@" 2>&1); then
        fail "mutant not refused: $label"
    elif [[ $out != *"$why"* ]]; then
        fail "mutant refused for another reason: $label: $(tr '\n' '|' <<<"$out")"
    else
        pass "mutant refused: $label"
    fi
}

# edit_index <file> <perl code>: runs <perl code> on the decoded JSON of <file>
# (in $j) and writes it back; fails and leaves the file as it was when the code
# changed nothing.
edit_index() {
    perl -e 'use strict; use warnings; use JSON::PP;
        my $f = shift; my $c = JSON::PP->new->utf8->canonical;
        open my $h, "<:raw", $f or die "cannot open $f\n"; my $t = do { local $/; <$h> }; close $h;
        my $j = $c->decode($t); my $o = $c->encode($j);
        eval shift; die $@ if $@;
        die "the edit changed nothing\n" if $c->encode($j) eq $o;
        open $h, ">:raw", $f or die "cannot write $f\n"; print $h $c->pretty->encode($j); close $h or die "cannot write $f\n"' "$1" "$2"
}

# edit_bin <file> <perl code>: runs <perl code> on the bytes of <file> (in $_)
# and writes the file back only if the code left the same number of bytes and
# changed at least one of them; otherwise it fails and leaves the file as it was,
# so a mutant whose edit matched nothing is reported, never counted as refused.
edit_bin() {
    perl -0777 -e 'use strict; use warnings; use MIME::Base64;
        my $f = shift; open my $h, "<:raw", $f or die "cannot open $f\n"; my $o = <$h>; close $h;
        local $_ = $o; eval shift; die $@ if $@;
        die "the edit changed nothing\n" if $_ eq $o;
        die "the edit changed the length\n" if length $_ != length $o;
        open $h, ">:raw", $f or die "cannot write $f\n"; print $h $_; close $h or die "cannot write $f\n"' "$1" "$2"
}

# set_jpeg_height <file> <height>: writes <height> in the frame header (SOF) of
# the JPEG <file>, the width and everything else left as they are.
set_jpeg_height() {
    edit_bin "$1" 'my $i = 2; while ($i + 4 <= length $_) { my ($m, $l) = unpack("n n", substr($_, $i, 4)); if ($m >= 0xFFC0 && $m <= 0xFFC3) { substr($_, $i + 5, 2) = pack("n", '"$2"'); last } $i += 2 + $l }'
}

echo "== the package as it is =="
# ASSET: <tag>/<file> in the mirror of each HEIF file, from the URL PKGBUILD
# sources it from.
declare -A ASSET=()
mkdir -p "$BASE" && tar -C /src/pkg --exclude=./.git -cf - . | tar -C "$BASE" -xf - \
    || { echo "cannot copy the package" >&2; exit 1; }
SOURCES=$(pkgbuild_array "$BASE" source) || { echo "cannot read PKGBUILD's source" >&2; exit 1; }
while IFS= read -r u; do
    a=$(asset_of "$u") && ASSET[${u##*/}]=$a
done <<<"$SOURCES"
P=$(tree clean) || { echo "cannot copy the package" >&2; exit 1; }
command -v file >/dev/null && command -v perl >/dev/null || { echo "the image has no file or perl" >&2; exit 1; }
for c in check_sources check_digests check_install check_index check_jpeg check_heif check_notice check_depends check_conflicts check_no_stale_claim check_licence; do
    if "$c" "$P"; then pass "$c"; else fail "$c"; fi
done

echo "== the checks refuse a broken copy =="
M=$(tree m-readme) && sed -i "/^| \`default.jpg\` |/ s/\`3109/\`3108/" "$(pictures_of "$M")" \
    && cmp -s "$(pictures_of "$M")" "$(pictures_of "$P")" && fail "mutation 1 changed nothing"
refused "docs/pictures.md lists a sha256 with one digit changed" check_digests "$M"
M=$(tree m-bytes) && printf x >>"$M/$COLL/hyprnux-default-light.jpg"
refused "a picture with one byte more than docs/pictures.md's sha256" check_digests "$M"
M=$(tree m-heifbytes) && printf x >>"$(pic "$M" hyprnux-globe.heic)"
refused "the globe's HEIF file from the mirror with one byte more than docs/pictures.md's sha256" check_digests "$M"
M=$(tree m-src-readme) \
    && sed -i "/^| \`hyprnux-globe.heic\` |/ s/\`b561f6a4/\`b561f6a5/" "$(pictures_of "$M")" \
    && ! cmp -s "$(pictures_of "$M")" "$(pictures_of "$P")" \
    || fail "mutation m-src-readme did not apply"
refused_for "docs/pictures.md's sha256 of the globe differs from PKGBUILD's" "hyprnux-globe.heic: PKGBUILD's sha256 b561f6a4" check_sources "$M"
M=$(tree m-src-sum) && sed -i "s/^\(.*\)'b561f6a4/\1'b561f6a5/" "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-src-sum did not apply"
refused_for "PKGBUILD's sha256 of the globe differs from docs/pictures.md's" "hyprnux-globe.heic: PKGBUILD's sha256 b561f6a5" check_sources "$M"
M=$(tree m-src-url) && sed -i "s|'$ASSETS_URL/[^/']*/hyprnux-globe.heic'|'https://example.org/hyprnux-globe.heic'|" "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-src-url did not apply"
refused_for "the globe sourced from elsewhere than a release" "the source of hyprnux-globe.heic is not a release asset" check_sources "$M"
M=$(tree m-src-gone) && sed -i "/\/hyprnux-futur-town.heic'\$/d" "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-src-gone did not apply"
refused_for "PKGBUILD no longer sources the town" "source has 4 entries" check_sources "$M"
M=$(tree m-src-startdir) && sed -i 's|"\$srcdir/hyprnux-globe.heic"|"$startdir/collections/hyprnux/hyprnux-globe.heic"|' "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-src-startdir did not apply"
refused_for "PKGBUILD installs the globe from the package folder, where git keeps no HEIF file" "hyprnux-globe.heic is not installed as it is in the package" check_install "$M"
M=$(tree m-mode) && sed -i 's/install -m644 \("\$startdir\/collections\/hyprnux\/hyprnux-default-light.jpg"\)/install -m755 \1/' "$M/PKGBUILD"
refused "PKGBUILD installs the light picture with mode 755" check_install "$M"
M=$(tree m-modekept) && sed -i 's/install -m644 \(.*hyprnux-dusk-sunrise.heic" "\)/install -m755 \1/' "$M/PKGBUILD"
refused "PKGBUILD installs the previous set's HEIF file with mode 755" check_install "$M"
M=$(tree m-line) && sed -i '/hyprnux-default-wallpaper.heic" "\$pkgdir/d' "$M/PKGBUILD"
refused "PKGBUILD does not install the HEIF file" check_install "$M"
M=$(tree m-linekept) && sed -i '/hyprnux-dusk-sunrise.jpg" "/d' "$M/PKGBUILD"
refused "PKGBUILD does not install the previous set's dark picture" check_install "$M"
M=$(tree m-name) && sed -i 's|backgrounds/hyprnux/hyprnux-default-light.jpg"|backgrounds/hyprnux/light.jpg"|' "$M/PKGBUILD"
refused "PKGBUILD installs the light picture under another name" check_install "$M"
M=$(tree m-notjpeg) && cp "$(pic "$M" hyprnux-default-wallpaper.heic)" "$M/$COLL/hyprnux-default-light.jpg"
refused "a HEIF file where the light JPEG goes" check_jpeg "$M"
M=$(tree m-apr) && perl -0pi -e 's/apple_desktop:apr=/apple_desktop:xpr=/' "$(pic "$M" hyprnux-default-wallpaper.heic)"
refused "a HEIF file whose appearance information is gone" check_heif "$M"
M=$(tree m-aprkept); edit_bin "$(pic "$M" hyprnux-dusk-sunrise.heic)" 's/apple_desktop:apr=/apple_desktop:xpr=/' || fail "mutation m-aprkept did not apply"
refused "the previous set's HEIF file whose appearance information is gone" check_heif "$M"
M=$(tree m-jpegheif) && cp "$M/$COLL/default.jpg" "$(pic "$M" hyprnux-default-wallpaper.heic)"
refused "a JPEG where the HEIF file goes" check_heif "$M"
M=$(tree m-jpegsize); set_jpeg_height "$M/$COLL/default.jpg" 3071 || fail "mutation m-jpegsize did not apply"
refused "a JPEG of the default set whose frame header says 5504x3071" check_jpeg "$M"
M=$(tree m-jpegsizekept); set_jpeg_height "$M/$COLL/hyprnux-dusk-sunrise.jpg" 3071 || fail "mutation m-jpegsizekept did not apply"
refused "a JPEG of the previous set whose frame header says 5504x3071" check_jpeg "$M"
M=$(tree m-jpegswap) && cp "$M/$COLL/hyprnux-globe.jpg" "$M/$COLL/default.jpg"
refused "the globe's 1920x1080 thumbnail where the default dark JPEG goes" check_jpeg "$M"
M=$(tree m-heifsize); edit_bin "$(pic "$M" hyprnux-default-wallpaper.heic)" 's/(ispe\x00{4}\x00\x00\x15\x80)\x00\x00\x0c\x00/${1}\x00\x00\x0b\xff/g' || fail "mutation m-heifsize did not apply"
refused_for "the default set's HEIF file whose images say 5504x3071" "[ispe=5504x3072]" check_heif "$M"
M=$(tree m-oneimage) && edit_bin "$(pic "$M" hyprnux-default-wallpaper.heic)" 's/(infe\x02\x00\x00\x00\x00\x02\x00\x00)hvc1/${1}xvc1/' || fail "mutation m-oneimage did not apply"
refused "a HEIF file whose item 2 is no image, so with only one top-level image" check_heif "$M"
M=$(tree m-aprinv) && edit_bin "$(pic "$M" hyprnux-default-wallpaper.heic)" 's{(apple_desktop:apr=")([A-Za-z0-9+/=]+)(")}{my ($a, $b, $c) = ($1, $2, $3); my $p = decode_base64($b); $p =~ s/QdQl\x10\x00\x10\x01/QdQl\x10\x01\x10\x00/ or die "no d0l1\n"; $a . encode_base64($p, "") . $c}e' || fail "mutation m-aprinv did not apply"
refused "a HEIF file whose appearance is inverted (dark second, light first)" check_heif "$M"
M=$(tree m-pitm) && edit_bin "$(pic "$M" hyprnux-default-wallpaper.heic)" 's/pitm\x00\x00\x00\x00\x00\x01/pitm\x00\x00\x00\x00\x00\x02/' || fail "mutation m-pitm did not apply"
refused "a HEIF file whose primary image is the second one, the light picture" check_heif "$M"
M=$(tree m-globesolar); edit_bin "$(pic "$M" hyprnux-globe.heic)" 's/apple_desktop:solar=/apple_desktop:xolar=/' || fail "mutation m-globesolar did not apply"
refused "the globe HEIF file without its table of sun positions" check_heif "$M"
M=$(tree m-solarswap) && cp "$(pic "$M" hyprnux-dusk-sunrise.heic)" "$(pic "$M" hyprnux-globe.heic)"
refused "the previous set's appearance HEIF file where the globe's solar one goes" check_heif "$M"
M=$(tree m-towntime); edit_bin "$(pic "$M" hyprnux-futur-town.heic)" 's/apple_desktop:h24=/apple_desktop:x24=/' || fail "mutation m-towntime did not apply"
refused_for "the future town HEIF file without its table of times" "[h24_range=ok]" check_heif "$M"
M=$(tree m-timeswap) && cp "$(pic "$M" hyprnux-globe.heic)" "$(pic "$M" hyprnux-futur-town.heic)"
refused_for "the globe's solar HEIF file where the future town's time one goes" "[h24_range=ok]" check_heif "$M"
M=$(tree m-towntimejpeg) && cp "$M/$COLL/hyprnux-globe.jpg" "$M/$COLL/hyprnux-futur-town.jpg"
refused "the globe's 1920x1080 thumbnail where the future town's goes" check_jpeg "$M"
M=$(tree m-calversion); edit_bin "$(pic "$M" hyprnux-temple-forest.heif)" 's/hnxdw:version="1"/hnxdw:version="2"/' || fail "mutation m-calversion did not apply"
refused_for "the temple forest HEIF file whose schedule says version 2" "[hnxdw_version=1]" check_heif "$M"
M=$(tree m-calgone); edit_bin "$(pic "$M" hyprnux-temple-forest.heif)" 's/<hnxdw:schedule>/<hnxdw:schedulx>/' || fail "mutation m-calgone did not apply"
refused_for "the temple forest HEIF file without its schedule" "[hnxdw_range=ok]" check_heif "$M"
M=$(tree m-calswap) && cp "$(pic "$M" hyprnux-futur-town.heic)" "$(pic "$M" hyprnux-temple-forest.heif)"
refused_for "the future town's time HEIF file where the temple forest's calendar one goes" "[hnxdw_version=1]" check_heif "$M"
M=$(tree m-caljpeg) && cp "$M/$COLL/hyprnux-globe.jpg" "$M/$COLL/hyprnux-temple-forest.jpg"
refused "the globe's 1920x1080 thumbnail where the temple forest's goes" check_jpeg "$M"
M=$(tree m-calline) && sed -i '/hyprnux-temple-forest.heif" "\$pkgdir/d' "$M/PKGBUILD"
refused "PKGBUILD does not install the temple forest HEIF file" check_install "$M"
M=$(tree m-shelldep) && sed -i "/^replaces=/a depends=('hyprnux-shell>=0.1.0-14')" "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-shelldep did not apply"
refused_for "PKGBUILD depends on hyprnux-shell again, as before IND-34" "depends is [hyprnux-shell>=0.1.0-14" check_depends "$M"
# Across lines: the copy must hold a line "depends=(" alone, then the entry
# on a line of its own, then ")": a mutation that fell back to one line
# would prove nothing about a list across lines.
M=$(tree m-shelldeplines) && sed -i "/^replaces=/a depends=(\n    'hyprnux-shell'\n)" "$M/PKGBUILD" \
    && [[ $(grep -cx 'depends=(' "$M/PKGBUILD") == 1 \
        && $(grep -x -A2 'depends=(' "$M/PKGBUILD" | paste -sd'|') == "depends=(|    'hyprnux-shell'|)" ]] \
    || fail "mutation m-shelldeplines did not apply across lines"
refused_for "PKGBUILD depends on hyprnux-shell in a list across lines" "depends is [hyprnux-shell ]" check_depends "$M"
M=$(tree m-depsyntax) && printf 'if true; then\n' >>"$M/PKGBUILD" || fail "mutation m-depsyntax did not apply"
refused_for "PKGBUILD that does not source (an if without fi), so its depends cannot be read" "PKGBUILD does not source" check_depends "$M"
M=$(tree m-depgone) && rm "$M/PKGBUILD" || fail "mutation m-depgone did not apply"
refused_for "no PKGBUILD, so no depends to read" "PKGBUILD is missing" check_depends "$M"
M=$(tree m-conf-noshell) && sed -i "s/^conflicts=('$OLD_NAME' 'hyprnux-shell<0\.1\.0-14')\$/conflicts=('$OLD_NAME')/" "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-conf-noshell did not apply"
refused_for "PKGBUILD's conflicts without the older shell" "conflicts is [$OLD_NAME ]" check_conflicts "$M"
M=$(tree m-conf-bound) && sed -i "s/^\(conflicts=(.*'hyprnux-shell\)<0\.1\.0-14'/\1<0.1.0-13'/" "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-conf-bound did not apply"
refused_for "PKGBUILD conflicts with a shell before 0.1.0-13, not 0.1.0-14" "conflicts is [$OLD_NAME hyprnux-shell<0.1.0-13 ]" check_conflicts "$M"
M=$(tree m-conf-le) && sed -i "s/^\(conflicts=(.*'hyprnux-shell\)<0\.1\.0-14'/\1<=0.1.0-14'/" "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-conf-le did not apply"
refused_for "PKGBUILD conflicts with shell 0.1.0-14 too (<=)" "conflicts is [$OLD_NAME hyprnux-shell<=0.1.0-14 ]" check_conflicts "$M"
M=$(tree m-conf-nobg) && sed -i "s/^conflicts=('$OLD_NAME' /conflicts=(/" "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-conf-nobg did not apply"
refused_for "PKGBUILD's conflicts without the old name" "conflicts is [hyprnux-shell<0.1.0-14 ]" check_conflicts "$M"
M=$(tree m-confsyntax) && printf 'if true; then\n' >>"$M/PKGBUILD" || fail "mutation m-confsyntax did not apply"
refused_for "PKGBUILD that does not source (an if without fi), so its conflicts cannot be read" "PKGBUILD does not source" check_conflicts "$M"
M=$(tree m-notice-name) && sed -i 's/, hyprnux-globe\.jpg$//' "$M/NOTICE" && ! cmp -s "$M/NOTICE" "$P/NOTICE" || fail "mutation m-notice-name did not apply"
refused "NOTICE does not name the globe's thumbnail" check_notice "$M"
M=$(tree m-notice-terms) && sed -i '/^  No other licence is known for these pictures\.$/d' "$M/NOTICE" && ! cmp -s "$M/NOTICE" "$P/NOTICE" || fail "mutation m-notice-terms did not apply"
refused "NOTICE does not say what is known of the pictures' terms" check_notice "$M"
M=$(tree m-notice-ccby) && sed -i '0,/^  Author: Hyprnux$/{/^  Author: Hyprnux$/d}' "$M/NOTICE" && ! cmp -s "$M/NOTICE" "$P/NOTICE" || fail "mutation m-notice-ccby did not apply"
refused "NOTICE does not name the default set's author" check_notice "$M"
M=$(tree m-notice-temple) && sed -i 's/^hyprnux-temple-forest\.jpg, hyprnux-temple-forest\.heif$/hyprnux-temple-forest.jpg/' "$M/NOTICE" && ! cmp -s "$M/NOTICE" "$P/NOTICE" || fail "mutation m-notice-temple did not apply"
refused "NOTICE does not name the temple's HEIF file" check_notice "$M"
M=$(tree m-lic-mit) && sed -i "s/^license=.*/license=('MIT' 'LicenseRef-wallpapper-examples')/" "$M/PKGBUILD" && ! cmp -s "$M/PKGBUILD" "$P/PKGBUILD" || fail "mutation m-lic-mit did not apply"
refused "PKGBUILD's license without CC-BY-4.0" check_licence "$M"
M=$(tree m-lic-readme) \
    && printf '\nThese four sets are distributed under the same license as the package (MIT).\n' \
        >>"$M/README.md"
refused "README.md says the pictures made for Hyprnux are MIT" check_licence "$M"
M=$(tree m-lic-docs) \
    && printf '\nThese four sets are distributed under the same license as the package (MIT).\n' \
        >>"$M/docs/pictures.md"
refused "docs/pictures.md says the pictures made for Hyprnux are MIT" check_licence "$M"
M=$(tree m-notice-gone) && rm "$M/NOTICE"
refused "no NOTICE" check_notice "$M"
M=$(tree m-notice-line) && sed -i '/NOTICE" "\$pkgdir/d' "$M/PKGBUILD"
refused "PKGBUILD does not install NOTICE" check_install "$M"
M=$(tree m-claim) && printf '\nDrawn by docs-site/captures/wallpaper.py.\n' >>"$M/README.md"
refused "README.md says the project draws the picture with wallpaper.py" check_no_stale_claim "$M"
M=$(tree m-claim-docs) && printf '\nDrawn by docs-site/captures/wallpaper.py.\n' >>"$M/docs/pictures.md"
refused "docs/pictures.md says the project draws the picture with wallpaper.py" check_no_stale_claim "$M"
M=$(tree m-idx-line) && sed -i '/collection.json" "\$pkgdir/d' "$M/PKGBUILD"
refused "PKGBUILD does not install collection.json" check_install "$M"
M=$(tree m-idx-mode) && sed -i 's/install -m644 \("\$startdir\/collections\/hyprnux\/collection.json"\)/install -m755 \1/' "$M/PKGBUILD"
refused "PKGBUILD installs collection.json with mode 755" check_install "$M"
# idx <label> <why> <perl code>: a copy whose collection.json the code edits
# (edit_index), which check_index must refuse saying <why>.
idx() {
    local m
    m=$(tree "$1") && edit_index "$m/$COLL/$INDEX" "$3" || { fail "mutation $1 did not apply"; return; }
    refused_for "$4" "$2" check_index "$m"
}
M=$(tree m-idx-broken) && truncate -s -2 "$M/$COLL/$INDEX" && ! cmp -s "$M/$COLL/$INDEX" "$P/$COLL/$INDEX" || fail "mutation m-idx-broken did not apply"
refused_for "collection.json without its last brace" "not one JSON object" check_index "$M"
M=$(tree m-idx-big) && n=$(stat -c %s "$M/$COLL/$INDEX") && printf '%*s' $((262145 - n)) '' >>"$M/$COLL/$INDEX" \
    && [[ $(stat -c %s "$M/$COLL/$INDEX") == 262145 ]] || fail "mutation m-idx-big did not apply"
refused_for "collection.json of 262145 bytes, spaces after the object" "a reader takes an index of more than 256 KiB" check_index "$M"
M=$(tree s-idx-edge) && n=$(stat -c %s "$M/$COLL/$INDEX") && printf '%*s' $((262144 - n)) '' >>"$M/$COLL/$INDEX" \
    && [[ $(stat -c %s "$M/$COLL/$INDEX") == 262144 ]] || fail "edit s-idx-edge did not apply"
if out=$(check_index "$M" 2>&1); then pass "let through: collection.json of exactly 262144 bytes (256 KiB)"; else fail "not let through: collection.json of exactly 262144 bytes: $(tr '\n' '|' <<<"$out")"; fi
# The schema is the one description of the format: the check reads its kinds
# from it, and refuses a schema it cannot read.
M=$(tree m-schema-kind) && edit_index "$M/schema/collection.schema.json" '@{$j->{properties}{items}{items}{properties}{kind}{enum}} = grep { $_ ne "calendar" } @{$j->{properties}{items}{items}{properties}{kind}{enum}}' || fail "mutation m-schema-kind did not apply"
refused_for "the schema no longer lists the calendar kind, which the temple has" "kind calendar is not one of the schema's kinds" check_index "$M"
M=$(tree m-schema-broken) && printf 'not JSON\n' >"$M/schema/collection.schema.json" || fail "mutation m-schema-broken did not apply"
refused_for "the schema is not JSON" "is not one JSON object" check_index "$M"
M=$(tree m-schema-gone) && rm "$M/schema/collection.schema.json" || fail "mutation m-schema-gone did not apply"
refused_for "the schema is missing" "is missing" check_index "$M"
M=$(tree m-schema-optional) && edit_index "$M/schema/collection.schema.json" '$j->{properties}{items}{items}{required} = [grep { $_ ne "dynamic" } @{$j->{properties}{items}{items}{required}}]' \
    && edit_index "$M/$COLL/$INDEX" 'delete $j->{items}[2]{dynamic}' || fail "mutation m-schema-optional did not apply"
refused_for "an item without dynamic, which the schema does not require and this collection does" "item 2 (hyprnux-globe.heic): no dynamic" check_index "$M"
idx m-idx-hiddenheic "hidden is [" 'push @{$j->{hidden}}, "hyprnux-dusk-sunrise.heic"' "the previous set's HEIF file is hidden too"
idx m-idx-shown "hidden is [" '$j->{hidden} = [grep { $_ ne "default.jpg" } @{$j->{hidden}}]' "default.jpg is not hidden, so it shows as its own wallpaper"
idx m-idx-missing "items name [" '$j->{items}[1]{file} = "hyprnux-night.heic"' "an item names a file the package does not ship"
idx m-idx-order "items name [" '@{$j->{items}} = reverse @{$j->{items}}' "the previous set comes before the default one"
idx m-idx-path "item 0 (hyprnux-default-wallpaper.heic): preview is not one of the JPEGs" '$j->{items}[0]{preview} = "../hyprnux/default.jpg"; $j->{preview} = "../hyprnux/default.jpg"' "a thumbnail named by a path, not a plain file name"
idx m-idx-crossed "preview hyprnux-globe.jpg is 1920x1080, the HEIF file is 5504x3072" '($j->{items}[0]{preview}, $j->{items}[2]{preview}) = ($j->{items}[2]{preview}, $j->{items}[0]{preview}); $j->{preview} = $j->{items}[0]{preview}' "the default item's dark thumbnail and the globe's swapped"
idx m-idx-darklight "preview is not the dark JPEG" '@{$j->{items}[1]}{qw(preview previewLight)} = @{$j->{items}[1]}{qw(previewLight preview)}' "an item's dark and light thumbnails swapped"
idx m-idx-dynamic "dynamic is not true" '$j->{items}[0]{dynamic} = "true"' "dynamic is the string \"true\", not a boolean"
idx m-idx-typo "unknown key previewlight" '$j->{items}[0]{previewlight} = delete $j->{items}[0]{previewLight}' "previewLight misspelt previewlight"
idx m-idx-noen "the collection: no English name" 'delete $j->{name}{en}' "the collection has no English name"
idx m-idx-number "name.fr is not a non-empty string" '$j->{items}[1]{name}{fr} = 5' "an item's French name is a number"
idx m-idx-preview "preview is not the first item's preview" '$j->{preview} = "hyprnux-dusk-sunrise.jpg"' "the collection's thumbnail is not the first wallpaper's"
idx m-idx-nokind "item 0 (hyprnux-default-wallpaper.heic): no kind" 'delete $j->{items}[0]{kind}' "an item without its kind"
idx m-idx-kind "kind clock is not one of the schema's kinds" '$j->{items}[0]{kind} = "clock"' "an item of a kind the schema does not list"
idx m-idx-static "kind static: every wallpaper of this collection is dynamic" '$j->{items}[1]{kind} = "static"; delete $j->{items}[1]{previewLight}' "a static item, which the format has and this collection does not"
idx m-idx-nolight "item 1 (hyprnux-dusk-sunrise.heic): previewLight is not one of the JPEGs" 'delete $j->{items}[1]{previewLight}' "an appearance item without its light thumbnail"
idx m-idx-flip "kind solar, the HEIF file is appearance" '$j->{items}[1]{kind} = "solar"; delete $j->{items}[1]{previewLight}' "an appearance HEIF file listed as a solar one"
idx m-idx-timeflip "item 3 (hyprnux-futur-town.heic): kind solar, the HEIF file is time" '$j->{items}[3]{kind} = "solar"' "the time HEIF file listed as a solar one"
idx m-idx-timelight "a time item has no previewLight" '$j->{items}[3]{previewLight} = "hyprnux-globe.jpg"' "a time item with a light thumbnail"
idx m-idx-calflip "item 4 (hyprnux-temple-forest.heif): kind time, the HEIF file is calendar" '$j->{items}[4]{kind} = "time"' "the calendar HEIF file listed as a time one"
idx m-idx-callight "a calendar item has no previewLight" '$j->{items}[4]{previewLight} = "hyprnux-globe.jpg"' "a calendar item with a light thumbnail"
idx m-idx-calshape "preview hyprnux-globe.jpg is 1920x1080, not of the HEIF file's shape (2752x1536)" '$j->{items}[4]{preview} = "hyprnux-globe.jpg"' "the calendar item's thumbnail of another shape (the globe's)"
idx m-idx-timeshape "preview hyprnux-globe.jpg is 1920x1080, not of the HEIF file's shape (6336x2688)" '$j->{items}[3]{preview} = "hyprnux-globe.jpg"' "the time item's thumbnail of another shape (the globe's)"
idx m-idx-mit "item 4 (hyprnux-temple-forest.heif): license MIT, want CC-BY-4.0" '$j->{items}[4]{license} = "MIT"' "the temple under MIT"
idx m-idx-nolicense "item 0 (hyprnux-default-wallpaper.heic): no license" 'delete $j->{items}[0]{license}' "an item without its license"
idx m-idx-noauthor "item 3 (hyprnux-futur-town.heic): no author" 'delete $j->{items}[3]{author}' "an item without its author"
idx m-idx-author "a CC-BY-4.0 picture's author is not Hyprnux" '$j->{items}[1]{author} = "Someone"' "a CC BY picture made for Hyprnux credited to someone else"
# A solar item: the previous set's HEIF file taken as a solar one (IDX_KINDS).
SOLAR_ITEM='$j->{items}[1]{kind} = "solar"; delete $j->{items}[1]{previewLight}'
idx_ok() {
    local m out
    m=$(tree "$1") && edit_index "$m/$COLL/$INDEX" "$2" || { fail "edit $1 did not apply"; return; }
    if out=$(check_index "$m" 2>&1); then pass "let through: $3"; else fail "not let through: $3: $(tr '\n' '|' <<<"$out")"; fi
}
IDX_KINDS="hyprnux-dusk-sunrise.heic=solar" idx_ok s-idx-solar "$SOLAR_ITEM" "a solar item with its one thumbnail, of its size"
IDX_KINDS="hyprnux-dusk-sunrise.heic=solar" IDX_SIZES="hyprnux-dusk-sunrise.jpg=1376x768" \
    idx_ok s-idx-solarsmall "$SOLAR_ITEM" "a solar item whose thumbnail is smaller, of the same shape"
IDX_KINDS="hyprnux-dusk-sunrise.heic=solar" IDX_SIZES="hyprnux-dusk-sunrise.jpg=1376x770" \
    idx m-idx-solarshape "not of the HEIF file's shape (5504x3072) and no bigger" "$SOLAR_ITEM" "a solar item whose thumbnail is of another shape"
IDX_KINDS="hyprnux-dusk-sunrise.heic=solar" IDX_SIZES="hyprnux-dusk-sunrise.jpg=11008x6144" \
    idx m-idx-solarbig "not of the HEIF file's shape (5504x3072) and no bigger" "$SOLAR_ITEM" "a solar item whose thumbnail is bigger than the picture"
IDX_KINDS="hyprnux-dusk-sunrise.heic=solar" \
    idx m-idx-solarlight "a solar item has no previewLight" '$j->{items}[1]{kind} = "solar"' "a solar item with a light thumbnail"
IDX_KINDS="hyprnux-dusk-sunrise.heic=solar" \
    idx m-idx-shared "default.jpg is already the thumbnail of item 0" "$SOLAR_ITEM"'; $j->{items}[1]{preview} = "default.jpg"' "a solar item whose thumbnail is the first wallpaper's"

echo "== the solar check of a HEIF file, on files made here =="
S=/work/solar
mkdir -p "$S" || fail "cannot make $S"
# solar <name> <images> <WxH> <table> [<xmp item for>]: tests/make-heif.pl
# writes $S/<name>.heic; prints its path.
solar() { perl "$P/tests/make-heif.pl" "$S/$1.heic" "${@:2}" && echo "$S/$1.heic"; }
solar_ok() {
    if [[ -s ${2:-} ]] && heif_ok "$P/tests/heif-probe.pl" "$2" solar 64x36; then pass "let through: $1"; else fail "not let through: $1"; fi
}
solar_refused() {
    local out
    if [[ ! -s ${3:-} ]]; then fail "mutant file missing: $1"
    elif out=$(heif_ok "$P/tests/heif-probe.pl" "$3" solar 64x36 2>&1); then fail "mutant not refused: $1"
    elif [[ $out != *"$2"* ]]; then fail "mutant refused for another reason: $1: $(tr '\n' '|' <<<"$out")"
    else pass "mutant refused: $1"; fi
}
T4='[{"i":0,"a":-10,"z":90},{"i":1,"a":20,"z":120},{"i":2,"a":45.5,"z":180},{"i":3,"a":5,"z":270}]'
T16=$(perl -e 'print "[", join(",", map { sprintf q({"i":%d,"a":%.2f,"z":%.2f}), $_, -30 + 4 * $_, 22.5 * $_ } 0 .. 15), "]"')
solar_ok "a solar file of four images, one entry each" "$(solar ok 4 64x36 "$T4")"
solar_ok "a solar file of sixteen images, its entries out of order" "$(solar ok16 16 64x36 "$(perl -MJSON::PP -e 'my $c = JSON::PP->new; print $c->encode([reverse @{$c->decode(shift)}])' "$T16")")"
solar_refused "no table of sun positions" "[solar_range=ok]" "$(solar none 4 64x36 none)"
solar_refused "a table that is not a property list" "[solar_range=ok]" "$(solar raw 4 64x36 raw:bm90YXBsaXN0)"
solar_refused "a table without entries" "[solar_range=ok]" "$(solar empty 4 64x36 '[]')"
solar_refused "an entry names image 4 of four (0 to 3)" "[solar_range=ok]" "$(solar oor 4 64x36 "${T4/\"i\":3/\"i\":4}")"
solar_refused "an entry names image 1.5" "[solar_range=ok]" "$(solar frac 4 64x36 "${T4/\"i\":1/\"i\":1.5}")"
solar_refused "an altitude of 95 degrees" "[solar_range=ok]" "$(solar alt 4 64x36 "${T4/\"a\":20/\"a\":95}")"
solar_refused "an azimuth of -1 degree" "[solar_range=ok]" "$(solar azlow 4 64x36 "${T4/\"z\":90/\"z\":-1}")"
solar_refused "an azimuth of 360.5 degrees" "[solar_range=ok]" "$(solar azhigh 4 64x36 "${T4/\"z\":270/\"z\":360.5}")"
solar_refused "an entry without its azimuth" "[solar_range=ok]" "$(solar noaz 4 64x36 "${T4/,\"z\":180/}")"
solar_refused "image 3 named by no entry" "[solar_images=4]" "$(solar unused 4 64x36 "${T4/\"i\":3/\"i\":2}")"
solar_refused "the XMP on image 2, not the primary one" "[xmp_for=1]" "$(solar xmpfor 4 64x36 "$T4" 2)"
solar_refused "one image only" "fewer than two images" "$(solar one 1 64x36 '[{"i":0,"a":1,"z":1}]')"
solar_refused "images of 64x37, not 64x36" "no image of 64x36" "$(solar size 4 64x37 "$T4")"

echo "== the time check of a HEIF file, on files made here =="
# timed <name> <images> <WxH> <ti entries> [<xmp item for>]: a time file
# (make-heif.pl's h24: table); prints its path.
timed() { perl "$P/tests/make-heif.pl" "$S/t-$1.heic" "$2" "$3" "h24:$4" "${@:5}" && echo "$S/t-$1.heic"; }
time_ok() {
    if [[ -s ${2:-} ]] && heif_ok "$P/tests/heif-probe.pl" "$2" time 64x36; then pass "let through: $1"; else fail "not let through: $1"; fi
}
time_refused() {
    local out
    if [[ ! -s ${3:-} ]]; then fail "mutant file missing: $1"
    elif out=$(heif_ok "$P/tests/heif-probe.pl" "$3" time 64x36 2>&1); then fail "mutant not refused: $1"
    elif [[ $out != *"$2"* ]]; then fail "mutant refused for another reason: $1: $(tr '\n' '|' <<<"$out")"
    else pass "mutant refused: $1"; fi
}
H4='[{"i":3,"t":0.0625},{"i":0,"t":0.25},{"i":1,"t":0.5},{"i":2,"t":0.875}]'
time_ok "a time file of four images, one entry each" "$(timed ok 4 64x36 "$H4")"
time_ok "a time file whose times are 0 and 1, the ends of the range" "$(timed edges 2 64x36 '[{"i":0,"t":0},{"i":1,"t":1}]')"
time_refused "no table of times" "[h24_range=ok]" "$(solar t-none 4 64x36 none)"
time_refused "a solar table, no table of times" "[h24_range=ok]" "$(solar t-solar 4 64x36 "$T4")"
time_refused "a table without entries" "[h24_range=ok]" "$(timed empty 4 64x36 '[]')"
time_refused "an entry names image 4 of four (0 to 3)" "[h24_range=ok]" "$(timed oor 4 64x36 "${H4/\"i\":3/\"i\":4}")"
time_refused "an entry names image 1.5" "[h24_range=ok]" "$(timed frac 4 64x36 "${H4/\"i\":1/\"i\":1.5}")"
time_refused "a time of 1.5 days" "[h24_range=ok]" "$(timed late 4 64x36 "${H4/\"t\":0.875/\"t\":1.5}")"
time_refused "a time before midnight" "[h24_range=ok]" "$(timed early 4 64x36 "${H4/\"t\":0.0625/\"t\":-0.0625}")"
time_refused "two entries at the same time" "[h24_range=ok]" "$(timed twice 4 64x36 "${H4/\"t\":0.5/\"t\":0.25}")"
time_refused "an entry without its time" "[h24_range=ok]" "$(timed not 4 64x36 "${H4/,\"t\":0.5/}")"
time_refused "image 2 named by no entry" "[h24_images=4]" "$(timed unused 4 64x36 "${H4/\"i\":2/\"i\":1}")"
time_refused "the XMP on image 2, not the primary one" "[xmp_for=1]" "$(timed xmpfor 4 64x36 "$H4" 2)"
time_refused "one image only" "fewer than two images" "$(timed one 1 64x36 '[{"i":0,"t":0}]')"
time_refused "images of 64x37, not 64x36" "no image of 64x36" "$(timed size 4 64x37 "$H4")"

echo "== the calendar check of a HEIF file, on files made here =="
# cal <name> <images> <WxH> <frames> [<xmp item for>]: a calendar file
# (make-heif.pl's cal: schedule); prints its path.
cal() { perl "$P/tests/make-heif.pl" "$S/c-$1.heic" "$2" "$3" "cal:$4" "${@:5}" && echo "$S/c-$1.heic"; }
cal_ok() {
    if [[ -s ${2:-} ]] && heif_ok "$P/tests/heif-probe.pl" "$2" calendar 64x36; then pass "let through: $1"; else fail "not let through: $1"; fi
}
cal_refused() {
    local out
    if [[ ! -s ${3:-} ]]; then fail "mutant file missing: $1"
    elif out=$(heif_ok "$P/tests/heif-probe.pl" "$3" calendar 64x36 2>&1); then fail "mutant not refused: $1"
    elif [[ $out != *"$2"* ]]; then fail "mutant refused for another reason: $1: $(tr '\n' '|' <<<"$out")"
    else pass "mutant refused: $1"; fi
}
C4='[{"i":0,"variant":"summer","moment":"day"},{"i":1,"variant":"summer","moment":"night"},{"i":2,"variant":"winter","moment":"dawn"},{"i":3,"variant":"christmas","moment":"dusk"}]'
cal_ok "a calendar file of four images, one frame each" "$(cal ok 4 64x36 "$C4")"
cal_refused "no schedule" "[hnxdw_range=ok]" "$(solar c-none 4 64x36 none)"
cal_refused "a table of times, no schedule" "[hnxdw_range=ok]" "$(timed c-h24 4 64x36 "$H4")"
cal_refused "a schedule without frames" "[hnxdw_range=ok]" "$(cal empty 4 64x36 '[]')"
cal_refused "a frame names image 4 of four (0 to 3)" "[hnxdw_range=ok]" "$(cal oor 4 64x36 "${C4/\"i\":3/\"i\":4}")"
cal_refused "a frame names image 1.5" "[hnxdw_range=ok]" "$(cal frac 4 64x36 "${C4/\"i\":1/\"i\":1.5}")"
cal_refused "a moment that is not dawn, day, dusk or night" "[hnxdw_range=ok]" "$(cal moment 4 64x36 "${C4/\"dawn\"/\"noon\"}")"
cal_refused "a variant with a capital letter" "[hnxdw_range=ok]" "$(cal variant 4 64x36 "${C4/\"winter\"/\"Winter\"}")"
cal_refused "two frames of the same variant and moment" "[hnxdw_range=ok]" "$(cal twice 4 64x36 "${C4/\"night\"/\"day\"}")"
cal_refused "a frame without its moment" "[hnxdw_range=ok]" "$(cal nomoment 4 64x36 "${C4/,\"moment\":\"dusk\"/}")"
cal_refused "image 3 named by no frame" "[hnxdw_images=4]" "$(cal unused 4 64x36 "${C4/\"i\":3/\"i\":2}")"
cal_refused "the XMP on image 2, not the primary one" "[xmp_for=1]" "$(cal xmpfor 4 64x36 "$C4" 2)"
cal_refused "one image only" "fewer than two images" "$(cal one 1 64x36 '[{"i":0,"variant":"summer","moment":"day"}]')"
cal_refused "images of 64x37, not 64x36" "no image of 64x36" "$(cal size 4 64x37 "$C4")"

# --- The upgrade from hyprnux-backgrounds ---------------------------------
# OLD_NAME is set above, with CONFLICTS.
PROBE_NAME=hyprnux-old-name-probe
# makepkg refuses to run as root: an unprivileged user builds.
BUILDER=hxbuild

# build_pkg <dir> <label>: makepkg in <dir> as BUILDER, building in
# /work/mk-<label>, the package file going to /work/out-<label>; prints its path.
build_pkg() {
    local dir=$1 b=/work/mk-$2 out=/work/out-$2 f
    mkdir -p "$b" "$out" || return 1
    # The HEIF files of a copy (tree) in SRCDEST, where makepkg takes a
    # source before downloading it, and checks its sha256.
    for f in "$(srcdir_of "$dir")"/*; do
        [[ -f $f ]] && { ln -sfn "$f" "$b/${f##*/}" || return 1; }
    done
    chown -R "$BUILDER:" "$dir" "$b" "$out" || return 1
    runuser -u "$BUILDER" -- env HOME="$b" BUILDDIR="$b" SRCDEST="$b" PKGDEST="$out" \
        bash -c 'cd "$1" && makepkg --noconfirm --nodeps -f' _ "$dir" >"/work/makepkg-$2.log" 2>&1 \
        || { say "makepkg failed for $2: $(tail -n 3 "/work/makepkg-$2.log" | tr '\n' '|')"; return 1; }
    f=$(find "$out" -maxdepth 1 -name '*.pkg.tar.zst' -print -quit)
    [[ -n $f ]] || { say "makepkg made no package for $2"; return 1; }
    echo "$f"
}

# variant <label> <sed -E script>: a copy of the package (tree <label>) with its
# PKGBUILD edited by the script, built; prints the package file.
variant() {
    local dir
    dir=$(tree "$1") || return 1
    sed -i -E "$2" "$dir/PKGBUILD" || return 1
    build_pkg "$dir" "$1"
}

# probe: a package that depends on the old name, as hyprnux-desktop did.
probe() {
    local dir=/work/probe
    mkdir -p "$dir" || return 1
    cat >"$dir/PKGBUILD" <<EOF
pkgname=$PROBE_NAME
pkgver=1
pkgrel=1
pkgdesc="Depends on the old name of hyprnux-wallpapers"
arch=('any')
license=('MIT')
depends=('$OLD_NAME')
package() { install -dm755 "\$pkgdir/usr/share/$PROBE_NAME"; }
EOF
    build_pkg "$dir" probe
}

# pac <case> <pacman arguments>: pacman on the throwaway root of <case>, with
# the configuration of <case> (setup_root writes both).
pac() {
    local c=$1; shift
    pacman --config "/work/pacman-$c.conf" --root "/work/root-$c" --dbpath "/work/root-$c/var/lib/pacman" \
        --cachedir "/work/root-$c/var/cache/pacman/pkg" --logfile "/work/root-$c/pacman.log" "$@"
}

# setup_root <case> [<package file>]: a root holding the old package and the
# probe, and a configuration that trusts unsigned files (SigLevel Never: they
# never leave this container) and, given a package file, knows one file
# repository holding it.
setup_root() {
    local c=$1 new=${2:-} repo=/work/repo-$1
    mkdir -p "/work/root-$c/var/lib/pacman" "/work/root-$c/var/cache/pacman/pkg" || return 1
    printf '[options]\nArchitecture = auto\nSigLevel = Never\nLocalFileSigLevel = Never\n' >"/work/pacman-$c.conf"
    if [[ -n $new ]]; then
        mkdir -p "$repo" && cp "$new" "$repo/" \
            && repo-add -q "$repo/hxtest.db.tar.gz" "$repo/${new##*/}" >/dev/null 2>&1 \
            || { say "$c: repo-add failed"; return 1; }
        printf '\n[hxtest]\nServer = file://%s\n' "$repo" >>"/work/pacman-$c.conf"
    fi
    pac "$c" -U --noconfirm "$OLD_PKG" "$PROBE_PKG" >"/work/setup-$c.log" 2>&1 \
        || { say "$c: the old package and the probe do not install: $(tail -n 3 "/work/setup-$c.log" | tr '\n' '|')"; return 1; }
}

# installed <case> <name>: a package of exactly that name is installed.
# pacman -Q <name> is not enough: it falls back to a package that provides
# <name>, and hyprnux-wallpapers provides the old name.
installed() { pac "$1" -Qq 2>/dev/null | grep -qxF -- "$2"; }

# swapped <case>: the old package is gone; hyprnux-wallpapers is installed and
# owns the pictures and the index, each as it is in the package, and the licence and NOTICE, under
# its own name; the probe is still installed and the local database has no
# broken dependency.
swapped() {
    local c=$1 root=/work/root-$1 rc=0 n
    if installed "$c" "$OLD_NAME"; then say "$c: $OLD_NAME is still installed"; rc=1; fi
    installed "$c" hyprnux-wallpapers || { say "$c: hyprnux-wallpapers is not installed"; rc=1; }
    installed "$c" "$PROBE_NAME" || { say "$c: the probe that depends on the old name is gone"; rc=1; }
    pac "$c" -Dk >/dev/null 2>&1 || { say "$c: the local database has a broken dependency"; rc=1; }
    for n in "${SHIPPED[@]}"; do
        cmp -s "$(pic "$P" "$n")" "$root/$INSTALL_DIR/$n" || { say "$c: $n is not installed as it is in the package"; rc=1; }
        [[ $(pac "$c" -Qoq "$root/$INSTALL_DIR/$n" 2>/dev/null) == hyprnux-wallpapers ]] || { say "$c: $n does not belong to hyprnux-wallpapers"; rc=1; }
    done
    [[ -f $root/$LICENCE_DIR/LICENSE && -f $root/$LICENCE_DIR/NOTICE && ! -e $root/usr/share/licenses/$OLD_NAME ]] \
        || { say "$c: the licence is not under hyprnux-wallpapers/ alone"; rc=1; }
    return $rc
}

# syu_case <case> <package file>: pacman -Syu --noconfirm from a file
# repository holding <package file> swaps the old package for it.
syu_case() {
    setup_root "$1" "$2" || return 1
    pac "$1" -Syu --noconfirm >"/work/syu-$1.log" 2>&1 \
        || { say "$1: pacman -Syu failed: $(tail -n 3 "/work/syu-$1.log" | tr '\n' '|')"; return 1; }
    swapped "$1"
}

# u_case <case> <package file>: pacman -U of <package file>, every question
# answered "y", swaps the old package for it (a machine that installs the
# packages by hand, without a Hyprnux repository).
u_case() {
    setup_root "$1" || return 1
    printf 'y\ny\ny\n' | pac "$1" -U "$2" >"/work/u-$1.log" 2>&1 \
        || { say "$1: pacman -U failed: $(tail -n 3 "/work/u-$1.log" | tr '\n' '|')"; return 1; }
    swapped "$1"
}

# runs_nothing <package file>: the package holds the pictures, the index, the
# licence and makepkg's own three metadata files, nothing else: no install script
# (.INSTALL), no unit, no pacman hook, nothing under /etc.
runs_nothing() {
    local list want n
    list=$(bsdtar -tf "$1" | grep -v '/$' | sort) || { say "cannot list $1"; return 1; }
    want=$({ printf '%s\n' .BUILDINFO .MTREE .PKGINFO; for n in "${SHIPPED[@]}"; do echo "$INSTALL_DIR/$n"; done; for n in "${LICENCES[@]}"; do echo "$LICENCE_DIR/$n"; done; } | sort)
    [[ $list == "$want" ]] || { say "the package holds: [$(tr '\n' ' ' <<<"$list")] want [$(tr '\n' ' ' <<<"$want")]"; return 1; }
}

# refused_case <label> <why> <case function> <case> <package file>: the case
# must fail on a mutant package and say <why>: a mutant refused for another
# reason proves nothing. A mutant that did not build is a FAIL, never a
# "refused".
refused_case() {
    local label=$1 why=$2 out; shift 2
    if [[ -z "${3:-}" || ! -s "$3" ]]; then fail "mutant package missing: $label"; return 0; fi
    if out=$("$@" 2>&1); then
        fail "mutant not refused: $label"
    elif [[ $out != *"$why"* ]]; then
        fail "mutant refused for another reason: $label: $(tr '\n' '|' <<<"$out")"
    else
        pass "mutant refused: $label"
    fi
}

echo "== the upgrade from $OLD_NAME =="
if ! id -u "$BUILDER" >/dev/null 2>&1 && ! useradd -M -U -d /nonexistent "$BUILDER"; then
    fail "cannot create the build user"
elif ! NEW_PKG=$(variant new ''); then
    fail "the package does not build"
elif ! OLD_PKG=$(variant old 's/^pkgname=.*/pkgname='"$OLD_NAME"'/; s/^pkgrel=.*/pkgrel=11/; /^(replaces|conflicts|provides)=/d'); then
    fail "the old package does not build"
elif ! PROBE_PKG=$(probe); then
    fail "the probe does not build"
else
    if runs_nothing "$NEW_PKG"; then pass "the package runs nothing when it installs"; else fail "the package runs nothing when it installs"; fi
    if syu_case syu "$NEW_PKG"; then pass "pacman -Syu swaps $OLD_NAME for hyprnux-wallpapers"; else fail "pacman -Syu swaps $OLD_NAME for hyprnux-wallpapers"; fi
    if u_case u "$NEW_PKG"; then pass "pacman -U, \"y\" answered, swaps $OLD_NAME for hyprnux-wallpapers"; else fail "pacman -U, \"y\" answered, swaps $OLD_NAME for hyprnux-wallpapers"; fi
    # What a pacman -U --noconfirm does, for the notes: not a check.
    if setup_root u-noconfirm; then
        pac u-noconfirm -U --noconfirm "$NEW_PKG" >/work/u-noconfirm.log 2>&1
        NC_RC=$?
        echo "  info - pacman -U --noconfirm over $OLD_NAME: rc=$NC_RC, installed: $(pac u-noconfirm -Qq 2>/dev/null | grep -E "^($OLD_NAME|hyprnux-wallpapers)\$" | paste -sd' ')"
    fi
    M_PKG=$(variant m-noreplaces '/^replaces=/d') || M_PKG=
    refused_case "PKGBUILD without replaces=, so pacman -Syu leaves $OLD_NAME" \
        "m-noreplaces: $OLD_NAME is still installed" syu_case m-noreplaces "$M_PKG"
    M_PKG=$(variant m-noprovides '/^provides=/d') || M_PKG=
    refused_case "PKGBUILD without provides=, so the probe's dependency breaks" \
        "breaks dependency '$OLD_NAME' required by $PROBE_NAME" syu_case m-noprovides "$M_PKG"
    M_PKG=$(variant m-noconflicts '/^conflicts=/d') || M_PKG=
    refused_case "PKGBUILD without conflicts=, so pacman -U finds the pictures already there" \
        "exists in filesystem (owned by $OLD_NAME)" u_case m-noconflicts "$M_PKG"
    M_PKG=
    if M=$(tree m-script) && printf 'post_upgrade() {\n    :\n}\n' >"$M/hx.install" \
        && sed -i '/^options=/i install=hx.install' "$M/PKGBUILD" && grep -qx 'install=hx.install' "$M/PKGBUILD"; then
        M_PKG=$(build_pkg "$M" m-script) || M_PKG=
    fi
    if [[ -z $M_PKG ]]; then fail "mutant package missing: an install script"
    elif runs_nothing "$M_PKG" 2>/dev/null; then fail "mutant not refused: an install script"
    else pass "mutant refused: an install script"; fi
    # makepkg itself refuses a source whose sha256 is not PKGBUILD's.
    if variant m-src-build "s/^(.*)'b561f6a4/\1'b561f6a5/" >/dev/null 2>&1; then
        fail "mutant not refused: PKGBUILD's sha256 of the globe one digit off, the mirror's file kept"
    elif grep -qE 'hyprnux-globe\.heic \.\.\. FAILED' /work/makepkg-m-src-build.log \
        && grep -qF 'One or more files did not pass the validity check' /work/makepkg-m-src-build.log; then
        pass "mutant refused: PKGBUILD's sha256 of the globe one digit off, makepkg refuses the mirror's file"
    else
        fail "mutant refused for another reason: m-src-build: $(tail -n 3 /work/makepkg-m-src-build.log 2>&1 | tr '\n' '|')"
    fi
fi

# --- A shell before 0.1.0-14 beside the new wallpapers (IND-77) ------------
# check_conflicts reads the bound in PKGBUILD; here pacman itself plays it, on
# stand-in packages built here, each holding one empty file (no picture, no
# signature). The new wallpapers carry PKGBUILD's version and relations, read
# as PKGBUILD sources. The new shell is at SHELL_FIRST, the first version the
# bound lets beside them (the tightest case: a later shell passes when it
# does), and depends on this package, as the shell does; the shell's own
# PKGBUILD is in another repository. The old pair, installed first, carries
# no relation: a shell OLD_SHELL_VER and wallpapers OLD_WP_VER.
SHELL_NAME=hyprnux-shell
OLD_SHELL_VER=0.1.0-13
OLD_WP_VER=0.6.0-13
# The first shell that turns the calendar wallpaper: the bound of CONFLICTS.
SHELL_FIRST=
for e in "${CONFLICTS[@]}"; do
    [[ $e == "$SHELL_NAME<"* ]] && SHELL_FIRST=${e#"$SHELL_NAME<"}
done
NEW_SHELL_VER=$SHELL_FIRST
SHELL_DEP=hyprnux-wallpapers

# pkgbuild_version <dir>: [epoch:]pkgver-pkgrel of <dir>/PKGBUILD.
pkgbuild_version() {
    local e v r
    v=$(pkgbuild_array "$1" pkgver) && r=$(pkgbuild_array "$1" pkgrel) && e=$(pkgbuild_array "$1" epoch) || return 1
    [[ -n $v && -n $r ]] || { say "PKGBUILD has no pkgver or pkgrel"; return 1; }
    echo "${e:+$e:}$v-$r"
}

# relations <dir>: the lines depends=(...), conflicts=(...), provides=(...)
# and replaces=(...) of <dir>/PKGBUILD, each entry quoted for a PKGBUILD; an
# empty array is left out.
relations() {
    local a got e line
    for a in depends conflicts provides replaces; do
        got=$(pkgbuild_array "$1" "$a") || return 1
        [[ -n $got ]] || continue
        line="$a=("
        while IFS= read -r e; do line+=" $(printf '%q' "$e")"; done <<<"$got"
        echo "$line )"
    done
}

# stand_in <label> <name> <version> [<PKGBUILD line>...]: a package <name> at
# <version> ([epoch:]pkgver-pkgrel) holding one empty file, with the given
# lines (its relations), built by build_pkg in /work/p-<label>; prints its file.
stand_in() {
    local label=$1 name=$2 ver=$3 dir=/work/p-$1 epoch=''; shift 3
    [[ $ver == *:* ]] && { epoch=${ver%%:*}; ver=${ver#*:}; }
    mkdir -p "$dir" || return 1
    {
        printf 'pkgname=%s\npkgver=%s\npkgrel=%s\n' "$name" "${ver%-*}" "${ver##*-}"
        [[ -z $epoch ]] || printf 'epoch=%s\n' "$epoch"
        printf "pkgdesc='Stand-in for the pacman cases of hyprnux-wallpapers'\narch=('any')\nlicense=('MIT')\noptions=('!debug')\n"
        printf '%s\n' "$@"
        cat <<'EOF'
package() { install -Dm644 /dev/null "$pkgdir/usr/share/hyprnux-stand-in/$pkgname"; }
EOF
    } >"$dir/PKGBUILD" || return 1
    build_pkg "$dir" "$label"
}

# wp_stand_in <label> <dir>: the wallpapers' stand-in with the version and the
# relations of <dir>/PKGBUILD.
wp_stand_in() {
    local v rel lines
    v=$(pkgbuild_version "$2") && rel=$(relations "$2") || return 1
    mapfile -t lines <<<"$rel"
    stand_in "$1" hyprnux-wallpapers "$v" "${lines[@]}"
}

# wp_variant <label> <sed -E script>: wp_stand_in of a copy of the package
# whose PKGBUILD the script edits; fails when the edit changed nothing.
wp_variant() {
    local dir
    dir=$(tree "$1") && sed -i -E "$2" "$dir/PKGBUILD" || return 1
    ! cmp -s "$dir/PKGBUILD" "$P/PKGBUILD" || { say "mutation $1 changed nothing"; return 1; }
    wp_stand_in "$1" "$dir"
}

# pkginfo <file> <key>: the values of <key> in the .PKGINFO of a package file.
pkginfo() { bsdtar -xOf "$1" .PKGINFO | sed -n "s/^$2 = //p"; }

# qver <case> <name>: the installed version of the package of exactly <name>.
qver() { pac "$1" -Q 2>/dev/null | awk -v n="$2" '$1 == n { print $2 }'; }

# conflicts_old_shell <wallpapers file>: one of its conflicts names the shell
# with a bound that OLD_SHELL_VER falls under (or none).
conflicts_old_shell() {
    local e op r re="^$SHELL_NAME(([<>]=?|=)(.+))?\$"
    while IFS= read -r e; do
        [[ $e =~ $re ]] || continue
        op=${BASH_REMATCH[2]}
        [[ -n $op ]] || return 0
        r=$(vercmp "$OLD_SHELL_VER" "${BASH_REMATCH[3]}")
        case $op in
            '<') (( r < 0 )) ;; '<=') (( r <= 0 )) ;; '=') (( r == 0 )) ;;
            '>=') (( r >= 0 )) ;; '>') (( r > 0 )) ;;
        esac && return 0
    done < <(pkginfo "$1" conflict)
    return 1
}

# conflict_line <log>: the first line of pacman's <log> saying that the
# wallpapers and the shell are in conflict, with both names; fails if none.
conflict_line() {
    local l
    l=$(awk -v a=hyprnux-wallpapers -v b="$SHELL_NAME" \
        '/are in conflict/ && index($0, a) && index($0, b) { print; exit }' "$1") && [[ -n $l ]] \
        && echo "pacman stopped on the conflict of hyprnux-wallpapers and $SHELL_NAME: $l"
}

# shell_root <case> [<package file>...]: a throwaway root holding the old shell
# and the old wallpapers, and a configuration of its own; given package files,
# it knows one file repository holding them, the only one, whose signatures it
# does not check (SigLevel Never there, unsigned files that never leave this
# container); local files are not checked either (LocalFileSigLevel Never).
shell_root() {
    local c=$1 repo=/work/repo-$1; shift
    mkdir -p "/work/root-$c/var/lib/pacman" "/work/root-$c/var/cache/pacman/pkg" || return 1
    printf '[options]\nArchitecture = auto\nSigLevel = Required\nLocalFileSigLevel = Never\n' >"/work/pacman-$c.conf"
    if (( $# )); then
        mkdir -p "$repo" && cp "$@" "$repo/" \
            && repo-add -q "$repo/hxshell.db.tar.gz" "$repo"/*.pkg.tar.zst >/dev/null 2>&1 \
            || { say "$c: repo-add failed"; return 1; }
        printf '\n[hxshell]\nSigLevel = Never\nServer = file://%s\n' "$repo" >>"/work/pacman-$c.conf"
    fi
    pac "$c" -U --noconfirm "$OLD_SHELL_PKG" "$OLD_WP_PKG" >"/work/setup-$c.log" 2>&1 \
        || { say "$c: the old shell and wallpapers do not install: $(tail -n 3 "/work/setup-$c.log" | tr '\n' '|')"; return 1; }
}

# shell_syu_case <case> <wallpapers file> <shell file>: the new wallpapers
# conflict with the old shell (else the case proves nothing), and pacman -Syu
# --noconfirm from a file repository holding both new files upgrades both in
# one transaction and removes nothing: the shell at its new version,
# SHELL_FIRST or later, the wallpapers at theirs.
shell_syu_case() {
    local c=$1 wp=$2 sh=$3 before got want rc=0
    conflicts_old_shell "$wp" \
        || { say "$c: the new wallpapers do not conflict with $SHELL_NAME $OLD_SHELL_VER, so -Syu proves nothing"; return 1; }
    shell_root "$c" "$wp" "$sh" || return 1
    # Before -Sy pacman warns that the repository has no database yet.
    before=$(pac "$c" -Qq 2>/dev/null)
    pac "$c" -Syu --noconfirm >"/work/syu-$c.log" 2>&1 \
        || { say "$c: pacman -Syu failed: $(conflict_line "/work/syu-$c.log" || tail -n 3 "/work/syu-$c.log" | tr '\n' '|')"; return 1; }
    [[ $(pac "$c" -Qq) == "$before" ]] \
        || { say "$c: installed [$(pac "$c" -Qq | paste -sd' ')], want [$(paste -sd' ' <<<"$before")]"; rc=1; }
    got=$(qver "$c" "$SHELL_NAME") want=$(pkginfo "$sh" pkgver)
    [[ $got == "$want" ]] && (( $(vercmp "$got" "$SHELL_FIRST") >= 0 )) \
        || { say "$c: $SHELL_NAME is at [$got], want $want, $SHELL_FIRST or later"; rc=1; }
    got=$(qver "$c" hyprnux-wallpapers) want=$(pkginfo "$wp" pkgver)
    [[ $got == "$want" ]] || { say "$c: hyprnux-wallpapers is at [$got], want $want"; rc=1; }
    pac "$c" -Dk >/dev/null 2>&1 || { say "$c: the local database has a broken dependency"; rc=1; }
    return $rc
}

# shell_u_case <case> <wallpapers file>: beside the old shell, pacman -U
# --noconfirm of the new wallpapers alone stops on the conflict (its question,
# remove the shell, gets its default answer, no), and the root stays as it was.
shell_u_case() {
    local c=$1 before rc=0
    shell_root "$c" || return 1
    before=$(pac "$c" -Q)
    if pac "$c" -U --noconfirm "$2" >"/work/u-$c.log" 2>&1; then
        say "$c: pacman -U of the new wallpapers alone was not refused: installed [$(pac "$c" -Q | paste -sd' ')]"; return 1
    fi
    conflict_line "/work/u-$c.log" >/dev/null \
        || { say "$c: pacman -U failed, not on the conflict: $(tail -n 3 "/work/u-$c.log" | tr '\n' '|')"; return 1; }
    [[ $(pac "$c" -Q) == "$before" ]] \
        || { say "$c: installed [$(pac "$c" -Q | paste -sd' ')], want [$(paste -sd' ' <<<"$before")]"; rc=1; }
    [[ $(qver "$c" "$SHELL_NAME") == "$OLD_SHELL_VER" && $(qver "$c" hyprnux-wallpapers) == "$OLD_WP_VER" ]] \
        || { say "$c: the old shell and wallpapers are not both still there"; rc=1; }
    return $rc
}

# same_relations <wallpapers file> <dir>: the stand-in carries the version and
# the relations of <dir>/PKGBUILD, as makepkg writes them.
same_relations() {
    local a k got want rc=0
    got=$(pkginfo "$1" pkgver) want=$(pkgbuild_version "$2") || return 1
    [[ $got == "$want" ]] || { say "version $got, PKGBUILD says $want"; rc=1; }
    for a in depends:depend conflicts:conflict provides:provides replaces:replaces; do
        k=${a#*:} a=${a%%:*}
        got=$(pkginfo "$1" "$k" | sort) want=$(pkgbuild_array "$2" "$a" | sort) || return 1
        [[ $got == "$want" ]] || { say "$a [$(paste -sd' ' <<<"$got")], PKGBUILD says [$(paste -sd' ' <<<"$want")]"; rc=1; }
    done
    return $rc
}

echo "== a shell before $SHELL_FIRST beside the new wallpapers =="
if ! id -u "$BUILDER" >/dev/null 2>&1 && ! useradd -M -U -d /nonexistent "$BUILDER"; then
    fail "cannot create the build user"
elif [[ -z $SHELL_FIRST ]] || (( $(vercmp "$OLD_SHELL_VER" "$SHELL_FIRST") >= 0 )); then
    fail "OLD_SHELL_VER $OLD_SHELL_VER is not below the shell bound [$SHELL_FIRST] of CONFLICTS"
elif ! OLD_SHELL_PKG=$(stand_in sh-shell-old "$SHELL_NAME" "$OLD_SHELL_VER") \
    || ! OLD_WP_PKG=$(stand_in sh-wp-old hyprnux-wallpapers "$OLD_WP_VER"); then
    fail "the old shell and wallpapers' stand-ins do not build"
elif ! NEW_SHELL_PKG=$(stand_in sh-shell-new "$SHELL_NAME" "$NEW_SHELL_VER" \
    "depends=($SHELL_DEP)"); then
    fail "the new shell's stand-in does not build"
elif ! NEW_WP_PKG=$(wp_stand_in sh-wp-new "$P"); then
    fail "the new wallpapers' stand-in does not build"
else
    if same_relations "$NEW_WP_PKG" "$P" && (( $(vercmp "$OLD_WP_VER" "$(pkginfo "$NEW_WP_PKG" pkgver)") < 0 )); then
        pass "the wallpapers' stand-in carries PKGBUILD's version, newer than $OLD_WP_VER, and relations"
    else
        fail "the wallpapers' stand-in carries PKGBUILD's version, newer than $OLD_WP_VER, and relations"
    fi
    echo "  info - new shell stand-in: $SHELL_NAME $NEW_SHELL_VER, depends [${SHELL_DEP:-nothing}]"
    if shell_syu_case sh-syu "$NEW_WP_PKG" "$NEW_SHELL_PKG"; then
        pass "pacman -Syu from $SHELL_NAME $OLD_SHELL_VER upgrades the shell and the wallpapers together, removing nothing"
    else
        fail "pacman -Syu from $SHELL_NAME $OLD_SHELL_VER upgrades the shell and the wallpapers together, removing nothing"
    fi
    if shell_u_case sh-u "$NEW_WP_PKG"; then
        pass "pacman -U --noconfirm of the new wallpapers alone beside $SHELL_NAME $OLD_SHELL_VER is refused, nothing changing"
    else
        fail "pacman -U --noconfirm of the new wallpapers alone beside $SHELL_NAME $OLD_SHELL_VER is refused, nothing changing"
    fi
    M_PKG=$(wp_variant m-sh-noconf '/^conflicts=/d') || M_PKG=
    refused_case "PKGBUILD without conflicts=, so pacman -U sets the new wallpapers beside $SHELL_NAME $OLD_SHELL_VER" \
        "m-sh-u-noconf: pacman -U of the new wallpapers alone was not refused" shell_u_case m-sh-u-noconf "$M_PKG"
    # pacman -Syu goes through without conflicts= too: the case falls on its
    # precondition, the conflict it plays, not on pacman.
    refused_case "PKGBUILD without conflicts=, so the -Syu case has no conflict to play" \
        "do not conflict with $SHELL_NAME $OLD_SHELL_VER" shell_syu_case m-sh-syu-noconf "$M_PKG" "$NEW_SHELL_PKG"
    M_PKG=$(wp_variant m-sh-wide "s/'$SHELL_NAME<[^']*'/'$SHELL_NAME'/") || M_PKG=
    refused_case "PKGBUILD conflicts with every $SHELL_NAME, so pacman -Syu cannot upgrade both" \
        "pacman stopped on the conflict of hyprnux-wallpapers and $SHELL_NAME" shell_syu_case m-sh-wide "$M_PKG" "$NEW_SHELL_PKG"
    M_PKG=$(wp_variant m-sh-le "s/'$SHELL_NAME<[^']*'/'$SHELL_NAME<=$NEW_SHELL_VER'/") || M_PKG=
    refused_case "PKGBUILD conflicts with $SHELL_NAME<=$NEW_SHELL_VER, the new shell too, so pacman -Syu cannot upgrade both" \
        "pacman stopped on the conflict of hyprnux-wallpapers and $SHELL_NAME" shell_syu_case m-sh-le "$M_PKG" "$NEW_SHELL_PKG"
fi

echo
echo "== $PASSED passed, $FAILED failed =="
(( FAILED == 0 )) && echo "== all tests passed ==" || echo "== some tests FAILED =="
(( FAILED == 0 ))
