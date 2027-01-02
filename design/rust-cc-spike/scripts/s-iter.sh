#!/bin/sh
# Stage 1 (P7, P8) tests of `creusot-opaque-iterator-spec-6.md` §9: T1-T4 and U3 (prove), N2, N11,
# N14 (must not prove), the refusals N1, N6, N7, N8, N9, N10, and T4's literal form (E0562 at the
# pin). One line per expectation in $OUT/s-iter/summary.txt: `<variant> as-expected` or
# `<variant> UNEXPECTED: ...`.
. "$(dirname "$0")/lib.sh"
begin s-iter
S=$OUT/s-iter/summary.txt
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/s-iter/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
has() { grep -qF -- "$2" "$OUT/s-iter/$1.log"; }
ok() { echo "$1 as-expected" >> "$S"; }
bad() { echo "$1 UNEXPECTED: $2" >> "$S"; }
# the proof crates; the P8 list (route 3) of the positive crate
crate pos "$HERE/checks/s-iter-pos.rs"
rm -f "$OUT/s-iter/pos.p8-list.txt"   # appended to by each crate Creusot translates: one run only
export CREUSOT_AWP_P8_LIST="$OUT/s-iter/pos.p8-list.txt"; run pos; unset CREUSOT_AWP_P8_LIST
crate neg "$HERE/checks/s-iter-neg.rs"; run neg
# only `first`'s `into_iter requires` (no specification of `into_iter` on a generic `I`, at the pin)
[ "$(g pos)" = "vc_first_I" ] && ok pos || bad pos "failed=[$(g pos)]"
[ "$(g neg)" = "vc_mk_bad vc_n11 vc_n14 vc_n2" ] && ok neg || bad neg "failed=[$(g neg)]"
grep -q '^first	' "$OUT/s-iter/pos.p8-list.txt" 2>/dev/null && ok p8-list || bad p8-list "first not listed"
# the refusals: an error naming the expected bound or rule, and no ICE
refused() {  # refused <variant> <text the log must hold>
  v=$1; shift
  if grep -q "^$v rc=0 " "$S" || grep -q "^$v rc=[0-9]* ice=yes" "$S"; then bad "$v" "$(grep "^$v rc=" "$S")"; return; fi
  for t in "$@"; do has "$v" "$t" || { bad "$v" "no '$t'"; return; }; done
  ok "$v"
}
for v in n1 n6 n7 n8 n10 t4-literal; do crate $v "$HERE/checks/s-iter-$v.rs"; run $v --only coma; done
refused n1 'DoubleEndedIteratorSpec` is not satisfied' 'std::iter::Map<std::slice::Iter<'
refused n6 'the trait bound `I: creusot_std::prelude::IteratorSpec` is not satisfied' 'self.0.next()'
refused n7 'has elaborated iterator bounds (awp P8)'
refused n8 'impl std::iter::Iterator<Item = u32> + '"'"'_: creusot_std::prelude::IteratorSpec` is not satisfied'
refused n10 'std::char::ToUppercase: creusot_std::prelude::IteratorSpec` is not satisfied' 'first(it)'   # since P15 (str-iterator spec-3 §5.4 U3)
refused t4-literal 'error[E0562]'
# N9: a foreign definer, through a dependency crate translated by Creusot first
crate n9-dep "$HERE/checks/s-iter-dep.rs"
crate n9 "$HERE/checks/s-iter-n9.rs"
(cd "$WORK/s-iter/n9" && cargo add --quiet s-iter_n9_dep --path "$WORK/s-iter/n9-dep")
run n9 --only coma
refused n9 'IteratorSpec` is not satisfied'
# review 1: m3 (`DoubleEndedIterator`, rule 3 in a closure, a must-not-prove in an elaborated
# function; rule 5's `ReifyFnPointer` form), m7 (two modules), M3 (the two termination cycles)
crate m3b "$HERE/checks/s-iter-m3b.rs"; run m3b
[ "$(g m3b)" = "vc_first_wrong_I" ] && ok m3b || bad m3b "failed=[$(g m3b)]"
crate reify "$HERE/checks/s-iter-reify.rs"; run reify --only coma
refused reify 'has elaborated iterator bounds (awp P8)' 'first::<Vec<u32>>'
crate twomod "$HERE/checks/s-iter-twomod.rs"; run twomod --only coma
refused twomod 'IteratorSpec` is not satisfied' 'it.next()'
crate twomod-sub "$HERE/checks/s-iter-twomod-sub.rs"; run twomod-sub
unb=$(grep -rc 'ERROR_UNBOUND' "$WORK/s-iter/twomod-sub/verif" 2>/dev/null | awk -F: '{n+=$2} END {print n+0}')
grep -q '^twomod-sub rc=0 ice=no$' "$S" && [ "$unb" = 0 ] && ok twomod-sub || bad twomod-sub "failed=[$(g twomod-sub)] unbound=$unb syntax-error=$(grep -c 'syntax error' "$OUT/s-iter/twomod-sub.log")"
# M3, the logic cycle `l() = S::m(mk()) = l() + 1`: must be refused (or `boom` must fail)
crate m3-logic "$HERE/checks/s-iter-m3-logic.rs"; run m3-logic
if has m3-logic 'encountered a cycle during translation'; then ok m3-logic
elif has m3-logic 'Fatal error: exception File' && ! grep -q "^m3-logic rc=0 " "$S"; then ok m3-logic   # Why3 refuses the file: nothing proves (since review 2, the same output as P1-P6: a logic function returning impl Trait gives ill-typed Coma upstream)
elif [ -n "$(g m3-logic | grep -w vc_boom)" ]; then ok m3-logic
else bad m3-logic "neither refused nor vc_boom failed: failed=[$(g m3-logic)]"; fi
# review 2, n3: the same with `l` opaque and a contract (P7 admits no logic definer since review 2)
crate m3-logic-contract "$HERE/checks/s-iter-m3-logic-contract.rs"; run m3-logic-contract
if has m3-logic-contract 'encountered a cycle during translation'; then ok m3-logic-contract
elif has m3-logic-contract 'Fatal error: exception File' && ! grep -q "^m3-logic-contract rc=0 " "$S"; then ok m3-logic-contract   # Why3 refuses the file: nothing proves (since review 2, the same output as P1-P6: a logic function returning impl Trait gives ill-typed Coma upstream)
elif [ -n "$(g m3-logic-contract | grep -w vc_boom)" ] && ! grep -q "^m3-logic-contract rc=[0-9]* ice=yes" "$S"; then ok m3-logic-contract
else bad m3-logic-contract "neither refused nor vc_boom failed: failed=[$(g m3-logic-contract)] $(grep '^m3-logic-contract rc=' "$S")"; fi
# review 2, n4: the caller in an ancestor of the closure's module keeps the original E0277
crate ancestor "$HERE/checks/s-iter-ancestor.rs"; run ancestor --only coma
refused ancestor 'IteratorSpec` is not satisfied' 'it.next()'
# review 3, p2/p3: P7 reveals no logic definer, checked directly: each logic test's `.coma` with
# stage 1 equals its `.coma` with P1-P6 and with the bare pin `d58c6ef13` (no awp patch; the
# side build of coma-error.sh, built here if absent), absolute paths aside. All `.coma` are kept.
WT=$WORK/creusot-plain
if [ ! -x "$WT/target/release/creusot-rustc" ]; then
  git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
  git -C "$WORK/creusot" worktree prune
  git -C "$WORK/creusot" worktree add --detach "$WT" d58c6ef13673db600733aa44a0baf1eb4af5b9e9 > "$OUT/s-iter/plain-build.log" 2>&1
  (cd "$WT" && cargo build --release -p creusot-rustc) >> "$OUT/s-iter/plain-build.log" 2>&1 || true
