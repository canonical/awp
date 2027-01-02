#!/bin/sh
# Copy one generated module of the last S1 run (3) into the evidence (the .coma syntax error).
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
mkdir -p "$OUT/coma-error"
f=$WORK/s1-run3/verif/sudo_rs_rlib/sudoers/entry/root_runas.coma
cp "$f" "$OUT/coma-error/root_runas.coma" 2>&1
sed -n 60,90p "$f" > "$OUT/coma-error/root_runas-60-90.txt" 2>&1
cp "$WORK/s1-run3/src/sudoers/entry/root_runas.rs" "$OUT/coma-error/root_runas.rs" 2>/dev/null || true
ls -la "$WORK/s1-run3/verif/sudo_rs_rlib/sudoers/entry/" > "$OUT/coma-error/ls.txt" 2>&1
echo done
