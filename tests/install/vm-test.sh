#!/usr/bin/env bash
# Level 2, by hand (design/easy-install.md §9.4): the real install.sh in
# fresh LXD virtual machines, from the assets of the checked-out commit.
#
#   tests/install/vm-test.sh [IMAGE...]     (default: ubuntu:24.04 ubuntu:26.04)
#
# For each image it launches `lxc launch --vm` (a VM, not a container:
# snapd and LXD inside a container need nesting this test should not depend
# on), copies the assets rendered by `install/render.sh assets` into it, runs
# `install.sh --yes --project t -- --c --harness none` through a pipe as the
# user ubuntu, which ends with `workshop launch` reaching `ready`, then
# proves examples/mini-c/sum.c with the project's bin/framac-smoke.sh in the
# workshop, and runs the installer a second time, which must install
# nothing. Needs LXD on the host, the network, and about 30 minutes per
# image (the SDKs are a download of about 2 GB). Not run by `make test`;
# `make test-install-l2` runs it.
#
# KEEP=1 keeps the VMs. The arm64 images are used on an arm64 host.
set -euo pipefail

REPO=$(cd "$(dirname "$0")/../.." && pwd)
OUT=${AUTOWP_OUT:-$REPO/tests/out}
IMAGES=("$@")
[ ${#IMAGES[@]} -gt 0 ] || IMAGES=(ubuntu:24.04 ubuntu:26.04)
command -v lxc >/dev/null || { echo "vm-test: needs LXD (lxc)" >&2; exit 2; }

mkdir -p "$OUT"
assets=$(mktemp -d "$OUT/install-assets.XXXXXX")
# The Multipass digest is a test value: the Linux route does not read it.
"$REPO/install/render.sh" assets "$assets" --multipass-pkg-sha256 "$(printf '0%.0s' $(seq 64))"
VMS=()
cleanup() {
    rm -rf "$assets"
    if [ "${KEEP:-0}" != 1 ]; then
        for vm in ${VMS[@]+"${VMS[@]}"}; do lxc delete --force "$vm" >/dev/null 2>&1 || true; done
    fi
}
trap cleanup EXIT

pass=0 fail=0
check() {
    local what=$1
    shift
    if "$@"; then printf 'PASS  %s\n' "$what"; pass=$((pass + 1)); else printf 'FAIL  %s\n' "$what"; fail=$((fail + 1)); fi
}

logged() { local f=$1; shift; "$@" >"$f" 2>&1; }
as_ubuntu() { lxc exec "$vm" -- sudo -iu ubuntu env AWP_INSTALL_ASSET_DIR=/home/ubuntu/assets "$@"; }

for image in "${IMAGES[@]}"; do
    vm=autowp-install-$(printf '%s' "$image" | tr -c 'a-z0-9' '-' | sed 's/-*$//')-$$
    VMS+=("$vm")
    printf '== %s (%s)\n' "$image" "$vm"
    lxc launch --vm "$image" "$vm" -c limits.cpu=4 -c limits.memory=8GiB -d root,size=60GiB
    for _ in $(seq 1 120); do
        lxc exec "$vm" -- true >/dev/null 2>&1 && break
        sleep 5
    done
    lxc exec "$vm" -- cloud-init status --wait >/dev/null || true
    lxc exec "$vm" -- install -d -o ubuntu -g ubuntu /home/ubuntu/assets
    for f in "$assets"/*; do
        lxc file push "$f" "$vm/home/ubuntu/assets/" --uid 1000 --gid 1000
    done
    log=$OUT/install-vm-$vm.log
    check "$image: install.sh --yes --project, through a pipe" \
        logged "$log" as_ubuntu bash -c 'cat ~/assets/install.sh | bash -s -- --yes --git-name "awp vm-test" --git-email vm-test@awp.invalid --project t -- --c --harness none'
    check "$image: the summary says exit status 0" grep -q '^exit status: 0$' "$log"
    check "$image: the workshop is ready" \
        as_ubuntu bash -c 'cd ~/awp/t && sg lxd -c "workshop list" | grep -q ready'
    check "$image: bin/framac-smoke.sh proves examples/mini-c/sum.c" \
        as_ubuntu bash -c 'cd ~/awp/t && cp ~/awp/examples/mini-c/sum.c . && sg lxd -c "workshop exec autowp -- bash -c \"cd /project && bin/framac-smoke.sh sum.c\"" | grep -q "^SMOKE-PASS"'
    check "$image: a second run installs nothing" \
        as_ubuntu bash -c 'bash ~/assets/install.sh --yes | awk "/^changed:/ { getline; print; exit }" | grep -qx "  nothing"'
done

printf '\n%d passed, %d failed (logs: %s/install-vm-*.log)\n' "$pass" "$fail" "$OUT"
[ "$fail" = 0 ]
