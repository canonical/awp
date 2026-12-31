#!/bin/sh
# One spike job: stage 1 (spec creusot-opaque-iterator-spec-6.md, P7 and P8) and P14: setup.sh
# with P1-P8 and P14, the P1-P6 side build, the stage-1 tests (s-iter), P14's tests (s-const), the
# unchanged checks U2 (s-dyn, s-char, s-str, s-deref, s7-p4), S1 run (3) with the stage-1 E1 list.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch21.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch21.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch21.build-rust-erase.log" 2>&1
for s in side-p1p6.sh s-iter.sh s-const.sh s-dyn.sh s-char.sh s-str.sh s-deref.sh s7-p4.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch21.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch21.txt"
done
rc=0; sh "$HERE/s1-run3.sh" stage1 > "$OUT/batch21.s1-run3.sh.out" 2>&1 || rc=$?
echo "s1-run3.sh stage1 rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch21.txt"
cat "$OUT/batch21.txt"
