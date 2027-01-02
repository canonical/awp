#!/bin/sh
# S6: the goals per construct (overflow, indexing, unwrap, panic!, division, a closure), under
# Creusot's -Coverflow-checks=off; unguarded and guarded by a precondition.
. "$(dirname "$0")/lib.sh"
begin s6
crate constructs "$HERE/checks/s6.rs"; run constructs
cat "$OUT/s6/summary.txt"
