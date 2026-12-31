#!/bin/sh
# P3 (dyn Fn and dyn FnOnce opaque, the person's decisions of 2026-12-31): positive, negative,
# contract and use-after-call tests, with their expected outcomes checked.
. "$(dirname "$0")/lib.sh"
begin s-dyn
crate pos "$HERE/checks/s-dyn-pos.rs"; run pos
crate neg "$HERE/checks/s-dyn-neg.rs"; run neg
crate once-pos "$HERE/checks/s-dynonce-pos.rs"; run once-pos
crate once-loop "$HERE/checks/s-dynonce-loop.rs"; run once-loop --only coma
crate once-neg "$HERE/checks/s-dynonce-neg.rs"; run once-neg
crate once-twice "$HERE/checks/s-dynonce-twice.rs"; run once-twice --only coma
crate val "$HERE/checks/s-dyn-val.rs"; run val
gotv=$(grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/s-dyn/val.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//')
[ "$gotv" = "vc_fn_false vc_fn_post vc_once_false vc_once_post" ] && echo "val failed-goals-as-expected" >> "$OUT/s-dyn/summary.txt" || echo "val UNEXPECTED failed goals: $gotv" >> "$OUT/s-dyn/summary.txt"
# with `&mut u32`, `apply_ok` cannot prove (a reborrow is passed) and `apply_ok_q` (quantified) must
want="vc_apply vc_apply_false vc_apply_ok vc_apply_post vc_apply_q_false vc_build_then_call"
for v in neg once-neg; do
  got=$(grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/s-dyn/$v.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//')
  [ "$got" = "$want" ] && echo "$v failed-goals-as-expected" >> "$OUT/s-dyn/summary.txt" || echo "$v UNEXPECTED failed goals: $got" >> "$OUT/s-dyn/summary.txt"
done
for v in pos once-pos once-loop; do
  grep -q "^$v rc=0 " "$OUT/s-dyn/summary.txt" && echo "$v rc0-as-expected" >> "$OUT/s-dyn/summary.txt" || echo "$v UNEXPECTED rc" >> "$OUT/s-dyn/summary.txt"
done
grep -h 'E0382' "$OUT/s-dyn/once-twice.log" | head -1 >> "$OUT/s-dyn/summary.txt" || true
f=$(find "$WORK/s-dyn/neg/verif" -name 'apply.coma' 2>/dev/null | head -1)
[ -n "$f" ] && cp "$f" "$OUT/s-dyn/neg-apply.coma"
cat "$OUT/s-dyn/summary.txt"
