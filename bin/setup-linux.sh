#!/usr/bin/env bash
# Prepare a Linux host for way A of a generated project's README: LXD 6
# (snap, channel 6/stable), initialised, you in the lxd group, Workshop
# (snap, latest/stable), poppler-utils (pdftotext, which the cc driver's
# corpus import needs) and a git identity. These are the commands that
# bin/setup-wsl.sh runs in a WSL distro and bin/create-multipass-instance.sh
# in the macOS VM, without their `apt-get upgrade`: this is your own host,
# not a machine made for awp. Run it as your Linux user, from a copy of this
# repository:
#
#   bin/setup-linux.sh [options]
#
# Each step is skipped when its result is already there, so it can be run
# again. Before the first command it runs with sudo, it lists them. It never
# changes the firewall: with Docker installed, it prints the command that
# lets the LXD bridge's traffic through. The installer of a release
# (install.sh, design/easy-install.md §3.1) calls it after it has checked
# and extracted the release's source archive.
#
# Options:
#   --refresh-lxd        move an LXD snap on another track to 6/stable
#                        (an upgrade of your LXD and its containers, which
#                        a refresh back does not undo); without it, exit 5
#   --git-name NAME      the git user.name to set, if none is set
#   --git-email EMAIL    the git user.email to set, if none is set
#   --allow-untested-os  go on on a distribution other than Ubuntu 24.04 or
#                        26.04 (snapd must run)
#   --allow-root         run as root (CI containers)
#   -n, --dry-run        print what would be done; change nothing
#   --changes FILE       append one line per change made to FILE
#   -h, --help           this help
#
# Exit status: 0 done, 1 a step failed, 2 usage error, 3 unsupported host,
# 5 an existing install that needs a decision (LXD on another track, LXD as
# a deb, a Workshop that is not the snap).
#
# OS_RELEASE, PROC_VERSION and SYSTEMD_DIR name the files it reads, for the
# tests.
set -euo pipefail

OS_RELEASE=${OS_RELEASE:-/etc/os-release}
PROC_VERSION=${PROC_VERSION:-/proc/version}
SYSTEMD_DIR=${SYSTEMD_DIR:-/run/systemd/system}
REFRESH_LXD=0
ALLOW_UNTESTED=0
ALLOW_ROOT=0
DRY_RUN=0
GIT_NAME=
GIT_EMAIL=
CHANGES=

say() { printf 'setup-linux: %s\n' "$*"; }
die() { local code=$1; shift; printf 'setup-linux: %s\n' "$*" >&2; exit "$code"; }

usage() {
    sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
    case $1 in
        --refresh-lxd) REFRESH_LXD=1; shift ;;
        --git-name) [ $# -ge 2 ] || die 2 "--git-name needs a value"; GIT_NAME=$2; shift 2 ;;
        --git-email) [ $# -ge 2 ] || die 2 "--git-email needs a value"; GIT_EMAIL=$2; shift 2 ;;
        --allow-untested-os) ALLOW_UNTESTED=1; shift ;;
        --allow-root) ALLOW_ROOT=1; shift ;;
        -n|--dry-run) DRY_RUN=1; shift ;;
        --changes) [ $# -ge 2 ] || die 2 "--changes needs a value"; CHANGES=$2; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) die 2 "unknown argument: $1 (try --help)" ;;
    esac
done

export PATH="$PATH:/snap/bin"

# --- checks: nothing is changed before they pass ---------------------------

if grep -qi microsoft "$PROC_VERSION" 2>/dev/null; then
    die 3 "this is a WSL distro: run bin/setup-wsl.sh instead"
fi
[ "$(uname -s)" = Linux ] || die 3 "this is not Linux ($(uname -s)); on macOS use bin/create-multipass-instance.sh"
if [ "$(id -u)" = 0 ] && [ "$ALLOW_ROOT" = 0 ]; then
    die 3 "run this as your Linux user, not as root (it calls sudo itself; --allow-root for a CI container)"
fi
case $(uname -m) in
    x86_64|amd64) ;;
    aarch64|arm64) say "warning: arm64 Linux has run only in the macOS VMs (docs/usage.md, Platforms)" ;;
    *) die 3 "unsupported architecture $(uname -m) (amd64 or arm64)" ;;
