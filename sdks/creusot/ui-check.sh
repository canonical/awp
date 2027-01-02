#!/usr/bin/env bash
# Runs Creusot's own `ui` suite (translation against the golden .coma and
# .stderr files, built debug with its assertions on) on the tree the creusot
# SDK builds: Creusot at the pin with awp's patches. The tests that fail must
# be exactly those of tests/ui-expected.txt; any other difference is a change
# of behaviour the patches' review has not seen, and fails this check.
#   ui-check.sh [<work dir>]     (needs git, rustup and a C toolchain)
# Writes <work dir>/ui-suite.log (with its time) and prints PASS or FAIL.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
COMMIT=d58c6ef13673db600733aa44a0baf1eb4af5b9e9
W=${1:-$(mktemp -d)}
mkdir -p "$W"
LOG="$W/ui-suite.log"
if [ ! -d "$W/creusot/.git" ]; then
    git clone --quiet https://github.com/creusot-rs/creusot.git "$W/creusot"
fi
git -C "$W/creusot" fetch --quiet origin "$COMMIT"
git -C "$W/creusot" checkout --quiet --force "$COMMIT"
git -C "$W/creusot" clean -fdq
CREUSOT_SRC="$W/creusot" "$HERE/../../templates/rust/tools/creusot-patches/apply.sh" > "$W/apply.log" 2>&1 \
    || { cat "$W/apply.log"; echo "FAIL: the patches do not apply"; exit 1; }
nightly=$(sed -n 's/^channel = "\(.*\)"$/\1/p' "$W/creusot/rust-toolchain")
rustup toolchain install "$nightly" --profile minimal -c rustfmt -c rustc-dev -c llvm-tools -c rust-src >/dev/null
start=$SECONDS
rc=0
(cd "$W/creusot" && cargo test --test ui -- --quiet) > "$LOG" 2>&1 || rc=$?
echo "ui suite: exit $rc, $((SECONDS - start)) s" >> "$LOG"
# The suite colours its output: read a copy without the escape sequences.
sed 's/\x1b\[[0-9;]*[A-Za-z]//g' "$LOG" > "$W/ui-suite.txt"
grep -ao '^tests/[^ ]*\.rs: failure$' "$W/ui-suite.txt" | sed 's/: failure$//' | LC_ALL=C sort -u > "$W/ui-failed.txt" || true
grep -v '^#' "$HERE/tests/ui-expected.txt" | cut -f1 | LC_ALL=C sort -u > "$W/ui-expected.txt"
if ! grep -qx 'Translating creusot-std\.\.\. ok' "$W/ui-suite.txt"; then
    echo "FAIL: creusot-std's translation differs from its goldens (see $LOG)"; exit 1
fi
if cmp -s "$W/ui-failed.txt" "$W/ui-expected.txt"; then
    echo "PASS: the ui suite differs exactly in the $(wc -l < "$W/ui-expected.txt") expected tests ($((SECONDS - start)) s)"
else
    echo "FAIL: the ui suite's differences are not the expected ones:"
    diff "$W/ui-expected.txt" "$W/ui-failed.txt" || true
    exit 1
fi
