#!/bin/sh
# S4: `x@` in an attribute needs no trait in scope (E7).
. "$(dirname "$0")/lib.sh"
begin s4
crate model "$HERE/checks/s4.rs"; run model
cat "$OUT/s4/summary.txt"
