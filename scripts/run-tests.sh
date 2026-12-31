#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
BIN="$(mktemp -d "${TMPDIR:-/tmp}/key-overrides-test.XXXXXX")"
trap 'rm -rf "$BIN"' EXIT

swiftc -swift-version 6 -Onone KeyOverrides/Model/*.swift Helper/HelperMailbox.swift Tests/key-remap-test.swift \
    -o "$BIN/key-remap-test"
"$BIN/key-remap-test"
