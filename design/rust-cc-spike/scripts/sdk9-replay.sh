#!/bin/sh
# sdk9-replay.sh <amd64|arm64>: patch P15's replay (creusot-sdk-plan.md §3.2 *new step*, §7 step 1
# (c)) under one architecture's shipped prover set (sdk9-provers.sh), on the sdk9 tree: upstream's
# why3 harness in replay mode, no `--update`: `cargo test --test why3 -- str_iter`. As the SDK's
# step: on a failure the replay runs once more (all 14 files), and a second failure is a failure
# (both attempts logged). Each attempt starts from a FRESH cache: every why3find cache under tests/
# is removed first (creusot-sdk-tree-review-1.md m4: before this, a replay after the setup read the
# cache an earlier job left, since `git clean -fdq` keeps ignored files). Then the set is restored. Outputs: $OUT/replay-<set>/{replay-1.log,
# replay-2.log,summary.txt} with `replay-<set> rc=<n> attempts=<n>`.
. "$(dirname "$0")/lib.sh"
set +e
SET=${1:?set}
begin replay-$SET
S=$OUT/replay-$SET/summary.txt; L=$OUT/replay-$SET
C=$WORK/creusot
echo "proof files: $(ls "$C/tests/why3find.proofs" | grep -c str_iter) sha256: $(cd "$C/tests/why3find.proofs" && cat $(ls | grep str_iter | sort) | sha256sum | cut -c1-16)" >> "$S"
sh "$HERE/scripts/sdk9-provers.sh" "$SET"; echo "provers $SET rc=$? $(tail -1 "$OUT/provers.txt")" >> "$S"
fresh() { find "$C/tests" -maxdepth 2 -type d -name .why3find -exec rm -rf {} + 2>/dev/null; echo "caches-left=$(find "$C/tests" -maxdepth 2 -type d -name .why3find | wc -l)"; }
rm -f "$L/replay-1.log" "$L/replay-2.log"
echo "attempt 1 $(fresh)" >> "$S"
rc=0; (cd "$C" && cargo test --test why3 -- str_iter) > "$L/replay-1.log" 2>&1 || rc=$?
n=1
if [ "$rc" != 0 ]; then
  echo "attempt 2 $(fresh)" >> "$S"
  n=2; rc=0; (cd "$C" && cargo test --test why3 -- str_iter) > "$L/replay-2.log" 2>&1 || rc=$?
fi
echo "replay-$SET rc=$rc attempts=$n $(grep -a 'unproved\|Proved\|obsolete' "$L/replay-$n.log" | tail -2 | tr '\n' ' ')" >> "$S"
sh "$HERE/scripts/sdk9-provers.sh" restore; echo "provers restore rc=$?" >> "$S"
git -C "$C" status --porcelain | grep -v '^?? tests/why3find.proofs/' > "$L/tree-status.txt"
cat "$S"
