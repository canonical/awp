#!/usr/bin/env bash
# The Coq checks of a `proved over Z` lemma (design/wp-cbits-mask-partition.md §2.3).
#
#   zcheck-run.sh assume    <axiom> <axiom>_Z.v               the assumption check
#   zcheck-run.sh statement <axiom> <axiom>_Z.v Check_<axiom>.v  the statement check
#   ZCHECK_COQBIN=<dir> ...      coqc and coqchk from <dir> (default: frama-c-sdk-exec,
#                                the SDK switch's Coq, which is not on PATH)
#   --coqchk-only (before the mode)  skip the output checks of the compilations; they
#                                must still exit 0 (a fixture shows coqchk refuses alone)
#
# Each check runs in a fresh directory that holds only a copy of the _Z.v file
# and the one file the test wrote (Assume_<axiom>.v here, Check_<axiom>.v from
# zcheck-gen.py --check-file). Every output is read whole: a compilation writes
# nothing on standard error, the checking file prints exactly the one line
# "Closed under the global context", and coqchk -o, run on both modules and
# recursively over the standard library they load, exits 0 with nothing on
# standard output and exactly the summary EXPECTED_CHK below on standard error.
# Every coqc and coqchk call runs under `timeout 120`; a stopped call fails.
#
# Prints "PASS <mode> <axiom>" and exits 0, or "FAIL <mode> <axiom>: <step>: <why>"
# and exits 1. Usage errors exit 2.
set -uo pipefail
only_chk=0
[ "${1:-}" = --coqchk-only ] && { only_chk=1; shift; }
mode=${1:-}; axiom=${2:-}; zfile=${3:-}; cfile=${4:-}
case "$mode" in
    assume) [ $# -eq 3 ] || { echo "usage: $0 [--coqchk-only] assume <axiom> <file>" >&2; exit 2; } ;;
    statement) [ $# -eq 4 ] || { echo "usage: $0 [--coqchk-only] statement <axiom> <file> <check file>" >&2; exit 2; } ;;
    *) echo "usage: $0 [--coqchk-only] assume|statement <axiom> <file> [<check file>]" >&2; exit 2 ;;
esac
[[ $axiom =~ ^[a-z][a-z0-9_]*$ ]] || { echo "zcheck-run: bad axiom name: $axiom" >&2; exit 2; }
[ -f "$zfile" ] || { echo "zcheck-run: no file $zfile" >&2; exit 2; }
[ "$mode" = assume ] || [ -f "$cfile" ] || { echo "zcheck-run: no file $cfile" >&2; exit 2; }

coq() {   # coq coqc|coqchk args...
    local tool=$1; shift
    if [ -n "${ZCHECK_COQBIN:-}" ]; then timeout 120 "$ZCHECK_COQBIN/$tool" "$@"
    else timeout 120 frama-c-sdk-exec "$tool" "$@"; fi
}
fail() { echo "FAIL $mode $axiom: $1: $2"; exit 1; }
show() { head -c 600 "$1" | tr '\n' ' '; }

W=$(mktemp -d "${TMPDIR:-/tmp}/zcheck.XXXXXX") || exit 2
trap 'rm -rf "$W"' EXIT
cp "$zfile" "$W/${axiom}_Z.v"
if [ "$mode" = assume ]; then
    top=Assume_$axiom
    printf 'Require AwpZ.%s_Z.\nPrint Assumptions AwpZ.%s_Z.%s_Z.\n' "$axiom" "$axiom" "$axiom" > "$W/$top.v"
else
    top=Check_$axiom
    cp "$cfile" "$W/$top.v"
fi
cd "$W" || exit 2

# 1. The library, then the file of the test, each compiled on its own.
coq coqc -q -Q . AwpZ "${axiom}_Z.v" > lib.out 2> lib.err
rc=$?
[ $rc -eq 0 ] || fail "coqc ${axiom}_Z.v" "exit $rc: $(show lib.err)"
if [ $only_chk = 0 ] && [ -s lib.err ]; then fail "coqc ${axiom}_Z.v" "standard error not empty: $(show lib.err)"; fi
coq coqc -q -Q . AwpZ "$top.v" > top.out 2> top.err
rc=$?
[ $rc -eq 0 ] || fail "coqc $top.v" "exit $rc: $(show top.err)"
if [ $only_chk = 0 ]; then
    [ -s top.err ] && fail "coqc $top.v" "standard error not empty: $(show top.err)"
    printf 'Closed under the global context\n' | cmp -s - top.out \
        || fail "coqc $top.v" "standard output is not exactly 'Closed under the global context': $(show top.out)"
fi

# 2. The kernel's own check, of both modules and of all they load.
EXPECTED_CHK=$(printf '%s\n' '' 'CONTEXT SUMMARY' '===============' '' \
    '* Theory: Set is predicative' '  ' '* Theory: Rewrite rules are not allowed' '  ' \
    '* Axioms: <none>' '  ' '* Constants/Inductives relying on type-in-type: <none>' '  ' \
    '* Constants/Inductives relying on unsafe (co)fixpoints: <none>' '  ' \
    '* Inductives whose positivity is assumed: <none>' '  ')
coq coqchk -o -silent -Q . AwpZ "AwpZ.${axiom}_Z" "AwpZ.$top" > chk.out 2> chk.err
rc=$?
[ $rc -eq 0 ] || fail coqchk "exit $rc: $(show chk.err)"
[ -s chk.out ] && fail coqchk "standard output not empty: $(show chk.out)"
printf '%s\n' "$EXPECTED_CHK" | cmp -s - chk.err \
    || fail coqchk "the summary is not the expected one (an axiom, type-in-type, an unsafe fixpoint or an assumed positivity): $(grep -A3 -E '^\* ' chk.err | grep -vE '^  $|<none>' | head -c 600 | tr '\n' ' ')"
echo "PASS $mode $axiom"
