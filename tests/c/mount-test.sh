#!/usr/bin/env bash
# Level 2, C (tests.md 5.10): the generated project's own bin/launch_lxc.sh,
# which mounts the project in the container with shift=true, as step 1 of
# the README's quick start. The other container tests copy the project in;
# this one mounts on purpose, a project it generates under ~/.awp.
#
#   tests/c/mount-test.sh              KEEP=1 keeps the container and the project
#
# The project is under ~/.awp, not /tmp: /tmp may be a tmpfs, and a shifted
# mount needs a file system with idmapped mounts. When LXD refuses the shift
# (kernel or file system without idmapped mounts), C2.9 and C2.10 are SKIPped
# with LXD's reason. launch_lxc.sh starts its container from `ubuntu:24.04`
# with the default profile, so the container is on the default profile's
# pool, not on AUTOWP_POOL; its bridge is AUTOWP_NET.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=../lib/lxc.sh
. "$HERE/../lib/lxc.sh"

autowp_require_lxc
autowp_ensure_network

mkdir -p "$HOME/.awp" "$AUTOWP_OUT"
PARENT=$(mktemp -d "$HOME/.awp/autowp-c-mount.XXXXXX")
PROJ=$PARENT/foobar
C=autowp-c-mount-$(autowp_timestamp)
LOG=$AUTOWP_OUT/c-mount-launch-$C.log
autowp_register "$C"
cleanup() {
    local status=$?
    autowp_cleanup || true
    if [ "${KEEP:-0}" = 1 ]; then echo "INFO: cleanup: KEEP=1, keeping $PROJ" >&2
    else rm -rf "$PARENT"; echo "--- removed $PARENT" >&2; fi
    return "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# auto-wp.py commits the project; give git an identity when the host has none.
if [ -z "$(git config user.email 2>/dev/null || true)" ]; then
    export GIT_AUTHOR_NAME=autowp-test GIT_AUTHOR_EMAIL=autowp-test@localhost
    export GIT_COMMITTER_NAME=autowp-test GIT_COMMITTER_EMAIL=autowp-test@localhost
fi
python3 "$AUTOWP_REPO/auto-wp.py" --c --harness "$HARNESS" "$PROJ" >/dev/null \
    || die "auto-wp.py --c did not generate $PROJ"
[ -x "$PROJ/bin/launch_lxc.sh" ] || die "$PROJ/bin/launch_lxc.sh is missing"

# --- C2.9: bin/launch_lxc.sh itself --------------------------------------------
# With no terminal on stdin, the shell it opens at the end exits at once.
note "running $PROJ/bin/launch_lxc.sh as CT=$C NET=$AUTOWP_NET (log: $LOG)"
t0=$(date +%s)
set +e
CT=$C NET=$AUTOWP_NET "$PROJ/bin/launch_lxc.sh" </dev/null >"$LOG" 2>&1
rc=$?
set -e
dev=$(lxc config device get "$C" foobar source 2>/dev/null || true)
if [ "$rc" -ne 0 ] && [ -z "$dev" ] && refusal=$(grep -iE 'idmap|shift' "$LOG" | tail -1) && [ -n "$refusal" ]; then
    skip C2.9 "LXD refused the shifted mount of $PROJ: $refusal"
    skip C2.10 "no mount to check"
    autowp_summary
    exit
elif [ "$rc" -ne 0 ]; then
    fail C2.9 "bin/launch_lxc.sh exited $rc: $(tail -3 "$LOG" | tr '\n' ' ')"
    autowp_summary
    exit 1
elif [ "$dev" != "$PROJ" ]; then
    fail C2.9 "the container has no disk device 'foobar' with source $PROJ (got '$dev')"
    autowp_summary
    exit 1
elif [ "$(lxc config device get "$C" foobar shift 2>/dev/null)" != true ] \
        || ! autowp_exec_user "$C" 'test -x ~/foobar/bin/launch_lxc.sh && command -v git >/dev/null'; then
    fail C2.9 "the mount is not shift=true, or ~/foobar or git is missing in the container"
else
    pass C2.9
    info C2.9 "launch_lxc.sh took $(( $(date +%s) - t0 )) s; $PROJ mounted at /home/ubuntu/foobar, shift=true"
fi

# --- C2.10: the mounted project is written as the host user ---------------------
autowp_mount_roundtrip C2.10 "$C" /home/ubuntu/foobar "$PROJ"

autowp_summary
