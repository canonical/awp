#!/usr/bin/env bash
# Real Frama-C/WP tests of the frama-c-sdk SDK, in a throwaway workshop.
#
#   sdks/frama-c-sdk/tests/run.sh                  base ubuntu@24.04
#   BASE=ubuntu@26.04 sdks/frama-c-sdk/tests/run.sh
#   KEEP=1 ...                                       keep the workshop
#   SDK=frama-c-sdk ...                            SDK to test (default
#                                                    try-frama-c-sdk, the
#                                                    one `sdkcraft try` packed)
#   LOGDIR=dir ...                                   keep every check's
#                                                    frama-c output there
#   REUSE=<project dir> NAME=<workshop> ...          run the checks in an
#                                                    already launched workshop
#                                                    (no launch, no removal)
#
# Copies cases/ into a temporary project (mounted at /project), runs each
# check in the workshop, prints PASS:/FAIL: per check and a SUMMARY: line.
# Exit 0 only if every check passed. See README.md for what each case checks.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
BASE=${BASE:-ubuntu@24.04}
SDK=${SDK:-try-frama-c-sdk}
NAME=${NAME:-framac-tests}
REUSE=${REUSE:-}
TIMEOUT=10                       # -wp-timeout, as the frama-c skills use

PASS=0 FAIL=0
pass() { PASS=$((PASS + 1)); echo "PASS: $1"; }
fail() { FAIL=$((FAIL + 1)); echo "FAIL: $1: ${2:-}"; }

if [ -n "$REUSE" ]; then
    P=$REUSE
    rm -rf "$P/cases"
else
    P=$(mktemp -d "${TMPDIR:-/tmp}/frama-c-sdk-tests.XXXXXX")
    mkdir -p "$P/.workshop"
    printf 'name: %s\nbase: %s\nsdks:\n  - name: %s\n' "$NAME" "$BASE" "$SDK" \
        > "$P/.workshop/$NAME.yaml"
fi
cp -a "$HERE/cases" "$P/cases"
# The opt-in shift lemma (decision D6), from the templates (one source).
OPTIN=$HERE/../../../templates/c/tools/frama-c-patches/lsl-mul-pow2-regression/mitigation-1-optin
mkdir -p "$P/cases/shift-optin"
cp -a "$OPTIN/shift_optin.h" "$OPTIN/wp-library" "$P/cases/shift-optin/"
# wp-cbits-mask-partition (cbits-z-proofs): the proofs over Z of the patch set,
# the check files zcheck-gen.py writes on the host from the axioms and the
# translation table, and an Admitted copy (one source: the templates).
ZC=$HERE/../../../templates/c/tools/frama-c-patches/wp-cbits-bound-lemmas
mkdir -p "$P/cases/zcheck/shipped" "$P/cases/zcheck/gen"
cp -a "$ZC"/*_Z.v "$P/cases/zcheck/shipped/"
ZROWS=$(python3 "$ZC/zcheck-gen.py" --rows | awk -F'\t' '$2 == "proved over `Z`" {print $1 " " $3}')
while read -r a how; do
    [ "$how" = mechanical ] || continue
    python3 "$ZC/zcheck-gen.py" --check-file "$a" > "$P/cases/zcheck/gen/Check_$a.v" \
        || echo "zcheck-gen.py refused $a" > "$P/cases/zcheck/gen/Check_$a.v.refused"
done <<<"$ZROWS"
for a in land_lor_partition land_lor_partition_u64; do      # the axioms of the fixtures
    [ -f "$P/cases/zcheck/gen/Check_$a.v" ] || python3 "$ZC/zcheck-gen.py" --check-file "$a" > "$P/cases/zcheck/gen/Check_$a.v"
done
sed 's/^Qed\.$/Admitted./' "$ZC/land_lor_partition_Z.v" > "$P/cases/zcheck/gen/admitted_Z.v"
# The signatures (README, Admission): no row signed `agent:` or PENDING-PERSON ships.
ZSIG=$(python3 "$ZC/zcheck-gen.py" --signatures 2>&1) && ZSIG=
# The scripts of the cc driver that the ppov-* checks run (one source).
TB=$HERE/../../../templates
mkdir -p "$P/cases/ppov/bin"
cp -a "$TB/c/tools/bin/cc-insert.sh" "$TB/c/tools/bin/cc-run-options.txt" "$TB/c/tools/bin/cc-baseline-verify.sh" \
    "$TB/c/tools/bin/framac-provers.sh" "$TB/c/tools/bin/cc-builtins.txt" "$TB/common/tools/bin/cc-lint.sh" "$P/cases/ppov/bin/"
# The patch set: a record names the stamp of the installed Frama-C, which
# the gate and C-V15 compare with the digest of frama-c-patches/.
cp -a "$TB/c/tools/frama-c-patches" "$P/cases/ppov/frama-c-patches"
# The script of the SDK's health check (hooks/check-health), as the workshop
# user runs it, to run it again with a macsl that does not load.
sed -n "/runuser -u workshop -- bash -lc '\$/,/' 2>&1); then\$/p" "$HERE/../hooks/check-health" \
    | sed -e '1d' -e "\$s/' 2>&1); then\$//" > "$P/cases/check-health.sh"
LOGDIR=${LOGDIR:-}
[ -n "$LOGDIR" ] && mkdir -p "$LOGDIR"

cleanup() {
    if [ -n "$REUSE" ]; then
        rm -rf "$P/cases"
    elif [ "${KEEP:-0}" = 1 ]; then
        echo "INFO: keeping the workshop; project $P (workshop -p $P remove $NAME)"
    else
        workshop -p "$P" remove "$NAME" >/dev/null 2>&1 || true
        rm -rf "$P"
    fi
}
trap cleanup EXIT

# Runs a command in the workshop, in a fresh copy of the cases (so WP's
# session and output files never leak from one check to the next). Ends the
# output with "EXIT=<status of the command>".
wx() { workshop -p "$P" exec "$NAME" -- bash -lc "$1" 2>&1; }
run() {   # run <check> <command>
    local out
    out=$(wx "W=\$(mktemp -d) && cp -a /project/cases/. \"\$W\" && cd \"\$W\" && { $2; } 2>&1; echo EXIT=\$?")
    [ -n "$LOGDIR" ] && printf '%s\n' "$out" > "$LOGDIR/$1.log"
    printf '%s\n' "$out"
}
last() { tail -"${2:-4}" <<<"$1" | tr '\n' ' '; }

# WP's flags, as the frama-c skills run it.
WP="frama-c -wp -wp-rte -wp-timeout $TIMEOUT -wp-cache none"

# No parse error, no crash: frama-c exited 0 and printed a WP summary.
clean_run() {
    grep -qx "EXIT=0" <<<"$1" && grep -qE "Proved goals: +[0-9]+ / [0-9]+" <<<"$1" \
        && ! grep -qE "User Error|Fatal error|Unexpected error|aborted|Plug-in .* aborted" <<<"$1"
}
# All goals proved, and there is at least one.
all_proved() {
    clean_run "$1" && grep -qE "Proved goals: +([1-9][0-9]*) / \1$" <<<"$1"
}
# Some goal is unproved, and a goal whose name matches $2 is among them.
unproved() {
    clean_run "$1" || return 1
    grep -qE "Proved goals: +([0-9]+) / ([0-9]+)$" <<<"$1" || return 1
    ! grep -qE "Proved goals: +([0-9]+) / \1$" <<<"$1" || return 1
    grep -qE "^\[wp\] \[(Timeout|Unknown|Failed|Stepout|Valid\?|Unsuccess)[^]]*\] .*$2" <<<"$1"
}
# Number of goals a prover proved, from WP's summary ("  Alt-Ergo 2.6.4: 12").
proved_by() { sed -nE "s/^ +$2 [^:]*: +([0-9]+).*/\1/p" <<<"$1" | head -1; }

t0=$(date +%s)
if [ -z "$REUSE" ]; then
    echo "--- launching $SDK on $BASE in $P"
    if workshop -p "$P" launch "$NAME"; then pass launch
    else fail launch "workshop launch failed"; workshop -p "$P" changes 2>&1 | tail -5; exit 1; fi
    echo "INFO: launch took $(( $(date +%s) - t0 ))s"
fi
info=$(workshop -p "$P" info "$NAME" 2>&1)
grep -qE "^status: +ready" <<<"$info" && pass health || fail health "$(last "$info" 6)"

# --- the installation ---------------------------------------------------
out=$(run version 'frama-c -version; why3 --version; alt-ergo --version; z3 --version; cvc5 --version')
grep -q "^34\.0" <<<"$out" && grep -q "Why3 platform, version 1\.8" <<<"$out" \
    && grep -qE "^v?2\.6\.4" <<<"$out" && grep -q "Z3 version" <<<"$out" \
    && grep -q "^This is cvc5 version 1\.2\.0" <<<"$out" \
    && pass versions || fail versions "$(last "$out" 6)"

out=$(run wp-list-provers 'frama-c -wp-list-provers')
grep -qiE "Alt-Ergo +2\.6\.4" <<<"$out" && grep -qiE "Z3 +[0-9]" <<<"$out" \
    && grep -qiE "Coq +8\.20\.1" <<<"$out" && grep -qiE "CVC5 +1\.2\.0" <<<"$out" \
    && pass wp-list-provers || fail wp-list-provers "$(last "$out" 8)"

out=$(run why3-provers 'why3 config list-provers')
grep -qE "^Coq 8\.20\.1" <<<"$out" && grep -qE "^Alt-Ergo 2\.6\.4" <<<"$out" \
    && grep -qE "^Z3 " <<<"$out" && grep -qE "^CVC5 1\.2\.0" <<<"$out" \
    && ! grep -q partial <<<"$out" \
    && pass why3-provers || fail why3-provers "$(last "$out" 6)"

# The switch's coqc is not on PATH (it would shadow rocq's Rocq).
out=$(run no-coqc 'command -v coqc || echo none')
grep -qx none <<<"$out" && pass no-coqc-on-path || fail no-coqc-on-path "$(last "$out")"

# The patched sources are installed, and WP's share has the patched cbits.
out=$(run sources 'ls "$FRAMA_C_SDK_SRC"/src/kernel/internals/typing/cabs2cil.ml && grep -c has_unsized_flexible_array_member "$FRAMA_C_SDK_SRC"/src/kernel/internals/typing/cabs2cil.ml && grep -c land_le_l "$(frama-c -print-share-path)/wp/why3/frama_c_wp/cbits.mlw"')
grep -qx "EXIT=0" <<<"$out" && pass patched-sources || fail patched-sources "$(last "$out")"

# Alt-Ergo's non-commercial licence ships with the SDK (spec open point 11).
out=$(run licence 'ls /opt/frama-c-sdk/share/licenses/alt-ergo/')
grep -qx "LICENSE.md" <<<"$out" && grep -qx "OCamlPro-Non-Commercial-License.txt" <<<"$out" \
    && pass alt-ergo-licence || fail alt-ergo-licence "$(last "$out")"

