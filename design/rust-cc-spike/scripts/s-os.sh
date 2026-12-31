#!/bin/sh
# P2's `as_os_str` specification (decision 2 of 2026-12-31): `view` proved, `view_wrong` not.
. "$(dirname "$0")/lib.sh"
begin s-os
crate os "$HERE/checks/s1c-os.rs"; run os
cat "$OUT/s-os/summary.txt"
