#!/bin/sh
# S3: the full path of each name of E1 to E5 and E8 in creusot-std, and each form, written that
# way on the fixture's functions with no `use` but E8, proved; a second full-path invariant.
. "$(dirname "$0")/lib.sh"
begin s3
grep -n -E 'pub use base_macros::(requires|ensures|maintains|variant|bitwise_proof|check|trusted|invariant|proof_assert|snapshot);' \
  "$WORK/creusot/creusot-std/src/macros.rs" "$WORK/creusot/creusot-std/src/lib.rs" > "$OUT/s3/paths.txt" 2>&1 || true   # the macros moved to macros.rs at d58c6ef13
crate forms "$HERE/checks/s3.rs"; run forms
cat "$OUT/s3/summary.txt"
