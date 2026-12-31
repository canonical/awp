#!/bin/sh
# Review 2, N1: keep the `.coma` files of the last S1 run (3) (batch25's diagnostic variant, in
# $WORK/s1-run3/verif) that show whether the closures of `group_cmd_specs_per_runas` (function 7),
# `peeking_take_while` (function 6) and `specify_host_user_runas` (find_item's calls inside a
# closure) were translated; and the list of every closure module of `src/sudoers`.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
V=$WORK/s1-run3/verif/sudo_rs_rlib
mkdir -p "$OUT/coma-n1"; S=$OUT/coma-n1/summary.txt; : > "$S"
for f in group_cmd_specs_per_runas peeking_take_while find_item get_aliases; do
  c=$(find "$V" -name "$f.coma" | head -1); [ -n "$c" ] && cp "$c" "$OUT/coma-n1/$f.coma"
  echo "$f coma=$([ -n "$c" ] && echo "$c" | sed "s|$V/||" || echo none)" >> "$S"
done
find "$V" -name '*.coma' | sed "s|$V/||" | sort > "$OUT/coma-n1/all-coma.txt"
grep -i 'closure\|specify\|impl_Sudoers' "$OUT/coma-n1/all-coma.txt" > "$OUT/coma-n1/closure-and-specify.txt" || true
for c in $(grep -i 'specify' "$OUT/coma-n1/all-coma.txt"); do cp "$V/$c" "$OUT/coma-n1/$(echo "$c" | tr '/' '_')"; done
echo "all=$(wc -l < "$OUT/coma-n1/all-coma.txt") closure-or-specify=$(wc -l < "$OUT/coma-n1/closure-and-specify.txt")" >> "$S"
cat "$S"
