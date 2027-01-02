#!/bin/sh
# One spike job (diagnosis of job 77, creusot-sdk-plan.md §7 step 1 (b)): job 77 regenerated patch
# P15's 14 proof files with Alt-Ergo, Z3 and CVC5 (`Proved (14 files)`), but the replay right after
# failed one goal of `rsplitn_shape` (35/36) under both sets. The regenerated files
# (sdk9/regen-job77/) are put in the tree (P1-P7, P14, the carried P15) and replayed under the
# amd64 set in these variants, each logged: (1) as job 77 did; (2) with `--no-cache`; (3) after
# removing every why3find cache under tests/ and the HOME; (4) update mode again, then (5) a replay.
# `why3find prove --help` and the caches found are recorded.
SDK9_TAG=a2; . "$(dirname "$0")/sdk9-env.sh"
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd)
: > "$OUT/batch.txt"; S=$OUT/batch.txt
rc=0; sh "$HERE/setup-sdk9.sh" || rc=$?; echo "setup-sdk9.sh rc=$rc" >> "$S"; [ "$rc" = 0 ] || exit "$rc"
C=$WORK/creusot; PF=$C/tests/why3find.proofs
rm -f "$PF"/*str_iter*; cp "$ROOT"/sdk9/regen-job77/* "$PF/"
echo "placed=$(ls "$PF" | grep -c str_iter) sha=$(cd "$PF" && cat $(ls | grep str_iter | sort) | sha256sum | cut -c1-16)" >> "$S"
SW=$HOME/.local/share/creusot
opam exec --switch="$SW" -- why3find prove --help > "$OUT/why3find-prove-help.txt" 2>&1
caches() { find "$C" "$HOME" -type d -name '.why3find' -not -path '*/target/*' 2>/dev/null; }
sh "$HERE/sdk9-provers.sh" amd64; echo "provers amd64 rc=$?" >> "$S"
r() { n=$1; shift; rc=0; (cd "$C" && cargo test --test why3 -- "$@" str_iter) > "$OUT/v$n.log" 2>&1 || rc=$?
  echo "v$n ($*) rc=$rc $(grep -a 'proof failed\|Goal\|unproved\|Proved' "$OUT/v$n.log" | tr '\n' ' ')" >> "$S"; }
echo "caches before: $(caches | tr '\n' ' ')" >> "$S"
r 1
r 2 --no-cache
echo "caches before v3: $(caches | tr '\n' ' ')" >> "$S"
for d in $(caches); do rm -rf "$d"; done
r 3
r 4 --update --no-cache
(cd "$PF" && for f in $(ls | grep str_iter); do cmp -s "$f" "$ROOT/sdk9/regen-job77/$f" || echo "v4 rewrote $f"; done) >> "$S"
mkdir -p "$OUT/v4-files"; cp "$PF"/*str_iter* "$OUT/v4-files/"
r 5
r 6 --no-cache
sh "$HERE/sdk9-provers.sh" restore; echo "provers restore rc=$?" >> "$S"
cat "$S"