esac
os_id='' os_version='' os_name=''
if [ -r "$OS_RELEASE" ]; then
    os_id=$(sed -n 's/^ID=//p' "$OS_RELEASE" | tr -d '"' | head -n 1)
    os_version=$(sed -n 's/^VERSION_ID=//p' "$OS_RELEASE" | tr -d '"' | head -n 1)
    os_name=$(sed -n 's/^PRETTY_NAME=//p' "$OS_RELEASE" | tr -d '"' | head -n 1)
fi
case "$os_id $os_version" in
    "ubuntu 24.04"|"ubuntu 26.04") ;;
    *)
        if [ "$ALLOW_UNTESTED" = 1 ]; then
            say "warning: ${os_name:-this distribution} is untested; going on (--allow-untested-os)"
        else
            die 3 "${os_name:-this distribution} is untested: Ubuntu 24.04 and 26.04 are; --allow-untested-os to try anyway (snapd must run)"
        fi ;;
esac
[ -d "$SYSTEMD_DIR" ] || die 3 "systemd is not running, and snapd needs it"
if ! command -v snap >/dev/null 2>&1; then
    case $os_id in
        debian) hint="sudo apt install snapd" ;;
        fedora) hint="sudo dnf install snapd && sudo ln -s /var/lib/snapd/snap /snap" ;;
        arch) hint="install snapd from the AUR (https://snapcraft.io/docs/installing-snap-on-arch-linux)" ;;
        *) hint="see https://snapcraft.io/docs/installing-snapd" ;;
    esac
    die 3 "snapd is not installed; install it first: $hint"
fi

# --- what is there, what to do --------------------------------------------

# The tracking channel of an installed snap, empty when it is not installed.
# LXD is detected through snap, never by calling lxc: with the lxd-installer
# package, lxc is a stub that installs the snap when it is first called.
snap_tracking() {
    { snap list "$1" 2>/dev/null || true; } | awk 'NR == 2 { print $4 }'
}
deb_installed() {
    command -v dpkg-query >/dev/null 2>&1 \
        && [ "$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null)" = "install ok installed" ]
}

