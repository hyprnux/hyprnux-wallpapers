#!/bin/bash
# Writes the thumbnails of the wallpapers that follow the sun, the time of day
# and the calendar (collections/hyprnux/hyprnux-globe.heic,
# hyprnux-futur-town.heic and hyprnux-temple-forest.heif: their first, or
# primary, picture), or tests tools/heifpack.py, in a throwaway container
# built from tools/Dockerfile. The container reads the HEIF files read-only,
# has no network, and writes only into the empty folder it is given.
#
#   tools/run.sh test
#   tools/run.sh thumbs <empty folder>
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE=hyprnux-wallpapers-heifpack
usage() { sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2; exit 2; }

docker build -q -t "$IMAGE" "$HERE" >/dev/null
run() {
    docker run --rm --network none --user "$(id -u):$(id -g)" \
        -v "$HERE:/tools:ro" -v "$HERE/../tests/heif-probe.pl:/heif-probe.pl:ro" "$@"
}

case ${1:-} in
test)
    [[ $# == 1 ]] || usage
    run "$IMAGE" python -I /tools/test_heifpack.py /tools/heifpack.py /heif-probe.pl /tmp/heifpack-test
    ;;
thumbs)
    [[ $# == 2 ]] || usage
    out=$(cd "$2" && pwd)
    [[ -z $(ls -A "$out") ]] || { echo "not empty: $out" >&2; exit 1; }
    run -v "$HERE/../collections/hyprnux:/in:ro" -v "$out:/out" -w /out "$IMAGE" bash -c '
        set -euo pipefail
        python -I /tools/heifpack.py preview /in/hyprnux-globe.heic 0 hyprnux-globe.jpg 1920x1080
        python -I /tools/heifpack.py preview /in/hyprnux-futur-town.heic 0 hyprnux-futur-town.jpg 1584x672
        python -I /tools/heifpack.py preview /in/hyprnux-temple-forest.heif primary hyprnux-temple-forest.jpg 1376x768
        sha256sum -- *'
    ;;
*) usage ;;
esac
