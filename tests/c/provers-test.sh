#!/usr/bin/env bash
# Level 2, Workshop (tests.md 5.9): `auto-wp.py --provers no-alt-ergo` in the
# workshop of a generated project, with the Frama-C of frama-c-sdk (the stock
# image of the e2e check has no Z3). No harness credential; the launch takes
# minutes with the SDKs cached. KEEP=1 keeps the workshop and the project.
#
#   tests/c/provers-test.sh
#
# W.1, W.2  the project is generated with --provers no-alt-ergo and launched
# PV.1  bin/framac-provers.sh prints z3,cvc5,coq in the workshop, and
#       `frama-c -wp-list-provers` lists Alt-Ergo, Z3, CVC5 and Coq (the SDK is unchanged)
# PV.2  tests/e2e/sum.c is proved with the project's list (bin/framac-smoke.sh),
#       and no goal of that run is closed by Alt-Ergo
# PV.3  the same unit under AUTOWP_PROVERS=alt-ergo,z3 is proved too
# PV.4  the two mutants of the e2e check do not prove under the project's list
# PV.5  bin/framac-canary.sh passes with the first prover of the list
# INFO  the goal counts and the seconds of both lists on sum.c (docs/provers.md)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=../lib/lxc.sh
. "$HERE/../lib/lxc.sh"
# shellcheck source=../lib/workshop.sh
. "$HERE/../lib/workshop.sh"

autowp_require_lxc
ws_init provers-test
ws_generate c frama-c-sdk --provers no-alt-ergo || { autowp_summary; exit 1; }
ws_adapt
ws_launch || { autowp_summary; exit 1; }

# The unit and its mutants, as tests/e2e/run.sh builds them.
UNIT=$HERE/../e2e/sum.c
mkdir -p "$WS_PROJECT/e2e"
cp "$UNIT" "$WS_PROJECT/e2e/sum.c"
FROM='for (int i = 0; i < n; i++)' TO='for (int i = 0; i <= n; i++)' python3 -I -c \
    'import os,sys; s=open(sys.argv[1]).read(); assert s.count(os.environ["FROM"])==1; open(sys.argv[2],"w").write(s.replace(os.environ["FROM"], os.environ["TO"]))' \
    "$UNIT" "$WS_PROJECT/e2e/mutant-bound.c"
FROM='int s = 0;' TO='int s = 1;' python3 -I -c \
    'import os,sys; s=open(sys.argv[1]).read(); assert s.count(os.environ["FROM"])==1; open(sys.argv[2],"w").write(s.replace(os.environ["FROM"], os.environ["TO"]))' \
    "$UNIT" "$WS_PROJECT/e2e/mutant-init.c"

# in_ws SCRIPT: run SCRIPT in /project as the workshop user (stdin, as
# .kb/container-test-operations.md 1 asks: no nested expansion).
in_ws() { autowp_exec_user "$WS" "cd /project && bash -s" 2>&1; }

# --- PV.1 -----------------------------------------------------------------------
list=$(in_ws <<'SH' || true
bin/framac-provers.sh
SH
)
detect=$(in_ws <<'SH' || true
frama-c -wp-list-provers 2>&1
SH
)
if [ "$list" = "z3,cvc5,coq" ] && grep -qi 'alt-ergo' <<<"$detect" && grep -qi 'z3' <<<"$detect" && grep -qi 'cvc5' <<<"$detect" && grep -qi 'coq' <<<"$detect"; then
    pass PV.1
else
    fail PV.1 "bin/framac-provers.sh printed '$list' (expected z3,cvc5,coq), or -wp-list-provers lacks a prover: $(tr '\n' ' ' <<<"$detect")"
fi

# --- PV.2, PV.3 -----------------------------------------------------------------
# wp_run PROVERS-OR-EMPTY FILE: "<smoke verdict>|<seconds>|<provers that closed a goal>".
# The in-workshop part is a file of the mounted project, so nothing is
# expanded twice.
cat >"$WS_PROJECT/e2e/wp-run.sh" <<'SH'
#!/usr/bin/env bash
[ -z "$1" ] || export AUTOWP_PROVERS="$1"
t0=$(date +%s)
v=$(bin/framac-smoke.sh "$2" 2>/dev/null | grep -E '^SMOKE-' | tail -1)
t1=$(date +%s)
closers=$(frama-c -wp -wp-rte -machdep gcc_x86_64 -wp-prover "$(bin/framac-provers.sh)" -wp-timeout 20 "$2" 2>&1 \
    | grep -oE '^ +(Qed|Alt-Ergo|Z3|CVC5|Coq)[^:]*: +[0-9]+' | tr -s ' ' | tr '\n' ';')
echo "${v:-SMOKE-ERROR no verdict}|$((t1 - t0))|$closers"
SH
wp_run() { in_ws <<<"bash e2e/wp-run.sh '$1' '$2'" || true; }
r=$(wp_run "" e2e/sum.c)
info PV.2 "sum.c, the project's list (z3,cvc5,coq): ${r//|/ | }"
case "$r" in
    "SMOKE-PASS 0/0|"*) fail PV.2 "sum.c produced no goal" ;;
    SMOKE-PASS*) if grep -q 'Alt-Ergo' <<<"${r##*|}"; then fail PV.2 "Alt-Ergo closed a goal under the list z3,cvc5,coq: $r"; else pass PV.2; fi ;;
    *) fail PV.2 "sum.c is not fully proved without Alt-Ergo: $r" ;;
esac
r=$(wp_run "alt-ergo,z3" e2e/sum.c)
info PV.3 "sum.c, AUTOWP_PROVERS=alt-ergo,z3: ${r//|/ | }"
case "$r" in
    "SMOKE-PASS 0/0|"*) fail PV.3 "sum.c produced no goal" ;;
    SMOKE-PASS*) pass PV.3 ;;
    *) fail PV.3 "sum.c is not fully proved with alt-ergo,z3: $r" ;;
esac

# --- PV.4 -----------------------------------------------------------------------
bad=""
for m in mutant-bound mutant-init; do
    r=$(wp_run "" "e2e/$m.c")
    info PV.4 "$m.c, the project's list: ${r//|/ | }"
    case "$r" in SMOKE-FAIL*) ;; *) bad="$bad $m ($r)" ;; esac
done
if [ -z "$bad" ]; then pass PV.4; else fail PV.4 "not refuted without Alt-Ergo:$bad"; fi

# --- PV.5 -----------------------------------------------------------------------
canary=$(in_ws <<'SH' || true
bin/framac-canary.sh 2>&1 | tail -1
SH
)
case "$canary" in
    "CANARY OK"*) pass PV.5 ;;
    *) fail PV.5 "bin/framac-canary.sh with the first prover of the list: $canary" ;;
esac

autowp_summary
