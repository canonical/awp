#!/bin/sh
# S8 (part): every .rs file of sudo-rs parses with syn 2.0.119 (`awp-rust-erase parse`).
. "$(dirname "$0")/lib.sh"
begin s8
ERASE=$WORK/rust-erase/target/release/awp-rust-erase
[ -x "$ERASE" ] || { echo "run s1c.sh first (it builds awp-rust-erase)" >> "$OUT/s8/summary.txt"; exit 1; }
(cd "$WORK/sudo-rs" && git rev-parse HEAD && git ls-files '*.rs' | sort) > "$OUT/s8/files.txt"
rc=0; (cd "$WORK/sudo-rs" && "$ERASE" parse $(git ls-files '*.rs')) > "$OUT/s8/parse.txt" 2>&1 || rc=$?
echo "parse rc=$rc $(tail -1 "$OUT/s8/parse.txt")" >> "$OUT/s8/summary.txt"
cat "$OUT/s8/summary.txt"
