#!/usr/bin/env bash
# Copies the files the SDK build needs into vendor/ (sdkcraft builds in a
# container that only sees this directory): awp's carried Creusot patches
# from the Rust template, exactly as a generated project gets them, and this
# SDK's committed list of creusot-std's trusted items with the script that
# regenerates it, and the licence of CVC4 (a bare binary). Run by `make sdk-creusot` and by CI; vendor/ is not
# committed.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
TOOLS=$HERE/../../templates/rust/tools
rm -rf "$HERE/vendor"
mkdir -p "$HERE/vendor"
cp -a "$TOOLS/creusot-patches" "$HERE/vendor/"
cp "$HERE/creusot-std-trusted.tsv" "$HERE/trusted-list.sh" "$HERE/vendor/"
cp -a "$HERE/licenses" "$HERE/vendor/"
find "$HERE/vendor" -name '*~' -delete
echo "vendor/ ready: creusot-patches/ from templates/rust/tools, creusot-std-trusted.tsv, trusted-list.sh, licenses/"
