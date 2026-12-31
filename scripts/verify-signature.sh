#!/bin/bash
# Assert a Release-built app and its helper are Developer ID-signed and notarizable.
# Usage: ./scripts/verify-signature.sh <path-to-.app>
set -uo pipefail

APP="${1:?usage: verify-signature.sh <path-to-.app>}"
NAME="$(basename "$APP" .app)"
EXPECTED_TEAM_ID="${EXPECTED_TEAM_ID:-P4RDBS9676}"
EXPECTED_BUNDLE_ID="${EXPECTED_BUNDLE_ID:-com.okbytes.key-overrides}"
HELPER_LABEL="$EXPECTED_BUNDLE_ID.helper"
STATUS=0

fail() {
    echo "✗ $1" >&2
    STATUS=1
}

# Each side's XPC check matches the other's identifier and team, so both are asserted here.
check_binary() {
    local bin="$1" identifier="$2" name info requirement
    name="$(basename "$bin")"
    requirement="anchor apple generic and identifier \"$identifier\" and certificate 1[field.1.2.840.113635.100.6.2.6] and certificate leaf[field.1.2.840.113635.100.6.1.13] and certificate leaf[subject.OU] = \"$EXPECTED_TEAM_ID\""
    codesign --verify --strict -R="$requirement" "$bin" ||
        fail "$name: Developer ID signature, identifier ($identifier) or team ($EXPECTED_TEAM_ID) is wrong"
    info="$(codesign -dv --verbose=2 "$bin" 2>&1)"
    [[ "$info" =~ flags=0x[0-9a-f]+\([^\)]*runtime ]] || fail "$name: hardened runtime not enabled"
    [[ "$info" =~ Timestamp= ]] || fail "$name: secure timestamp missing"
    codesign -d --entitlements - --xml "$bin" 2>/dev/null | grep -q get-task-allow &&
        fail "$name: get-task-allow is present (notarization requires it absent)"
}

check_binary "$APP" "$EXPECTED_BUNDLE_ID"
check_binary "$APP/Contents/Helpers/KeyOverridesHelper" "$HELPER_LABEL"
codesign --verify --deep --strict "$APP" || fail "$NAME.app: the seal does not verify"

[ "$(plutil -extract Label raw "$APP/Contents/Library/LaunchDaemons/$HELPER_LABEL.plist" 2>/dev/null)" = "$HELPER_LABEL" ] ||
    fail "$NAME.app: the helper's LaunchDaemon plist is missing or mislabeled"

if [ "$STATUS" -eq 0 ]; then
    echo "✓ $NAME.app and its helper are notarizable"
fi
exit "$STATUS"
