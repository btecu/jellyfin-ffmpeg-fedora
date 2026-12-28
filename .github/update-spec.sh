#!/bin/bash

# Updates jellyfin-ffmpeg.spec to an upstream release, eg. .github/update-spec.sh v8.1.4-1

set -euo pipefail

if [[ ! ${1:-} =~ ^v([0-9.]+)-([0-9]+)$ ]]; then
    echo >&2 "Expected an upstream tag like v8.1.4-1, got: ${1:-nothing}"
    exit 1
fi

version=${BASH_REMATCH[1]}
patchset=${BASH_REMATCH[2]}

cd "$(dirname "$0")/.."

# -i.bak works with both GNU and macOS sed
sed -i.bak \
    -e "s/^%global ffmpeg_version .*/%global ffmpeg_version $version/" \
    -e "s/^%global patchset_release .*/%global patchset_release $patchset/" \
    -e '/^%changelog$/r /dev/stdin' \
    jellyfin-ffmpeg.spec <<END
* $(LC_ALL=C date +'%a %b %d %Y') Bj Tecu - $version-$patchset
- Update to $version and patchset release $patchset
- https://github.com/jellyfin/jellyfin-ffmpeg/releases/tag/$1

END
rm jellyfin-ffmpeg.spec.bak
