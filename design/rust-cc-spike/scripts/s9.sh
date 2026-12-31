#!/bin/sh
# S9 (informative, not an exit criterion): a no_std crate.
. "$(dirname "$0")/lib.sh"
begin s9
crate nostd "$HERE/checks/s9.rs"; run nostd
cat "$OUT/s9/summary.txt"