# CVC5's static-gpl binary is GPL-3.0; its licence ships with the SDK.
out=$(run cvc5-licence 'ls /opt/frama-c-sdk/share/licenses/cvc5/')
grep -qx "COPYING" <<<"$out" && grep -qx "GPL-3.0.txt" <<<"$out" \
    && grep -qx "NOTICE.md" <<<"$out" \
    && pass cvc5-licence || fail cvc5-licence "$(last "$out")"

# The health check fails when macsl does not load: its script, run with
# FRAMA_C_SDK_MACSL naming a missing file, then a truncated copy of the
# module. (`frama-c -load-module X -version` exits 0 on 34.0 even then,
# which is why the hook runs -macsl-list-contexts.)
out=$(run health-script 'bash check-health.sh && echo HEALTH-OK')
grep -qx HEALTH-OK <<<"$out" && pass health-script || fail health-script "$(last "$out")"
out=$(run neg-health-macsl 'for m in "$PWD/missing.cmxs" "$PWD/broken.cmxs"; do
        head -c 4096 "$FRAMA_C_SDK_MACSL" > broken.cmxs
        if FRAMA_C_SDK_MACSL=$m bash check-health.sh; then echo "HEALTH-OK $m"; else echo "HEALTH-FAILS $m"; fi
    done; frama-c -load-module "$PWD/broken.cmxs" -version >/dev/null 2>&1 && echo VERSION-EXITS-0')
[ "$(grep -c "^HEALTH-FAILS" <<<"$out")" = 2 ] && ! grep -q "^HEALTH-OK" <<<"$out" \
    && pass "neg-health-macsl$(grep -q VERSION-EXITS-0 <<<"$out" && echo ': -version alone exits 0')" \
    || fail neg-health-macsl "$(last "$out" 6)"

# --- the provers on their own ------------------------------------------
out=$(run why3-prove 'why3 prove -P alt-ergo why3/arith.mlw; why3 prove -P z3 why3/arith.mlw; why3 prove -P cvc5 why3/arith.mlw')
[ "$(grep -cE "Valid" <<<"$out")" -ge 3 ] && grep -qx "EXIT=0" <<<"$out" \
    && pass why3-prove || fail why3-prove "$(last "$out" 6)"

# --- positive cases: every goal proved ---------------------------------
for c in arrays pointers rte behaviors; do
    out=$(run "$c" "$WP -wp-prover alt-ergo,z3 $c.c")
    if all_proved "$out"; then pass "$c: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")"
    else fail "$c" "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -8 | tr '\n' ' ')"; fi
done

# -wp-rte really generated runtime-error goals (overflow among them).
out=$(run rte-goals "frama-c -rte rte.c -then -print | grep -oE 'assert rte: [a-z_]+' | sort | uniq -c")
grep -q signed_overflow <<<"$out" && grep -q index_bound <<<"$out" \
    && grep -q division_by_zero <<<"$out" && grep -q shift <<<"$out" \
    && pass "rte-goals: $(grep -oE '[0-9]+ assert rte: [a-z_]+' <<<"$out" | sed 's/assert rte: //' | tr '\n' ' ')" \
    || fail rte-goals "$(last "$out" 8)"

# complete/disjoint behaviors produce goals of their own.
out=$(run behavior-goals "$WP -wp-prover alt-ergo,z3 -wp-report-json r.json behaviors.c && grep -oE '\"[a-z_]*(complete|disjoint)[a-z_]*\"' r.json | sort -u")
grep -q typed_sign_complete <<<"$out" && grep -q typed_sign_disjoint <<<"$out" \
    && grep -q typed_clamp_complete <<<"$out" && grep -q typed_clamp_disjoint <<<"$out" \
    && pass behavior-goals || fail behavior-goals "$(last "$out" 6)"

# Each prover on its own, and the prover WP reports is the one asked for.
# (Z3 5.1.0 alone times out on a binary_search invariant, so pointers.c.)
for pr in alt-ergo z3; do
    case $pr in alt-ergo) label=Alt-Ergo other=Z3 ;; z3) label=Z3 other=Alt-Ergo ;; esac
    out=$(run "prover-$pr" "$WP -wp-prover $pr pointers.c behaviors.c")
    n=$(proved_by "$out" "$label"); m=$(proved_by "$out" "$other")
    if all_proved "$out" && [ "${n:-0}" -gt 0 ] && [ -z "$m" ]; then
        pass "prover-$pr: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), $label: $n"
    else
        fail "prover-$pr" "$(grep -E "^\[wp\] \[|Proved goals|^ +[A-Z][a-zA-Z0-9-]+ *[0-9.]*:|rror" <<<"$out" | head -10 | tr '\n' ' ')"
    fi
done
# The same, with the exact Why3 prover names -wp-list-provers lists ([Alt-Ergo:2.6.4]).
out=$(run prover-why3 "$WP -wp-prover \$(frama-c -wp-list-provers | grep -oE '\[(Alt-Ergo|Z3|CVC5):[0-9.]+\]' | tr -d '[]' | paste -sd,) pointers.c")
all_proved "$out" && pass "prover-why3: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail prover-why3 "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -8 | tr '\n' ' ')"

# The skills' x86_64 machdep.
out=$(run machdep "$WP -machdep gcc_x86_64 -wp-prover alt-ergo,z3 arrays.c pointers.c")
all_proved "$out" && pass "machdep-x86_64: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail machdep-x86_64 "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -8 | tr '\n' ' ')"

# --- negative cases: the named goal must stay unproved -----------------
neg() {   # neg <check> <file> <goal regex> [extra flags]
    local out
    out=$(run "neg-$1" "$WP -wp-prover alt-ergo,z3 ${4:-} neg/$2")
    if unproved "$out" "$3"; then
        pass "neg-$1: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), unproved: $(grep -E "^\[wp\] \[[A-Z]" <<<"$out" | grep -oE "typed_[a-zA-Z0-9_]+" | tr '\n' ' ')"
    else
        fail "neg-$1" "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
    fi
}
neg wrong-post        wrong_post.c           'typed_add_small_ensures_wrong_post'
neg off-by-one        off_by_one.c           'typed_zero_assert_rte_mem_access'
neg missing-loop-assigns missing_loop_assigns.c 'typed_zero_loop_assigns'
neg overflow          overflow.c             'typed_add_assert_rte_signed_overflow'
neg not-separated     not_separated.c        'typed_incr_first_ensures_q_unchanged'
neg not-complete      behaviors.c            'typed_sign_complete'
neg not-disjoint      behaviors.c            'typed_succ_disjoint'
# --- configuration requirements (design/configuration-requirements.md, test 18)
# One contract: a requires on the runtime switch makes the property proved,
# without it the property is unproved; WP alone cannot tell the two apart.
out=$(run config-one-restricted "$WP -wp-prover alt-ergo,z3 -cpp-extra-args=-DRESTRICT config/one.c")
all_proved "$out" && pass "config-one-restricted: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail config-one-restricted "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
neg config-one-honest ../config/one.c 'typed_toy_open_ensures_never_reopened'
# Two behaviours: proved, and under the restricting requires the smoke test
# finds behaviour lax dead.
out=$(run config-two "$WP -wp-prover alt-ergo,z3 config/two.c")
all_proved "$out" && pass "config-two: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail config-two "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
out=$(run config-two-smoke "$WP -wp-prover alt-ergo,z3 -wp-smoke-tests -cpp-extra-args=-DRESTRICT config/two.c")
grep -iE "doomed|dead" <<<"$out" | grep -q lax \
    && pass config-two-smoke-dead-lax || fail config-two-smoke-dead-lax "$(grep -iE "doomed|dead|smoke|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
out=$(run config-two-smoke-honest "$WP -wp-prover alt-ergo,z3 -wp-smoke-tests config/two.c")
clean_run "$out" && ! grep -qiE "Doomed|\[Failed\]" <<<"$out" \
    && pass config-two-smoke-honest || fail config-two-smoke-honest "$(grep -iE "doomed|smoke|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"

# The right postcondition next to the wrong one is still proved (WP is not
# just failing everything in that file).
out=$(run neg-wrong-post-right "$WP -wp-prover alt-ergo,z3 -wp-prop right_post neg/wrong_post.c")
all_proved "$out" && pass neg-wrong-post-right-proved \
    || fail neg-wrong-post-right-proved "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"

# --- macsl (HAPPY meta-properties), as the frama-c-monitoring skill runs it
MACSL='frama-c -no-autoload-plugins -load-module "$FRAMA_C_SDK_MACSL" -load-plugin wp -macsl'
out=$(run macsl-contexts 'frama-c -load-module "$FRAMA_C_SDK_MACSL" -macsl-list-contexts')
grep -q writing <<<"$out" && grep -q total <<<"$out" && grep -qx "EXIT=0" <<<"$out" \
    && pass macsl-list-contexts || fail macsl-list-contexts "$(last "$out")"
# Instrumentation happened: one no_tamper assertion per write site.
out=$(run macsl-print "$MACSL macsl.c -then -print")
n=$(grep -cE "assert macsl: no_tamper: meta:" <<<"$out")
[ "$n" -ge 3 ] && grep -qx "EXIT=0" <<<"$out" && pass "macsl-instrumented: $n sites" \
    || fail macsl-instrumented "$n no_tamper sites; $(last "$out" 6)"
out=$(run macsl "$MACSL -wp -wp-rte -wp-prover alt-ergo,z3 -wp-timeout $TIMEOUT -wp-cache none macsl.c")
all_proved "$out" \
    && pass "macsl-prove: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail macsl-prove "$(grep -E "^\[wp\] \[|Proved goals|rror|macsl" <<<"$out" | head -8 | tr '\n' ' ')"
out=$(run neg-macsl "$MACSL -wp -wp-rte -wp-prover alt-ergo,z3 -wp-timeout $TIMEOUT -wp-cache none neg/macsl.c")
if unproved "$out" 'typed_tamper_assert' \
    && ! grep -qE "^\[wp\] \[[A-Z][a-z]+\] .*typed_set_pub" <<<"$out"; then
    pass "neg-macsl: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")"
