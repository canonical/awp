#!/bin/sh
# U1 of `creusot-opaque-iterator-spec-6.md` §9: upstream's `tests/should_succeed`, `tests/should_fail`
# and `tests/creusot-std` (the `ui` harness: translation against the golden `.coma`/`.stderr`), with
# P1-P6 (the side build of side-p1p6.sh) and with stage 1 + P14 (the SDK tree), then the
# difference, test by test (scripts/uicmp.py). Then the proof side: each test whose translation
# differs is proved in its own crate with both builds (a test whose `.coma` is unchanged has an
# unchanged proof). Expected: only `should_fail/impl_trait.rs` differs, and proves with stage 1.
. "$(dirname "$0")/lib.sh"
begin u1
S=$OUT/u1/summary.txt
for t in p1p6:$WORK/creusot-p1p6 stage1:$WORK/creusot; do
  n=${t%%:*}; dir=${t#*:}
  # a failing suite is a result here (the P5/P6 goldens differ), so its exit code is kept, not fatal
  rc=0; (cd "$dir" && cargo test --test ui -- --quiet) > "$OUT/u1/ui-$n.log" 2>&1 || rc=$?
  echo "ui-$n rc=$rc $(grep -ao '[0-9]* failures\? out of [0-9]* tests' "$OUT/u1/ui-$n.log" || true)" >> "$S"
done
python3 "$HERE/scripts/uicmp.py" "$OUT/u1/ui-p1p6.log" "$OUT/u1/ui-stage1.log" > "$OUT/u1/ui-diff.txt" || true
sed 's/^/ui-diff /' "$OUT/u1/ui-diff.txt" >> "$S"
grep -q 'creusot-std... ok' "$OUT/u1/ui-stage1.log" && echo "creusot-std translation-unchanged" >> "$S" || echo "creusot-std UNEXPECTED" >> "$S"
# the proof side: impl_trait.rs with each build
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/u1/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
crate impl-trait-p1p6 "$WORK/creusot/tests/should_fail/impl_trait.rs"; run impl-trait-p1p6 --creusot-rustc "$WORK/creusot-p1p6/target/release/creusot-rustc"
crate impl-trait-stage1 "$WORK/creusot/tests/should_fail/impl_trait.rs"; run impl-trait-stage1
echo "impl_trait p1p6-failed=[$(g impl-trait-p1p6)] stage1-failed=[$(g impl-trait-stage1)]" >> "$S"
cat "$S"
