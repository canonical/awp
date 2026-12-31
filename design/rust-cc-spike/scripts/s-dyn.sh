#!/bin/sh
# P3 (dyn Fn opaque, the person's decision of 2026-12-31): the positive and the negative test.
. "$(dirname "$0")/lib.sh"
begin s-dyn
crate pos "$HERE/checks/s-dyn-pos.rs"; run pos
crate neg "$HERE/checks/s-dyn-neg.rs"; run neg
cat "$OUT/s-dyn/summary.txt"
