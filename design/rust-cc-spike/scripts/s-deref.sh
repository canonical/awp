#!/bin/sh
# E9 with per-impl contracts (decision of 2026-12-31): in scope proved, under an E1m ensures(true).
. "$(dirname "$0")/lib.sh"
begin s-deref
crate deref "$HERE/checks/s-deref.rs"; run deref
got=$(grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/s-deref/deref.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//')
[ "$got" = "vc_name_claim vc_through_hatch_claim" ] && echo "deref failed-goals-as-expected" >> "$OUT/s-deref/summary.txt" || echo "deref UNEXPECTED failed goals: $got" >> "$OUT/s-deref/summary.txt"
cat "$OUT/s-deref/summary.txt"
