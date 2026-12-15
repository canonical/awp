#!/usr/bin/env bash
# Level 3, C (gzip-test.md, tests.md 5.5): a `/time-loop gzip-1.9 <hours>`
# run on GNU gzip 1.9 through the interactive harness, 96 hours by default.
#
#   tests/c/gzip-test.sh               in a copy of autowp-c-base/ready (LXD)
#   WORKSHOP=1 tests/c/gzip-test.sh    in the generated project's workshop
#                                      (gzip-test.md 7): the toolchain comes
#                                      from the frama-c-sdk SDK, not the base
#   KEEP=1                             keeps the container, or the workshop
#                                      and its project directory
#   GZIP_HOURS=<n>                     the /time-loop budget (default 96); the
#                                      run is stopped at n + 2 hours at most
#
# Workshop mode: WORKSHOP_BASE, WORKSHOP_TRY, WORKSHOP_DIR (tests/lib/workshop.sh,
# gzip-test.md 7.1).
#
# SETUP_ONLY=1 stops after the setup checks (G.0, and W.1-W.5 in workshop
# mode): no token needed, no Claude Code session, minutes instead of hours.
#
# Needs the harness credential (tests.md 7, AUTOWP_TOKEN_FILE). Downloads and checks
# gzip-1.9.zip (G.0) before the token is moved in, waits for the loop to stop,
# at most GZIP_HOURS + 2 hours, then runs G.1-G.11 (and W.1-W.5 in workshop
# mode). The token must not expire before then (secret_check_expiry).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=../lib/lxc.sh
. "$HERE/../lib/lxc.sh"
# shellcheck source=../lib/secret.sh
. "$HERE/../lib/secret.sh"

WORKSHOP=${WORKSHOP:-0}
CAMPAIGN_PROJECT=gzip-analyze
if [ "$WORKSHOP" = 1 ]; then
    # shellcheck source=../lib/workshop.sh
    . "$HERE/../lib/workshop.sh"
    ws_init "$CAMPAIGN_PROJECT"
fi
CAMPAIGN_SRC=gzip-1.9
CAMPAIGN_SRC_KIND=tracked
CAMPAIGN_COMMIT_FILE=.autowp-gzip-commit
CAMPAIGN_WAKES=info
CAMPAIGN_LINT=1
# shellcheck source=../lib/harness.sh
. "$HERE/../lib/harness.sh"

HOURS=${GZIP_HOURS:-96}
# The deadline is only checked between cycles, and a cycle can run past it
# (gzip-test.md 3): 2 hours of margin, 3 hours in all for a 1-hour budget.
HARD_LIMIT=$(( (HOURS + 2) * 3600 ))
CMD="/time-loop $CAMPAIGN_SRC $HOURS"

# g11 <container> <id>: at least one unit with PROVED goals (gzip-test.md 5),
# plus the counts of what the hour produced, as INFO.
g11() {
    local c=$1 id=$2 counts proved
    counts=$(autowp_exec_user "$c" "cd '$CAMPAIGN_DIR' && python3 - '$CAMPAIGN_SRC'" <<'PY'
import os, re, sys
src = sys.argv[1]
# time-loop/SKILL.md §5 pins verdicts.tsv: unit, SA#, function, verdict, goals,
# notes; verdict VERIFIED when every goal is Valid, goals "<valid>/<total>".
# Older words (Valid, PROVED, GREEN) are still read.
ok = re.compile(r"\b(Valid|PROVED|GREEN|VERIFIED)\b")
frac = re.compile(r"\b(\d+)/(\d+)\b")
units, proved, goals = set(), set(), 0
for root, dirs, files in os.walk("."):
    dirs[:] = [d for d in dirs if d not in (".git", src, "framac-src", "macsl")]
    for f in files:
        if not f.endswith("verdicts.tsv"):
            continue
        hdr = None
        for line in open(os.path.join(root, f), errors="replace"):
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            cells = [c.strip() for c in line.rstrip("\n").split("\t")]
            if cells[0].lower() in ("unit", "function", "sa#", "vo#"):
                hdr = [c.lower().rstrip("#") for c in cells]
                continue
            col = lambda name: cells[hdr.index(name)] if hdr and name in hdr and hdr.index(name) < len(cells) else ""
            units.add(cells[0])
            n = sum(int(a) for a, b in frac.findall(col("goals")))
            if any(ok.search(x) for x in (col("verdict") or col("status"),) if x) \
                    or (not hdr and any(ok.search(x) for x in cells[1:])):
                proved.add(cells[0]); goals += max(n, 1)
            elif n > 0:
                proved.add(cells[0]); goals += n
issues = 0
p = src + "-analysis-found-issues.md"
if os.path.exists(p):
    issues = sum(1 for l in open(p, errors="replace") if re.match(r"\s*(#{2,3} |[-*] )", l))
print(len(units), len(proved), goals, issues)
PY
    ) || counts="0 0 0 0"
    read -r units proved_units goals issues <<<"$counts"
    info "$id" "units in verdicts: $units; units with PROVED goals: $proved_units; PROVED goals: $goals; found-issues entries: $issues"
    proved=$proved_units
    if [ "${proved:-0}" -ge 1 ]; then pass "$id"
    else fail "$id" "no unit has PROVED goals; read the pane transcript before blaming the skills (rate limits, slow onboarding)"; fi
}

