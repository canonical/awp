#!/bin/sh
# creusot-sdk-plan.md §7 step 1 (b), R6: patch P15's 14 proof files regenerated with Alt-Ergo, Z3
# and CVC5 only, on the first SDK's tree (run under sdk9-env.sh, after setup-sdk9.sh). The carried
# files (made with Colibri2 once and CVC4 five times) are moved aside, so every proof is searched
# afresh; the prover set `regen` (sdk9-provers.sh: both why3find.json files cut to the three, the
# other binaries out of the data dir's bin/) is in place during the run, then restored and checked
# byte-equal. Upstream's harness: `cargo test --test why3 -- --update --no-cache str_iter`.
# Outputs in $OUT/regen/: the old and new files, their diff, the log, and summary.txt with
#   regen rc=<n>, regen files=<n> (14 expected), regen provers=<the provers the files name>,
#   regen colibri2-or-cvc4=<n> (0 expected: else Q-B), tree-outside-tests=<n> (0 expected).
. "$(dirname "$0")/lib.sh"
set +e
begin regen
S=$OUT/regen/summary.txt; L=$OUT/regen
C=$WORK/creusot; PF=$C/tests/why3find.proofs
git -C "$C" status --porcelain > "$L/tree-before.txt"
rm -rf "$L/carried" "$L/regenerated"; mkdir -p "$L/carried" "$L/regenerated"
(cd "$PF" && ls | grep str_iter | sort) > "$L/carried.txt"
echo "carried files=$(wc -l < "$L/carried.txt")" >> "$S"
for f in $(cat "$L/carried.txt"); do mv "$PF/$f" "$L/carried/"; done
sh "$HERE/scripts/sdk9-provers.sh" regen; echo "provers regen rc=$? $(tail -1 "$OUT/provers.txt")" >> "$S"
rc=0; (cd "$C" && cargo test --test why3 -- --update --no-cache str_iter) > "$L/why3-str_iter-update.log" 2>&1 || rc=$?
echo "regen rc=$rc" >> "$S"
sh "$HERE/scripts/sdk9-provers.sh" restore; echo "provers restore rc=$? $(tail -1 "$OUT/provers.txt")" >> "$S"
(cd "$PF" && ls | grep str_iter | sort) > "$L/regenerated.txt"
echo "regen files=$(wc -l < "$L/regenerated.txt") names-equal=$(cmp -s "$L/carried.txt" "$L/regenerated.txt" && echo yes || echo NO)" >> "$S"
for f in $(cat "$L/regenerated.txt"); do cp "$PF/$f" "$L/regenerated/"; done
echo "regen provers=$(cat "$L"/regenerated/*.json | grep -o '"prover": *"[^"]*"' | sed 's/.*: *"//; s/"$//' | sort | uniq -c | tr -s ' ' | tr '\n' ';')" >> "$S"
echo "regen colibri2-or-cvc4=$(cat "$L"/regenerated/*.json | grep -c -i 'colibri2\|cvc4')" >> "$S"
diff -r "$L/carried" "$L/regenerated" > "$L/carried-vs-regenerated.diff"
echo "carried-vs-regenerated diff-lines=$(wc -l < "$L/carried-vs-regenerated.diff")" >> "$S"
# the change is under tests/ only: the tree after, minus the regenerated files, equals the tree before
git -C "$C" status --porcelain > "$L/tree-after.txt"
echo "tree-outside-tests=$(diff "$L/tree-before.txt" "$L/tree-after.txt" | grep '^[<>]' | grep -v ' tests/' | wc -l) root-why3find.json-vs-git=$(git -C "$C" diff --quiet -- why3find.json && echo equal || echo CHANGED)" >> "$S"
cat "$S"
