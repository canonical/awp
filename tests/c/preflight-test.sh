#!/usr/bin/env bash
# Level 2, host (tests.md 5.8): bin/preflight.sh of a generated project
# against the real LXD, Workshop and SDK Store of this host. No container is
# created, no credential is needed, about a minute. The level-1 tests
# (tests/test_preflight.py) replay captured output; this run checks that the
# script still reads what the installed `lxc`, `workshop` and `sdk` print.
#
#   tests/c/preflight-test.sh          KEEP=1 keeps the generated projects
#
# PF.1  a --c project on this host: exit 0, PREFLIGHT-OK
# PF.2  a --rust project: exit 0, and the Store is asked for creusot
# PF.3  the base set to ubuntu@22.04, which no SDK is built for: exit 1, one
#       "Revision not found" per Store SDK, and no UNKNOWN
# PF.4  an SDK name the Store does not have: exit 1, "no SDK of that name"
# PF.5  --offline on the project of PF.3: exit 0, the Store check skipped
#
# Skips (exit 0) when LXD or Workshop is not installed: PF.1 would then fail
# for a reason that is the host's, not the script's.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)

npass=0; nfail=0
pass() { echo "PASS: $1"; npass=$((npass + 1)); }
fail() { echo "FAIL: $1: $2"; nfail=$((nfail + 1)); }

for tool in lxc workshop sdk; do
    command -v "$tool" >/dev/null 2>&1 || { echo "SKIP: PF.0: $tool is not installed on this host"; exit 0; }
done

WORK=$(mktemp -d "${TMPDIR:-/tmp}/autowp-preflight.XXXXXX")
cleanup() { if [ "${KEEP:-0}" = 1 ]; then echo "INFO: kept $WORK"; else rm -rf "$WORK"; fi; }
trap cleanup EXIT

# generated NAME: the status of the auto-wp.py call just made, logged in NAME.generate.log.
generated() {
    [ "$2" = 0 ] || { echo "FAIL: PF.0: auto-wp.py failed for $1 (see $WORK/$1.generate.log)"; exit 1; }
}
# run NAME [ARGS...]: sets `out` and `rc`.
run() {
    local name=$1; shift
    set +e
    out=$("$WORK/$name/bin/preflight.sh" "$@" 2>&1); rc=$?
    set -e
    echo "$out" | sed "s/^/    $name: /"
}

# --- PF.1, PF.2 -----------------------------------------------------------------
python3 "$REPO/auto-wp.py" --c --harness none "$WORK/pc" >"$WORK/pc.generate.log" 2>&1 && g=0 || g=$?
generated pc "$g"
run pc
if [ "$rc" = 0 ] && grep -q '^PREFLIGHT-OK' <<<"$out" && grep -q '^ok  *P9: frama-c-sdk: ' <<<"$out"; then pass PF.1
else fail PF.1 "exit $rc on a --c project (expected 0 and PREFLIGHT-OK)"; fi

python3 "$REPO/auto-wp.py" --rust --harness none "$WORK/pr" >"$WORK/pr.generate.log" 2>&1 && g=0 || g=$?
generated pr "$g"
run pr
if [ "$rc" = 0 ] && grep -q '^ok  *P9: creusot: ' <<<"$out"; then pass PF.2
else fail PF.2 "exit $rc on a --rust project (expected 0 and a creusot revision)"; fi

# --- PF.3 -----------------------------------------------------------------------
python3 "$REPO/auto-wp.py" --c --harness none "$WORK/pold" >"$WORK/pold.generate.log" 2>&1 && g=0 || g=$?
generated pold "$g"
sed -i 's/^base: [^ ]*/base: ubuntu@22.04/' "$WORK/pold/.workshop/autowp.yaml"
run pold
n=$(grep -c '^FAIL  *P9: .*Revision not found' <<<"$out" || true)
if [ "$rc" = 1 ] && [ "$n" = 3 ] && ! grep -q '^UNKNOWN' <<<"$out"; then pass PF.3
else fail PF.3 "exit $rc, $n 'Revision not found' lines (expected 1 and 3, no UNKNOWN)"; fi

# --- PF.4 -----------------------------------------------------------------------
python3 "$REPO/auto-wp.py" --c --harness none "$WORK/pname" >"$WORK/pname.generate.log" 2>&1 && g=0 || g=$?
generated pname "$g"
sed -i 's/^\( *- name: \)lean /\1autowp-no-such-sdk /' "$WORK/pname/.workshop/autowp.yaml"
run pname
if [ "$rc" = 1 ] && grep -q '^FAIL  *P9: autowp-no-such-sdk: the SDK Store has no SDK of that name' <<<"$out"; then pass PF.4
else fail PF.4 "exit $rc (expected 1 and 'no SDK of that name')"; fi

# --- PF.5 -----------------------------------------------------------------------
run pold --offline
if [ "$rc" = 0 ] && grep -q '^skip  *P9: SDK Store revisions (--offline)' <<<"$out"; then pass PF.5
else fail PF.5 "exit $rc under --offline (expected 0 and the Store check skipped)"; fi

echo "SUMMARY: $npass passed, $nfail failed"
[ "$nfail" -eq 0 ]
