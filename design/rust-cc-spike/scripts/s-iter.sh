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
export CREUSOT_AWP_P8_LIST="$OUT/s-iter/pos.p8-list.txt"; run pos; unset CREUSOT_AWP_P8_LIST
crate neg "$HERE/checks/s-iter-neg.rs"; run neg
# only `first`'s `into_iter requires` (no specification of `into_iter` on a generic `I`, at the pin)
[ "$(g pos)" = "vc_first_I" ] && ok pos || bad pos "failed=[$(g pos)]"
[ "$(g neg)" = "vc_n11 vc_n14 vc_n2" ] && ok neg || bad neg "failed=[$(g neg)]"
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
refused n10 'std::str::Chars<'"'"'_>: creusot_std::prelude::IteratorSpec` is not satisfied' 'first(s.chars())'
refused t4-literal 'error[E0562]'
# N9: a foreign definer, through a dependency crate translated by Creusot first
crate n9-dep "$HERE/checks/s-iter-dep.rs"
crate n9 "$HERE/checks/s-iter-n9.rs"
(cd "$WORK/s-iter/n9" && cargo add --quiet s-iter_n9_dep --path "$WORK/s-iter/n9-dep")
run n9 --only coma
refused n9 'IteratorSpec` is not satisfied'
for f in first first_req t1b_caller halves t2 t3 t4 mk id; do c=$(find "$WORK/s-iter/pos/verif" -name "$f.coma" | head -1); [ -n "$c" ] && cp "$c" "$OUT/s-iter/pos.$f.coma"; done
cat "$S"
