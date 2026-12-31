#!/bin/sh
# P4 (decision (b') of 2026-12-31): under an E1m, a derived comparison with no DeepModel no
# longer ends the run as an ICE (generic and non-generic); outside `#[trusted]` it still errors.
. "$(dirname "$0")/lib.sh"
begin s7-p4
crate generic "$HERE/checks/s7-e1m-generic.rs"; run generic --only coma
crate nongeneric "$HERE/checks/s7-e1m-nongeneric.rs"; run nongeneric --only coma
crate untrusted "$HERE/checks/s7-untrusted.rs"; run untrusted --only coma
crate caller "$HERE/checks/s7-p4-caller.rs"; run caller
crate nomodel "$HERE/checks/s7-p4-nomodel.rs"; run nomodel --only coma
crate clamp "$HERE/checks/s7-p4-clamp.rs"; run clamp --only coma
grep -q 'Failed to normalize inherited contract' "$OUT/s7-p4/clamp.log" && echo "clamp delayed-bug-kept-as-expected" >> "$OUT/s7-p4/summary.txt" || echo "clamp UNEXPECTED: no delayed bug" >> "$OUT/s7-p4/summary.txt"
got=$(grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/s7-p4/caller.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//')
[ "$got" = "vc_f_false vc_f_true" ] && echo "caller failed-goals-as-expected" >> "$OUT/s7-p4/summary.txt" || echo "caller UNEXPECTED failed goals: $got" >> "$OUT/s7-p4/summary.txt"
grep -q 'E0277' "$OUT/s7-p4/nomodel.log" && echo "nomodel E0277-as-expected" >> "$OUT/s7-p4/summary.txt" || echo "nomodel UNEXPECTED: no E0277" >> "$OUT/s7-p4/summary.txt"
for v in generic nongeneric untrusted; do
  printf '%s errors=%s ice-lines=%s\n' "$v" "$(grep -c '^error' "$OUT/s7-p4/$v.log" || true)" "$(grep -c 'internal compiler error\|panicked' "$OUT/s7-p4/$v.log" || true)" >> "$OUT/s7-p4/summary.txt"
done
cat "$OUT/s7-p4/summary.txt"
