#!/usr/bin/env bash
# The measurement behind docs/provers.md ("What leaving Alt-Ergo out costs"):
# one unit under several prover lists, with the Frama-C on PATH. Not a test:
# it checks nothing, it prints figures. Run it where frama-c is the SDK's,
# in the workshop of a generated C project (`workshop shell`), on a copy of
# this file put in the project.
#
#   provers-measure.sh LABEL FRAMA-C-ARGUMENT...
#
# LABEL names the rows and the logs. The arguments are the unit and what it
# needs: files, -cpp-extra-args=..., -wp-fct f,g. For each list of LISTS the
# script runs
#   frama-c -machdep gcc_x86_64 ARGUMENTS -wp -wp-rte -wp-prover LIST \
#           -wp-timeout $WPT -wp-par $WPPAR
# once, and prints one tab-separated row: the label, the list, WP's
# "Proved goals" line, the wall-clock seconds, and who closed the goals
# (Qed, each prover, Timeout, Failed, Unknown). The whole output of each run
# is kept in $OUT/LABEL.LIST.log.
#
#   LISTS="alt-ergo,z3 z3,coq z3"   the lists, space-separated (the default)
#   WPT=10 WPPAR=4                  -wp-timeout and -wp-par (the defaults)
#   OUT=provers-measure.out         where the logs go
#
# The figures of docs/provers.md (2026-12-14) came from these calls, with
# S a scratch directory of the project holding a copy of tests/e2e/sum.c
# and, from the kept project of the one-hour gzip campaign of 2026-11-06,
# its gzip-1.9-analysis-acsl/units/, gzip-1.9-analysis-acsl/stubs.c and
# build_gzip19/; G=/project/gzip-1.9, B=$S/build_gzip19 and
# CPP="-DHAVE_CONFIG_H -I$B -I$G -I$B/lib -I$G/lib":
#
#   for l in alt-ergo,z3 z3,coq z3; do
#     LISTS=$l provers-measure.sh sum $S/sum.c
#     LISTS=$l provers-measure.sh unzip -cpp-extra-args="$CPP" $S/stubs.c $S/units/unzip.c
#     LISTS=$l provers-measure.sh unlzh-3fct -cpp-extra-args="$CPP" $S/stubs.c $S/units/unlzh.c \
#         -wp-fct fillbuf,getbits,init_getbits
#     LISTS=$l provers-measure.sh unpack-3fct -cpp-extra-args="$CPP" $S/stubs.c $S/units/unpack.c \
#         -wp-fct read_byte,read_tree,build_tree
#   done
#
# Only sum.c is in this repository. The gzip units are files a campaign
# wrote, kept on the maintainer's machine: those rows cannot be re-run from
# the repository. tests/c/provers-test.sh re-runs the sum.c rows.
set -u

[ $# -ge 2 ] || { echo "usage: provers-measure.sh LABEL FRAMA-C-ARGUMENT..." >&2; exit 2; }
command -v frama-c >/dev/null || { echo "provers-measure.sh: frama-c is not on PATH (run it in the workshop)" >&2; exit 2; }
label=$1
shift
OUT=${OUT:-provers-measure.out}
WPT=${WPT:-10}
WPPAR=${WPPAR:-4}
mkdir -p "$OUT" || exit 2

for provers in ${LISTS:-alt-ergo,z3 z3,coq z3}; do
    log=$OUT/$label.${provers//,/+}.log
    t0=$SECONDS
    frama-c -machdep gcc_x86_64 "$@" -wp -wp-rte -wp-prover "$provers" -wp-timeout "$WPT" -wp-par "$WPPAR" >"$log" 2>&1
    line=$(grep -oE 'Proved goals: +[0-9]+ */ *[0-9]+' "$log" | tail -1)
    printf '%s\t%s\t%s\t%ss\t%s\n' "$label" "$provers" "${line:-NO-SUMMARY}" "$((SECONDS - t0))" \
        "$(grep -E '^ +(Qed|Alt-Ergo|Z3|Coq|Timeout|Failed|Unknown)' "$log" | tr -s ' ' | tr '\n' ';')"
done
