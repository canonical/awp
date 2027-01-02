#!/bin/sh
# The spike side of the SDK's `cc-derive` cases (rust-cc.md §5.5 *How it is tested*, :2864-2880;
# creusot-sdk-plan.md §5.2 and §7 step 1 (c), CS1's condition (2)), on the installed build, under
# the prover set the batch put in place:
#   (5)  P2's `as_os_str` specification (checks/s1c-os.rs): `view` proves and `view_wrong` does
#        not: exactly `vc_view_wrong` fails (the specification is not vacuous).
#   (3)  P1 is narrow: (3a) upstream's `should_fail/bug/2040.rs` still fails, which U1 checks (it
#        is not among the `ui` differences); (3b) a hand-written `impl PartialEq for Q<T>` is still
#        refused, with the same first error as the bare pin; (3c) `a == b` on a `Q<X>` whose `X` has
#        no `DeepModel` is refused at the call (and refused at the bare pin too).
#   (1), (2) the derived modules and the `OsString`-field struct: s1c.sh (c1, c2), reported.
#   (4)  the SDK suite and upstream's `ui` suite: U1 (sdk9-u1.sh).
# One line per expectation in $OUT/cc-derive/summary.txt.
. "$(dirname "$0")/lib.sh"
set +e
begin cc-derive
S=$OUT/cc-derive/summary.txt; L=$OUT/cc-derive
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$L/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
has() { grep -qF -- "$2" "$L/$1.log"; }
ok() { echo "$1 as-expected" >> "$S"; }
bad() { echo "$1 UNEXPECTED: $2" >> "$S"; }
first_error() { grep -m1 -A4 '^error' "$L/$1.log" | sed "s|/home/[^ ]*/src/|src/|g" | tr -s ' \n' ' ' | cut -c1-400; }
# (5)
crate c5 "$HERE/checks/s1c-os.rs"; run c5
[ "$(g c5)" = "vc_view_wrong" ] && ! grep -q '^c5 rc=[0-9]* ice=yes' "$S" && ok c5-view-proves-view_wrong-fails || bad c5-view-proves-view_wrong-fails "failed=[$(g c5)] $(grep '^c5 rc=' "$S")"
# the bare pin's build, for (3b) and (3c) (the side build of s-iter.sh, built here if absent)
WT=$WORK/creusot-plain
if [ ! -x "$WT/target/release/creusot-rustc" ]; then
  git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
  git -C "$WORK/creusot" worktree prune
  git -C "$WORK/creusot" worktree add --detach "$WT" d58c6ef13673db600733aa44a0baf1eb4af5b9e9 > "$L/plain-build.log" 2>&1
  (cd "$WT" && cargo build --release -p creusot-rustc) >> "$L/plain-build.log" 2>&1 || true
fi
for cv in 3b 3c; do   # not `v`: lib.sh's run() sets a global `v`
  crate c$cv "$HERE/checks/cc-derive-$cv.rs"; run c$cv --only coma
  crate c$cv-pin "$HERE/checks/cc-derive-$cv.rs"; run c$cv-pin --only coma --creusot-rustc "$WT/target/release/creusot-rustc"
  echo "c$cv first-error: $(first_error c$cv)" >> "$S"
  echo "c$cv-pin first-error: $(first_error c$cv-pin)" >> "$S"
done
refused() { ! grep -q "^$1 rc=0 " "$S" && ! grep -q "^$1 rc=[0-9]* ice=yes" "$S" && grep -q '^error' "$L/$1.log"; }
refused c3b && refused c3b-pin && [ "$(first_error c3b)" = "$(first_error c3b-pin)" ] && ok c3b-still-refused-as-at-pin || bad c3b-still-refused-as-at-pin "$(grep '^c3b' "$S" | tr '\n' ' ')"
refused c3c && has c3c 'DeepModel` is not satisfied' && has c3c 'a == b' && ! has c3c 'E0659' && ok c3c-refused-at-call || bad c3c-refused-at-call "$(grep '^c3c rc=' "$S")"
refused c3c-pin && ok c3c-pin-refused || bad c3c-pin-refused "$(grep '^c3c-pin rc=' "$S")"
cat "$S"
