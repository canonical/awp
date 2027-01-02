#!/bin/sh
# One spike job (diagnosis, continued from job 81; creusot-sdk-plan.md §7 step 1 (b)): which leaf
# of `rsplitn_shape` and `join_concat` fails to replay without a cache, with which prover, and
# whether the CARRIED files (dc2ac4ab…, Colibri2 and CVC4 steps) replay without a cache under the
# full install (control). why3find is called as upstream's harness calls it (why3tests/tests/
# why3.rs:186-205: from tests/, PATH = the data dir's bin/, WHY3CONFIG, DUNE_DIR_LOCATIONS,
# --no-autodetect --no-autoload), file by file, with -r --no-cache -l --proofs and
# --log-prover-results; each variant with -j 1 and with the default jobs.
SDK9_TAG=a3; . "$(dirname "$0")/sdk9-env.sh"
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd)
: > "$OUT/batch.txt"; S=$OUT/batch.txt
rc=0; sh "$HERE/setup-sdk9.sh" || rc=$?; echo "setup-sdk9.sh rc=$rc" >> "$S"; [ "$rc" = 0 ] || exit "$rc"
C=$WORK/creusot; PF=$C/tests/why3find.proofs; SW=$HOME/.local/share/creusot
# the harness once (carried files, full set), so tests/ has its links and target/creusot is built
rc=0; (cd "$C" && cargo test --test why3 -- str_iter) > "$OUT/harness-carried-full.log" 2>&1 || rc=$?
echo "harness carried full rc=$rc $(grep -a 'proof failed\|Goal\|unproved\|Proved' "$OUT/harness-carried-full.log" | tr '\n' ' ')" >> "$S"
W() {  # W <tag> <jobs|default> <file stem>...
  tag=$1; j=$2; shift 2
  for st in "$@"; do
    f=creusot-std/verif/creusot_std_rlib/std/str_iter/$st.coma
    ja=""; [ "$j" = default ] || ja="-j $j"
    rc=0; (cd "$C/tests" && PATH=$SW/bin WHY3CONFIG=$SW/creusot_why3.conf DUNE_DIR_LOCATIONS=why3find:lib:$C/target/creusot \
      "$SW/bin/why3find" prove --no-autodetect --no-autoload -r --no-cache -l --proofs $ja \
      --log-prover-results "$OUT/$tag-j$j-$st.prover-results" "$f") > "$OUT/$tag-j$j-$st.log" 2>&1 || rc=$?
    echo "$tag j=$j $st rc=$rc $(grep -a '✘\|proof failed\|Proved\|unproved' "$OUT/$tag-j$j-$st.log" | head -3 | tr '\n' ' ')" >> "$S"
  done
}
STEMS="rsplitn_shape join_concat split_join"
W carried-full 1 $STEMS; W carried-full default $STEMS
sh "$HERE/sdk9-provers.sh" amd64; echo "provers amd64 rc=$?" >> "$S"
W carried-amd64 default $STEMS
rm -f "$PF"/*str_iter*; cp "$ROOT"/sdk9/regen-job77/* "$PF/"; chmod u+w "$PF"/*str_iter*
W regen-amd64 1 $STEMS; W regen-amd64 default $STEMS
sh "$HERE/sdk9-provers.sh" arm64; echo "provers arm64 rc=$?" >> "$S"
W regen-arm64 1 $STEMS; W regen-arm64 default $STEMS
sh "$HERE/sdk9-provers.sh" restore; echo "provers restore rc=$?" >> "$S"
W regen-full default $STEMS
cat "$S"
