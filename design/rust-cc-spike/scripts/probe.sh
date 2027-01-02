#!/bin/sh
# Criterion C1 of creusot-opaque-iterator-spec-6.md (review 1, M1): one S1 run (3) per stage-1 E1
# row, with that row removed (the stage-1 build P1-P8 + P14, the decided E1s, the other stage-1
# rows and the k9 rows), translation only. Each run's errors are kept as the row's
# translate-<key>.log, in $OUT/probe/; probe.txt has one line per row: the key, the run's rc,
# and its first error.
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT/probe"; P=$OUT/probe/probe.txt; : > "$P"
n=0
for key in entry-display-fmt verbose-display-fmt matching_entries group_cmd_specs_per_runas \
           check_list_permission check_validate_permission check_permission matching_user_specs; do
  n=$((n + 1))
  rc=0; sh "$HERE/s1-run3.sh" probe "$n" > "$OUT/probe/row$n.out" 2>&1 || rc=$?
  L=$OUT/probe/row$n/run3.log
  # the row's log: every error with its context (the run stops at the first function that fails)
  awk '/^error/{p=1} /^warning/{p=0} p' "$L" > "$OUT/probe/translate-$key.log" 2>/dev/null || true
  first=$(grep -m1 '^error' "$L" 2>/dev/null || echo 'no error')
  where=$(grep -m1 -A1 '^error' "$L" 2>/dev/null | grep -o 'src/[^ ]*' | head -1)
  echo "row$n $key rc=$(grep -o 'run3 rc=[0-9]*' "$OUT/probe/row$n/summary.txt" 2>/dev/null) at=${where:-none} first=$first" >> "$P"
done
cat "$P"
