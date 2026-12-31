#!/usr/bin/env bash
# preflight.sh — check the HOST before `workshop launch` (quick start, way A).
#
# Run it on the host, in the project directory, before the first launch:
#
#   bin/preflight.sh [--offline] [PROJECT_DIR]
#
# It changes nothing. Each check prints one line, and a failed check prints
# the command that fixes it:
#
#   P1  the host architecture is one the SDKs are built for (amd64, arm64)
#   P2  LXD is installed (`lxc` on PATH)
#   P3  LXD is 6.8 or later
#   P4  the user is in the `lxd` group (or is root)
#   P5  LXD answers and is initialised (it has a storage pool)
#   P6  Workshop is installed (`workshop` and `sdk` on PATH)
#   P7  free disk space where LXD keeps its data
#   P8  .workshop/autowp.yaml names a base and its SDKs
#   P9  the SDK Store has, for each SDK of the definition, a revision for
#       that base and this architecture on the SDK's channel. Without one
#       `workshop launch` stops late with `"<SDK>" SDK: Revision not found`.
#
# P9 needs the network. "Could not ask the Store" (UNKNOWN) is reported apart
# from "the revision is missing" (FAIL). --offline skips P9. The SDK
# `project-autowp-packages` is local to the project and `try-<name>` SDKs
# are packed on this host: neither is in the Store, and both are skipped.
#
# No credential is checked: you sign in to the harness inside the workshop.
#
# Exit: 0 = every check passed (skips allowed) - 1 = at least one FAIL -
#       2 = usage error - 3 = no FAIL, but the Store could not be asked.
#
# PREFLIGHT_MIN_FREE_GB (default 10) is the floor of P7: the SDKs are a
# download of about 2 GB and are unpacked next to the container's root.
set -u

usage() { sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; }

offline=0
dir=""
while [ $# -gt 0 ]; do
    case "$1" in
        --offline) offline=1 ;;
        -h|--help) usage; exit 0 ;;
        -*) echo "preflight.sh: unknown option $1" >&2; usage >&2; exit 2 ;;
        *)  [ -z "$dir" ] || { echo "preflight.sh: one project directory at most" >&2; exit 2; }
            dir=$1 ;;
    esac
    shift
done
[ -n "$dir" ] || dir=$(cd "$(dirname "$0")/.." && pwd)
def=$dir/.workshop/autowp.yaml
min_free_gb=${PREFLIGHT_MIN_FREE_GB:-10}
case "$min_free_gb" in ''|*[!0-9]*) echo "preflight.sh: PREFLIGHT_MIN_FREE_GB must be a whole number" >&2; exit 2 ;; esac

nfail=0; nunknown=0
ok()      { printf 'ok       %s: %s\n' "$1" "$2"; }
skip()    { printf 'skip     %s: %s\n' "$1" "$2"; }
bad()     { printf 'FAIL     %s: %s\n' "$1" "$2"; [ -z "${3:-}" ] || printf '         fix: %s\n' "$3"; nfail=$((nfail + 1)); }
unknown() { printf 'UNKNOWN  %s: %s\n' "$1" "$2"; [ -z "${3:-}" ] || printf '         %s\n' "$3"; nunknown=$((nunknown + 1)); }

# --- P1: architecture ---------------------------------------------------------
machine=$(uname -m 2>/dev/null || echo unknown)
case "$machine" in
    x86_64|amd64)  arch=amd64; ok P1 "architecture amd64" ;;
    aarch64|arm64) arch=arm64; ok P1 "architecture arm64 (way B of the README: Workshop runs on Linux, in a VM on a Mac)" ;;
    *) arch=""; bad P1 "architecture $machine: the SDKs are built for amd64 and arm64 only" \
           "use an amd64 or arm64 Linux host, or way C of the README (bin/launch_lxc.sh)" ;;
esac

# --- P2, P3: LXD installed, 6.8 or later --------------------------------------
have_lxc=0
if command -v lxc >/dev/null 2>&1; then
    have_lxc=1; ok P2 "LXD is installed ($(command -v lxc))"
    lxc_version=$(lxc version 2>/dev/null || true)
    # "Server version: 6.10.3 LTS"; "unreachable" when the daemon does not
    # answer this user (then the client's version is compared instead).
    v=$(sed -n 's/^Server version: *\([0-9][0-9.]*\).*/\1/p' <<<"$lxc_version" | head -1)
    [ -n "$v" ] || v=$(sed -n 's/^Client version: *\([0-9][0-9.]*\).*/\1/p' <<<"$lxc_version" | head -1)
    major=${v%%.*}; rest=${v#*.}; minor=${rest%%.*}
    case "$major$minor" in
        ''|*[!0-9]*) bad P3 "could not read the LXD version from \`lxc version\`" \
                         "sudo snap refresh lxd --channel=6/stable" ;;
        *)  if [ "$major" -gt 6 ] || { [ "$major" -eq 6 ] && [ "$minor" -ge 8 ]; }; then
                ok P3 "LXD $v (6.8 or later)"
            else
                bad P3 "LXD $v is older than 6.8, which Workshop needs" "sudo snap refresh lxd --channel=6/stable"
            fi ;;
    esac
