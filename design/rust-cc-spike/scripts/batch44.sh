#!/bin/sh
# One spike job (patch P16, implementation review 1's minors): setup.sh as batch40 (the patch unchanged);
# s-static.sh with m1's control T5c, m3's N4d (at the pin and on the c11fix build) and K5b, m6's
# split R10 and the N6/N6e assertions and controls, n5's X1 on sudo-rs's own code, n6's goal names;
# S1 run (3) in the modes p16 and p16-diag with m4's K3 check and m5's K2 check (now in every mode).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HOME/.cargo/env"
mkdir -p "$OUT"; : > "$OUT/batch44.txt"
rc=0; sh "$HERE/setup.sh" || rc=$?
echo "setup.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch44.txt"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$HERE/../rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/batch44.build-rust-erase.log" 2>&1
rc=0; sh "$HERE/s-static.sh" > "$OUT/batch44.s-static.sh.out" 2>&1 || rc=$?
echo "s-static.sh rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch44.txt"
for m in p16 p16-diag; do
  rc=0; sh "$HERE/s1-run3.sh" $m > "$OUT/batch44.s1-run3.sh.$m.out" 2>&1 || rc=$?
  echo "s1-run3.sh $m rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch44.txt"
done
cat "$OUT/batch44.txt"
