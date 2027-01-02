#!/bin/sh
# One spike job (creusot-sdk-plan.md §7 step 1 (b)/(c), after jobs 81-82): how reliably patch P15's
# proof files replay from a fresh state (no why3find cache: every cache under tests/ removed before
# each replay), through upstream's harness, on this slot (nice 19, shared CPU). Job 82 found that
# the failures are alt-ergo timeouts at the replay's scaled limits (0.15-0.33 s), for the carried
# files too. Five replays per case: the regenerated files (sdk9/regen-job77/) under the amd64 and
# arm64 sets with the default jobs and with `-j 1`; the carried files under the full install.
SDK9_TAG=a4; . "$(dirname "$0")/sdk9-env.sh"
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd)
: > "$OUT/batch.txt"; S=$OUT/batch.txt
rc=0; sh "$HERE/setup-sdk9.sh" || rc=$?; echo "setup-sdk9.sh rc=$rc" >> "$S"; [ "$rc" = 0 ] || exit "$rc"
C=$WORK/creusot; PF=$C/tests/why3find.proofs
R() {  # R <tag> [harness args]: five fresh replays
  tag=$1; shift; pass=0
  for i in 1 2 3 4 5; do
    find "$C/tests" -maxdepth 2 -type d -name .why3find -exec rm -rf {} + 2>/dev/null
    rc=0; (cd "$C" && cargo test --test why3 -- "$@" str_iter) > "$OUT/$tag-$i.log" 2>&1 || rc=$?
    [ "$rc" = 0 ] && pass=$((pass+1))
    echo "$tag #$i rc=$rc $(grep -a 'Goal Coma' "$OUT/$tag-$i.log" | tr '\n' ' ')" >> "$S"
  done
  echo "SUMMARY $tag passed=$pass/5" >> "$S"
}
R carried-full
R carried-full-j1 -j 1
rm -f "$PF"/*str_iter*; cp "$ROOT"/sdk9/regen-job77/* "$PF/"; chmod u+w "$PF"/*str_iter*
for set in amd64 arm64; do
  sh "$HERE/sdk9-provers.sh" $set; echo "provers $set rc=$?" >> "$S"
  R regen-$set
  R regen-$set-j1 -j 1
done
sh "$HERE/sdk9-provers.sh" restore; echo "provers restore rc=$?" >> "$S"
grep SUMMARY "$S"