else
    bad P2 "LXD is not installed (no \`lxc\` on PATH)" "sudo snap install --channel=6/stable lxd && sudo lxd init --auto"
    skip P3 "LXD version (LXD is not installed)"
fi

# --- P4: the lxd group --------------------------------------------------------
user=$(id -un 2>/dev/null || echo "${USER:-you}")
if [ "$(id -u 2>/dev/null)" = 0 ]; then
    ok P4 "running as root"
elif id -nG 2>/dev/null | tr ' ' '\n' | grep -qx lxd; then
    ok P4 "user $user is in the lxd group"
else
    bad P4 "user $user is not in the lxd group" "sudo usermod -aG lxd $user   # then log in again, or: newgrp lxd"
fi

# --- P5: LXD initialised ------------------------------------------------------
if [ "$have_lxc" = 1 ]; then
    if pools=$(lxc storage list --format csv 2>&1); then
        if [ -n "$pools" ]; then
            ok P5 "LXD is initialised ($(grep -c . <<<"$pools") storage pool(s))"
        else
            bad P5 "LXD has no storage pool: it was never initialised" "sudo lxd init --auto"
        fi
    else
        bad P5 "LXD does not answer: $(head -1 <<<"$pools")" \
            "check P4, then: sudo snap start lxd   # and, if it was never initialised: sudo lxd init --auto"
    fi
else
    skip P5 "LXD initialised (LXD is not installed)"
fi

# --- P6: Workshop -------------------------------------------------------------
have_sdk=0
if command -v workshop >/dev/null 2>&1 && command -v sdk >/dev/null 2>&1; then
    have_sdk=1; ok P6 "Workshop is installed ($(workshop --version 2>/dev/null | head -1))"
else
    bad P6 "Workshop is not installed (no \`workshop\` or no \`sdk\` on PATH)" "sudo snap install --classic workshop"
fi

# --- P7: free disk space ------------------------------------------------------
lxd_dir=/
for d in /var/snap/lxd/common/lxd /var/lib/lxd; do
    [ -d "$d" ] && { lxd_dir=$d; break; }
done
free_kb=$(df -Pk "$lxd_dir" 2>/dev/null | awk 'NR==2 {print $4}')
case "$free_kb" in
    ''|*[!0-9]*) skip P7 "free disk space (could not read \`df -Pk $lxd_dir\`)" ;;
    *)  free_gb=$((free_kb / 1048576))
        if [ "$free_gb" -ge "$min_free_gb" ]; then
            ok P7 "$free_gb GiB free on the filesystem of $lxd_dir (floor: $min_free_gb GiB)"
        else
            bad P7 "$free_gb GiB free on the filesystem of $lxd_dir, less than $min_free_gb GiB" \
                "free some space (df -h $lxd_dir), or lower the floor: PREFLIGHT_MIN_FREE_GB=<n> $0"
        fi ;;
esac

