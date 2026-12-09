#!/bin/bash
# The version the next published release takes: the latest vMAJOR.MINOR.PATCH tag plus one in the last place. Never
# at or below the version scripts/build-app.sh gives a local build (2.5.6, the last one before releases were
# published): every build of the sources made so far is older than the first release, and is offered it.
# release.yml runs it through publish-release.sh: every push to main is the next patch.
set -euo pipefail
cd "$(dirname "$0")/.."

FLOOR="$(sed -nE 's/^VERSION="\$\{PTB_VERSION:-([0-9]+\.[0-9]+\.[0-9]+)\}"$/\1/p' scripts/build-app.sh)"
[[ -n "$FLOOR" ]] || { echo "next-version.sh: no VERSION=\"\${PTB_VERSION:-x.y.z}\" in scripts/build-app.sh" >&2; exit 1; }
LATEST="$( { git tag --list 'v*' | sed -nE 's/^v([0-9]+\.[0-9]+\.[0-9]+)$/\1/p'; echo "$FLOOR"; } \
    | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)"
IFS=. read -r MAJOR MINOR PATCH <<<"$LATEST"
echo "$MAJOR.$MINOR.$((10#$PATCH + 1))"
