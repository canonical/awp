#!/bin/sh
# P4 (decision (b') of 2026-12-31): under an E1m, a derived comparison with no DeepModel no
# longer ends the run as an ICE (generic and non-generic); outside `#[trusted]` it still errors.
. "$(dirname "$0")/lib.sh"
begin s7-p4
crate generic "$HERE/checks/s7-e1m-generic.rs"; run generic --only coma
crate nongeneric "$HERE/checks/s7-e1m-nongeneric.rs"; run nongeneric --only coma
crate untrusted "$HERE/checks/s7-untrusted.rs"; run untrusted --only coma
for v in generic nongeneric untrusted; do
  printf '%s errors=%s ice-lines=%s\n' "$v" "$(grep -c '^error' "$OUT/s7-p4/$v.log" || true)" "$(grep -c 'internal compiler error\|panicked' "$OUT/s7-p4/$v.log" || true)" >> "$OUT/s7-p4/summary.txt"
done
cat "$OUT/s7-p4/summary.txt"
