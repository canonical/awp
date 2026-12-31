#!/bin/sh
# P6 (`match` on `char`, decision of 2026-12-31): positive, negative, encoding and unchanged tests.
. "$(dirname "$0")/lib.sh"
begin s-char
crate char "$HERE/checks/s-char.rs"; run char
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/s-char/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
[ "$(g char)" = "vc_default_claim vc_is_nl_claim vc_is_nl_wrong" ] && echo "char failed-goals-as-expected" >> "$OUT/s-char/summary.txt" || echo "char UNEXPECTED: $(g char)" >> "$OUT/s-char/summary.txt"
for f in is_nl eq_nl utf8; do c=$(find "$WORK/s-char/char/verif" -name "$f.coma" | head -1); [ -n "$c" ] && cp "$c" "$OUT/s-char/$f.coma"; done
for f in is_nl eq_nl; do echo "$f of_int-10=$(grep -c 'of_int 10' "$OUT/s-char/$f.coma" 2>/dev/null)" >> "$OUT/s-char/summary.txt"; done
echo "utf8 of_int-233=$(grep -c 'of_int 233' "$OUT/s-char/utf8.coma" 2>/dev/null) of_int-128512=$(grep -c 'of_int 128512' "$OUT/s-char/utf8.coma" 2>/dev/null)" >> "$OUT/s-char/summary.txt"
# unchanged: the range pattern with P6 (installed) and without it (a side build of P1-P5)
crate range "$HERE/checks/s-char-range.rs"; run range
WT=$WORK/creusot-nop6
if [ ! -x "$WT/target/release/creusot-rustc" ]; then
  git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
  git -C "$WORK/creusot" worktree prune
  git -C "$WORK/creusot" worktree add --detach "$WT" d58c6ef13673db600733aa44a0baf1eb4af5b9e9 > "$OUT/s-char/nop6-build.log" 2>&1
  git -C "$WT" apply "$HERE"/patches/0001-*.patch "$HERE"/patches/0002-*.patch "$HERE"/patches/0003-*.patch "$HERE"/patches/0004-*.patch "$HERE"/patches/0005-*.patch
  (cd "$WT" && cargo build --release -p creusot-rustc) >> "$OUT/s-char/nop6-build.log" 2>&1
fi
crate range-nop6 "$HERE/checks/s-char-range.rs"; run range-nop6 --creusot-rustc "$WT/target/release/creusot-rustc"
[ "$(g range)" = "vc_lower_claim" ] && [ "$(g range-nop6)" = "vc_lower_claim" ] && echo "range same-with-and-without-P6" >> "$OUT/s-char/summary.txt" || echo "range UNEXPECTED: with=$(g range) without=$(g range-nop6)" >> "$OUT/s-char/summary.txt"
cat "$OUT/s-char/summary.txt"
