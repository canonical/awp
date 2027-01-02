#!/bin/sh
# P14 (trusted constants are opaque, the person's decision of 2026-12-31): positive, negative and
# unchanged tests (`checks/s-const-p14.rs`), the reproducer alone (`checks/s-const-opaque-e1m.rs`),
# and the untrusted reproducer (`checks/s-const-opaque.rs`), which keeps its transparency error.
. "$(dirname "$0")/lib.sh"
begin s-const
S=$OUT/s-const/summary.txt
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/s-const/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
unbound() { grep -rc 'ERROR_UNBOUND' "$WORK/s-const/$1/verif" 2>/dev/null | awk -F: '{n+=$2} END {print n+0}'; }
crate p14 "$HERE/checks/s-const-p14.rs"; run p14
[ "$(g p14)" = "vc_item vc_zero_field vc_zero_u32" ] && echo "p14 failed-goals-as-expected" >> "$S" || echo "p14 UNEXPECTED: failed=[$(g p14)]" >> "$S"
echo "p14 unbound=$(unbound p14) syntax-error=$(grep -c 'syntax error' "$OUT/s-const/p14.log")" >> "$S"
for f in root w one zero_u32; do c=$(find "$WORK/s-const/p14/verif" -name "$f.coma" | head -1); [ -n "$c" ] && cp "$c" "$OUT/s-const/p14.$f.coma"; done
echo "p14 set_ROOT=$(grep -c 'set_ROOT' "$OUT/s-const/p14.root.coma" 2>/dev/null) set_W=$(grep -c 'let set_W' "$OUT/s-const/p14.w.coma" 2>/dev/null) zero-defined=$(grep -c 'const_ZERO_U32 *: *UInt32.t *=' "$OUT/s-const/p14.zero_u32.coma" 2>/dev/null)" >> "$S"
crate repro-e1m "$HERE/checks/s-const-opaque-e1m.rs"; run repro-e1m
echo "repro-e1m unbound=$(unbound repro-e1m) syntax-error=$(grep -c 'syntax error' "$OUT/s-const/repro-e1m.log") failed=[$(g repro-e1m)]" >> "$S"
crate repro-untrusted "$HERE/checks/s-const-opaque.rs"; run repro-untrusted --only coma
echo "repro-untrusted transparency-error=$(grep -c 'Cannot make .* transparent' "$OUT/s-const/repro-untrusted.log")" >> "$S"
# without P14 (the P1-P6 side build of side-p1p6.sh): the same crate, for comparison
if [ -x "$WORK/creusot-p1p6/target/release/creusot-rustc" ]; then
  crate p14-without "$HERE/checks/s-const-p14.rs"; run p14-without --creusot-rustc "$WORK/creusot-p1p6/target/release/creusot-rustc"
  echo "p14-without unbound=$(unbound p14-without) syntax-error=$(grep -c 'syntax error' "$OUT/s-const/p14-without.log") failed=[$(g p14-without)]" >> "$S"
fi
cat "$S"
