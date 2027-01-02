#!/bin/sh
# s-str-iter.sh on the first SDK's tree (P1-P7, P14, patch P15; NO P8: creusot-sdk-plan.md R2,
# §2.1, §7 step 1 (c)), under the prover set the batch put in place (sdk9-provers.sh). As
# s-str-iter.sh, word for word, except:
#   - the tests that rest on P8's elaboration are in crates of their own and keep their
#     expectation on the tree they are for: here, refused at the bound (E0277), as at the bare pin:
#     `t8a` (s-str-iter-t8a.rs) and `t8b` (T8b, `first_req` and `t8b`, cut out of
#     s-str-iter-pos.rs; the rest of that file is the crate `pos`, where every goal still proves);
#   - the carried proof files are put back after the proving mode, so later checks see the tree
#     as patched; upstream's whole why3 suite (`all`) is not replayed: its carried proofs use
#     Colibri2 and CVC4, which the SDK does not ship (creusot-sdk-plan.md §3.2: upstream's lemmas
#     stay under A3; patch P15's are replayed).
# The original header follows.
# P15 (`creusot-str-iterator-spec-3.md` §5, §6.1): the proofs of the patch's own Pearlite in
# `creusot-std` (C3), the tests L1-L10, T1-T9 (prove), the must-not-prove N1-N5, N11, N12, N16-N19
# with N4's two controls (C4), the refusals N6-N9, N13-N15, the F7 positive, X1 and X2 with the
# reviewers' programs (§5.3), and the plain builds of C1. One line per expectation in
# $OUT/s-str-iter/summary.txt: `<variant> as-expected` or `<variant> UNEXPECTED: ...`.
# The creusot-std proof step runs upstream's why3 harness in both of its modes (impl review 1, m1):
# first the replay (`why3find -r`, upstream's normal mode), which needs the module's proof files in
# `tests/why3find.proofs/` (carried by P15 since batch39); then the proving mode, `--update
# --no-cache`, which runs the provers afresh and rewrites those files. Batch31's replay proved
# nothing because the proof files were not in the patch then, and `setup.sh`'s `git clean` removes
# the ones an earlier `--update` wrote. The files the proving mode writes are kept in the evidence
# (`why3find.proofs/`), with their difference from the carried ones. `s-str-iter.sh all` also
# replays upstream's whole why3 suite (`why3-all.log`).
. "$(dirname "$0")/lib.sh"
set +e
MODE=${1:-}
begin s-str-iter
S=$OUT/s-str-iter/summary.txt
L=$OUT/s-str-iter
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$L/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
has() { grep -qF -- "$2" "$L/$1.log"; }
ok() { echo "$1 as-expected" >> "$S"; }
bad() { echo "$1 UNEXPECTED: $2" >> "$S"; }
C=$WORK/creusot
# the patch set APPLIED (setup-sdk9.sh's applied.txt), not the folder's content (creusot-sdk-tree-review-1.md m8)
echo "patch-set: $(sed -n 's/^applied \([0-9]*\)-[^ ]* sha256=\(.\{12\}\).*/\1=\2/p' "${SDK9_APPLIED:?}" | tr '\n' ' ')" >> "$S"

