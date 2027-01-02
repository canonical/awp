#!/bin/sh
# One spike job (after job 95): locate the ICE of checks/cc-derive-1.rs ("failed to normalize trait
# ref", delayed at creusot/src/validate/terminates.rs:927) on the first SDK's build. No setup: the
# sdk9 install of job 95 (P1-P7, P14, patch P15 c47abed90c84). Under the amd64 set, each variant of
# checks/cc-derive-1v/ with the installed build, with the P1-P6 side build ($WORK/creusot-p1p6) and
# with the bare pin's build ($WORK/creusot-plain):
# rc, ICE, the first error, the "delayed at" lines and the failing goals. Outputs in $OUT/sdk9-f/.
SDK9_TAG=f; . "$(dirname "$0")/sdk9-env.sh"
SCR=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$SCR/.." && pwd)   # not HERE: lib.sh sets it
BASE=$OUT; : > "$BASE/batch.txt"
sh "$SCR/sdk9-provers.sh" amd64; echo "provers amd64 rc=$?" >> "$BASE/batch.txt"
echo "p1p6 build: $(ls -l "$WORK/creusot-p1p6/target/release/creusot-rustc" 2>&1 | awk '{print $NF}')" >> "$BASE/batch.txt"
. "$SCR/lib.sh"; set +e
begin ice
S=$OUT/ice/summary.txt
for src in "$ROOT"/checks/cc-derive-1v/*.rs "$ROOT"/checks/cc-derive-1.rs; do   # not `f` or `v`: lib.sh's run() sets both
  n=$(basename "$src" .rs)
  crate $n "$src"; run $n
  crate $n-p1p6 "$src"; run $n-p1p6 --creusot-rustc "$WORK/creusot-p1p6/target/release/creusot-rustc"
  crate $n-pin "$src"; run $n-pin --creusot-rustc "$WORK/creusot-plain/target/release/creusot-rustc"
  for w in $n $n-p1p6 $n-pin; do
    echo "$w first-error: $(grep -a -m1 '^error' "$OUT/ice/$w.log") | delayed: $(grep -a 'delayed at' "$OUT/ice/$w.log" | sort -u | tr '\n' ' ') | failed=[$(grep -ao 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/ice/$w.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ')] coma=$(wc -l < "$OUT/ice/$w.verif-files.txt" 2>/dev/null) [$(sed 's|^verif/[^/]*/||; s|\.coma$||' "$OUT/ice/$w.verif-files.txt" 2>/dev/null | grep -v '\.json$' | tr '\n' ' ')]" >> "$S"
  done
done
# the backtrace frames of one ICE, for the record
for w in ord-q eq; do grep -a -A40 'failed to normalize trait ref' "$OUT/ice/$w.log" | grep -a 'creusot::' | head -20 > "$OUT/ice/$w.frames.txt"; done
OUT=$BASE; export OUT; sh "$SCR/sdk9-provers.sh" restore; echo "restore rc=$?" >> "$BASE/batch.txt"
cat "$BASE/batch.txt" "$BASE/ice/summary.txt"
