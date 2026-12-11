#!/usr/bin/env bash
# Level 3, C, tool level (tests.md 5.6): C3.I, the tool-identity gate of the
# cc driver, in a copy of autowp-c-base/ready. No harness credential.
#
#   tests/c/identity-test.sh           KEEP=1 keeps the container
#
# Generates a `--driver cc` project, runs its bin/fetch-sources.sh, then its
# bin/framac-identity.sh against the Frama-C of the base's framac-coq8 switch:
# it must exit 0 and print neither +UNKNOWN (no patch-set stamp installed)
# nor +DIRTY (a stamp of another patch set, or a wrong build). The base must
# have been provisioned after tests/c/provision.sh installed the stamp
# (check C-prov.3-stamp): an older base gives +UNKNOWN.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=../lib/lxc.sh
. "$HERE/../lib/lxc.sh"

autowp_require_lxc
autowp_install_trap
autowp_ensure_pool
autowp_ensure_network

C=autowp-c-l3i-$(autowp_timestamp)
autowp_copy_snapshot autowp-c-base ready "$C"
autowp_wait_ready "$C"
autowp_egress_check "$C"
autowp_push_project "$C"

# --- C3.I ---------------------------------------------------------------------
set +e
gen=$(autowp_exec_user "$C" "cd ~ && python3 auto-wp/auto-wp.py --c --harness none --driver cc ccid" 2>&1)
gen_rc=$?
set -e
if [ "$gen_rc" -ne 0 ]; then
    fail C3.I "auto-wp.py --driver cc exited $gen_rc: $(echo "$gen" | tail -3 | tr '\n' ' ')"
    autowp_summary
    exit 1
fi
set +e
fetch=$(autowp_exec_user "$C" "cd ~/ccid && bin/fetch-sources.sh" 2>&1)
fetch_rc=$?
set -e
printf '%s\n' "$fetch" | tail -3 | sed 's/^/    | /'
if [ "$fetch_rc" -ne 0 ] || ! autowp_exec_user "$C" "test -s ~/ccid/framac-src/.awp-patches.sha256"; then
    fail C3.I "bin/fetch-sources.sh exited $fetch_rc or wrote no framac-src/.awp-patches.sha256"
    autowp_summary
    exit 1
fi
set +e
id_out=$(autowp_exec_user "$C" 'eval "$(opam env --switch=framac-coq8 --set-switch)"; cd ~/ccid && bin/framac-identity.sh' 2>&1)
id_rc=$?
set -e
printf '%s\n' "$id_out" | sed 's/^/    | /'
if [ "$id_rc" -eq 0 ] && ! grep -qE '\+(UNKNOWN|DIRTY)' <<<"$id_out" \
        && grep -qE '^32\.1 .*\+awp-patches-[0-9a-f]{12}$' <<<"$id_out"; then
    pass C3.I
    info C3.I "$(head -1 <<<"$id_out")"
else
    fail C3.I "bin/framac-identity.sh exited $id_rc: $(tr '\n' ' ' <<<"$id_out" | cut -c1-200)"
fi

autowp_summary
