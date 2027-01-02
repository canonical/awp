#!/bin/sh
# One spike job (creusot-sdk-plan.md §7 step 1 (c) and step 2): the first SDK's tree (P1-P7, P14 and
# the REGENERATED patch P15 given as $1, a file of this tree; no P8) built and installed in the
# sdk9 HOME (sdk9-env.sh); then, once per shipped prover set (sdk9-provers.sh; outputs in
# $OUT/sdk9-b/<set>/):
#   amd64 (Alt-Ergo, Z3, CVC4, CVC5) and arm64 (Alt-Ergo, Z3, CVC5), Colibri2 absent in both:
#   patch P15's replay (sdk9-replay.sh); s-dyn, s7-p4, s-str, s-char, s-const, s-deref, s-os;
#   cc-derive (cases (3), (5)); s1c (cases (1), (2)); s-iter and s-str-iter with the P8-dependent
#   tests in their own crates (sdk9-s-iter.sh, sdk9-s-str-iter.sh); S1 run (3)'s diagnostic variant.
# Once, under the amd64 set: U1 with the pristine `ui` run (sdk9-u1.sh) and S1 run (3) (translation
# only; its first stop is recorded). Usage: sdk9-b.sh <patch P15 file> [<patch P1 file>], each
# relative to the tree root; cc-derive-1.sh (case (1) at level B) joined the per-set list at step 3a.
SDK9_TAG=b; . "$(dirname "$0")/sdk9-env.sh"
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
P15=$ROOT/${1:?the patch P15 file}
[ -n "${2:-}" ] && export SDK9_P1=$ROOT/$2   # optional: a reworked P1 in place of patches/0001 (step 3a)
BASE=$OUT
: > "$BASE/batch.txt"
stamp() { echo "$1 $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$BASE/batch.txt"; }
rc=0; sh "$HERE/setup-sdk9.sh" "$P15" || rc=$?
stamp "setup-sdk9.sh rc=$rc p1=$(sha256sum "${SDK9_P1:-$ROOT/patches/0001-derived-comparison-bounds.patch}" | cut -c1-12) p15=$(sha256sum "$P15" | cut -d' ' -f1)"
[ "$rc" = 0 ] || exit "$rc"
rm -rf "$WORK/rust-erase" && cp -R "$ROOT/rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
rc=0; (cd "$WORK/rust-erase" && cargo build --release --locked) > "$BASE/build-rust-erase.log" 2>&1 || rc=$?
stamp "rust-erase build rc=$rc"
OUT=$BASE; export OUT
rc=0; sh "$HERE/side-p1p6.sh" > "$BASE/side-p1p6.sh.out" 2>&1 || rc=$?
stamp "side-p1p6.sh rc=$rc"
for set in amd64 arm64; do
  OUT=$BASE; export OUT
  rc=0; sh "$HERE/sdk9-provers.sh" $set || rc=$?
  stamp "provers $set rc=$rc $(tail -1 "$BASE/provers.txt")"
  [ "$rc" = 0 ] || continue
  OUT=$BASE/$set; export OUT; mkdir -p "$OUT"
  # the replay restores the set it is given, so it runs first and the set is put back after it
  rc=0; sh "$HERE/sdk9-replay.sh" $set > "$OUT/sdk9-replay.sh.out" 2>&1 || rc=$?
  stamp "$set sdk9-replay.sh rc=$rc"
  (OUT=$BASE; export OUT; sh "$HERE/sdk9-provers.sh" $set) || { stamp "$set provers again FAILED"; continue; }
  for s in s-dyn.sh s7-p4.sh s-str.sh s-char.sh s-const.sh s-deref.sh s-os.sh cc-derive.sh cc-derive-1.sh s1c.sh sdk9-s-iter.sh sdk9-s-str-iter.sh; do
    rc=0; sh "$HERE/$s" > "$OUT/$s.out" 2>&1 || rc=$?
    stamp "$set $s rc=$rc"
  done
  if [ "$set" = amd64 ]; then
    rc=0; sh "$HERE/sdk9-u1.sh" > "$OUT/sdk9-u1.sh.out" 2>&1 || rc=$?
    stamp "$set sdk9-u1.sh rc=$rc"
    rc=0; sh "$HERE/s1-run3.sh" p15 > "$OUT/s1-run3.sh.p15.out" 2>&1 || rc=$?
    stamp "$set s1-run3.sh p15 rc=$rc"
  fi
  rc=0; sh "$HERE/s1-run3.sh" p15-diag > "$OUT/s1-run3.sh.p15-diag.out" 2>&1 || rc=$?
  stamp "$set s1-run3.sh p15-diag rc=$rc"
  OUT=$BASE; export OUT
  rc=0; sh "$HERE/sdk9-provers.sh" restore || rc=$?
  stamp "provers restore rc=$rc"
done
cat "$BASE/batch.txt"
