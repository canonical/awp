#!/bin/sh
# S7: `#[trusted]` (its contract, check(terminates) callers, requires(false)), a trusted impl
# method's `__refines`, `requires(false)` on a trait method (b), and an E1m on an inline `mod`
# and on a `mod m;` (c).
. "$(dirname "$0")/lib.sh"
begin s7
crate refused "$HERE/checks/s7-refused.rs"; run refused
crate trusted "$HERE/checks/s7.rs"; cp "$HERE/checks/s7-filemod.rs" "$WORK/s7/trusted/src/filemod.rs"
run trusted
cat "$OUT/s7/summary.txt"
