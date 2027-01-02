#!/bin/sh
# One spike job (creusot-sdk-plan.md §7 step 1 (b), after job 83: the regenerated files replay 0/5,
# the carried ones 5/5). The two leaves that fail are the two that had Colibri2 (join_concat, split_vc
# child 5) and CVC4 (rsplitn_shape, child 19) in the carried files; the regeneration found Alt-Ergo
# for both (0.367 s, 0.124 s), above the replay's scaled limits (job 82: 0.16-0.33 s). DIAGNOSTIC ONLY:
#  (1) the regenerated files replayed 3 times with the tree's root why3find.json `"fast": 0.2` made
#      1.0 for the job (restored and checked after): does the replay limit follow `fast`?
#  (2) three fresh regenerations with `-j 1` under the regen set (Alt-Ergo, Z3, CVC5): what each
#      finds for the two leaves, and two fresh replays of each under the arm64 set.
SDK9_TAG=a5; . "$(dirname "$0")/sdk9-env.sh"
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd)
: > "$OUT/batch.txt"; S=$OUT/batch.txt
rc=0; sh "$HERE/setup-sdk9.sh" || rc=$?; echo "setup-sdk9.sh rc=$rc" >> "$S"; [ "$rc" = 0 ] || exit "$rc"
C=$WORK/creusot; PF=$C/tests/why3find.proofs
fresh() { find "$C/tests" -maxdepth 2 -type d -name .why3find -exec rm -rf {} + 2>/dev/null; }
rep() { tag=$1; shift; fresh; rc=0; (cd "$C" && cargo test --test why3 -- "$@" str_iter) > "$OUT/$tag.log" 2>&1 || rc=$?
  echo "$tag rc=$rc $(grep -a 'Goal Coma' "$OUT/$tag.log" | tr '\n' ' ')" >> "$S"; }
leaf() { python3 - "$1" <<'PY'
import json,glob,sys
d=sys.argv[1]
for st,i in (('join_concat',5),('rsplitn_shape',19)):
    f=glob.glob(d+'/*.'+st+'.json')[0]
    t=json.load(open(f))['proofs']['Coma']
    k=list(t)[0]; n=t[k]['children'][0]['children'][i]
    print(st, i, n if n is None or 'prover' in n else 'tactic:'+str(n.get('tactic')))
PY
}
rm -f "$PF"/*str_iter*; cp "$ROOT"/sdk9/regen-job77/* "$PF/"; chmod u+w "$PF"/*str_iter*
sh "$HERE/sdk9-provers.sh" arm64; echo "provers arm64 rc=$?" >> "$S"
perl -pi -e 's/"fast": 0\.2,/"fast": 1.0,/' "$C/why3find.json"; echo "fast: $(grep '"fast"' "$C/why3find.json") $(grep '"provers"' "$C/why3find.json")" >> "$S"
for i in 1 2 3; do rep fast1-$i; done
sh "$HERE/sdk9-provers.sh" restore; echo "provers restore rc=$? (root and data why3find.json byte-equal to the originals, root also to git)" >> "$S"
for r in 1 2 3; do
  rm -f "$PF"/*str_iter*
  sh "$HERE/sdk9-provers.sh" regen; fresh
  rc=0; (cd "$C" && cargo test --test why3 -- -j 1 --update --no-cache str_iter) > "$OUT/regen$r.log" 2>&1 || rc=$?
  mkdir -p "$OUT/regen$r"; cp "$PF"/*str_iter* "$OUT/regen$r/"
  echo "regen$r rc=$rc files=$(ls "$OUT/regen$r" | wc -l) $(leaf "$OUT/regen$r" | tr '\n' ' ')" >> "$S"
  sh "$HERE/sdk9-provers.sh" arm64
  rep regen$r-replay1; rep regen$r-replay2
  sh "$HERE/sdk9-provers.sh" restore
done
cat "$S"
