#!/bin/sh
# One spike job (patch P16, implementation review 1): setup.sh as batch40 (the patch unchanged);
# s-static.sh again, after batch44: a sub-goal count by the one-level split (a failing call
# precondition splits into the logging branches), and `std::println!` in the sudo-rs unit test
# (sudo-rs forbids the bare `println!`).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch45.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch45.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch45.build-rust-erase.log" 2>&1
rc=0; sh "$HERE/s-static.sh" > "$OUT/batch45.s-static.sh.out" 2>&1 || rc=$?
echo "s-static.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch45.txt"
cat "$OUT/batch45.txt"
