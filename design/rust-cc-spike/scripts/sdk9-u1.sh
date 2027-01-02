#!/bin/sh
# creusot-sdk-plan.md §7 step 2 and step 1 (c)'s U1: upstream's `ui` suite (`cargo test --test ui`,
# debug, assertions on, as U1) on the PRISTINE pin d58c6ef13 (no awp patch: expected to pass, 0
# failures; CS14) and on the first SDK's tree (P1-P7, P14, patch P15; expected: the four of the
# ten-file tree, none of them P8's), then the difference test by test (uicmp.py, pristine -> nine).
# Then the proof side of `should_fail/impl_trait.rs` (P7's decided change) on the nine-file build,
# and on the pristine build for comparison. Run under sdk9-env.sh after setup-sdk9.sh.
# Outputs in $OUT/u1/: ui-pristine.log, ui-nine.log, ui-diff.txt, summary.txt.
. "$(dirname "$0")/lib.sh"
set +e
begin u1
S=$OUT/u1/summary.txt
PIN=d58c6ef13673db600733aa44a0baf1eb4af5b9e9
WT=$WORK/creusot-pristine
if [ ! -d "$WT/.git" ] && [ ! -f "$WT/.git" ]; then
  git -C "$WORK/creusot" worktree prune
  git -C "$WORK/creusot" worktree add --detach "$WT" "$PIN" > "$OUT/u1/pristine-worktree.log" 2>&1
fi
git -C "$WT" reset -q --hard "$PIN"; git -C "$WT" clean -fdq
echo "pristine HEAD=$(git -C "$WT" rev-parse HEAD) changed-files=$(git -C "$WT" status --porcelain | wc -l)" >> "$S"
for t in pristine:$WT nine:$WORK/creusot; do
  n=${t%%:*}; dir=${t#*:}
  t0=$(date -u +%s)
  rc=0; (cd "$dir" && cargo test --test ui -- --quiet) > "$OUT/u1/ui-$n.log" 2>&1 || rc=$?
  echo "ui-$n rc=$rc seconds=$(( $(date -u +%s) - t0 )) $(grep -ao '[0-9]* failures\? out of [0-9]* tests' "$OUT/u1/ui-$n.log" || true) $(grep -ao 'All tests passed!' "$OUT/u1/ui-$n.log" || true)" >> "$S"
  grep -q 'creusot-std... ok' "$OUT/u1/ui-$n.log" && echo "ui-$n creusot-std translation-unchanged" >> "$S" || echo "ui-$n creusot-std UNEXPECTED" >> "$S"
done
# the number of test files the harness globs (examples/, should_succeed/, should_fail/), for the total
echo "test-files examples=$(find "$WT/examples" -name '*.rs' 2>/dev/null | wc -l) should_succeed=$(find "$WT/tests/should_succeed" -name '*.rs' | wc -l) should_fail=$(find "$WT/tests/should_fail" -name '*.rs' | wc -l)" >> "$S"
python3 "$HERE/scripts/uicmp.py" "$OUT/u1/ui-pristine.log" "$OUT/u1/ui-nine.log" > "$OUT/u1/ui-diff.txt" || true
sed 's/^/ui-diff /' "$OUT/u1/ui-diff.txt" >> "$S"
# the proof side: impl_trait.rs with the nine-file build (installed) and the pristine debug build
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/u1/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
crate impl-trait-nine "$WORK/creusot/tests/should_fail/impl_trait.rs"; run impl-trait-nine
crate impl-trait-pristine "$WORK/creusot/tests/should_fail/impl_trait.rs"; run impl-trait-pristine --creusot-rustc "$WT/target/debug/creusot-rustc"
echo "impl_trait nine-failed=[$(g impl-trait-nine)] $(grep '^impl-trait-nine rc=' "$S") pristine-failed=[$(g impl-trait-pristine)] $(grep '^impl-trait-pristine rc=' "$S")" >> "$S"
cat "$S"
