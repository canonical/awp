#!/bin/sh
# cc-derive case (1) at level B (creusot-sdk-tree-review-1.md §4 and m1), with m5 and m7, under the
# prover set the batch put in place. One line per expectation in $OUT/cc-derive-1/summary.txt.
#   d1        checks/cc-derive-1.rs: translates; `vc_eq_Q_T`, `vc_eq_Qn`, `vc_partial_cmp_Qn`, `vc_f`
#             and `vc_fn_` prove (B1, B3); `vc_f_true` fails; a failing derived goal has its
#             failing sub-goals named
#   ord       checks/cc-derive-1-ord.rs (a derived `PartialOrd` on the generic `Q<T>`): recorded
#   d1-wrong  checks/cc-derive-1-wrong.rs: every derived goal of `Q` that proves in d1 must fail (B2)
#   caller-model  checks/s7-p4-caller-model.rs (m5): fails exactly vc_f_false vc_f_model_neg vc_f_true
#   s1c-goals (m7): s1c.sh's c1/c2 with their failing goals, and `impl_PartialEq_for_Q_T/eq.coma`
#             written by c2 (P1 fires)
. "$(dirname "$0")/lib.sh"
set +e
begin cc-derive-1
S=$OUT/cc-derive-1/summary.txt; L=$OUT/cc-derive-1
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$L/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
ok() { echo "$1 as-expected" >> "$S"; }
bad() { echo "$1 UNEXPECTED: $2" >> "$S"; }
SW=$HOME/.local/share/creusot
PRE=$(dirname "$(dirname "$(find "$SW" -path '*creusot/creusot/prelude.coma' | head -1)")")
subgoals() {  # subgoals <variant> <goal>: the failing children of <goal> and their labels
  d=$WORK/cc-derive-1/$1; fn=${2#vc_}
  jf=$(grep -l "\"$2\"" "$d"/why3find.proofs/*.json 2>/dev/null | head -1)
  [ -n "$jf" ] || { echo "$1 $2 no-proof-file"; return; }
  cf=$d/verif/$(basename "$jf" .json | sed 's/^verif\.//; s/\./\//g').coma
  od=$L/goals/$1-$fn; rm -rf "$od"; mkdir -p "$od"
  opam exec --switch="$SW" -- why3 -C "$HOME/.config/creusot/why3.conf" prove -L "$PRE" \
    --warn-off=unused_variable --warn-off=clone_not_abstract --warn-off=axiom_abstract \
    -a compute_specified -a split_vc -D why3 -o "$od" "$cf" > "$od.log" 2>&1
  python3 - "$jf" "$od" "$2" "$1" <<'PY'
import json, os, re, sys
jf, od, f, v = sys.argv[1:5]
tree = json.load(open(jf))["proofs"]["Coma"][f]
ch = tree["children"][0]["children"] if tree and "children" in tree else []
fail = [i for i, c in enumerate(ch) if c is None]
tasks = sorted(os.listdir(od), key=lambda x: [int(n) for n in re.findall(r"\d+", x)])
labels = []
for t in tasks:
    txt = open(os.path.join(od, t)).read(); g = txt[txt.rfind("goal "):]
    m = re.findall(r"\[@expl:([^\]]*)\]", g); labels.append(m[0] if m else "?")
print(v, f, "children=%d" % len(ch), "failing=%s" % fail,
      "labels=%s" % ([labels[i] for i in fail] if len(labels) == len(ch) else "count-mismatch(%d tasks)" % len(tasks)))
PY
}
for v in d1 d1-wrong; do
  src=$HERE/checks/cc-derive-1.rs; [ "$v" = d1-wrong ] && src=$HERE/checks/cc-derive-1-wrong.rs
  crate $v "$src"; run $v
  echo "$v failed=[$(g $v)]" >> "$S"
done
F1=$(g d1)
# (Creusot writes `fn_` as the module `fn`, goal `vc_fn`: job 98 mapped it wrongly, fixed after)
# a goal "proves" only if the crate translated with no ICE and the goal's .coma was written and
# proved (job 95: an ICE gave an empty failure list, which the first version read as "proves")
translated() { ! grep -q "^$1 rc=[0-9]* ice=yes" "$S" && [ -s "$L/$1.verif-files.txt" ]; }
coma() { grep -q "/$2.coma\$" "$L/$1.verif-files.txt" 2>/dev/null; }
for x in f:f fn:fn impl_PartialEq_for_Q_T/eq:eq_Q_T impl_PartialEq_for_Qn/eq:eq_Qn impl_PartialOrd_for_Qn/partial_cmp:partial_cmp_Qn; do
  c=${x%%:*}; gl=vc_${x#*:}
  if translated d1 && coma d1 "$c" && ! echo " $F1 " | grep -q " $gl "; then ok "d1-$gl-proves"; else bad "d1-$gl-proves" "$(grep '^d1 rc=' "$S") coma=$(coma d1 "$c" && echo yes || echo no) failed=[$F1]"; fi
done
translated d1 && echo " $F1 " | grep -q ' vc_f_true ' && ok d1-f_true-fails || bad d1-f_true-fails "$(grep '^d1 rc=' "$S") failed=[$F1]"
# the derived goals (B1): the failing sub-goals of Q's and Qn's, side by side
for x in $F1; do case "$x" in vc_eq_Q*|vc_ne_Q*|vc_partial_cmp_Q*|vc_lt_Q*|vc_le_Q*|vc_gt_Q*|vc_ge_Q*) subgoals d1 "$x" >> "$L/subgoals.txt";; esac; done
# B2: every derived goal of Q (T) that proves in d1 fails in d1-wrong
FW=$(g d1-wrong)
for x in $(grep -o 'vc_[a-z_]*_Q_T' "$L/d1.log" | sort -u); do
  inF1=$(echo " $F1 " | grep -c " $x "); inFW=$(echo " $FW " | grep -c " $x ")
  echo "B2 $x d1=$([ "$inF1" = 1 ] && echo fails || echo proves) d1-wrong=$([ "$inFW" = 1 ] && echo fails || echo proves)" >> "$S"
  [ "$inF1" = 0 ] && translated d1 && translated d1-wrong && { [ "$inFW" = 1 ] && ok "B2-$x" || bad "B2-$x" "proves with the wrong model"; }
done
# the derived `PartialOrd` of the generic `Q<T>`: with P1 narrowed to PartialEq (the person's
# decision of 2027-01-02), refused as at the pin: E0277 `T: DeepModel`, no ICE (job 97, before the
# narrowing: an ICE, "failed to normalize trait ref"). The bare pin's build as the control.
WT=$WORK/creusot-plain
for o in ord ordtotal; do   # a generic derived PartialOrd; and Ord (with Eq, PartialOrd)
  crate $o "$HERE/checks/cc-derive-1-$o.rs"; run $o
  crate $o-pin "$HERE/checks/cc-derive-1-$o.rs"; run $o-pin --creusot-rustc "$WT/target/release/creusot-rustc"
  for w in $o $o-pin; do echo "$w first-error: $(grep -a -m1 -A1 '^error' "$L/$w.log" | tr -s ' \n' ' ' | cut -c1-200) delayed: $(grep -a -c 'delayed at' "$L/$w.log")" >> "$S"; done
  if grep -q "^$o rc=[1-9][0-9]* ice=no" "$S" && grep -q 'DeepModel` is not satisfied' "$L/$o.log" && ! grep -q 'internal compiler error' "$L/$o.log"; then ok $o-E0277-no-ICE; else bad $o-E0277-no-ICE "$(grep "^$o rc=" "$S")"; fi
  grep -q "^$o-pin rc=[1-9][0-9]* ice=no" "$S" && grep -q 'DeepModel` is not satisfied' "$L/$o-pin.log" && ok $o-pin-E0277 || bad $o-pin-E0277 "$(grep "^$o-pin rc=" "$S")"
done
# the bare pin's controls for case (1): the generic derive refused (E0277), so P1 is what enables B1-B3
for v0 in d1 d1-wrong; do
  src=$HERE/checks/cc-derive-1.rs; [ "$v0" = d1-wrong ] && src=$HERE/checks/cc-derive-1-wrong.rs
  crate $v0-pin "$src"; run $v0-pin --creusot-rustc "$WT/target/release/creusot-rustc"
  grep -q "^$v0-pin rc=[1-9][0-9]* ice=no" "$S" && grep -q 'T: creusot_std::model::DeepModel` is not satisfied' "$L/$v0-pin.log" && ok "$v0-pin-E0277" || bad "$v0-pin-E0277" "$(grep "^$v0-pin rc=" "$S")"
done
# B2, asserted directly (creusot-p1-narrowed-review-1.md m3: the loop above reads goal names from
# d1.log, which names failing goals only, so it never ran)
translated d1-wrong && echo " $FW " | grep -q ' vc_eq_Q_T ' && ok B2-wrong-model-fails-vc_eq_Q_T || bad B2-wrong-model-fails-vc_eq_Q_T "$(grep '^d1-wrong rc=' "$S") failed=[$FW]"
# m4: a generic #[derive(PartialEq, Eq)] type: translates, the same goals as d1; the pin refuses it at PartialEq
crate eq "$HERE/checks/cc-derive-1-eq.rs"; run eq
crate eq-pin "$HERE/checks/cc-derive-1-eq.rs"; run eq-pin --creusot-rustc "$WT/target/release/creusot-rustc"
FE=$(g eq); echo "eq failed=[$FE] $(grep '^eq rc=' "$S")" >> "$S"
translated eq && [ "$FE" = "vc_f_true" ] && ! grep -q 'internal compiler error' "$L/eq.log" && ok eq-derive-translates-as-d1 || bad eq-derive-translates-as-d1 "$(grep '^eq rc=' "$S") failed=[$FE]"
echo "eq-pin first-error: $(grep -a -m1 -A1 '^error' "$L/eq-pin.log" | tr -s ' \n' ' ' | cut -c1-200)" >> "$S"
grep -q '^eq-pin rc=[1-9][0-9]* ice=no' "$S" && grep -q 'DeepModel` is not satisfied' "$L/eq-pin.log" && ok eq-pin-E0277 || bad eq-pin-E0277 "$(grep '^eq-pin rc=' "$S")"
# m5
crate caller-model "$HERE/checks/s7-p4-caller-model.rs"; run caller-model
[ "$(g caller-model)" = "vc_f_false vc_f_model_neg vc_f_true" ] && ok caller-model || bad caller-model "failed=[$(g caller-model)]"
# m7: s1c with its failing goals, and P1's output module
OUT=$L; export OUT; sh "$HERE/scripts/s1c.sh" > "$L/s1c.sh.out" 2>&1; OUT=${L%/cc-derive-1}; export OUT
for c in c1 c2; do echo "s1c-$c failed=[$(grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$L/s1c/$c.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//')]" >> "$S"; done
grep -q 'impl_PartialEq_for_Q_T/eq.coma' "$L/s1c/c2.verif-files.txt" && ok s1c-c2-P1-fires || bad s1c-c2-P1-fires "no impl_PartialEq_for_Q_T/eq.coma"
cat "$S"