ME=$(id -un)
lxd_track=$(snap_tracking lxd)
LXD_ACTION=
case $lxd_track in
    "") if deb_installed lxd; then
            die 5 "LXD is installed as a deb package; awp needs the LXD 6 snap. Migrate it with lxd.migrate (https://documentation.ubuntu.com/lxd/), then run this again"
        fi
        LXD_ACTION=install ;;
    6/*) ;;
    *) if [ "$REFRESH_LXD" = 1 ]; then
           LXD_ACTION=refresh
       else
           die 5 "LXD is the snap on $lxd_track; awp needs 6/stable (Workshop needs LXD 6.8 or later). Moving it upgrades your LXD and its containers, and a refresh back does not undo that. To do it: run this again with --refresh-lxd"
       fi ;;
esac
WORKSHOP_ACTION=
if [ -z "$(snap_tracking workshop)" ]; then
    if command -v workshop >/dev/null 2>&1; then
        die 5 "$(command -v workshop) is not the Workshop snap; remove it, or install the snap by hand: sudo snap install --classic workshop"
    fi
    WORKSHOP_ACTION=install
fi
in_lxd_group=0
case " $(id -nG "$ME" 2>/dev/null) " in *" lxd "*) in_lxd_group=1 ;; esac
POPPLER_ACTION=
if command -v apt-get >/dev/null 2>&1 && command -v dpkg-query >/dev/null 2>&1; then
    deb_installed poppler-utils || POPPLER_ACTION=apt
elif ! command -v pdftotext >/dev/null 2>&1; then
    POPPLER_ACTION=print
fi

# The commands this run gives to sudo, listed before the first one.
planned=()
[ "$LXD_ACTION" = install ] && planned+=("snap install lxd --channel=6/stable")
[ "$LXD_ACTION" = refresh ] && planned+=("snap refresh lxd --channel=6/stable   (from $lxd_track)")
planned+=("lxd waitready" "lxc storage list --format csv" "lxd init --auto   (if LXD has no storage pool)")
[ "$in_lxd_group" = 0 ] && planned+=("usermod -aG lxd $ME")
[ "$WORKSHOP_ACTION" = install ] && planned+=("snap install --classic --channel=latest/stable workshop")
[ "$POPPLER_ACTION" = apt ] && planned+=("apt-get install -y poppler-utils")
say "commands run with sudo:"
printf '  sudo %s\n' "${planned[@]}"

change() {
    say "changed: $*"
    if [ -n "$CHANGES" ] && [ "$DRY_RUN" = 0 ]; then printf '%s\n' "$*" >>"$CHANGES"; fi
}
# run CMD...: run it, or in a dry run print it. Standard input is /dev/null:
# when this script runs under `curl | bash`, a child must not read the pipe.
run() {
    if [ "$DRY_RUN" = 1 ]; then
        printf 'would run: %s\n' "$*"
        return 0
    fi
    printf '+ %s\n' "$*"
    "$@" </dev/null
}

# --- LXD ------------------------------------------------------------------

if [ -n "$LXD_ACTION" ] || [ -n "$WORKSHOP_ACTION" ]; then
    run sudo snap wait system seed.loaded
fi
case $LXD_ACTION in
    install) run sudo snap install lxd --channel=6/stable; change "snap lxd installed 6/stable" ;;
    refresh) run sudo snap refresh lxd --channel=6/stable; change "snap lxd refreshed $lxd_track 6/stable" ;;
    *) say "skip  LXD: the snap on $lxd_track" ;;
esac
if [ "$DRY_RUN" = 1 ]; then
    printf 'would run: sudo lxd waitready, then sudo lxd init --auto if sudo lxc storage list --format csv prints nothing\n'
else
    run sudo lxd waitready --timeout=600
    if [ -z "$(sudo lxc storage list --format csv </dev/null)" ]; then
        run sudo lxd init --auto
        change "lxd init"
    else
        say "skip  lxd init: LXD has a storage pool"
    fi
fi
if [ "$in_lxd_group" = 0 ]; then
    run sudo usermod -aG lxd "$ME"
    change "group lxd +$ME"
else
    say "skip  $ME is in the lxd group"
fi

# --- Workshop, poppler-utils ------------------------------------------------

if [ "$WORKSHOP_ACTION" = install ]; then
    run sudo snap install --classic --channel=latest/stable workshop
    change "snap workshop installed latest/stable"
else
    say "skip  Workshop: the snap is installed"
fi
case $POPPLER_ACTION in
    apt) run sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y poppler-utils
         change "apt poppler-utils" ;;
    print) say "note: install pdftotext (the package poppler-utils, or poppler) with your package manager; the cc driver's corpus import needs it" ;;
    *) say "skip  poppler-utils: installed" ;;
esac

# --- git identity -----------------------------------------------------------

git_missing=0
for key in name email; do
    if git config --global --get "user.$key" >/dev/null 2>&1; then
        continue
    fi
    value=$GIT_NAME
    [ "$key" = email ] && value=$GIT_EMAIL
    if [ -n "$value" ]; then
        run git config --global "user.$key" "$value"
        change "git config --global user.$key"
    else
        git_missing=1
    fi
done
if [ "$git_missing" = 1 ]; then
    cat <<'EOF'

note: git has no user.name or user.email, so auto-wp.py would not commit the
project it generates. Set them:
  git config --global user.name "Your Name"
  git config --global user.email "you@example.com"
EOF
fi

# --- Docker -----------------------------------------------------------------

if command -v docker >/dev/null 2>&1; then
    cat <<'EOF'

warning: Docker is installed. Its firewall rules can drop the forwarded
traffic of the LXD bridge, so a workshop has no network. This script does
not change the firewall; if `workshop launch` cannot download, run:
  sudo iptables -P FORWARD ACCEPT
EOF
fi

REPO=$(cd "$(dirname "$0")/.." && pwd -P)
cat <<EOF

Setup done. Next:
  1. Log out and in again (or run 'newgrp lxd' in this shell), so that the
     lxd group applies.
  2. Generate a project and launch its workshop:
       cd $REPO && ./auto-wp.py --c --driver rmf --harness opencode <DIR>
       cd <DIR> && workshop launch && workshop shell
The snaps refresh on their own; their revisions are not pinned.
EOF
