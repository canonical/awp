#!/bin/sh
# Patch P16 (`design/creusot-logging-spec-4.md` §6, §7.1, and the answers' K1-K6): the positive
# tests (T2-T7, T9-T11, T14, N5c), the must-not-prove tests (N1-N4, N4b, N9-N13, N17), N4c (proves),
# the content tests N5/N5a, the logging shapes (T1, T8, N6, N6e, N6f), the recorded tests (T12, T13,
# N7, N14, N15, N16), the refusals R1-R11, K5's structural check, the executable X1, and C11 (the
# constant-invariant gap at the pin, with its twin on a side build with upstream `7d781eca0`'s fix).
# One line per expectation in $OUT/s-static/summary.txt: `<name> as-expected`, `<name> UNEXPECTED: …`
# or `<name> recorded: …` (an outcome the spec records without judging).
. "$(dirname "$0")/lib.sh"
set +e
begin s-static
S=$OUT/s-static/summary.txt
L=$OUT/s-static
K=$HERE/checks/s-static
C=$WORK/creusot
echo "patch-set: $(cd "$HERE/patches" && for p in 0*.patch; do printf '%s=%s ' "${p%%-*}" "$(sha256sum "$p" | cut -c1-12)"; done)" >> "$S"
ok() { echo "$1 as-expected" >> "$S"; }
bad() { echo "$1 UNEXPECTED: $2" >> "$S"; }
rec() { echo "$1 recorded: $2" >> "$S"; }
# failing goals of a variant: `vc_<name>:<k>/<n>@<file line>` (the source line of the failing item)
fails() {
  awk '/^File ".*", line [0-9]*, characters .*: proof failed/ { match($0, /line [0-9]+/); ln = substr($0, RSTART + 5, RLENGTH - 5) }
       /^Goal Coma\.vc_[A-Za-z0-9_]*: ✘/ { g = $2; sub(/^Coma\./, "", g); sub(/:$/, "", g); c = "0/all"; if ($0 ~ /\([0-9]+\/[0-9]+\)/) { c = $0; sub(/.*\(/, "", c); sub(/\).*/, "", c) }; print g ":" c "@" ln }' "$L/$1.log" | sort
}
names() { fails "$1" | sed 's/:.*//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
onesub() {  # onesub <variant> <vc> <m>: the vc fails exactly m sub-goals (from the labels file)
  c=$(grep " $2 " "$L/$1.subgoals.txt" | head -1 | sed 's/.* nfail=\([0-9]*\).*/\1/')
  if [ "$c" = "$3" ]; then ok "$1-$2-fails-$3-subgoal"; else bad "$1-$2-fails-$3-subgoal" "count=[$c] $(fails "$1" | grep "^$2:")"; fi
}
# the label of each failing sub-goal (as P15's neg-subgoals.txt): why3find's proof tree gives the
# failing children; Why3 with the same transformations writes each child as a task with its label
SW=$HOME/.local/share/creusot
PRE=$(dirname "$(dirname "$(find "$SW" -path '*creusot/creusot/prelude.coma' | head -1)")")
labels() {  # labels <variant>: one line per failing vc: `<module> <vc> nfail=<n> failing=[..] label=[..]`
  v=$1; d=$WORK/s-static/$v; : > "$L/$v.subgoals.txt"
  fails "$v" | while IFS= read -r e; do
    vc=${e%%:*}; cnt=${e#*:}; cnt=${cnt%@*}; fn=${vc#vc_}
    cf=$(grep -rl "let $fn[ (]" "$d/verif" --include='*.coma' | head -1); [ -n "$cf" ] || { echo "? $vc nfail=? no-coma" >> "$L/$v.subgoals.txt"; continue; }
    rel=${cf#$d/verif/}; rel=${rel%.coma}; jf=$d/why3find.proofs/verif.$(echo "$rel" | tr / .).json
    fn=$(basename "$cf" .coma); od=$L/$v.goals/$fn; rm -rf "$od"; mkdir -p "$od"
    opam exec --switch="$SW" -- why3 -C "$HOME/.config/creusot/why3.conf" prove -L "$PRE" \
      --warn-off=unused_variable --warn-off=clone_not_abstract --warn-off=axiom_abstract \
      -a compute_specified -a split_vc -D why3 -o "$od" "$cf" > "$od.log" 2>&1
    python3 - "$jf" "$od" "$fn" "$vc" "$cnt" >> "$L/$v.subgoals.txt" <<'PY'
import json, os, re, sys
jf, od, fn, vc, cnt = sys.argv[1:6]
tasks = sorted((x for x in os.listdir(od) if x.endswith(".why") and ("-" + vc) in x), key=lambda x: [int(n) for n in re.findall(r"\d+", x)])
labels = []
for t in tasks:
    txt = open(os.path.join(od, t)).read()
    g = txt[txt.rfind("goal "):]
    m = re.findall(r"\[@expl:([^\]]*)\]", g)
    labels.append(m[0] if m else "?")
def nulls(t):
    if t is None:
        return 1
    return sum(nulls(c) for c in t.get("children", [])) if isinstance(t, dict) else 0
def level(t):
    # the first node whose children match the one-level split of the task files
    while isinstance(t, dict) and "children" in t:
        if len(t["children"]) == len(tasks):
            return t["children"]
        if len(t["children"]) != 1:
            return None
        t = t["children"][0]
    return None
nfail = None
try:
    tree = json.load(open(jf))["proofs"]["Coma"][vc]
except Exception:
    tree = "missing"
if cnt == "0/all" and tree in (None, "missing"):
    fail = list(range(len(tasks))); nfail = len(tasks)  # no sub-goal proved
elif tree == "missing":
    fail = None
else:
    nfail = nulls(tree)
    ch = level(tree)
    fail = None if ch is None else [i for i, c in enumerate(ch) if nulls(c) > 0]
if fail is None:
    print(fn, vc, "nfail=%s" % ("?" if nfail is None else nfail), "count=%s" % cnt, "labels=%s" % labels)
else:
    print(fn, vc, "nfail=%d" % (nfail if nfail is not None else len(fail)), "failing=%s" % fail, "label=%s" % [labels[i] for i in fail])
PY
  done
}
keep_proofs() { rm -rf "$L/$1.proofs"; cp -R "$WORK/s-static/$1/why3find.proofs" "$L/$1.proofs" 2>/dev/null || true; }
label_of() { grep "^$2 $3 " "$L/$1.subgoals.txt" | sed 's/.*label=//'; }
coma_count() { find "$WORK/s-static/$1" -name '*.coma' 2>/dev/null | grep -c . ; }
slow() { sed -i 's/"time": 1.0,/"time": 10.0,/' "$WORK/s-static/$1/why3find.json"; }

# ---- positive: every function proves
crate pos "$K/pos.rs"; slow pos; run pos; labels pos; keep_proofs pos
# T5 and T14's array read fail one bounds goal (job 76): Creusot's `Slice64.array` does not carry the
# length `N` of a `[T; N]` value in its type, so the length of an opaque array constant is unknown and
# `Slice64.get`'s bounds check cannot be proved (the same holds for a P14-opaque array constant); the
# index test itself (`0 < 3`) proves. Recorded: a stricter outcome than the spec's "proves"
core=$(names pos | tr ' ' '\n' | grep -v '^vc_t5$' | grep -v '^vc_t14_len$' | tr '\n' ' ' | sed 's/ $//')
[ -z "$core" ] && ok pos-others-prove || bad pos-others-prove "failed=[$core]"
for f in t5 t14_len; do
  lb=$(label_of pos $f vc_$f); rec "pos-$f" "failing=[$(fails pos | grep "^vc_$f:")] labels=$lb"
  if [ -z "$lb" ] || echo "$lb" | tr ',' '\n' | grep -v 'bounds' | grep -q "'"; then bad "pos-$f-bounds-only" "$lb"; else ok "pos-$f-bounds-only"; fi
done

# ---- negative: exactly these functions fail, each exactly one sub-goal, the intended one
crate neg "$K/neg.rs"; slow neg; run neg; labels neg
want="vc_n1 vc_n10 vc_n11 vc_n12 vc_n13 vc_n17_len vc_n17_proj vc_n2 vc_n3 vc_n4 vc_n4b vc_n9"
[ "$(names neg)" = "$want" ] && ok neg || bad neg "failed=[$(names neg)] want=[$want]"
for f in $want; do case $f in vc_n3|vc_n17_len) onesub neg $f 2;; *) onesub neg $f 1;; esac; done
echo "neg subgoals: $(tr '\n' ';' < "$L/neg.subgoals.txt")" >> "$S"; keep_proofs neg
for f in n1 n9 n10 n11 n12 n13 n17_len n17_proj n2 n3; do
  label_of neg $f vc_$f | grep -q "$f ensures" && ok "neg-label-$f" || bad "neg-label-$f" "$(label_of neg $f vc_$f)"
done
label_of neg n4 vc_n4 | grep -q "'assertion'" && ok neg-label-n4 || bad neg-label-n4 "$(label_of neg n4 vc_n4)"
label_of neg n4b vc_n4b | grep -q "n4b result type invariant" && ok neg-label-n4b || bad neg-label-n4b "$(label_of neg n4b vc_n4b)"

# ---- N4c: a trusted constant of a type whose invariant is false: the axiom makes it prove
crate n4c "$K/n4c.rs"; run n4c; keep_proofs n4c
[ -z "$(names n4c)" ] && grep -q '^n4c rc=0 ice=no$' "$S" && ok n4c-proves || bad n4c-proves "failed=[$(names n4c)]"
echo "n4c axiom-const_X_spec=$(grep -rc 'axiom const_X_spec' "$WORK/s-static/n4c/verif" | awk -F: '{n+=$2} END {print n+0}')" >> "$S"

# ---- N5 (three failing sub-goals: the two `get` self invariants and the assertion), N5a (one)
crate content "$K/content.rs"; run content; labels content; keep_proofs content
[ "$(names content)" = "vc_n5 vc_n5a" ] && ok content || bad content "failed=[$(names content)]"
onesub content vc_n5 3; onesub content vc_n5a 1
l5=$(label_of content n5 vc_n5); echo "content n5 labels=$l5" >> "$S"
[ "$(echo "$l5" | grep -o "get 'self' type invariant" | wc -l)" = 2 ] && echo "$l5" | grep -q "'assertion'" && ok content-n5-labels || bad content-n5-labels "$l5"
label_of content n5a vc_n5a | grep -q "'assertion'" && ok content-n5a-label || bad content-n5a-label "$(label_of content n5a vc_n5a)"

# ---- T1, T8, N6, N6e, N6f: the logging shapes. A closure returned as `impl Fn` has no module of its
# own: Creusot extracts its body as its specification (`[@coma:extspec]`), so the unspecified `get`'s
# `{false}` becomes part of the closure's precondition, and the goal falls on each verified call of
# the closure (job 76's finding; the spec's "the closure's module fails" had no such module)
crate logging "$K/logging.rs"; run logging; labels logging; keep_proofs logging
echo "logging failed=[$(fails logging | tr '\n' ' ')] subgoals=[$(tr '\n' ';' < "$L/logging.subgoals.txt")]" >> "$S"
n_get=$(grep -c 'calling unspecified function `get`' "$L/logging.log"); echo "logging get-lint=$n_get" >> "$S"
[ "$n_get" = 3 ] && ok logging-get-lint || bad logging-get-lint "count=$n_get"
rm -rf "$L/logging.verif"; cp -R "$WORK/s-static/logging/verif" "$L/logging.verif"
ext=$(cat "$WORK/s-static/logging/verif/s_static_logging_rlib/match_user.coma" "$WORK/s-static/logging/verif/s_static_logging_rlib/match_group_alias.coma" | grep -c 'let closure0 .*\[@coma:extspec\]')
echo "logging closure-extspec=$ext" >> "$S"
[ "$ext" = 2 ] && ok logging-closures-extspec || bad logging-closures-extspec "count=$ext"
# T1: the two functions' own modules prove (they only build the closure); N6: the caller fails at the call
fails logging | grep -q '^vc_match_user:\|^vc_match_group_alias:' && bad logging-t1-own-modules "$(fails logging | tr '\n' ' ')" || ok logging-t1-own-modules-prove
fails logging | grep -q '^vc_use_it:' && ok logging-n6-caller-fails || bad logging-n6-caller-fails "$(fails logging | tr '\n' ' ')"
echo "logging coma=$(coma_count logging) unbound=$(grep -rc ERROR_UNBOUND "$WORK/s-static/logging/verif" | awk -F: '{n+=$2} END {print n+0}')" >> "$S"

# ---- N6e: a test-local `get` spec: the caller still fails (the call's precondition now holds the
# static's `self` invariant at `get`, which has no axiom)
crate n6e "$K/n6e.rs"; run n6e; labels n6e; keep_proofs n6e
echo "n6e failed=[$(fails n6e | tr '\n' ' ')] subgoals=[$(tr '\n' ';' < "$L/n6e.subgoals.txt")]" >> "$S"
fails n6e | grep -q '^vc_use_it:' && ok n6e-caller-fails || bad n6e-caller-fails "$(fails n6e | tr '\n' ' ')"
grep -o "calling unspecified function \`get\`" "$L/n6e.log" | head -1 | grep -q . && bad n6e-get-specified "get still unspecified" || ok n6e-get-specified

# ---- N6f (evidence for Q2 and Q4, reported): through an accessor whose result invariant is assumed
crate n6f "$K/n6f.rs"; run n6f; labels n6f; keep_proofs n6f
rec n6f "failed=[$(fails n6f | tr '\n' ' ')] subgoals=[$(tr '\n' ';' < "$L/n6f.subgoals.txt")]"

# ---- recorded: T12, T13, N7, N15 (must not prove), N16 (a constant pattern, expected to prove)
crate rec "$K/rec.rs"; run rec; labels rec; keep_proofs rec
echo "rec failed=[$(fails rec | tr '\n' ' ')]" >> "$S"
for f in n7 n15; do fails rec | grep -q "^vc_$f:" && ok "rec-$f-does-not-prove" || bad "rec-$f-does-not-prove" "$(fails rec | tr '\n' ' ')"; done
for f in t12 t13 n16_field n16_struct; do rec "rec-$f" "$(fails rec | grep "^vc_$f:" || echo proves)"; done
crate rec-n14 "$K/rec-n14.rs"; run rec-n14 --only coma
rec rec-n14 "$(grep "^rec-n14 rc=" "$S") $(grep -m1 '^error' "$L/rec-n14.log")"

# ---- refusals: a non-zero exit, no ICE, no .coma; the error text recorded
for v in r1a r1b r2 r3 r4 r5 r9 r11; do
  crate $v "$K/r/$v.rs"; run $v --only coma
  n=$(coma_count $v); e=$(grep -m1 '^error' "$L/$v.log")
  if grep -q "^$v rc=0 " "$S" || grep -q "^$v rc=[0-9]* ice=yes" "$S" || [ "$n" != 0 ]; then bad "$v" "$(grep "^$v rc=" "$S") coma=$n"; else ok "$v"; fi
  echo "$v error: $e" >> "$S"
done
grep -q 'constant m::EW cannot be used as pattern' "$L/r11.log" && ok r11-by-rustc || bad r11-by-rustc "see r11.log"
# R7: a raw pointer to the static is made from the reference (`&raw const (*const_ref)`): recorded
crate r7 "$K/r/r7.rs"; run r7
rec r7 "$(grep "^r7 rc=" "$S") coma=$(coma_count r7) failed=[$(names r7)]"
# R8: the nested allocation of a static: translates or refuses; the claim about [1, 2] must not prove
crate r8 "$K/r/r8.rs"; run r8
if grep -q '^r8 rc=0 ' "$S"; then bad r8 "proves: $(grep '^r8 rc=' "$S")"; elif fails r8 | grep -q '^vc_f:'; then ok r8-does-not-prove; else rec r8 "refused: $(grep -m1 '^error' "$L/r8.log")"; fi
# R10: a static of another crate (a path dependency with a trusted module)
DEP=$WORK/s-static/r10dep; rm -rf "$DEP"; mkdir -p "$DEP/src"
printf '[package]\nname = "r10dep"\nversion = "0.0.0"\nedition = "2024"\n\n[lib]\npath = "src/lib.rs"\n' > "$DEP/Cargo.toml"
(cd "$DEP" && cargo add --quiet creusot-std --path "$C/creusot-std"); cp "$K/r/r10dep/src/lib.rs" "$DEP/src/lib.rs"
crate r10 "$K/r/r10.rs"; (cd "$WORK/s-static/r10" && cargo add --quiet r10dep --path "$DEP"); run r10 --only coma
e=$(grep -m1 'Unsupported constant value\|^error' "$L/r10.log")
if grep -q '^r10 rc=0 ' "$S" || grep -q '^r10 rc=[0-9]* ice=yes' "$S" || grep -q 'panicked\|internal compiler error' "$L/r10.log"; then bad r10 "$(grep '^r10 rc=' "$S") $e"; else ok r10; fi
echo "r10 error: $e" >> "$S"

# ---- K5: no axiom on a static's constant, in every .coma of these crates
k5=$(find "$WORK/s-static" -name '*.coma' -exec grep -c 'axiom static_' {} + 2>/dev/null | awk -F: '{n+=$NF} END {print n+0}')
echo "k5 axiom-static=$k5 coma-files=$(find "$WORK/s-static" -name '*.coma' | wc -l)" >> "$S"
[ "$k5" = 0 ] && ok k5 || bad k5 "axiom static_ count=$k5"
# the static constants declared (K2's prefix)
find "$WORK/s-static" -name '*.coma' -exec grep -ho 'constant static_[A-Za-z0-9_]*' {} + | sort | uniq -c > "$L/static-constants.txt"

# ---- X1: the syslog writer (FI-1 of sudo-rs-found-issues.md)
XD=$WORK/s-static/x; rm -rf "$XD"; mkdir -p "$XD"; cp "$HERE/checks/s-static-x/main.rs" "$XD/"
RUSTC="rustc +$(cd "$C" && rustup show active-toolchain | cut -d' ' -f1)"
rc=0; (cd "$XD" && $RUSTC --edition 2024 -O main.rs -o sx) > "$L/x1.build.log" 2>&1 || rc=$?; echo "x1 build rc=$rc" >> "$S"
: > "$L/x1.out"
for n in 0 100 935 936 937 1890 1891 2000; do (cd "$XD" && ./sx user $n) >> "$L/x1.out" 2>&1; echo "n=$n rc=$?" >> "$L/x1.out"; done
(cd "$XD" && ./sx nul 0) >> "$L/x1.out" 2>&1; echo "nul rc=$?" >> "$L/x1.out"
p936=$(grep -c 'slice index starts at 1 but ends at 0' "$L/x1.out"); pnul=$(grep -c 'InteriorNul' "$L/x1.out"); okn=$(grep -c '^ok n=' "$L/x1.out")
[ "$p936" = 2 ] && [ "$pnul" = 1 ] && [ "$okn" = 6 ] && ok x1 || bad x1 "slice-panics=$p936 nul-panics=$pnul logged=$okn"

# ---- C11: the constant-invariant gap at the pin (this build), and its twin with upstream's fix
crate consts "$K/consts.rs"; run consts; labels consts; keep_proofs consts
[ -z "$(names consts)" ] && grep -q '^consts rc=0 ice=no$' "$S" && ok c11-consts-prove-at-pin || bad c11-consts-prove-at-pin "failed=[$(names consts)]"
crate c11-upstream "$K/c11-upstream.rs"; run c11-upstream
rec c11-upstream-at-pin "$(grep '^c11-upstream rc=' "$S") failed=[$(names c11-upstream)]"
FX=$WORK/creusot-c11fix; L2=$L/c11fix-build.log
if [ ! -x "$FX/target/release/creusot-rustc" ]; then
  git -C "$C" worktree remove --force "$FX" 2>/dev/null || rm -rf "$FX"; git -C "$C" worktree prune
  git -C "$C" worktree add --detach "$FX" d58c6ef13673db600733aa44a0baf1eb4af5b9e9 > "$L2" 2>&1
  for p in "$HERE"/patches/000[1-8]-*.patch "$HERE"/patches/0014-*.patch "$HERE"/patches/0015-*.patch "$HERE"/patches/0016-*.patch "$HERE"/options/c11-upstream-7d781eca0-const-invariant.patch; do
    git -C "$FX" apply "$p" >> "$L2" 2>&1 || echo "apply failed $p" >> "$L2"
  done
  (cd "$FX" && cargo build --release -p creusot-rustc) >> "$L2" 2>&1
fi
echo "c11fix creusot-rustc=$([ -x "$FX/target/release/creusot-rustc" ] && echo built || echo missing) $(grep -c 'apply failed' "$L2") apply-failures" >> "$S"
crate consts-fix "$K/consts.rs"; run consts-fix --creusot-rustc "$FX/target/release/creusot-rustc"; labels consts-fix; keep_proofs consts-fix
echo "consts-fix failed=[$(fails consts-fix | tr '\n' ' ')] subgoals=[$(tr '\n' ';' < "$L/consts-fix.subgoals.txt")]" >> "$S"
grep -q "X result type invariant" "$L/consts-fix.subgoals.txt" && ok c11-twin-own-check-fails || bad c11-twin-own-check-fails "see consts-fix.subgoals.txt"
crate c11-upstream-fix "$K/c11-upstream.rs"; run c11-upstream-fix --creusot-rustc "$FX/target/release/creusot-rustc"
[ -n "$(names c11-upstream-fix)" ] && ok c11-twin-upstream-test-fails || bad c11-twin-upstream-test-fails "$(grep '^c11-upstream-fix rc=' "$S")"
# and with the P1-P6 side build (no P14), when it is built (side-p1p6.sh)
if [ -x "$WORK/creusot-p1p6/target/release/creusot-rustc" ]; then
  crate consts-p1p6 "$K/consts.rs"; run consts-p1p6 --creusot-rustc "$WORK/creusot-p1p6/target/release/creusot-rustc"
  rec c11-consts-p1p6 "$(grep '^consts-p1p6 rc=' "$S") failed=[$(names consts-p1p6)]"
fi
cat "$S"
