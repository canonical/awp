#!/bin/sh
# S2 (design/rust-cc.md §11.1): `::creusot_std::macros::…` resolves with the Cargo dependency
# alone, no `extern crate`, and no crate feature beyond those `cargo creusot` passes (E6).
. "$(dirname "$0")/lib.sh"
begin s2
crate no-extern "$HERE/checks/s2-no-extern.rs"; run no-extern
crate extern "$HERE/checks/s2-extern.rs"; run extern
cat "$OUT/s2/summary.txt"
