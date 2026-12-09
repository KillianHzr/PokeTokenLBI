#!/bin/bash
# Publishes this commit as the next version of Tokedex, a GitHub release: the universal app with that version baked in,
# signed with the release certificate, packed as Tokedex.zip, with notes made of the What's New entries the previous
# release did not have. Installed apps offer it at their next check and install it in one press. Does nothing when this
# commit already has its release.
# .github/workflows/release.yml runs it on every push to main, CODESIGN_IDENTITY="Tokedex Releases" and GH_TOKEN set.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${CODESIGN_IDENTITY:?the identity to sign with: CODESIGN_IDENTITY=\"Tokedex Releases\"}"
APP="build/Tokedex.app"
ARCHIVE="build/Tokedex.zip"
CHANGELOG="Sources/Tokedex/Core/Changelog.swift"
VERSION_TAG='^v[0-9]+\.[0-9]+\.[0-9]+$'

fail() {
    echo "✗ $1" >&2
    exit 1
}

if RELEASED="$(git tag --points-at HEAD | grep -E "$VERSION_TAG" | head -1)" && [[ -n "$RELEASED" ]]; then
    echo "$RELEASED is already this commit's release."
    exit 0
fi
VERSION="$(./scripts/next-version.sh)"
echo "==> Tokedex $VERSION"

# What the previous release had: its tag when it carries the What's New page, else the commit main was at before this
# push (PTB_PREVIOUS_COMMIT, the push's "before"; the first release, whose older tags come from the project this one
# came from), else this commit's first parent.
PREVIOUS="$(git tag --list 'v*' --merged HEAD | grep -E "$VERSION_TAG" | sort -t. -k1,1n -k2,2n -k3,3n | tail -1 || true)"
for candidate in "$PREVIOUS" "${PTB_PREVIOUS_COMMIT:-}" "HEAD^1"; do
    if [[ -n "$candidate" ]] && git cat-file -e "$candidate:$CHANGELOG" 2>/dev/null; then PREVIOUS="$candidate"; break; fi
done
mkdir -p build
git show "$PREVIOUS:$CHANGELOG" | grep -oE '"[0-9]{4}-[0-9]{2}-[0-9]{2}-[a-z0-9-]+"' | tr -d '"' | sort -u \
    > build/previous-ids.txt || fail "no What's New in $PREVIOUS"
echo "   notes: the entries since $PREVIOUS ($(wc -l < build/previous-ids.txt | tr -d ' ') entries there)"

PTB_VERSION="$VERSION" PTB_REQUIRE_STABLE_SIGN=1 PTB_NO_INSTALL=1 ./scripts/build-app.sh

# Signed with anything else, every player would have to allow the app again, and the in-app update would refuse it.
codesign -d -r- "$APP" 2>&1 | grep -q 'certificate leaf' || fail "not signed with a certificate: CODESIGN_IDENTITY=\"Tokedex Releases\""
codesign --verify --deep --strict "$APP" || fail "the signature does not hold"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")" == "$VERSION" ]] \
    || fail "the app is not version $VERSION"
lipo "$APP/Contents/MacOS/Tokedex" -verify_arch arm64 x86_64 || fail "not built for both Apple silicon and Intel"

rm -f "$ARCHIVE"
ditto -c -k --keepParent "$APP" "$ARCHIVE"
"$APP/Contents/MacOS/Tokedex" --release-notes build/previous-ids.txt > build/notes.md
cat build/notes.md
gh release create "v$VERSION" "$ARCHIVE" --title "Tokedex $VERSION" --notes-file build/notes.md \
    --target "$(git rev-parse HEAD)" --latest