else
    fail neg-macsl "$(grep -E "^\[wp\] \[|Proved goals|rror|macsl" <<<"$out" | head -8 | tr '\n' ' ')"
fi

# --- Coq through WP: the lemma SMT cannot prove, with a saved script ---
COQ_SESS='mkdir -p sess/interactive && cp coq/*.v sess/interactive/'
out=$(run coq-smt-fails "$WP -wp-prover alt-ergo,z3 -wp-timeout 5 -wp-prop sum_nonneg coq/sum.c")
unproved "$out" 'lemma_sum_nonneg' && pass coq-smt-alone-fails \
    || fail coq-smt-alone-fails "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
out=$(run coq-prove "$COQ_SESS && $WP -wp-prover coq -wp-session sess -wp-prop sum_nonneg coq/sum.c")
all_proved "$out" && [ "$(proved_by "$out" Coq)" = 1 ] && pass "coq-script: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail coq-script "$(grep -E "^\[wp\] \[|Proved goals|rror|script|Coq" <<<"$out" | head -8 | tr '\n' ' ')"
# The whole file: the lemma by Coq, the function by SMT (its loop uses it).
out=$(run coq-full "$COQ_SESS && $WP -wp-prover alt-ergo,z3,coq -wp-session sess coq/sum.c")
all_proved "$out" && [ "$(proved_by "$out" Coq)" = 1 ] && pass "coq-and-smt: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail coq-and-smt "$(grep -E "^\[wp\] \[|Proved goals|rror|script|Coq" <<<"$out" | head -8 | tr '\n' ' ')"
# A broken script must not prove it.
out=$(run neg-coq "mkdir -p sess/interactive && for f in coq/*.v; do sed 's/lia\\./idtac./' \"\$f\" > sess/interactive/\$(basename \"\$f\"); done && $WP -wp-prover coq -wp-session sess -wp-prop sum_nonneg coq/sum.c")
unproved "$out" 'lemma_sum_nonneg' && pass neg-coq-bad-script \
    || fail neg-coq-bad-script "$(grep -E "^\[wp\] \[|Proved goals|rror|Coq" <<<"$out" | head -6 | tr '\n' ' ')"

# --- the patch set (frama-c-patches): one reproducer per patch ---------
# The reproducers of design/frama-c-upstream/ (auto-wp repository). Each
# check fails on stock Frama-C and passes on the patched build; for the three
# soundness patches the check is that the FALSE property stays unproved.
patch_parses() {   # patch_parses <check> <frama-c arguments>
    local out
    out=$(run "$1" "frama-c $2")
    if grep -qx "EXIT=0" <<<"$out" && ! grep -qE "User Error|Failure|aborted" <<<"$out"; then pass "$1"
    else fail "$1" "$(grep -E "Error|Failure|aborted|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"; fi
}
patch_proved() {   # patch_proved <check> <WP arguments>
    local out
    out=$(run "$1" "$WP -wp-prover alt-ergo,z3 $2")
    if all_proved "$out"; then pass "$1: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")"
    else fail "$1" "$(grep -E "^\[wp\] \[|Proved goals|rror|Failure|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"; fi
}
patch_unproved() {   # patch_unproved <check> <goal regex> <WP arguments>
    local out
    out=$(run "$1" "$WP -wp-prover alt-ergo,z3 $3")
    if unproved "$out" "$2"; then pass "$1: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), unproved: $(grep -E "^\[wp\] \[[A-Z]" <<<"$out" | grep -oE "(typed|bytes)_[a-zA-Z0-9_]+" | tr '\n' ' ')"
    else fail "$1" "$(grep -E "^\[wp\] \[|Proved goals|rror|Failure|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"; fi
}
# 0001: -wp-model bytes on an unknown-size array no longer aborts.
out=$(run patch-0001 "$WP -wp-model bytes -wp-prover alt-ergo,z3 patches/p0001.c")
clean_run "$out" && ! grep -q "Sizeof unknown-size array" <<<"$out" \
    && pass "patch-0001-bytes-unknown-size-array: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail patch-0001-bytes-unknown-size-array "$(grep -E "Failure|aborted|Proved goals|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"
# 0002: a GNU zero-length array in a non-final field.
out=$(run patch-0002 'frama-c -machdep gcc_x86_64 patches/zero_length_nonfinal.c -print')
grep -qx "EXIT=0" <<<"$out" && grep -q "struct outer" <<<"$out" \
    && pass patch-gnu-zero-length-nonfinal || fail patch-gnu-zero-length-nonfinal "$(last "$out")"
# 0008: `calls` binds the calls hoisted out of a cast and an `if` condition.
patch_proved patch-0008-calls-hoisted patches/p0008.c
# 0009, 0010, 0011: SOUNDNESS. The false property is not proved.
patch_unproved patch-0009-sound-init-const 'typed_g_ensures_bad' patches/p0009.c
patch_unproved patch-0010-sound-comprehension 'typed_caller_assert_keep' patches/p0010.c
patch_unproved patch-0010-sound-stored-address 'typed_caller_assert_keep' patches/p0010b.c
out=$(run patch-0011 "$WP -wp-prover alt-ergo,z3 -wp-model bytes -machdep gcc_x86_64 patches/p0011.c")
if unproved "$out" 'bytes_f_check_stride_false' && unproved "$out" 'bytes_f_check_oob' \
    && ! grep -qE "^\[wp\] \[[A-Z][a-z]+\] .*bytes_f_check_stride_true" <<<"$out"; then
    pass "patch-0011-sound-void-stride: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), stride_true proved"
else
    fail patch-0011-sound-void-stride "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
fi
# 0012: -wp-rte generates the function_pointer goal (\valid_function), and
# WP proves it when the pointer is known; it stays unproved for a pointer
# that may be NULL (so the goal exists and is not proved by default).
out=$(run patch-0012 "$WP -wp-prover alt-ergo,z3 patches/p0012.c")
all_proved "$out" && ! grep -qE "valid_function (not|is not)|Skipped RTE guards: invalid function pointer" <<<"$out" \
    && pass "patch-0012-valid-function: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail patch-0012-valid-function "$(grep -E "^\[wp\] \[|Proved goals|valid_function|Skipped|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
patch_unproved patch-0012-null-pointer 'typed_call_assert_rte_function_pointer' patches/p0012neg.c
# 0013: two indirect calls in one statement under one `calls`: no abort.
patch_proved patch-0013-calls-two-indirect "-rte-no-pointer-call patches/p0013.c"
# 0012 and 0013 together: the same unit with the function-pointer guards of
# -wp-rte (0012), one per indirect call, each bound by `calls` (0013).
out=$(run patch-0012-0013 "$WP -wp-prover alt-ergo,z3 -wp-report-json r.json patches/p0013.c && grep -oE '\"[a-z_]*function_pointer[a-z_0-9]*\"' r.json | sort -u")
if all_proved "$out" && [ "$(grep -c '"typed_[a-z_]*function_pointer' <<<"$out")" -ge 2 ]; then
    pass "patch-0012-0013-calls-and-guards: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), $(grep -c '"typed_[a-z_]*function_pointer' <<<"$out") function_pointer goals"
else
    fail patch-0012-0013-calls-and-guards "$(grep -E "^\[wp\] \[|Proved goals|function_pointer|rror|Failure|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
fi
# 0014: strndup reads at most n bytes: its precondition is proved. (The
# goal typed_dup_slice_exits, which 34.0 adds for the call of a libc
# function with an allocates clause, is not proved by Alt-Ergo or Z3 at
# 10 s; it is not the patch's.)
out=$(run patch-0014 "$WP -wp-prover alt-ergo,z3 patches/p0014.c")
if clean_run "$out" && ! grep -qE "^\[wp\] \[[A-Z][a-z]+\] .*requires_valid" <<<"$out" \
    && ! grep -qE "^\[wp\] \[[A-Z][a-z]+\] .*dup_slice_(call|assert)" <<<"$out"; then
    pass "patch-0014-strndup: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")"
else
    fail patch-0014-strndup "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
fi
# 0015: GCC __atomic_*_n, __builtin_clz* in constants, __alignof.
patch_parses patch-0015-atomic-load-n "-machdep gcc_x86_64 -kernel-warn-key typing:implicit-function-declaration=error patches/p0015a.c"
patch_parses patch-0015-clzl-constant "-machdep gcc_x86_64 patches/p0015b.c"
patch_parses patch-0015-alignof "-machdep gcc_x86_64 patches/p0015c.c"

# 0016: GCC's type-generic __builtin_{add,sub,mul}_overflow
# (design/frama-c-builtin-add-overflow.md §8, §10).
G64="-machdep gcc_x86_64"
# An unproved goal whose name matches $2 is listed (unlike `unproved`, the
# run may have other unproved goals or none besides).
lists_unproved() { grep -qE "^\[wp\] \[(Timeout|Unknown|Failed|Stepout|Valid\?|Unsuccess)[^]]*\] .*$2" <<<"$1"; }
patch_refused() {   # patch_refused <check> <message regex> <frama-c arguments>
    local out
    out=$(run "$1" "frama-c $3")
    if ! grep -qx "EXIT=0" <<<"$out" && grep -q "User Error" <<<"$out" \
        && grep -qE -- "$2" <<<"$out" \
        && ! grep -qiE "internal error|Unexpected error|Raised at|Called from|backtrace" <<<"$out"; then
        pass "$1"
    else
        fail "$1" "$(grep -E "Error|rror:|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"
    fi
}
patch_unproved_twin() {   # patch_unproved_twin <check> <false goal> <true goal> <WP arguments>
    local out
    out=$(run "$1" "$WP -wp-prover alt-ergo,z3 $4")
    if clean_run "$out" && lists_unproved "$out" "$2" && ! lists_unproved "$out" "$3"; then
        pass "$1: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), $2 unproved, $3 proved"
    else
        fail "$1" "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
    fi
}
# The reproducers of design/frama-c-upstream/0016.md.
patch_proved patch-0016-repro-a-kernel "$G64 patches/p0016a.c"
patch_unproved_twin patch-0016-repro-b-sound-mixed 'f_wrong_ensures_wrong_flag' 'f_right_ensures_right_flag' "$G64 patches/p0016b.c"
patch_unproved_twin patch-0016-repro-c-sound-sub 'g_wrong_ensures_wrong_flag' 'g_right_' "$G64 patches/p0016c.c"
patch_unproved_twin patch-0016-repro-d-sound-two-calls 'two_wrong_ensures_kept' 'two_right_' "$G64 patches/p0016d.c"
# Positives, single evaluation, table_size, false claims, in the default
# configuration (gcc_x86_64, Typed) and in each other one: one thing changed.
P16_PAIRS_CONST="int_max_plus_1_flag int_max_plus_1_value 0u_minus_1u_flag sub_uint_value mul_int_value frame ptr_null"
P16_PAIRS_SYM="int_int_i64_flag u64_add_value u64_mul_flag ptr_any false"
p0016_config() {   # p0016_config <name> <extra WP arguments>; gates of §10 3 and 5
    local out bad="" p
    out=$(run "patch-0016-$1" "$WP -wp-prover alt-ergo,z3 $2 patches/p0016pos.c patches/p0016eval.c patches/p0016neg.c")
    clean_run "$out" || bad="run "
    lists_unproved "$out" "_c_[a-z0-9_]+_" && bad+="c_* "
    # valid_res of a call: unproved only in the invalid-pointer claims n_ptr_*.
    grep -E "^\[wp\] \[(Timeout|Unknown|Failed|Stepout|Valid\?|Unsuccess)[^]]*\] .*_call___fc_[a-z0-9_]+_requires_valid_res" <<<"$out" \
        | grep -qvE "_n_ptr_(any|null)_call___fc_" && bad+="valid_res "
    for p in $P16_PAIRS_CONST $P16_PAIRS_SYM; do
        lists_unproved "$out" "_n_${p}_" || bad+="n_$p "
    done
    for p in $P16_PAIRS_CONST; do lists_unproved "$out" "_t_${p}_" && bad+="t_$p "; done
    if [ "$1" = default ]; then
        # s_b0_mod (the % form of B0, spec §1.1) has the way out of the spec's §10.4.
        grep -E "^\[wp\] \[(Timeout|Unknown|Failed|Stepout)[^]]*\] " <<<"$out" \
            | grep -E "_s_[a-z0-9_]+_" | grep -qv "_s_b0_mod_" && bad+="s_* "
        lists_unproved "$out" "_s_b0_mod_" && P16_B0_MOD=unproved
        for p in $P16_PAIRS_SYM; do lists_unproved "$out" "_t_${p}_" && bad+="t_$p "; done
        lists_unproved "$out" "_t_term_" && bad+="t_term "
        lists_unproved "$out" "___must_check_overflow_" && bad+="helper "
    fi
    if [ -z "$bad" ]; then
        pass "patch-0016-$1: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")"
        [ "$1" = default ] || echo "INFO: patch-0016-$1 records: unproved $(grep -E "^\[wp\] \[(Timeout|Unknown|Failed|Stepout)" <<<"$out" | grep -oE "(typed|typed_cast|bytes)_[st]_[a-zA-Z0-9_]+" | tr '\n' ' ')"
    else
        fail "patch-0016-$1" "$bad; $(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
    fi
    # p0016ts.c in the other configurations (the default one is
    # patch-0016-table-size): the false claim n_table_bytes stays unproved
    # (gate); the result of its twin s_table_bytes is recorded.
    [ "$1" = default ] && return
    out=$(run "patch-0016-$1-ts" "$WP -wp-prover alt-ergo,z3 $2 -wp-fct s_table_bytes,n_table_bytes patches/p0016ts.c")
    if clean_run "$out" && lists_unproved "$out" "_n_table_bytes_ensures_claim"; then
        pass "patch-0016-$1-ts: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), n_table_bytes unproved"
        echo "INFO: patch-0016-$1-ts records: unproved $(grep -E "^\[wp\] \[(Timeout|Unknown|Failed|Stepout)" <<<"$out" | grep -oE "(typed|typed_cast|bytes)_[a-zA-Z0-9_]+" | tr '\n' ' ')"
    else
        fail "patch-0016-$1-ts" "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
    fi
}
P16_B0_MOD=proved
p0016_config default "$G64"
# The way out for s_b0_mod (spec §10.4): unproved at 10 s, it is run again
# alone at 60 s; still unproved, it is a record, provided s_b0_form (the
# contract form) and s_table_bytes are proved at 10 s (patch-0016-default
# and patch-0016-table-size gate them).
if [ "$P16_B0_MOD" = unproved ]; then
    out=$(run patch-0016-b0-mod-60s "frama-c -wp -wp-rte -wp-timeout 60 -wp-cache none -wp-prover alt-ergo,z3 $G64 -wp-fct s_b0_mod patches/p0016pos.c")
    if all_proved "$out"; then pass "patch-0016-b0-mod-60s: proved at -wp-timeout 60"
    else echo "INFO: patch-0016-b0-mod-60s record: s_b0_mod unproved at -wp-timeout 60 ($(grep -E "^\[wp\] \[" <<<"$out" | grep -oE "\((Alt-Ergo|Z3)[^)]*\)" | tr '\n' ' '))"; fi
fi
p0016_config x86_32 "-machdep gcc_x86_32"
p0016_config typed-cast "$G64 -wp-model typed+cast"
p0016_config bytes "$G64 -wp-model bytes"
p0016_config warn-all "$G64 -warn-signed-overflow -warn-unsigned-overflow -warn-signed-downcast -warn-unsigned-downcast"
p0016_config no-warn-signed "$G64 -no-warn-signed-overflow"
# No overflow or downcast RTE goal in a function whose only arithmetic is
# a builtin call (the c_* functions), with every -warn-* option. One goal
# is Frama-C's own and not the builtin's: the promotion of the bit-field
# operand `unsigned x:3` to int, `(int)s.x` (signed_downcast `s.x <=
# 2147483647`), the goal Frama-C gives `s.x * 256` in plain C too. It is
# left out of the search, and must be proved.
out=$(run patch-0016-no-rte "$WP -wp-prover alt-ergo,z3 $G64 -warn-signed-overflow -warn-unsigned-overflow -warn-signed-downcast -warn-unsigned-downcast -wp-report-json r.json patches/p0016pos.c && grep -oE '\"typed_c_[a-z0-9_]*_assert_rte_(signed|unsigned)_(overflow|downcast)[a-z0-9_]*\"' r.json | grep -v '^\"typed_c_bitfield_u3_assert_rte_signed_downcast\"$' | sort -u; echo RTE-DONE")
clean_run "$out" && grep -q RTE-DONE <<<"$out" && ! grep -q '"typed_c_' <<<"$out" \
    && ! grep -E "^\[wp\] \[(Timeout|Unknown|Failed)\] typed_c_bitfield_u3_assert_rte" <<<"$out" \
    && pass patch-0016-no-rte-goal || fail patch-0016-no-rte-goal "$(grep -E '"typed_c_|Proved goals|rror' <<<"$out" | head -4 | tr '\n' ' ')"
# The termination clauses of the generated contracts: no default clause.
out=$(run patch-0016-term "$WP -wp-prover alt-ergo,z3 $G64 -wp-fct t_term patches/p0016pos.c")
# (The kernel's warning, key missing-spec, reads "Neither code nor ...
# for function NAME, generating default ..." and may wrap: lines joined.)
all_proved "$out" && ! tr '\n' ' ' <<<"$out" | grep -qE "missing-spec|Neither +code +nor[^.]*__fc_[a-z]+_overflow_" \
    && pass "patch-0016-term: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail patch-0016-term "$(grep -E "^\[wp\] \[|Proved goals|default|rror" <<<"$out" | head -6 | tr '\n' ' ')"
# table_size: the bytes the builtins decide (gate), its false twin, and
# the kernel body with ALIGN (informative: bitwise, outside 0016).
patch_unproved_twin patch-0016-table-size 'n_table_bytes_ensures_claim' 's_table_bytes_' "$G64 -wp-fct s_table_bytes,n_table_bytes patches/p0016ts.c"
out=$(run patch-0016-table-size-align "$WP -wp-prover alt-ergo,z3 $G64 -wp-fct table_size patches/p0016ts.c")
echo "INFO: patch-0016-table-size-align (informative): $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out") $(grep -E "^\[wp\] \[(Timeout|Unknown|Failed)" <<<"$out" | grep -oE "typed_[a-zA-Z0-9_]+" | tr '\n' ' ')"
# Smoke tests: no goal is Doomed (the contracts are not contradictory).
out=$(run patch-0016-smoke "$WP -wp-prover alt-ergo,z3 $G64 -wp-smoke-tests patches/p0016pos.c patches/p0016ts.c")
grep -qx "EXIT=0" <<<"$out" && grep -qE "Proved goals" <<<"$out" && ! grep -qiE "Doomed|\[Failed\]" <<<"$out" \
    && pass patch-0016-smoke || fail patch-0016-smoke "$(grep -iE "doomed|smoke|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
# No implicit declaration; -print shows each argument once, no missing
# proto, no declaration of the generic name.
patch_parses patch-0016-no-implicit "$G64 -kernel-warn-key typing:implicit-function-declaration=error patches/p0016pos.c patches/p0016eval.c patches/p0016ts.c"
# Each argument expression of p0016eval.c is in the printed code exactly
# as many times as it is in the source (two functions per kind: c_ and
# s_), and the sizeof operand is not evaluated (one __fc_..._int_int_ulong:
# its declaration).
out=$(run patch-0016-print-eval "frama-c $G64 patches/p0016eval.c -print")
p16_count() { [ "$(grep -cE -- "$1" <<<"$out")" = "$2" ] || echo "$2x'$1' "; }
bad="$(p16_count '^ +\(\*i\) \+\+;$' 2)$(p16_count '^ +tmp = \*i;$' 2)$(p16_count '= mul_u32_u32\(' 2)"
bad+="$(p16_count '^ +tmp = t \+ 1;$' 2)$(p16_count '= __fc_mul_overflow_ulong_ulong_ulong\(' 2)"
bad+="$(p16_count '= __fc_add_overflow_' 8)$(p16_count '__fc_add_overflow_int_int_ulong\(' 1)$(p16_count '\<i \+\+|\<i\+\+' 0)"
grep -qx "EXIT=0" <<<"$out" && ! grep -q "missing proto" <<<"$out" \
    && ! grep -qE "__builtin_(add|sub|mul)_overflow" <<<"$out" && [ -z "$bad" ] \
    && pass patch-0016-print-eval || fail patch-0016-print-eval "$bad$(grep -E "missing proto|__builtin_|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"
out=$(run patch-0016-print-ts "frama-c $G64 patches/p0016ts.c -print")
grep -qx "EXIT=0" <<<"$out" && ! grep -q "missing proto" <<<"$out" \
    && grep -qE "^extern _Bool __fc_mul_overflow_ulong_ulong_ulong\(unsigned long a,$" <<<"$out" \
    && grep -qE "^extern _Bool __fc_add_overflow_ulong_ulong_ulong\(unsigned long a,$" <<<"$out" \
    && [ "$(grep -c "ensures res_wrapped" <<<"$out")" = 2 ] \
    && pass patch-0016-print-ts || fail patch-0016-print-ts "$(grep -E "__fc_|missing|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"
# Canonical types: size_t, unsigned long and const unsigned long operands.
out=$(run patch-0016-canonical "frama-c $G64 patches/p0016canon.c -print | grep -oE '__fc_[a-z]+_overflow_[a-z0-9_]+' | sort -u")
[ "$(grep -c '^__fc_' <<<"$out")" = 1 ] && grep -qx "__fc_add_overflow_ulong_ulong_ulong" <<<"$out" \
    && pass patch-0016-canonical || fail patch-0016-canonical "$(last "$out")"
# Two units, one combination: linked, one declaration, one copy of each clause.
out=$(run patch-0016-two-units "frama-c $G64 patches/p0016tu1.c patches/p0016tu2.c -print -then -no-print -wp -wp-rte -wp-timeout $TIMEOUT -wp-cache none -wp-prover alt-ergo,z3")
all_proved "$out" && ! grep -qiE "merg|incompatible" <<<"$out" \
    && [ "$(grep -c "ensures res_wrapped" <<<"$out")" = 1 ] \
    && [ "$(grep -cE "^extern _Bool __fc_add_overflow_ulong_ulong_ulong\(" <<<"$out")" = 1 ] \
    && pass "patch-0016-two-units: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail patch-0016-two-units "$(grep -E "res_wrapped|__fc_add|merg|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
# Round trip: the printed unit parses again (its declarations are the
# generated ones) and proves the same goals.
out=$(run patch-0016-round-trip "frama-c $G64 patches/p0016pos.c -print -ocode out.c >/dev/null && $WP -wp-prover alt-ergo,z3 $G64 out.c")
# The same goals as the source: all proved but s_b0_mod (its own record).
clean_run "$out" && ! { grep -E "^\[wp\] \[(Timeout|Unknown|Failed|Stepout)[^]]*\] " <<<"$out" | grep -qv "_s_b0_mod_"; } \
    && pass "patch-0016-round-trip: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail patch-0016-round-trip "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
# The one exception to the round trip (spec Deviation 13), recorded: a
# contract that keeps a cast to __int128 is printed with the type name,
# which the ACSL lexer does not read. No internal error either way.
out=$(run patch-0016-round-trip-int128 "frama-c $G64 patches/p0016i128.c -print -ocode out.c >/dev/null && grep -cF '(__int128)(' out.c && frama-c $G64 out.c")
if grep -qiE "internal error|Unexpected error|Raised at" <<<"$out"; then
    fail patch-0016-round-trip-int128 "$(grep -iE "error" <<<"$out" | head -3 | tr '\n' ' ')"
else
    echo "INFO: patch-0016-round-trip-int128 record: $(grep -qx EXIT=0 <<<"$out" && echo "the printed unit parses again" || echo "the printed unit does not parse again: $(grep -oE "annot-error.*|unexpected token[^.]*" <<<"$out" | head -1)")"
fi
# Refusals: what GCC refuses is a User Error, with GCC's words.
B="argument [0-9] in call to function '__builtin_add_overflow'"
for c in "1:$B does not have integral type \(double\)" "2:$B does not have integral type \(int \*\)" \
         "3:$B does not have integral type \(struct s\)" "4:$B has pointer to boolean type" \
         "5:$B has pointer to enumerated type \(enum e \*\)" "6:$B has pointer to 'const' type \('int const \*'\)" \
         "7:$B has pointer to a volatile type \(int volatile \*\): not supported by Frama-C" \
         "8:$B does not have pointer to integral type \(int\)" "9:$B does not have pointer to integral type \(void \*\)" \
         "10:too few arguments to function '__builtin_add_overflow'" "11:too few arguments" "12:too few arguments" \
         "13:too many arguments to function '__builtin_add_overflow'" "14:__builtin_add_overflow cannot be called in ghost code" \
         "15:Call to __builtin_add_overflow in constant"; do
    patch_refused "patch-0016-refused-${c%%:*}" "${c#*:}" "$G64 -cpp-extra-args=-DCASE=${c%%:*} patches/p0016err.c"
done
# Bindings of a generic name: refused, but `_Bool name()`.
PROTO="is declared with a prototype at .*GCC would convert the arguments to it"
OTHER="is declared at .* as something other than the builtin"
for c in "1:__builtin_mul_overflow $PROTO" "2:__builtin_add_overflow $PROTO" "3:__builtin_sub_overflow $PROTO" \
         "4:$PROTO" "5:$PROTO" "6:$OTHER" "7:$OTHER" "8:$OTHER" "9:$OTHER" "10:$OTHER" "11:$OTHER" \
         "12:$OTHER" "13:$OTHER" "14:$OTHER" "15:$OTHER" "16:$OTHER"; do
    patch_refused "patch-0016-redecl-${c%%:*}" "${c#*:}" "$G64 -cpp-extra-args=-DCASE=${c%%:*} patches/p0016redecl.c"
done
out=$(run patch-0016-redecl-17 "$WP -wp-prover alt-ergo,z3 $G64 -cpp-extra-args=-DCASE=17 patches/p0016redecl.c")
all_proved "$out" && grep -q "the contract of __builtin_add_overflow at .* is not used" <<<"$out" \
    && pass "patch-0016-redecl-17-accepted-warned: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail patch-0016-redecl-17-accepted-warned "$(grep -E "not used|Proved goals|rror" <<<"$out" | head -4 | tr '\n' ' ')"
patch_proved patch-0016-redecl-18-accepted-c17 "$G64 -cpp-extra-args=-DCASE=18 patches/p0016redecl.c"
# Declarations of a generated name: refused unless equal to the generated one.
FC="__fc_[a-z]+_overflow_[a-z0-9_]+ is declared at .* with another type, formals or contract than Frama-C's"
# Cases 9 to 12: the generated declaration with an attribute (noreturn,
# _Noreturn, one of the declaration, one of a formal).
for c in "1:$FC" "2:$FC" "3:$FC" "4:$FC" "5:__fc_add_overflow_int_float_int is reserved by Frama-C and is not a valid combination" \
         "6:__fc_add_overflow_int_int_int is reserved by Frama-C and cannot be defined" \
         "9:$FC" "10:$FC" "11:$FC" "12:$FC"; do
    patch_refused "patch-0016-fcname-${c%%:*}" "${c#*:}" "$G64 -cpp-extra-args=-DCASE=${c%%:*} patches/p0016fcname.c"
done
patch_proved patch-0016-fcname-7-accepted "$G64 -cpp-extra-args=-DCASE=7 patches/p0016fcname.c"
# Case 4 unswapped: accepted, so case 4 is refused for its formal names.
patch_proved patch-0016-fcname-8-accepted "$G64 -cpp-extra-args=-DCASE=8 patches/p0016fcname.c"
patch_refused patch-0016-fcname-unit-without-call "$FC" "$G64 patches/p0016fcname_tu1.c patches/p0016fcname_tu2.c"
# The installed libc header lost the three generic macros, kept the typed builtins.
out=$(run patch-0016-libc-header 'h="$(frama-c -print-share-path)/libc/__fc_gcc_builtins.h"; grep -c __builtin_sadd_overflow "$h"; grep -c "define __builtin_\(add\|sub\|mul\)_overflow" "$h"')
grep -qx "EXIT=1" <<<"$out" && grep -qx 0 <<<"$out" \
    && pass patch-0016-libc-header || fail patch-0016-libc-header "$(last "$out")"
# macsl parses and prints a unit with the generated calls.
out=$(run patch-0016-macsl "$MACSL $G64 patches/p0016ts.c -then -print")
grep -qx "EXIT=0" <<<"$out" && ! grep -qE "User Error|Fatal error|Unexpected error" <<<"$out" \
    && grep -q "__fc_mul_overflow_ulong_ulong_ulong(len,el_size,& size)" <<<"$out" \
    && pass patch-0016-macsl || fail patch-0016-macsl "$(last "$out")"
# The differential grid's fixed sample (GCC's values, checked in), and the
# same with one stored value off by one: exactly that assertion unproved.
patch_proved patch-0016-grid "$G64 patches/p0016grid.c"
out=$(run patch-0016-grid-planted "$WP -wp-prover alt-ergo,z3 $G64 patches/p0016grid_planted.c")
if clean_run "$out" && grep -qE "Proved goals: +([0-9]+) / ([0-9]+)$" <<<"$out" \
    && [ "$(grep -cE "^\[wp\] \[(Timeout|Unknown|Failed|Stepout)" <<<"$out")" = 1 ] \
    && lists_unproved "$out" "c_grid_$(sed -nE 's/.*PLANTED: the stored value of c_grid_([0-9]+) .*/\1/p' "$HERE/cases/patches/p0016grid_planted.c")_assert_value"; then
    pass "patch-0016-grid-planted: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")"
else
    fail patch-0016-grid-planted "$(grep -E "^\[wp\] \[|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
fi
# 0017: an extended asm with empty templates and a tied copy is the
# assignment (design/compiler-level-trust.md §3.4, §6 tests 1 to 9).
NA="$G64 -no-asm-contracts"
# 1, 2: the statement stock 34.0 sees (p0017s.c: a template of one space,
# which 0017 leaves): default options stop on the generated contract;
# -no-asm-contracts runs and the frame is not proved.
out=$(run patch-0017-1-abort "$WP -wp-prover alt-ergo,z3 $G64 patches/p0017s.c")
grep -q "Invalid infinite range" <<<"$out" \
    && pass patch-0017-1-abort || fail patch-0017-1-abort "$(grep -E "^\[wp\] \[|Proved goals|rror|range|EXIT" <<<"$out" | head -6 | tr '\n' ' ')"
patch_unproved patch-0017-2-no-asm-contracts 'typed_frame_ensures_frame' "$NA patches/p0017s.c"
# 3: the idiom rewritten; the frame proved, its twin and `same` not.
out=$(run patch-0017-3-print "frama-c $NA patches/p0017a.c -print")
grep -qx "EXIT=0" <<<"$out" && ! grep -qE "__asm__|\<asm\>" <<<"$out" \
    && [ "$(grep -cF '__v = (unsigned long)((void *)p);' <<<"$out")" = 3 ] \
    && [ "$(grep -c "empty assembly template: rewritten as an assignment" <<<"$out")" = 3 ] \
    && pass patch-0017-3-print || fail patch-0017-3-print "$(grep -E "__v =|asm|rewritten|EXIT" <<<"$out" | head -6 | tr '\n' ' ')"
out=$(run patch-0017-3-wp "$WP -wp-prover alt-ergo,z3 $NA patches/p0017a.c")
if clean_run "$out" && lists_unproved "$out" 'typed_frame_false_ensures' && lists_unproved "$out" 'typed_same_ensures' \
    && ! lists_unproved "$out" 'typed_frame_ensures_frame '; then
    pass "patch-0017-3-wp: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), frame proved, frame_false and same unproved"
else
    fail patch-0017-3-wp "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
fi
out=$(run patch-0017-3-smoke "$WP -wp-prover alt-ergo,z3 $NA -wp-smoke-tests -wp-fct frame patches/p0017a.c")
clean_run "$out" && ! grep -qiE "Doomed|\[Failed\]" <<<"$out" \
    && pass patch-0017-3-smoke || fail patch-0017-3-smoke "$(grep -iE "doomed|smoke|Proved goals|rror" <<<"$out" | head -6 | tr '\n' ' ')"
# 4 to 7: what is rewritten and what is not, read in the print of each
# function of p0017b.c (the body between its name and the next function).
out=$(run patch-0017-print-b "frama-c $NA patches/p0017b.c -print")
p17_body() { awk -v f="$1" '$0 ~ "^[A-Za-z_ ]+[ *]" f "\\(" {on=1} on {print} on && /^}$/ {exit}' <<<"$out"; }
bad=
for f in copy copy_false b2b p2p p2u u2p cc keep keep_false widen narrow sign to_bool schar nonempty space memory go untied vol bf_out bf_in en go_copy en_in flt contract; do
    b=$(p17_body "$f"); [ -n "$b" ] || bad+="$f:missing "
    case $f in
        copy|copy_false|b2b|p2p|p2u|u2p|cc) grep -q "__asm__" <<<"$b" && bad+="$f:asm "; grep -qE "^ +v = " <<<"$b" || bad+="$f:no-assignment " ;;
        keep|keep_false) grep -q "__asm__" <<<"$b" && bad+="$f:asm " ;;
        *) grep -q "__asm__" <<<"$b" || bad+="$f:rewritten " ;;
    esac
done
grep -qx "EXIT=0" <<<"$out" && [ -z "$bad" ] \
    && [ "$(grep -c "empty assembly template: rewritten as an assignment" <<<"$out")" = 7 ] \
    && [ "$(grep -c "empty assembly template: rewritten as no operation" <<<"$out")" = 2 ] \
    && pass patch-0017-4-7-print || fail patch-0017-4-7-print "$bad$(grep -cE "rewritten as" <<<"$out") messages"
# 4, 7: the integer copy and the keep form keep the value; twins unproved.
patch_unproved_twin patch-0017-4-copy 'copy_false_ensures' 'typed_copy_ensures_copy' "$NA -wp-fct copy,copy_false patches/p0017b.c"
patch_unproved_twin patch-0017-7-keep 'keep_false_ensures' 'typed_keep_ensures_keep' "$NA -wp-fct keep,keep_false patches/p0017b.c"
# 5: the refused pairs: the goal the conversion would give is not proved.
for f in widen narrow sign to_bool schar; do
    patch_unproved "patch-0017-5-$f" "typed_${f}_ensures_$f" "$NA -wp-fct $f patches/p0017b.c"
done
# 8: a written contract on a non-empty asm: assigns read, ensures not,
# requires no goal (stock and patched alike: 0017 does not touch it).
out=$(run patch-0017-8 "$WP -wp-prover alt-ergo,z3 $NA patches/p0017c.c")
if clean_run "$out" && lists_unproved "$out" 'typed_t8_ensures_only_ens' && lists_unproved "$out" 'typed_t8_false_ensures_keep_q_false' \
    && ! lists_unproved "$out" 'typed_t8_ensures_keep_q' && ! grep -qE "^\[wp\] \[[A-Z][a-z]+[^]]*\] .*_requires" <<<"$out"; then
    pass "patch-0017-8-statement-contract: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")"
else
    fail patch-0017-8-statement-contract "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
fi
# 9: the message fixtures C-V15 reads (cases/patches/p0017msg/, recorded
# from 34.0 with their line layout): every warning or error message of the
# kernel, its header line and its indented lines, is the .expected file
# (empty for full, noreturn_full and known_builtin: a builtin Frama-C declares
# itself gets no warning, which is why C-V15 reads bin/cc-builtins.txt).
# undeclared: with the warning key (an error) and without.
p17_msgs() { awk '/^\[/ {on = ($0 ~ /^\[kernel[^]]*\] .*(Warning|User Error)/)} /^[^ []/ {on = 0} on' <<<"$1"; }
p17_msg() {   # p17_msg <check> <expected file> <frama-c arguments>
    local out
    out=$(run "$1" "frama-c $3")
    if [ "$(p17_msgs "$out")" = "$(cat "$HERE/cases/patches/p0017msg/$2.expected")" ]; then pass "$1"
    else fail "$1" "$(p17_msgs "$out" | head -4 | tr '\n' ' ')"; fi
}
K17="-kernel-warn-key=typing:implicit-function-declaration=error"
for c in nospec noassigns assigns_only full noreturn_full long_name known_builtin; do
    p17_msg "patch-0017-9-$c" "$c" "$NA $K17 -wp -wp-prover none patches/p0017msg/$c.c"
done
p17_msg patch-0017-9-undeclared-error undeclared_error "$NA $K17 patches/p0017msg/undeclared.c"
p17_msg patch-0017-9-undeclared-warning undeclared_warning "$NA patches/p0017msg/undeclared.c"
# C-V15 rule 5 reads the print (design/compiler-level-trust.md §3.3): what
# the print of 34.0 shows of a builtin, pinned on cases/print/.
out=$(run print-sync-instance "frama-c $G64 print/sync.c -print")
grep -qx "EXIT=0" <<<"$out" && grep -qF "tmp = __sync_fetch_and_add_int32_t(" <<<"$out" \
    && grep -qF "/* compiler builtin: " <<<"$out" \
    && pass print-sync-instance || fail print-sync-instance "$(grep -E "__sync|builtin|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"
out=$(run print-instance-refused "frama-c $G64 print/instance.c")
grep -q "different vararg specifiers" <<<"$out" && ! grep -qx "EXIT=0" <<<"$out" \
    && pass print-instance-refused || fail print-instance-refused "$(last "$out" 4)"
out=$(run print-fc-builtin "frama-c $G64 -wp -wp-prover none print/fcb.c -print")
[ "$(grep -cF "__attribute__((__FC_BUILTIN__))" <<<"$out")" = 3 ] && [ "$(grep -c "missing-spec" <<<"$out")" = 3 ] \
    && pass print-fc-builtin || fail print-fc-builtin "$(grep -E "FC_BUILTIN|missing|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"
out=$(run print-va-translated "frama-c $G64 print/va.c -print")
grep -qx "EXIT=0" <<<"$out" && ! grep -q "__builtin_va_" <<<"$out" \
    && pass print-va-translated || fail print-va-translated "$(grep -E "va_|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"
# 0019: a body-less builtin whose clauses are generated gets the
# annot:missing-spec warning (design/compiler-level-trust.md §3.3 rule 5).
p19_warns() { tr '\n' ' ' <<<"$1" | grep -qE "Neither +code +nor +specification +for +function +$2,"; }
P19="$G64 -wp -wp-rte -wp-prover qed -wp-par 1"
out=$(run patch-0019-nospec "frama-c $P19 print/builtin-nospec.c")
p19_warns "$out" __builtin_memcpy && pass patch-0019-nospec || fail patch-0019-nospec "$(last "$out" 6)"
for c in if0 defundef emptymacro guard; do
    out=$(run "patch-0019-$c" "frama-c $P19 print/$c.c")
    p19_warns "$out" __builtin_exit && pass "patch-0019-$c" || fail "patch-0019-$c" "$(last "$out" 6)"
done
for c in written builtin-full elab instance-variadic va; do
    out=$(run "patch-0019-quiet-$c" "frama-c $P19 print/$c.c")
    grep -qx "EXIT=0" <<<"$out" && ! grep -q "missing-spec" <<<"$out" \
        && pass "patch-0019-quiet-$c" || fail "patch-0019-quiet-$c" "$(grep -E -A2 "missing-spec|rror|EXIT" <<<"$out" | head -6 | tr '\n' ' ')"
done
out=$(run patch-0019-instance-used "frama-c $P19 print/instance-variadic.c")
grep -qx "EXIT=0" <<<"$out" && ! grep -qE "Proved goals: +2 / 2" <<<"$out" \
    && pass patch-0019-instance-used || fail patch-0019-instance-used "$(grep -E "Proved|rror|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"
out=$(run patch-0019-sync "frama-c $P19 print/sync.c")
p19_warns "$out" __sync_fetch_and_add_int32_t && pass patch-0019-sync || fail patch-0019-sync "$(last "$out" 6)"
out=$(run print-builtin-no-spec "frama-c $G64 print/declared.c -print")
grep -qx "EXIT=0" <<<"$out" && grep -qF "/* compiler builtin: " <<<"$out" && ! grep -qF "(0 .. n" <<<"$out" \
    && pass print-builtin-no-spec || fail print-builtin-no-spec "$(grep -E "builtin|\.\.|EXIT" <<<"$out" | head -4 | tr '\n' ' ')"

# The dialect of the build (design/build-dialect.md §6, SDK tests 16 to 22).
# 16, 17: the generated machdeps, as bin/framac-dialect.sh writes them (the
# stock gcc_x86_64 with the fields and custom defines of the flag's row).
DMD='M=$(frama-c -print-share-path)/machdeps/machdep_gcc_x86_64.yaml;
 sed "s/^char_is_unsigned: false$/char_is_unsigned: true/" "$M" > uc.yaml;
 sed -e "s/^    __SIZEOF_WCHAR_T__: .4.$/    __SIZEOF_WCHAR_T__: '"'"'2'"'"'/"
     -e "s/^    __WCHAR_MAX__: .0x7fffffff.$/    __WCHAR_MAX__: '"'"'0xffff'"'"'/"
     -e "s/^    __WCHAR_MIN__: .*$/    __WCHAR_MIN__: '"'"'0'"'"'/"
     -e "s/^    __WCHAR_TYPE__: int$/    __WCHAR_TYPE__: short unsigned int/"
     -e "s/^    __WCHAR_WIDTH__: .32.$/    __WCHAR_WIDTH__: '"'"'16'"'"'/"
     -e "s/^wchar_t: int$/wchar_t: unsigned short/" "$M" > sw.yaml;
 cmp -s "$M" uc.yaml && echo SED-NO-CHANGE; cmp -s "$M" sw.yaml && echo SED-NO-CHANGE;'
DMD=$(tr '\n' ' ' <<<"$DMD")
dl_check() {   # dl_check <check> <machdep options> <proved goals> <unproved goals>
    local out bad= g
    out=$(run "$1" "$DMD $WP -wp-prover alt-ergo $2 dialect/machine.c")
    clean_run "$out" && ! grep -q SED-NO-CHANGE <<<"$out" || bad+="run "
    for g in $3; do lists_unproved "$out" "typed_${g}_assert_$g" && bad+="$g:unproved "; done
    for g in $4; do lists_unproved "$out" "typed_${g}_assert_$g" || bad+="$g:proved "; done
    [ -z "$bad" ] && pass "$1" || fail "$1" "$bad$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -6 | tr '\n' ' ')"
}
dl_check dialect-16-stock-char "$G64" "neg" "big es ws wu"
dl_check dialect-16-unsigned-char "-machdep uc.yaml" "big" "neg es ws wu"
dl_check dialect-17-short-enums "$G64 -enums gcc-short-enums" "neg es" "big ws wu"
dl_check dialect-17-short-wchar "-machdep sw.yaml" "neg ws wu" "big es"
out=$(run dialect-17-wchar-max "$DMD frama-c -machdep sw.yaml dialect/machine.c -print")
grep -qF "int wm = 0xffff;" <<<"$out" && pass dialect-17-wchar-max || fail dialect-17-wchar-max "$(grep -E "wm =|rror|EXIT" <<<"$out" | head -3 | tr '\n' ' ')"
# 18: ISO mode leaves the overflow guard of the wrapping addition; wrap mode
# (-no-warn-signed-overflow, with the division guard of 0018) proves it; the
# \false twin is unproved in both. 22: a bound the wrapped sum breaks stays
# unproved in wrap mode.
WRAPM="-no-warn-signed-overflow -rte-signed-div-guard"
patch_unproved dialect-18-iso 'typed_sat_add_assert_rte_signed_overflow' "$G64 -wp-fct sat_add dialect/wrap.c"
patch_proved dialect-18-wrap "$G64 $WRAPM -wp-fct sat_add dialect/wrap.c"
patch_unproved dialect-18-false-iso 'typed_sat_add_false_ensures' "$G64 -wp-fct sat_add_false dialect/wrap.c"
patch_unproved dialect-18-false-wrap 'typed_sat_add_false_ensures' "$G64 $WRAPM -wp-fct sat_add_false dialect/wrap.c"
patch_unproved dialect-22-wrap-matters 'typed_no_wrap_ensures' "$G64 $WRAPM -wp-fct no_wrap dialect/wrap.c"
# 19, 20: the guard of INT_MIN / -1 for / and %. sdg <check> <options> <yes|no>:
# the guards of dv and md are (yes) or are not (no) among the goals; dv_ok
# and md_ok are proved whenever their guard is generated.
sdg() {
    local out n
    out=$(run "$1" "$WP -wp-prover alt-ergo,z3 $G64 $2 -wp-print dialect/div.c")
    n=$(grep -cE "^Goal Assertion 'rte,signed_overflow'" <<<"$out")
    if ! clean_run "$out"; then fail "$1" "$(last "$out" 6)"; return; fi
    if [ "$3" = yes ]; then
        [ "$n" = 4 ] && lists_unproved "$out" 'typed_dv_assert_rte_signed_overflow' \
            && lists_unproved "$out" 'typed_md_assert_rte_signed_overflow' \
            && ! lists_unproved "$out" '_ok_assert_rte_signed_overflow' \
            && pass "$1: $n guards, dv and md unproved, dv_ok and md_ok proved" \
            || fail "$1" "$n guards; $(grep -E "^\[wp\] \[|Proved goals" <<<"$out" | head -6 | tr '\n' ' ')"
    else
        [ "$n" = 0 ] && pass "$1: no guard" || fail "$1" "$n guards"
    fi
}
sdg dialect-19-wrap-stock "-no-warn-signed-overflow" no
sdg dialect-19-wrap-0018 "$WRAPM" yes
sdg dialect-20-iso "" yes
sdg dialect-20-iso-0018 "-rte-signed-div-guard" yes
sdg dialect-20-iso-nodiv "-rte-no-div" yes
sdg dialect-20-iso-nodiv-0018 "-rte-no-div -rte-signed-div-guard" yes
sdg dialect-20-wrap-nodiv "-no-warn-signed-overflow -rte-no-div" no
sdg dialect-20-wrap-nodiv-0018 "$WRAPM -rte-no-div" no
# 20: the goal list in ISO mode is the same with the option and without.
out=$(run dialect-20-same-goals "for o in '' -rte-signed-div-guard; do frama-c -wp -wp-rte -wp-prover none $G64 \$o dialect/div.c -wp-print | grep -E '^Goal ' > goals\$o.txt; done; cmp goals.txt goals-rte-signed-div-guard.txt && wc -l < goals.txt")
grep -qx "EXIT=0" <<<"$out" && pass "dialect-20-same-goals: $(tail -2 <<<"$out" | head -1) goals" || fail dialect-20-same-goals "$(last "$out" 4)"
# 21: -rte with division checks only (the guard under the Div_mod generator),
# then signed overflow checks on the same function: one annotation.
out=$(run dialect-21-one-guard "frama-c $G64 -rte -rte-select dv -no-warn-signed-overflow -rte-signed-div-guard -then -warn-signed-overflow -rte -print dialect/div.c")
n=$(grep -cE "assert rte: signed_overflow: .*a / b" <<<"$out")
grep -qx "EXIT=0" <<<"$out" && [ "$n" = 1 ] && pass dialect-21-one-guard || fail dialect-21-one-guard "$n annotations; $(last "$out" 4)"
# 0018 without the option is stock: an old build rejects the option.
out=$(run dialect-0018-option "frama-c $G64 -rte-signed-div-guard dialect/div.c")
grep -qx "EXIT=0" <<<"$out" && pass dialect-0018-option || fail dialect-0018-option "$(last "$out" 4)"

# cabs2cil-c23-auto: C23 auto, return of a void expression, runtime offsetof.
out=$(run patch-c23-auto 'frama-c -machdep gcc_x86_64 patches/c23a.c -print')
grep -qx "EXIT=0" <<<"$out" && grep -qE "unsigned long \* *const x" <<<"$out" \
    && pass patch-c23-auto || fail patch-c23-auto "$(last "$out")"
out=$(run patch-void-return 'frama-c patches/return_void.c -print')
grep -qx "EXIT=0" <<<"$out" && pass patch-return-void-expr || fail patch-return-void-expr "$(last "$out")"
patch_parses patch-c23-runtime-offsetof "-machdep gcc_x86_64 patches/c23c.c"
# wp-cbits-bound-lemmas: the bound and nilpotence lemmas reach the provers.
patch_proved patch-cbits-bound-lemmas patches/cbits.c
# lsl-mul-pow2-regression (D6): lean, the two shift goals stay unproved;
# with shift_optin.h and -wp-library, every goal is proved.
out=$(run shift-lean "$WP -wp-prover alt-ergo,z3 patches/shift_optin.c")
if unproved "$out" 'typed_shl_ensures' && unproved "$out" 'typed_ov_assert_rte_signed_overflow'; then
    pass "shift-optin-lean: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), unproved: $(grep -E "^\[wp\] \[[A-Z]" <<<"$out" | grep -oE "typed_[a-zA-Z0-9_]+" | tr '\n' ' ')"
else
    fail shift-optin-lean "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
fi
out=$(run shift-optin "$WP -wp-prover alt-ergo,z3 -wp-report-json r.json -wp-library=\$PWD/shift-optin/wp-library -cpp-extra-args=\"-include \$PWD/shift-optin/shift_optin.h\" patches/shift_optin.c && grep -oE '\"[a-z_]*shift_optin[a-z_]*\"' r.json | sort -u")
if all_proved "$out" && grep -q '"lemma_shift_optin"' <<<"$out"; then
    pass "shift-optin: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")"
else
    fail shift-optin "$(grep -E "^\[wp\] \[|Proved goals|shift_optin|rror|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
fi

# --- wp-cbits-mask-partition (design/wp-cbits-mask-partition.md §6) ------
# cbits-z-proofs (§2.3, §6.4): each proof over Z passes the assumption check and,
# for a row compared `mechanical`, the statement check, by the switch's Coq
# through frama-c-sdk-exec (zcheck/zcheck-run.sh); an Admitted copy fails; each
# fixture of zcheck/cases.tsv gives its expected result at its expected step.
zcmd='cd zcheck && ok=0 && while read -r a how; do
        ./zcheck-run.sh assume "$a" "shipped/${a}_Z.v" || ok=1
        if [ "$how" = mechanical ]; then ./zcheck-run.sh statement "$a" "shipped/${a}_Z.v" "gen/Check_$a.v" || ok=1; fi
    done <<'"'ZROWS'"'
'"$ZROWS"'
ZROWS
    ls gen/*.refused 2>/dev/null && ok=1
    [ "$ok" = 0 ] && echo SHIPPED-ALL-PASS
    ./zcheck-run.sh assume land_lor_partition gen/admitted_Z.v; echo "ADMITTED-EXIT=$?"
    tail -n +2 cases.tsv | while IFS=$(printf "\t") read -r f a c e st why; do
        flag=; [ "$st" = coqchk ] && flag=--coqchk-only
        if [ "$c" = statement ]; then r=$(./zcheck-run.sh $flag statement "$a" "$f" "gen/Check_$a.v")
        else r=$(./zcheck-run.sh $flag assume "$a" "$f"); fi
        top=Assume; [ "$c" = statement ] && top=Check
        # The layer that refuses: the exit status, standard error, standard output, the summary.
        case "$why" in
            exit) w="exit " ;; stderr) w="standard error not empty" ;;
            stdout) w="standard output is not exactly" ;; summary) w="the summary is not the expected one" ;; *) w="?" ;;
        esac
        case "$e:$st:$why" in
            pass:-:-) want="PASS $c $a" ;;
            fail:coqchk:*) want="FAIL $c $a: coqchk: $w" ;;
            fail:top:*) want="FAIL $c $a: coqc ${top}_$a.v: $w" ;;
            *) want="a malformed row of cases.tsv" ;;
        esac
        case "$r" in "$want"*) echo "CASE-OK $f $c" ;; *) echo "CASE-BAD $f $c: $r" ;; esac
    done'
out=$(run cbits-z-proofs "$zcmd")
nrows=$(grep -c . <<<"$ZROWS"); ncases=$(( $(wc -l < "$HERE/cases/zcheck/cases.tsv") - 1 ))
if [ -n "$ZSIG" ]; then
    fail cbits-z-proofs "rows not signed by a person: $(grep -v ' signature(s) ' <<<"$ZSIG" | sed 's/^zcheck-gen: //' | tr '\n' ';')"
elif grep -qx SHIPPED-ALL-PASS <<<"$out" && grep -qx "ADMITTED-EXIT=1" <<<"$out" \
    && grep -q "^FAIL assume land_lor_partition: coqc Assume_land_lor_partition.v: standard output is not exactly 'Closed under the global context': Axioms:" <<<"$out" \
    && [ "$(grep -c "^CASE-OK " <<<"$out")" = "$ncases" ] && ! grep -q "^CASE-BAD" <<<"$out" \
    && [ "$(grep -c "^PASS assume " <<<"$out")" -ge "$nrows" ]; then
    pass "cbits-z-proofs: $nrows proofs over Z, the Admitted copy refused, $ncases fixtures"
else
    fail cbits-z-proofs "$(grep -E "^(FAIL|CASE-BAD|ADMITTED|gen/)" <<<"$out" | head -8 | tr '\n' ' ')"
fi
# The reproducer (§6.2, Admission rules 4 and 6): every goal of the C form and
# of the logic form, by Alt-Ergo alone and by Z3 alone; CVC5 recorded.
for form in c logic; do
    def=; [ $form = logic ] && def='-cpp-extra-args=-DLOGIC'
    for pr in alt-ergo z3; do
        case $pr in alt-ergo) label=Alt-Ergo other=Z3 ;; z3) label=Z3 other=Alt-Ergo ;; esac
        out=$(run "partition-$form-$pr" "$WP -machdep gcc_x86_64 -wp-prover $pr $def patches/partition.c")
        n=$(proved_by "$out" "$label"); m=$(proved_by "$out" "$other")
        if all_proved "$out" && [ "${n:-0}" -gt 0 ] && [ -z "$m" ]; then
            pass "partition-$form-$pr: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"), $label: $n"
        else
            fail "partition-$form-$pr" "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -8 | tr '\n' ' ')"
        fi
    done
    out=$(run "partition-$form-cvc5" "$WP -machdep gcc_x86_64 -wp-prover cvc5 $def patches/partition.c")
    echo "INFO: partition-$form-cvc5 record: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out") $(grep -E "^\[wp\] \[(Timeout|Unknown|Failed)" <<<"$out" | grep -oE "(typed|lemma)_[a-zA-Z0-9_]+" | tr '\n' ' ')"
done
# The negatives (§6.3): each false variant, in a run of its own, stays unproved.
for n in 1:neg_mask3 2:neg_plus1 3:neg_width; do
    patch_unproved "partition-neg-${n#*:}" "lemma_${n#*:}" "-machdep gcc_x86_64 -cpp-extra-args=-DNEG=${n%%:*} patches/partition_neg.c"
done
# The campaign's lemma (§3.4): run and recorded, not required.
for pr in alt-ergo z3 cvc5; do
    out=$(run "partition-campaign-$pr" "$WP -machdep gcc_x86_64 -wp-prover $pr patches/partition_campaign.c")
    echo "INFO: partition-campaign-$pr record: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out"); unproved: $(grep -E "^\[wp\] \[(Timeout|Unknown|Failed|Stepout)" <<<"$out" | grep -oE "lemma_[a-zA-Z0-9_]+" | tr '\n' ' ')"
done
# coq-cbits-abstract (§6.8): outside batch mode WP writes the Why3-generated Coq
# file of a goal with no saved script to sess/interactive/; in it land and lor
# are Parameters, and no realisation of frama_c_wp or Cbits is required. If it
# fails for the second or third reason, §4.1 of the spec is wrong.
out=$(run coq-cbits-abstract "$WP -machdep gcc_x86_64 -wp-prover coq -wp-session sess -wp-interactive update -wp-prop campaign64 patches/partition_campaign.c; f=\$(ls sess/interactive/*.v 2>/dev/null | head -1); echo \"FILE=\$f\"; [ -n \"\$f\" ] && { grep -cE '^Parameter land *:' \"\$f\" | sed 's/^/PLAND=/'; grep -cE '^Parameter lor *:' \"\$f\" | sed 's/^/PLOR=/'; grep -cE '^ *(From [^ ]+ )?Require[^.]*(frama_c_wp|Cbits)' \"\$f\" | sed 's/^/REQ=/'; }")
if grep -qE "^FILE=.+\.v$" <<<"$out" && grep -qx "PLAND=1" <<<"$out" && grep -qx "PLOR=1" <<<"$out" && grep -qx "REQ=0" <<<"$out"; then
    pass "coq-cbits-abstract: land and lor are Parameters of the generated Coq file"
else
    fail coq-cbits-abstract "$(grep -E "^(FILE|PLAND|PLOR|REQ)=|rror|EXIT" <<<"$out" | head -6 | tr '\n' ' ')"
fi

# --- the preprocessed overlay (design/preprocessed-overlay.md §6, tests 15-19,
# 21, 22). ppov/project.sh lays a small cc project whose verify.sh runs a
# unit through the shipped bin/cc-insert.sh run (copied above), under its
# env -i set, in an empty working directory, with -wp-cache=none.
PRJ='ppov/project.sh prj && cd prj'
HOSTILE='FRAMAC_WP_CACHE=offline FRAMAC_DEVONLY_OPTIONS_PRE=-wp-no-rte WHY3CONFIG=/nonexistent CPATH=/nonexistent'
# 15: Q, the text Frama-C parses, is the one .pp of a parse-only run (the
# print of Q as a .i is the print of the unit); Frama-C starts under the
# fixed set of cc-run-options.txt in an empty directory; the banked run of
# the example of §1.1 (test 18) through verify.sh proves every goal, the
# gate rebuilds Q and R and passes, and C-V18 prints no line (nor C-V14 and
# C-V15: verify.sh ends its options with -no-asm-contracts and the warning
# key, design/compiler-level-trust.md §3.1).
PPQ='q() { local T; T=$(mktemp -d); TMPDIR=$T frama-c -keep-temp-files "$@" > "$T.log" 2>&1; ls "$T"/*.pp; }'
out=$(run ppov-q-definition "$PPQ"'; Q=$(q -cpp-extra-args=-DTWIN=0 ppov/fill.c) && echo "PP=$(ls "$(dirname "$Q")"/*.pp | wc -l)" && cp "$Q" q.i && frama-c -cpp-extra-args=-DTWIN=0 ppov/fill.c -print -ocode a.c > /dev/null && frama-c q.i -print -ocode b.c > /dev/null && diff <(grep -v -e fill -e "q\.i" a.c) <(grep -v -e fill -e "q\.i" b.c) && echo SAME')
grep -qx "EXIT=0" <<<"$out" && grep -qx "PP=1" <<<"$out" && grep -qx SAME <<<"$out" \
    && pass ppov-q-definition || fail ppov-q-definition "$(last "$out" 6)"
out=$(run ppov-run "$PRJ"' && env '"$HOSTILE"' p-acsl/verify.sh fill.c p-acsl/logs/T1.log && cat p-acsl/logs/T1.log && bin/cc-baseline-verify.sh p && { bin/cc-lint.sh --overlay p-acsl | grep -E "^(FAIL|WARN) C-V1[458] " || echo NO-C-V18; }')
if all_proved "$out" && grep -q '"-wp-cache=none"' <<<"$out" && grep -q "^i-overlay: unit=fill.c .* insertions=2 " <<<"$out" \
    && grep -qE "; [0-9]+ insertions add ACSL only$" <<<"$out" && grep -q "^INFO tools: frama-c=" <<<"$out" && grep -qx NO-C-V18 <<<"$out"; then
    pass "ppov-run: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")"
else
    fail ppov-run "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT|cc-insert|cc-baseline|C-V18" <<<"$out" | head -8 | tr '\n' ' ')"
fi
# 15, the working directory: the project root's stdlib.h stops a plain
# frama-c started there, and not the banked run.
out=$(run ppov-cwd "$PRJ"' && { frama-c src/cwd.c > plain.log 2>&1; grep -q "of the project root was read" plain.log && echo PLANTED-READ; } ; p-acsl/verify.sh cwd.c p-acsl/logs/C.log && cat p-acsl/logs/C.log')
if clean_run "$out" && grep -qx PLANTED-READ <<<"$out" && ! grep -q "a stdlib.h of the project root was read" <<<"$out"; then
    pass ppov-cwd
else
    fail ppov-cwd "$(grep -E "Proved goals|rror|EXIT|root was read" <<<"$out" | head -6 | tr '\n' ' ')"
fi
# The comma split of -cpp-extra-args, on which the word table of
# cc-run-options.txt relies: Frama-C passes -DTOY_A=1,-DTOY_B=2 as two
# words, and the banked run of a row that holds it parses and proves.
out=$(run ppov-comma 'frama-c -print-cpp-commands -cpp-extra-args=-DTOY_A=1,-DTOY_B=2 ppov/comma.c 2>&1 | grep -o -- "-DTOY_A=1 -DTOY_B=2" ; '"$PRJ"' && p-acsl/verify.sh comma.c p-acsl/logs/M.log && cat p-acsl/logs/M.log')
all_proved "$out" && grep -qx -- "-DTOY_A=1 -DTOY_B=2" <<<"$out" && pass ppov-comma \
    || fail ppov-comma "$(grep -E "Proved goals|rror|EXIT|TOY" <<<"$out" | head -6 | tr '\n' ' ')"
# 16: a K5 lemma that names a macro of the build: expanded in the banked
# run's print, and proved with the insertion.
out=$(run ppov-k5-lemma "$PRJ"' && p-acsl/verify.sh k5.c p-acsl/logs/K.log && cat p-acsl/logs/K.log && grep -E "lemma toy_max_frame: *64 (==|≡) 64" p-acsl/logs/K.log.print.c')
all_proved "$out" && grep -qE "lemma toy_max_frame: *64 (==|≡) 64" <<<"$out" \
    && pass "ppov-k5-lemma: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail ppov-k5-lemma "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT|lemma" <<<"$out" | head -6 | tr '\n' ' ')"
# 17: the libc's contracts in R keep their expanded macros (EOF): the goals
# are proved on the unit and on its banked run with the insertion.
out=$(run ppov-libc-eof "$WP"' -wp-prover alt-ergo,z3 ppov/eof.c && '"$PRJ"' && p-acsl/verify.sh eof.c p-acsl/logs/E.log && cat p-acsl/logs/E.log')
n=$(grep -cE "Proved goals: +([1-9][0-9]*) / \1$" <<<"$out")
grep -qx "EXIT=0" <<<"$out" && [ "$n" = 2 ] \
    && pass "ppov-libc-eof: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out" | tr '\n' ' ')" \
    || fail ppov-libc-eof "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -6 | tr '\n' ' ')"
# 18: without the insertions the loop goals are unproved; the twin
# (-DTWIN=1 in its row) leaves an ensures unproved.
out=$(run ppov-fill-bare "$PRJ"' && rm p-acsl/insertions/fill.c.ins && p-acsl/verify.sh fill.c p-acsl/logs/B.log && cat p-acsl/logs/B.log')
unproved "$out" 'typed_load_(assigns|terminates)' && pass ppov-fill-bare \
    || fail ppov-fill-bare "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -6 | tr '\n' ' ')"
out=$(run ppov-fill-twin "$PRJ"' && p-acsl/verify.sh twin.c p-acsl/logs/W.log && cat p-acsl/logs/W.log')
unproved "$out" 'ensures' && pass ppov-fill-twin \
    || fail ppov-fill-twin "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT" <<<"$out" | head -6 | tr '\n' ' ')"
# 19: an annotation inside a #define does not reach Frama-C (GCC drops the
# comment), the fact behind the gate's refusal of such a patch.
out=$(run ppov-define-drops 'frama-c ppov/define.c -print')
grep -qx "EXIT=0" <<<"$out" && ! grep -q "x >= 0" <<<"$out" \
    && pass ppov-define-drops || fail ppov-define-drops "$(last "$out" 6)"
# 21: the unit fails typing (a ghost the insertion declares); the banked
# run takes Q all the same, and R types and proves.
out=$(run ppov-ghost "$PRJ"' && ! frama-c src/ghost.c > /dev/null 2>&1 && echo TYPING-FAILED && p-acsl/verify.sh ghost.c p-acsl/logs/G.log && cat p-acsl/logs/G.log')
all_proved "$out" && grep -qx TYPING-FAILED <<<"$out" \
    && pass "ppov-ghost: $(grep -oE "Proved goals: +[0-9]+ / [0-9]+" <<<"$out")" \
    || fail ppov-ghost "$(grep -E "^\[wp\] \[|Proved goals|rror|EXIT|TYPING" <<<"$out" | head -6 | tr '\n' ' ')"
# The key the gate reads: a WP report of a run replayed from a cache holds
# `"cached": <n>` on its goals (seen on 32.1), and the gate fails a banked
# row whose report holds it.
out=$(run ppov-cached "$PRJ"' && p-acsl/verify.sh fill.c p-acsl/logs/T1.log > /dev/null && export FRAMAC_WP_CACHEDIR=$PWD/cache && mkdir cache && frama-c -wp -wp-rte -wp-timeout 10 -wp-prover alt-ergo,z3 -wp-cache update -cpp-extra-args=-DTWIN=0 src/fill.c > /dev/null && frama-c -wp -wp-rte -wp-timeout 10 -wp-prover alt-ergo,z3 -wp-cache replay -wp-report-json p-acsl/logs/T1.wp.json -cpp-extra-args=-DTWIN=0 src/fill.c > /dev/null && grep -cE "\"cached\": *[1-9]" p-acsl/logs/T1.wp.json; bin/cc-baseline-verify.sh p')
if grep -qE "^[1-9][0-9]*$" <<<"$out" && grep -q "cached result" <<<"$out" && ! grep -qx "EXIT=0" <<<"$out"; then
    pass "ppov-cached: the report names \"cached\", and the gate fails it"
else
    fail ppov-cached "the key of a cached result is not \"cached\" or the gate does not read it: $(last "$out" 6)"
fi
# 22: the reason run refuses -wp-prover=coq: a script that ends in
# `Admitted.` is reported proved by Coq. This check fails the day WP or Why3
# stops accepting it; the refusal is then reviewed.
out=$(run ppov-coq-admitted 'mkdir -p sess/interactive && cp ppov/admitted.v sess/interactive/lemma_not_obvious.v && '"$WP"' -wp-prover coq -wp-session sess ppov/admitted.c')
if all_proved "$out" && [ "$(proved_by "$out" Coq)" = 1 ]; then
    pass "ppov-coq-admitted: an Admitted script counts as proved (the refusal of coq stands)"
else
    fail ppov-coq-admitted "Admitted is not reported proved, or the script was not read: review the refusal of -wp-prover=coq in cc-run-options.txt: $(grep -E "^\[wp\] \[|Proved goals|rror|Coq" <<<"$out" | head -6 | tr '\n' ' ')"
fi

echo "INFO: total $(( $(date +%s) - t0 ))s"
echo "SUMMARY: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