# --- P8: the definition -------------------------------------------------------
# The file auto-wp.py writes has a fixed shape, so a line parser reads it:
#   base: ubuntu@26.04      # comment
#   sdks:
#     - name: frama-c-sdk   # comment
#       channel: latest/edge
# Output: "base <base>" then "sdk <name> <channel|->" per entry.
parse_definition() {
    awk '
        function value(s) { sub(/[ \t]*#.*$/, "", s); sub(/^[^:]*:[ \t]*/, "", s); gsub(/["\047]/, "", s); sub(/[ \t]+$/, "", s); return s }
        function flush() { if (name != "") print "sdk", name, (channel == "" ? "-" : channel); name = ""; channel = "" }
        /^base:/ { print "base", value($0) }
        /^[^ \t#]/ { if (insdks && $0 !~ /^sdks:/) { flush(); insdks = 0 } }
        /^sdks:/ { insdks = 1; next }
        insdks && /^[ \t]+-[ \t]*name:/ { flush(); name = value($0); next }
        insdks && /^[ \t]+channel:/ { channel = value($0); next }
        END { flush() }
    ' "$1"
}

base=""; sdks=""
if [ ! -f "$def" ]; then
    bad P8 "$def does not exist" "run this script from a project that auto-wp.py generated, or name its directory"
else
    parsed=$(parse_definition "$def")
    base=$(awk '$1 == "base" {print $2; exit}' <<<"$parsed")
    sdks=$(awk '$1 == "sdk" {print $2, $3}' <<<"$parsed")
    if [ -z "$base" ]; then
        bad P8 "$def has no \`base:\` line" "a person restores the line (base: ubuntu@26.04); the campaign never edits the workshop definition"
    elif [ -z "$sdks" ]; then
        bad P8 "$def lists no SDK under \`sdks:\`" "a person restores the definition (it is the project's, as auto-wp.py generated it); the campaign never edits or checks out .workshop/"
    else
        ok P8 "$def: base $base, $(grep -c . <<<"$sdks") SDK(s)"
    fi
fi

# --- P9: a Store revision for each SDK ----------------------------------------
# `sdk info NAME --base BASE --arch ARCH` prints, when the Store has the SDK:
#   CHANNELS
#     CHANNEL           VERSION  BUILD       REV      SIZE
#     latest/stable     -
#     latest/edge       32.1     2026-12-12   12  929.15MB
# A channel without a revision shows "-"; a base with no revision at all
# prints no CHANNELS table. An unknown name is `error: no matching SDKs`.
check_sdk() {
    local name=$1 channel=$2 out rc row
    out=$(sdk info "$name" --base "$base" --arch "$arch" 2>&1); rc=$?
    if [ "$rc" -ne 0 ]; then
        if grep -q 'no matching SDKs' <<<"$out"; then
            bad P9 "$name: the SDK Store has no SDK of that name" \
                "a person corrects the name in .workshop/autowp.yaml (sdk find $name); the campaign never edits the workshop definition"
        else
            unknown P9 "$name: could not ask the SDK Store: $(grep . <<<"$out" | head -1)" \
                "check the network and run this again, or skip the Store check with --offline"
        fi
        return
    fi
    if ! grep -q '^name:' <<<"$out"; then
        unknown P9 "$name: \`sdk info\` gave no SDK description: $(grep . <<<"$out" | head -1)" \
            "check the network and run this again, or skip the Store check with --offline"
        return
    fi
    row=$(awk -v c="$channel" '$1 == c {print; exit}' <<<"$out")
    if [ -n "$row" ] && [ "$(awk '{print $2}' <<<"$row")" != "-" ]; then
        ok P9 "$name: $channel has revision $(awk '{print $4}' <<<"$row") ($(awk '{print $2}' <<<"$row")) for $base, $arch"
    else
        bad P9 "$name: no revision for $base ($arch) on $channel: \`workshop launch\` would stop with \"$name\" SDK: Revision not found" \
            "sdk info $name --arch $arch   # then a person sets, in .workshop/autowp.yaml, a base or a channel that has a revision"
    fi
}

if [ -z "$base" ] || [ -z "$sdks" ]; then
    skip P9 "SDK Store revisions (P8 failed)"
elif [ "$offline" = 1 ]; then
    skip P9 "SDK Store revisions (--offline)"
elif [ "$have_sdk" = 0 ]; then
    skip P9 "SDK Store revisions (Workshop is not installed)"
elif [ -z "$arch" ]; then
    skip P9 "SDK Store revisions (P1 failed)"
else
    while read -r name channel; do
        [ -n "$name" ] || continue
        case "$name" in
            project-autowp-packages) skip P9 "$name: local to the project, not in the Store" ;;
            try-*) skip P9 "$name: a try SDK packed on this host, not in the Store" ;;
            *)  if [ "$channel" = - ]; then skip P9 "$name: no channel in the definition, not checked"
                else check_sdk "$name" "$channel"; fi ;;
        esac
    done <<<"$sdks"
fi

# --- verdict ------------------------------------------------------------------
if [ "$nfail" -gt 0 ]; then
    echo "PREFLIGHT-FAIL: $nfail check(s) failed; fix them, then run this again before \`workshop launch\`"
    exit 1
fi
if [ "$nunknown" -gt 0 ]; then
    echo "PREFLIGHT-UNKNOWN: nothing failed, but the SDK Store could not be asked for $nunknown SDK(s)"
    exit 3
fi
echo "PREFLIGHT-OK: this host can run \`workshop launch\` for $dir"
exit 0
