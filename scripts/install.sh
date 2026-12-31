#!/bin/bash
# Install or update Key Overrides into /Applications from GitHub Releases.
# Usage: ./scripts/install.sh [tag]
# Or without a checkout:
#   gh api repos/okbytes/key-overrides/contents/scripts/install.sh \
#     -H "Accept: application/vnd.github.raw" | bash -s [tag]
set -euo pipefail

REPO="okbytes/key-overrides"
APP_NAME="Key Overrides.app"
# install-user.sh sets APPLICATIONS_DIR to ~/Applications. A copy already there is updated in place.
if [ -z "${APPLICATIONS_DIR:-}" ]; then
    APPLICATIONS_DIR="/Applications"
    if [ ! -e "/Applications/$APP_NAME" ] && [ -e "$HOME/Applications/$APP_NAME" ]; then
        APPLICATIONS_DIR="$HOME/Applications"
    fi
fi
DEST="$APPLICATIONS_DIR/$APP_NAME"
BUNDLE_ID="com.okbytes.key-overrides"
EXPECTED_TEAM_ID="P4RDBS9676"
DEV_ID_REQUIREMENT="anchor apple generic and identifier \"$BUNDLE_ID\" and certificate 1[field.1.2.840.113635.100.6.2.6] and certificate leaf[field.1.2.840.113635.100.6.1.13] and certificate leaf[subject.OU] = \"$EXPECTED_TEAM_ID\""

WORK_DIR=""
STAGING_DIR=""

cleanup() {
    if [ -n "$WORK_DIR" ]; then rm -rf "$WORK_DIR"; fi
    if [ -n "$STAGING_DIR" ]; then rm -rf "$STAGING_DIR"; fi
}
trap cleanup EXIT

fail() {
    echo "✗ $1" >&2
    exit 1
}

bundle_id() {
    [ -f "$1/Contents/Info.plist" ] || return 0
    /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$1/Contents/Info.plist" 2>/dev/null || true
}

main() {
    command -v gh >/dev/null || fail "Install the GitHub CLI (brew install gh), then run: gh auth login"
    mkdir -p "$APPLICATIONS_DIR"
    [ -w "$APPLICATIONS_DIR" ] ||
        fail "Can't write to $APPLICATIONS_DIR. Use install-user.sh to install into ~/Applications."

    local app plist version tag
    tag="${1:-$(gh release view --repo "$REPO" --json tagName -q .tagName)}"
    if [ "$(plutil -extract CFBundleShortVersionString raw "$DEST/Contents/Info.plist" 2>/dev/null)" = "${tag#v}" ] &&
        codesign --verify --deep --strict -R="$DEV_ID_REQUIREMENT" "$DEST" 2>/dev/null; then
        echo "✓ Key Overrides ${tag#v} is already installed"
        return
    fi

    WORK_DIR="$(mktemp -d)"

    echo "▸ Downloading Key Overrides ${tag}…"
    gh release download "$tag" --repo "$REPO" --pattern 'KeyOverrides-*.zip' --dir "$WORK_DIR"
    ditto -x -k "$WORK_DIR"/KeyOverrides-*.zip "$WORK_DIR"
    app="$WORK_DIR/$APP_NAME"
    [ -d "$app" ] || fail "Archive is missing $APP_NAME."

    codesign --verify --deep --strict -R="$DEV_ID_REQUIREMENT" "$app" ||
        fail "The download is not signed by the expected Developer ID team ($EXPECTED_TEAM_ID)."
    spctl --assess --type execute "$app" || fail "The download is not a notarized build."
    plist="$app/Contents/Info.plist"
    if [ "$(bundle_id "$app")" != "$BUNDLE_ID" ] ||
        [ ! -x "$app/Contents/MacOS/Key Overrides" ]; then
        fail "The download is missing the expected Key Overrides app."
    fi
    version="$(plutil -extract CFBundleShortVersionString raw "$plist")"

    if pgrep -qf "$DEST/Contents/MacOS/"; then
        echo "▸ Quitting running copy…"
        osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
        for _ in $(seq 1 100); do
            pgrep -qf "$DEST/Contents/MacOS/" || break
            sleep 0.1
        done
        pgrep -qf "$DEST/Contents/MacOS/" && fail "Key Overrides did not quit. Quit it from the menu bar and retry."
    fi

    echo "▸ Installing $DEST"
    STAGING_DIR="$(mktemp -d "$APPLICATIONS_DIR/.key-overrides.XXXXXX")"
    ditto "$app" "$STAGING_DIR/$APP_NAME"
    codesign --verify --deep --strict -R="$DEV_ID_REQUIREMENT" "$STAGING_DIR/$APP_NAME" ||
        fail "Staged app failed signature verification."
    rm -rf "$DEST"
    mv "$STAGING_DIR/$APP_NAME" "$DEST"
    rmdir "$STAGING_DIR" 2>/dev/null || true
    STAGING_DIR=""

    open "$DEST"
    echo "✓ Key Overrides $version is running"
}

# Keep stdin clear when piped from `gh api | bash`.
main "$@" </dev/null
