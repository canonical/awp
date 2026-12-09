#!/usr/bin/env bash
# Packs one auto-wp SDK; called by `make sdk-lean|sdk-rocq|sdk-framac|sdk-creusot`.
#
# Usage: sdks/build-sdk.sh <sdk directory under sdks/> <log file>
#
# On a host: `sdkcraft try` (an LXD build container), then sdks/test-sdk.sh
# on a throwaway workshop, as before.
#
# Inside a container, a workshop for instance: sdkcraft's build container
# would be a container in a container, where snapd cannot start (AppArmor:
# "You need policy admin privileges to manage profiles"), so `sdkcraft try`
# fails with "Failed to enable snapd service". There the SDK is packed in
# place (`sdkcraft pack --destructive-mode`) for this container's own
# platform only, into tests/out/sdks/. The build rewrites /opt/<sdk> (and the MCP
# venvs next to it) and installs its build packages with apt: the entries
# of /opt it uses are moved aside during the build and put back afterwards,
# so a workshop that mounts the same SDK keeps working. The test, which
# needs a nested workshop, is not run there.
set -euo pipefail

sdk=${1:?usage: sdks/build-sdk.sh <sdk> <log>}
log=${2:?usage: sdks/build-sdk.sh <sdk> <log>}
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
dir=$here/$sdk
[ -f "$dir/sdkcraft.yaml" ] || { echo "build-sdk: no $dir/sdkcraft.yaml" >&2; exit 2; }

green() { printf '\033[32m%s\033[0m\n' "$*"; }

in_container() {
    if command -v systemd-detect-virt >/dev/null 2>&1; then
        systemd-detect-virt --container --quiet && return 0
    fi
    [ -e /dev/.lxc ] || [ -e /run/.containerenv ] || [ -e /.dockerenv ]
}

if ! in_container; then
    (cd "$dir" && sdkcraft try)
    "$here/test-sdk.sh" "$sdk" 2>&1 | tee "$log"
    exit "${PIPESTATUS[0]}"
fi

# --- inside a container: pack in place --------------------------------------

# The platform of this container (sdkcraft.yaml's names).
. /etc/os-release
case "$VERSION_ID" in
    24.04) platform=noble ;;
    26.04) platform=resolute ;;
    *) echo "build-sdk: Ubuntu $VERSION_ID is not a base of the SDKs (24.04, 26.04)" >&2; exit 2 ;;
esac
case "$(dpkg --print-architecture)" in
    amd64) ;;
    arm64) platform=$platform-arm64 ;;
    *) echo "build-sdk: architecture $(dpkg --print-architecture) is not built" >&2; exit 2 ;;
esac
sudo -n true 2>/dev/null || { echo "build-sdk: packing in a container needs passwordless sudo" >&2; exit 2; }

# The entries of /opt the build writes (see its sdkcraft.yaml).
case "$sdk" in
    rocq)        opt=(/opt/rocq /opt/rocq-mcp) ;;
    frama-c-sdk) opt=(/opt/frama-c-sdk) ;;
    creusot)     opt=(/opt/creusot /opt/creusot-mcp) ;;
    *)           opt=() ;;
esac
aside=()    # moved to <path>.build-sdk-aside, put back at the end
absent=()   # did not exist: whatever the build leaves there is removed
restore() {
    local p
    for p in "${aside[@]}" "${absent[@]}"; do
        sudo rm -rf "$p"                     # what the build left there
    done
    for p in "${aside[@]}"; do
        sudo mv "$p.build-sdk-aside" "$p"
    done
    aside=(); absent=()
    (cd "$dir" && sudo sdkcraft clean --destructive-mode --platform "$platform" >/dev/null 2>&1) || true
    sudo rm -rf "$dir/.craft" "$dir/overlay" "$dir/parts" "$dir/stage" "$dir/prime"
}
trap restore EXIT
trap 'restore; exit 130' INT TERM
for p in "${opt[@]}"; do
    if [ -e "$p" ] || [ -L "$p" ]; then
        [ ! -e "$p.build-sdk-aside" ] && [ ! -L "$p.build-sdk-aside" ] || {
            echo "build-sdk: $p.build-sdk-aside exists (an interrupted build?); put it back first" >&2; exit 2; }
        sudo mv "$p" "$p.build-sdk-aside"
        aside+=("$p")
    else
        absent+=("$p")
    fi
done

out=$root/tests/out/sdks
mkdir -p "$out"
green "In a container: packing $sdk for $platform in place (sdkcraft --destructive-mode); the test is not run here."
set +e
# sdkcraft writes the package into the SDK's own directory (it refuses an
# --output outside it); it is moved to $out afterwards.
(cd "$dir" && sudo sdkcraft pack --destructive-mode --platform "$platform") 2>&1 | tee "$log"
rc=${PIPESTATUS[0]}
set -e
[ "$rc" -eq 0 ] || exit "$rc"
built=$(ls -t "$dir"/"${sdk}"_*.sdk 2>/dev/null | head -1)
[ -n "$built" ] || { echo "build-sdk: sdkcraft packed no ${sdk}_*.sdk in $dir" >&2; exit 1; }
file=$out/$(basename "$built")
sudo mv -f "$built" "$file"
sudo chown "$(id -u):$(id -g)" "$file"
green "Packed $file"
green "To test it, on a host (not in a container): sdkcraft try $file && sdks/test-sdk.sh $sdk"
green "To publish it: sdkcraft upload $file --release latest/edge"
