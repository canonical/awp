#!/bin/sh
# S7(c), review round 1 finding 17: a NON-generic derived PartialEq under an E1m, one crate each
# for an inline `mod` and with a generated DeepModel beside it.
. "$(dirname "$0")/lib.sh"
begin s7-e1m
crate nongeneric "$HERE/checks/s7-e1m-nongeneric.rs"; run nongeneric --only coma
crate with-model "$HERE/checks/s7-e1m-with-model.rs"; run with-model --only coma
cat "$OUT/s7-e1m/summary.txt"