# ---- C3: creusot-std's translation against its goldens (the P15 module's included), then the
# proofs of the module's .coma files (split_char's ensures, the lemmas, the laws)
rc=0; (cd "$C" && cargo test --test ui -- creusot-std) > "$L/ui-creusot-std.log" 2>&1 || rc=$?
grep -q 'creusot-std... ok' "$L/ui-creusot-std.log" && ok ui-creusot-std || bad ui-creusot-std "rc=$rc"
PF=$C/tests/why3find.proofs
(cd "$PF" 2>/dev/null && ls | grep str_iter | sort) > "$L/why3find.proofs-carried.txt"
echo "why3find.proofs carried=$(wc -l < "$L/why3find.proofs-carried.txt")" >> "$S"
rm -rf "$L/carried-proofs"; mkdir -p "$L/carried-proofs"; (cd "$PF" && for f in $(cat "$L/why3find.proofs-carried.txt"); do cp "$f" "$L/carried-proofs/"; done)
rc=0; (cd "$C" && cargo test --test why3 -- str_iter) > "$L/why3-str_iter-replay.log" 2>&1 || rc=$?
echo "why3-str_iter-replay rc=$rc" >> "$S"
[ "$rc" = 0 ] && ok why3-str_iter-replay || bad why3-str_iter-replay "rc=$rc (see why3-str_iter-replay.log)"
rc=0; (cd "$C" && cargo test --test why3 -- --update --no-cache str_iter) > "$L/why3-str_iter.log" 2>&1 || rc=$?
echo "why3-str_iter-prove rc=$rc" >> "$S"
[ "$rc" = 0 ] && ok why3-str_iter-prove || bad why3-str_iter-prove "rc=$rc (see why3-str_iter.log)"
(cd "$PF" && ls | grep str_iter | sort) > "$L/why3find.proofs-written.txt"
echo "why3find.proofs written=$(wc -l < "$L/why3find.proofs-written.txt")" >> "$S"
rm -rf "$L/why3find.proofs"; mkdir -p "$L/why3find.proofs"; (cd "$PF" && for f in $(cat "$L/why3find.proofs-written.txt"); do cp "$f" "$L/why3find.proofs/"; done)
diff -r "$L/carried-proofs" "$L/why3find.proofs" > "$L/why3find.proofs-diff.txt" 2>&1; echo "why3find.proofs written-vs-carried diff-lines=$(wc -l < "$L/why3find.proofs-diff.txt")" >> "$S"
# the carried files back, so the tree is as patched for the later checks
(cd "$PF" && for f in $(cat "$L/why3find.proofs-written.txt"); do rm -f "$f"; done; cp "$L"/carried-proofs/* "$PF/")
(cd "$PF" && ls | grep str_iter | sort | while read -r f; do cat "$f"; done | sha256sum | cut -c1-16) > "$L/proofs-restored.sha"
(cd "$L/carried-proofs" && ls | sort | while read -r f; do cat "$f"; done | sha256sum | cut -c1-16) > "$L/proofs-carried.sha"
cmp -s "$L/proofs-restored.sha" "$L/proofs-carried.sha" && ok proofs-restored || bad proofs-restored "the carried proof files differ after the restore"
if [ "$MODE" = all ]; then
  rc=0; (cd "$C" && cargo test --test why3 --) > "$L/why3-all.log" 2>&1 || rc=$?
  echo "why3-all replay rc=$rc $(grep -a 'unproved\|Proved' "$L/why3-all.log" | tail -3 | tr '\n' ' ')" >> "$S"
  [ "$rc" = 0 ] && ok why3-all || bad why3-all "rc=$rc (see why3-all.log)"
fi
(cd "$C/tests/creusot-std/verif/creusot_std_rlib/std" && find str_iter -type f | sort) > "$L/str_iter-files.txt"
rm -rf "$L/str_iter-proofs"; mkdir -p "$L/str_iter-proofs"
(cd "$C/tests/creusot-std/verif/creusot_std_rlib/std" && find str_iter -name 'proof.json' -o -name 'why3session.xml' | while read -r f; do mkdir -p "$L/str_iter-proofs/$(dirname "$f")"; cp "$f" "$L/str_iter-proofs/$f"; done)
# which files have no proof file (proved by the default strategy without one) is in str_iter-files.txt

# ---- C4: the proof tests. The literal tests carry long hint chains; with why3find's default time
# (1.0 s) the largest contexts time out (batch35's diagnostic crate: every hint after the first
# `join_char` one fails in L3 and T5, whatever its content), so the test crates get 10 s a goal.
# More prover time, the same goals: a must-not-prove test must still fail.
slow() { sed -i 's/"time": 1.0,/"time": 10.0,/' "$WORK/s-str-iter/$1/why3find.json"; grep -q '"time": 10.0,' "$WORK/s-str-iter/$1/why3find.json" && echo "$1 why3find-time=10.0" >> "$S"; }
# the split of s-str-iter-pos.rs: the header (to the `use`), T8b (from `// T8b` to `// T9`) into
# t8b, the rest into `pos`; together they are the file's lines, each once (checked)
SP=$WORK/s-str-iter-split; rm -rf "$SP"; mkdir -p "$SP"
P=$HERE/checks/s-str-iter-pos.rs
awk 'NR==1,/^use creusot_std/' "$P" > "$SP/head.rs"
awk '/^\/\/ T8b /{p=1} /^\/\/ T9 /{p=0} p' "$P" > "$SP/t8b-part.rs"
awk '/^\/\/ T8b /{p=1} /^\/\/ T9 /{p=0} !p' "$P" > "$SP/pos.rs"
{ cat "$SP/head.rs"; echo; cat "$SP/t8b-part.rs"; } > "$SP/t8b.rs"
n=$(( $(wc -l < "$SP/pos.rs") + $(wc -l < "$SP/t8b-part.rs") ))
[ "$n" = "$(wc -l < "$P")" ] && grep -q 'fn first_req' "$SP/t8b-part.rs" && ! grep -q 'fn first_req' "$SP/pos.rs" && ok pos-split || bad pos-split "lines $n vs $(wc -l < "$P")"
crate pos "$SP/pos.rs"; slow pos; run pos
[ -z "$(g pos)" ] && grep -q '^pos rc=0 ice=no$' "$S" && ok pos || bad pos "failed=[$(g pos)] $(grep '^pos rc=' "$S")"
crate neg "$HERE/checks/s-str-iter-neg.rs"; slow neg; run neg
want="vc_n1 vc_n11 vc_n12 vc_n16 vc_n17 vc_n18 vc_n19 vc_n2 vc_n3 vc_n4 vc_n5"
[ "$(g neg)" = "$want" ] && ok neg || bad neg "failed=[$(g neg)] want=[$want]"
# each must-not-prove function fails exactly one sub-goal, `(k-1/k)` (impl review 1, m2)
for f in $want; do
  c=$(grep -a -o "Goal Coma\.$f: ✘ ([0-9]*/[0-9]*)" "$L/neg.log" | grep -o '[0-9]*/[0-9]*')
  a=${c%/*}; b=${c#*/}
  if [ -n "$c" ] && [ "$a" = "$((b - 1))" ]; then ok "neg-one-subgoal-$f"; else bad "neg-one-subgoal-$f" "count=[$c]"; fi
