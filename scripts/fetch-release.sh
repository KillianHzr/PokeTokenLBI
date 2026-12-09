#!/bin/bash
# Fetches the latest published Tokedex release into FOLDER and checks it the way the in-app update does
# (Sources/Tokedex/Core/Installer.swift): the archive's SHA-256 against the digest GitHub gives for it, then the bundle
# identifier, the version and the signature. Prints the checked app's path; nothing outside FOLDER is touched.
# build-app.sh runs it when an app from before published releases updates through its copy of the sources.
#
#   ./scripts/fetch-release.sh <folder>
#   PTB_RELEASE_FEED=<dir>   a folder that plays GitHub (release.json and Tokedex.zip), to rehearse or test
set -euo pipefail

FOLDER="${1:?usage: fetch-release.sh <folder>}"
REPOSITORY="KillianHzr/Tokedex"
IDENTIFIER="io.github.killianhzr.tokedex"
ARCHIVE_NAME="Tokedex.zip"

fail() {
    echo "   ✗ release: $1" >&2
    exit 1
}

rm -rf "$FOLDER"
mkdir -p "$FOLDER"
ANSWER="$FOLDER/release.json"
if [[ -n "${PTB_RELEASE_FEED:-}" ]]; then
    cp "$PTB_RELEASE_FEED/release.json" "$ANSWER" || fail "no release.json in $PTB_RELEASE_FEED"
else
    curl -fsSL --max-time 30 -H "Accept: application/vnd.github+json" -H "User-Agent: Tokedex" \
        "https://api.github.com/repos/$REPOSITORY/releases/latest" -o "$ANSWER" || fail "GitHub did not answer"
fi

# The tag, the archive's digest and its address, read with the JavaScript every Mac has.
FIELDS="$(osascript -l JavaScript -e '
function run(argv) {
    const text = $.NSString.stringWithContentsOfFileEncodingError(argv[0], $.NSUTF8StringEncoding, null);
    if (!text) return "";
    let answer;
    try { answer = JSON.parse(text.js); } catch (e) { return ""; }
    const asset = (answer.assets || []).find(a => a.name === argv[1]);
    if (!asset || !asset.digest || !answer.tag_name) return "";
    return [answer.tag_name, asset.digest, asset.browser_download_url].join(" ");
}' "$ANSWER" "$ARCHIVE_NAME" 2>/dev/null)" || fail "the answer could not be read"
read -r TAG DIGEST URL <<<"$FIELDS" || true
[[ "${TAG:-}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "no plain version in the latest release (${TAG:-none})"
VERSION="${TAG#v}"
DIGEST="$(echo "${DIGEST:-}" | tr 'A-F' 'a-f')"
[[ "$DIGEST" =~ ^sha256:[0-9a-f]{64}$ ]] || fail "$TAG has no $ARCHIVE_NAME with a SHA-256 digest"

ARCHIVE="$FOLDER/$ARCHIVE_NAME"
if [[ -n "${PTB_RELEASE_FEED:-}" ]]; then
    cp "$PTB_RELEASE_FEED/$ARCHIVE_NAME" "$ARCHIVE" || fail "no $ARCHIVE_NAME in $PTB_RELEASE_FEED"
else
    [[ "${URL:-}" == https://github.com/* ]] || fail "$ARCHIVE_NAME is not on github.com (${URL:-none})"
    curl -fsSL --max-time 600 "$URL" -o "$ARCHIVE" || fail "the download of $TAG failed"
fi
[[ "$(shasum -a 256 "$ARCHIVE" | cut -d' ' -f1)" == "${DIGEST#sha256:}" ]] || fail "$ARCHIVE_NAME is not the file GitHub told of"

ditto -x -k "$ARCHIVE" "$FOLDER/opened" || fail "$ARCHIVE_NAME does not open"
APP="$FOLDER/opened/Tokedex.app"
INFO="$APP/Contents/Info.plist"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$INFO" 2>/dev/null)" == "$IDENTIFIER" ]] \
    || fail "$ARCHIVE_NAME does not hold Tokedex"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$INFO" 2>/dev/null)" == "$VERSION" ]] \
    || fail "$ARCHIVE_NAME does not hold version $VERSION"
codesign --verify --deep --strict "$APP" 2>/dev/null || fail "Tokedex $VERSION is not signed, or was changed since"

echo "$APP"