# --- workshop mode (gzip-test.md 7) ------------------------------------------

# W.3: the toolchain is the SDK's, before the campaign starts.
ws_toolchain() {
    local out
    out=$(autowp_exec_user "$WS" 'frama-c -version; frama-c -wp-list-provers 2>&1 | grep -ciE "alt-ergo|z3"; echo "switch=$FRAMA_C_SDK_SWITCH src=$FRAMA_C_SDK_SRC"; command -v frama-c' 2>&1) || true
    if grep -q '^34\.0' <<<"$out" && grep -q '^switch=framac-coq8 src=/' <<<"$out" \
        && grep -qx '/opt/frama-c-sdk/bin/frama-c' <<<"$out"; then
        pass W.3
    else
        fail W.3 "frama-c 34.0 from /opt/frama-c-sdk not found: $(tr '\n' ' ' <<<"$out")"
    fi
}

# W.4: after the setup, fetch-sources.sh linked framac-src to the SDK's
# sources instead of downloading them, and framac-onboard.sh accepts the SDK.
ws_sdk_reuse() {
    local out
    out=$(autowp_exec_user "$WS" "cd '$CAMPAIGN_DIR' && readlink framac-src; bin/framac-onboard.sh '$CAMPAIGN_SRC' --sample 1 2>&1 | grep -m1 -E \"opam switch '[^']*':\"" 2>&1) || true
    if grep -qx '/opt/frama-c-sdk/src/frama-c-34\.0' <<<"$out" && grep -q 'present *PASS *(frama-c-sdk SDK' <<<"$out"; then
        pass W.4
    else
        fail W.4 "framac-src not linked to the SDK, or framac-onboard.sh does not accept it: $(tr '\n' ' ' <<<"$out")"
    fi
}

# --- setup -------------------------------------------------------------------

SETUP_ONLY=${SETUP_ONLY:-0}
if [ "$SETUP_ONLY" != 1 ]; then
    secret_check_file || exit 1
    secret_check_expiry $(( HARD_LIMIT / 3600 )) || exit 1
fi
if [ "$WORKSHOP" = 1 ]; then
    C=$WS
    ws_generate c frama-c-sdk || { autowp_summary; exit 1; }
    ws_adapt unzip             # gzip ships as a zip; the base image has no unzip
    ws_launch || { autowp_summary; exit 1; }
    ws_toolchain
    ws_mounted_project
    ws_egress
    [ "$SETUP_ONLY" = 1 ] || ws_install_harness
else
    autowp_require_lxc
    autowp_install_trap
    autowp_ensure_pool
    autowp_ensure_network
    C=autowp-c-gzip-$(autowp_timestamp)
    autowp_copy_snapshot autowp-c-base ready "$C"
    autowp_wait_ready "$C"
    autowp_egress_check "$C"
    autowp_push_project "$C"
fi

# G.0: download, sha256, signature, layout. Nothing else runs if it fails.
if setup=$(campaign_setup_c_gzip "$C" 2>&1); then
    pass G.0
    info G.0 "$(grep '^mirror:' <<<"$setup")"
else
    fail G.0 "$(tail -3 <<<"$setup" | tr '\n' ' ')"
    autowp_summary
    exit 2
fi
[ "$WORKSHOP" = 1 ] && ws_sdk_reuse
if [ "$SETUP_ONLY" = 1 ]; then
    info setup "SETUP_ONLY=1: stopping before the campaign"
    autowp_summary
    exit
fi

# --- the campaign --------------------------------------------------------------

secret_push "$C"
if ! harness_start "$C" "$CAMPAIGN_DIR" "$CMD"; then
    fail G.1 "harness did not start"
    autowp_summary
    exit 1
fi
if harness_confirm "$C" time-loop 300; then pass G.1; else fail G.1 "time-loop not loaded within 5 minutes (K4)"; fi

wait_loop_stopped "$C" "$(campaign_state_file)" "$HARD_LIMIT" || true
harness_pane "$C" | tail -15 | sed 's/^/    | /'
harness_stop "$C"

campaign_checks_c "$C" "$HOURS" G.
report_check_c "$C" G.10 interim
g11 "$C" G.11

autowp_summary