done
# the crate's .coma files and proof files, to name each failing sub-goal
rm -rf "$L/neg-crate"; mkdir -p "$L/neg-crate"; (cd "$WORK/s-str-iter/neg" && tar --exclude=./target -cf - .) | (cd "$L/neg-crate" && tar xf -)
# why3find's cache of the crate (`.why3find`, prover-keyed file names) is left out: spike-fetch
# refuses its member names, and it is a cache, not a record; the .coma files name the sub-goals
rm -rf "$L/neg-crate/.why3find"; find "$L/neg-crate" -name '.*' -prune -exec rm -rf {} +
# name each failing sub-goal (impl review 1, m2): the crate's proof files give, for each function,
# why3find's tree (`compute_specified`, then `split_vc`) with `null` at the failing child; Why3 with
# the same two transformations writes each child as a task file (`-D why3`), whose goal carries its
# `[@expl:…]` label. neg-subgoals.txt lists, per function, the failing index and that task's label.
SW=$HOME/.local/share/creusot
PRE=$(dirname "$(dirname "$(find "$SW" -path '*creusot/creusot/prelude.coma' | head -1)")")
: > "$L/neg-subgoals.txt"
for f in $want; do
  fn=${f#vc_}; cf=$L/neg-crate/verif/s_str_iter_neg_rlib/$fn.coma; jf=$L/neg-crate/why3find.proofs/verif.s_str_iter_neg_rlib.$fn.json
  od=$L/neg-goals/$fn; rm -rf "$od"; mkdir -p "$od"
  opam exec --switch="$SW" -- why3 -C "$HOME/.config/creusot/why3.conf" prove -L "$PRE" \
    --warn-off=unused_variable --warn-off=clone_not_abstract --warn-off=axiom_abstract \
    -a compute_specified -a split_vc -D why3 -o "$od" "$cf" > "$od.log" 2>&1
  python3 - "$jf" "$od" "$f" >> "$L/neg-subgoals.txt" <<'PY'
import json, os, re, sys
jf, od, f = sys.argv[1:4]
tree = json.load(open(jf))["proofs"]["Coma"][f]
ch = tree["children"][0]["children"]
fail = [i for i, c in enumerate(ch) if c is None]
tasks = sorted((x for x in os.listdir(od) if f in x), key=lambda x: [int(n) for n in re.findall(r"\d+", x)])
labels = []
for t in tasks:
    txt = open(os.path.join(od, t)).read()
    g = txt[txt.rfind("goal "):]
    m = re.findall(r"\[@expl:([^\]]*)\]", g)
    labels.append(m[0] if m else "?")
print(f, "children=%d" % len(ch), "tasks=%d" % len(tasks), "failing=%s" % fail,
      "label=%s" % ([labels[i] for i in fail] if len(labels) == len(ch) else "count-mismatch"))
PY
done
# the failing goals with their locations, for each must-not-prove test (review 1, R7)
grep -a -B2 -A12 'Goal Coma\.vc_n[0-9]*: ✘' "$L/neg.log" > "$L/neg.failing-goals.txt" 2>/dev/null
# DIAGNOSTIC ONLY: L3's and T5's hints, one goal each (the failing ones are listed, not judged)
crate diag "$HERE/checks/s-str-iter-diag.rs"; slow diag; run diag
echo "diag failed=[$(g diag)]" >> "$S"
# T8a and T8b rest on P8: without it, refused at the bound (E0277), no ICE
for v in t8a t8b; do
  if [ "$v" = t8a ]; then crate t8a "$HERE/checks/s-str-iter-t8a.rs"; else crate t8b "$SP/t8b.rs"; fi
  run $v --only coma
  if grep -q "^$v rc=0 " "$S" || grep -q "^$v rc=[0-9]* ice=yes" "$S" || ! has $v 'error[E0277]'; then bad $v "$(grep "^$v rc=" "$S")"; else ok $v; fi
  echo "$v first-error: $(grep -m1 -A3 '^error' "$L/$v.log" | tr -s ' \n' ' ' | cut -c1-300)" >> "$S"
done
crate fnvalue-char "$HERE/checks/s-str-iter-fnvalue-char.rs"; run fnvalue-char --only coma
grep -q '^fnvalue-char rc=0 ice=no$' "$S" && ok fnvalue-char || bad fnvalue-char "$(grep '^fnvalue-char rc=' "$S")"

# ---- N4's control on a scratch creusot-std whose three `completed` have `resolve(self)`:
# there N4 must prove (it then shows that N4's failure comes from `completed`)
# (the whole workspace is copied, without target/: creusot-std's Cargo.toml takes keys from it;
# batch29's copy of the two crates alone gave "creusot-std not found in dependencies")
X=$WORK/n4ctl; rm -rf "$X"; mkdir -p "$X"
(cd "$C" && tar --exclude=./target --exclude=./.git -cf - .) | (cd "$X" && tar xf -); chmod -R u+w "$X"
F=$X/creusot-std/src/std/str_iter.rs
perl -0pi -e 's/pearlite! \{ \(\*self\)@ == Seq::empty\(\) && \(\^self\)@ == Seq::empty\(\) \}/pearlite! { resolve(self) \&\& (*self)@ == Seq::empty() }/; s/pearlite! \{ \(\*self\)\.pending\(\) == Seq::empty\(\) && \(\^self\)\.pending\(\) == Seq::empty\(\) \}/pearlite! { resolve(self) \&\& (*self).pending() == Seq::empty() }/' "$F"
echo "n4ctl resolve-lines=$(grep -c 'resolve(self) &&' "$F")" >> "$S"
d=$WORK/s-str-iter/n4-resolve; rm -rf "$d"; mkdir -p "$d/src"
printf '[package]\nname = "s_str_iter_n4_resolve"\nversion = "0.0.0"\nedition = "2024"\n\n[lib]\npath = "src/lib.rs"\n' > "$d/Cargo.toml"
(cd "$d" && cargo add --quiet creusot-std --path "$X/creusot-std")
cp "$HOME/.local/share/creusot/why3find.json" "$d/"
awk '/^\/\/ N4 \(/{p=1} p&&/^\/\/ N5/{p=0} p' "$HERE/checks/s-str-iter-neg.rs" > "$d/n4.part"
{ printf '#![allow(unused_variables)]\nextern crate creusot_std;\nuse creusot_std::prelude::*;\n'; cat "$d/n4.part"; } > "$d/src/lib.rs"
cp "$d/src/lib.rs" "$L/n4-resolve.rs"
rc=0; (cd "$d" && cargo creusot) > "$L/n4-resolve.log" 2>&1 || rc=$?
echo "n4-resolve rc=$rc ice=no" >> "$S"
[ "$rc" = 0 ] && [ -z "$(g n4-resolve)" ] && ok n4-resolve-proves || bad n4-resolve-proves "rc=$rc failed=[$(g n4-resolve)]"

# ---- the refusals: an error naming the expected bound, no ICE; N15: non-zero exit and no .coma
refused() {  # refused <variant> <text the log must hold>
  v=$1; shift
  if grep -q "^$v rc=0 " "$S" || grep -q "^$v rc=[0-9]* ice=yes" "$S"; then bad "$v" "$(grep "^$v rc=" "$S")"; return; fi
  for t in "$@"; do has "$v" "$t" || { bad "$v" "no '$t'"; return; }; done
  ok "$v"
}
for v in n6a n6b n7a n7b n7c n8 n9a n9b n9c n13 n14 n15a n15b n15c n15d; do
  crate $v "$HERE/checks/s-str-iter-$v.rs"; run $v --only coma
done
refused n6a 'creusot_std::std::str_iter::PatternSpec` is not satisfied' '{closure@'
refused n6b '`&str: creusot_std::std::str_iter::PatternSpec` is not satisfied'
refused n7a '`std::str::Chars<'"'"'_>: creusot_std::prelude::DoubleEndedIteratorSpec` is not satisfied'
refused n7b '`std::str::Split<'"'"'_, char>: creusot_std::prelude::DoubleEndedIteratorSpec` is not satisfied'
refused n7c '`std::str::RSplitN<'"'"'_, char>: std::iter::DoubleEndedIterator` is not satisfied'
refused n8 'creusot_std::std::str_iter::sealed::Sealed` is not satisfied'
refused n9a '`std::str::SplitWhitespace<'"'"'_>: creusot_std::prelude::IteratorSpec` is not satisfied'
refused n9b '`std::str::CharIndices<'"'"'_>: creusot_std::prelude::IteratorSpec` is not satisfied'
refused n9c '`std::str::Bytes<'"'"'_>: creusot_std::prelude::IteratorSpec` is not satisfied'
refused n13 '`&str: creusot_std::std::str_iter::PatternSpec` is not satisfied' 'g(s, "::")'
refused n14 '`&str: creusot_std::std::str_iter::PatternSpec` is not satisfied' 'g(s, "::")'
for v in n15a n15b n15c n15d; do
  ncoma=$(find "$WORK/s-str-iter/$v" -name '*.coma' 2>/dev/null | wc -l)
  err=$(grep -m1 '^error' "$L/$v.log")
  if grep -q "^$v rc=0 " "$S" || grep -q "^$v rc=[0-9]* ice=yes" "$S" || [ "$ncoma" != 0 ]; then
    bad "$v" "$(grep "^$v rc=" "$S") coma=$ncoma"
  else ok "$v"; fi
  echo "$v error: $err" >> "$S"
done

# ---- X1, X2 (§5.3): the patch's transcription, then the reviewers' programs on the same toolchain
XD=$WORK/s-str-iter/x; rm -rf "$XD"; mkdir -p "$XD"; cp "$HERE"/checks/s-str-iter-x/*.rs "$XD/"
RUSTC="rustc +$(cd "$C" && rustup show active-toolchain | cut -d' ' -f1)"
for p in x1 x2 review1-x1 review1-x2 review2-x1b; do
  rc=0; (cd "$XD" && $RUSTC -O --edition 2021 "$p.rs" -o "$p") > "$L/$p.build.log" 2>&1 || rc=$?
  echo "$p build rc=$rc" >> "$S"
done
rc=0; (cd "$XD" && ./x1) > "$L/x1.out" 2>&1 || rc=$?; tail -1 "$L/x1.out" | grep -q 'bad=0$' && [ "$rc" = 0 ] && ok x1 || bad x1 "rc=$rc $(tail -1 "$L/x1.out")"
rc=0; (cd "$XD" && ./x2) > "$L/x2.out" 2>&1 || rc=$?; tail -1 "$L/x2.out" | grep -q 'bad=0$' && [ "$rc" = 0 ] && ok x2 || bad x2 "rc=$rc $(tail -1 "$L/x2.out")"
grep -q 'count: 4 }) second=None after-none=.*count: 3 })' "$L/x2.out" && ok x2-rsplitn-state || bad x2-rsplitn-state "see x2.out"
(cd "$XD" && ./review1-x1 5) > "$L/review1-x1.out" 2>&1; echo "review1-x1: $(tail -1 "$L/review1-x1.out")" >> "$S"
(cd "$XD" && ./review1-x2) > "$L/review1-x2.out" 2>&1; echo "review1-x2: $(grep '^bad' "$L/review1-x2.out")" >> "$S"
(cd "$XD" && ./review2-x1b 5) > "$L/review2-x1b.out" 2>&1; echo "review2-x1b: $(tail -1 "$L/review2-x1b.out")" >> "$S"

# ---- C1: creusot-std with P15 builds without cfg(creusot): on stable (no `nightly` feature) and on
# the pinned nightly with `--features nightly`
rustup toolchain install stable --profile minimal > "$L/stable-install.log" 2>&1
rc=0; (cd "$C" && cargo +stable build -p creusot-std) > "$L/build-stable.log" 2>&1 || rc=$?
echo "build-stable rc=$rc $(rustc +stable --version 2>&1)" >> "$S"; [ "$rc" = 0 ] && ok build-stable || bad build-stable "rc=$rc"
rc=0; (cd "$C" && cargo build -p creusot-std --features nightly) > "$L/build-nightly.log" 2>&1 || rc=$?
echo "build-nightly rc=$rc" >> "$S"; [ "$rc" = 0 ] && ok build-nightly || bad build-nightly "rc=$rc"
cat "$S"
