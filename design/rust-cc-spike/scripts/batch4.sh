#!/bin/sh
# One spike job, after setup.sh installed the new pin (d58c6ef13 + P1 + P2): the pin's proof,
# then every check that does not need sudo-rs annotated, again on the new SDK.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; : > "$OUT/batch4.txt"
for s in pin-proof.sh s-os.sh s1-repro.sh s1c.sh s1c-noq.sh s1-run3.sh s2.sh s3.sh s4.sh s6.sh s7.sh s9.sh s10.sh s11.sh; do
  rc=0; sh "$HERE/$s" > "$OUT/batch4.$s.out" 2>&1 || rc=$?
  echo "$s rc=$rc $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$OUT/batch4.txt"
done
cat "$OUT/batch4.txt"