fi
comas() {  # comas <variant>: its .coma files (path below the crate's verif dir), concatenated in
  # path order, with absolute paths and the variant's own name cut
  u=$(echo "$1" | tr '-' '_')
  (cd "$WORK/s-iter/$1/verif" 2>/dev/null && find . -name '*.coma' | sort | while read -r f; do
     echo "== ${f#./*/}"; cat "$f"; done) \
    | sed 's|"/home/[^"]*/src/|"src/|g' | sed "s|$1|VARIANT|g; s|$u|VARIANT|g"
}
for lv in m3-logic m3-logic-contract; do   # not `v`: lib.sh's run() sets a global `v`
  crate $lv-p1p6 "$HERE/checks/s-iter-$lv.rs"; run $lv-p1p6 --creusot-rustc "$WORK/creusot-p1p6/target/release/creusot-rustc"
  crate $lv-pin "$HERE/checks/s-iter-$lv.rs"; run $lv-pin --creusot-rustc "$WT/target/release/creusot-rustc"
  for w in $lv $lv-p1p6 $lv-pin; do comas $w > "$OUT/s-iter/$w.coma-all.txt"; done
  # compared up to whitespace: the printer wraps lines by width, and the cut absolute path (which
  # holds the variant's name) changed where (batch28's first run: one line break in `boom`)
  for w in $lv $lv-p1p6 $lv-pin; do tr -s ' \n\t' ' ' < "$OUT/s-iter/$w.coma-all.txt" > "$OUT/s-iter/$w.coma-ws.txt"; done
  r1=$(cmp -s "$OUT/s-iter/$lv.coma-ws.txt" "$OUT/s-iter/$lv-p1p6.coma-ws.txt" && echo same || echo DIFFERENT)
  r2=$(cmp -s "$OUT/s-iter/$lv.coma-ws.txt" "$OUT/s-iter/$lv-pin.coma-ws.txt" && echo same || echo DIFFERENT)
  n=$(grep -c '^== ' "$OUT/s-iter/$lv.coma-all.txt")
  if [ "$r1" = same ] && [ "$r2" = same ] && [ "$n" -gt 0 ]; then ok "$lv-not-revealed"; else bad "$lv-not-revealed" "coma-files=$n vs-p1p6=$r1 vs-pin=$r2"; fi
  echo "$lv-not-revealed coma-files=$n vs-p1p6=$r1 vs-pin=$r2 pin: $(grep "^$lv-pin rc=" "$S") $(grep -c 'Fatal error' "$OUT/s-iter/$lv-pin.log") why3-fatal" >> "$S"
done
# M3, the program cycle `c -> mk().go() = S::go -> c`, all check(terminates): the result is recorded
# with stage 1 and with the P1-P6 side build (a pre-existing gap if both accept it)
crate m3-terminates "$HERE/checks/s-iter-m3-terminates.rs"; run m3-terminates
crate m3-terminates-p1p6 "$HERE/checks/s-iter-m3-terminates.rs"; run m3-terminates-p1p6 --creusot-rustc "$WORK/creusot-p1p6/target/release/creusot-rustc"
echo "m3-terminates stage1: $(grep '^m3-terminates rc=' "$S") failed=[$(g m3-terminates)] refused=$(grep -c '^error' "$OUT/s-iter/m3-terminates.log"); p1p6: $(grep '^m3-terminates-p1p6 rc=' "$S") failed=[$(g m3-terminates-p1p6)] refused=$(grep -c '^error' "$OUT/s-iter/m3-terminates-p1p6.log")" >> "$S"
for f in first first_req t1b_caller halves t2 t3 t4 mk id; do c=$(find "$WORK/s-iter/pos/verif" -name "$f.coma" | head -1); [ -n "$c" ] && cp "$c" "$OUT/s-iter/pos.$f.coma"; done
cat "$S"
