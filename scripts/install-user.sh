#!/bin/bash
# Install or update Key Overrides into ~/Applications, for a Mac where /Applications is managed.
# Usage: ./scripts/install-user.sh [tag]
# Or without a checkout:
#   gh api repos/okbytes/key-overrides/contents/scripts/install-user.sh \
#     -H "Accept: application/vnd.github.raw" | bash -s [tag]
set -euo pipefail

export APPLICATIONS_DIR="$HOME/Applications"
if [ -n "${BASH_SOURCE[0]:-}" ]; then
    exec "$(dirname "${BASH_SOURCE[0]}")/install.sh" "$@"
fi
gh api "repos/okbytes/key-overrides/contents/scripts/install.sh" \
    -H "Accept: application/vnd.github.raw" | bash -s -- "$@"
