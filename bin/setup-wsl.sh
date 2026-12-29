#!/usr/bin/env bash
# Prepare an Ubuntu WSL2 distro on Windows 11 for way A of a generated
# project's README. Run it inside the distro, as your Linux user, from a clone
# of this repository in the distro's own file system:
#
#   bin/setup-wsl.sh [options]
#
# It updates the packages, installs LXD 6, Workshop and poppler-utils
# (pdftotext, which the cc driver's corpus import needs), initialises LXD and
# adds you to the lxd group: the commands bin/create-multipass-instance.sh
# runs in the macOS VM. It then turns off, in /etc/wsl.conf, the distro's
# access to the Windows drives and to Windows programs; the other settings of
# that file are kept, and the first version is saved as /etc/wsl.conf.autowp-orig.
# It can be run again.
#
# It changes nothing on the Windows side. The settings a long campaign needs
# there (WSL's idle shutdown and memory, the PC's sleep) apply to every distro
# or to the whole PC, so the script prints them and leaves them to you.
#
# Options:
#   --keep-windows-access   leave /etc/wsl.conf as it is
#   -h, --help              this help
#
# PROC_VERSION, SYSTEMD_DIR, MEMINFO and WSL_CONF name the files it reads and
# writes, for the tests.
set -euo pipefail

PROC_VERSION=${PROC_VERSION:-/proc/version}
SYSTEMD_DIR=${SYSTEMD_DIR:-/run/systemd/system}
MEMINFO=${MEMINFO:-/proc/meminfo}
WSL_CONF=${WSL_CONF:-/etc/wsl.conf}
KEEP_WINDOWS_ACCESS=0
DISTRO=${WSL_DISTRO_NAME:-autowp}

die() { printf 'setup-wsl: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<'EOF'
usage: setup-wsl.sh [options]

Prepare an Ubuntu WSL2 distro on Windows 11 for way A of a generated project's
README: update the packages, install LXD 6, Workshop and poppler-utils, add you
to the lxd group, and turn off the distro's access to the Windows drives and
programs (/etc/wsl.conf). Run it inside the distro, as your Linux user. It
prints the Windows settings a long campaign needs, and does not change them.

  --keep-windows-access   leave /etc/wsl.conf as it is
  -h, --help              this help
EOF
}

while [ $# -gt 0 ]; do
    case $1 in
        --keep-windows-access) KEEP_WINDOWS_ACCESS=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown argument: $1 (try --help)" ;;
    esac
done

grep -qi microsoft "$PROC_VERSION" 2>/dev/null \
    || die "this is not a WSL distro; on Linux, follow way A of the generated project's README"
[ "$(id -u)" != 0 ] || die "run this as your Linux user, not as root (it calls sudo itself)"
[ -d "$SYSTEMD_DIR" ] \
    || die "systemd is not running, and snapd needs it: use WSL 2, put 'systemd=true' under [boot] in $WSL_CONF, then run 'wsl --terminate $DISTRO' in PowerShell"
REPO=$(cd "$(dirname "$0")/.." && pwd -P)
case $REPO in
    /mnt/[a-z]|/mnt/[a-z]/*) die "$REPO is on a Windows drive; clone the repository in the distro's own file system (cd ~)" ;;
esac

# ini_set SECTION KEY VALUE: filter stdin, an ini file, so that KEY is VALUE in
# SECTION; every other line is kept.
ini_set() {
    awk -v section="$1" -v key="$2" -v value="$3" '
        function put() { if (inside && !done) { print key "=" value; done = 1 } }
        /^[ \t]*\[/ { put(); name = $0; gsub(/[ \t\r]/, "", name); inside = (name == "[" section "]") }
        inside && /=/ {
            k = $0; sub(/=.*/, "", k); gsub(/[ \t]/, "", k)
            if (tolower(k) == tolower(key)) { put(); next }
        }
        { print }
        END { put(); if (!done) { print "[" section "]"; print key "=" value } }'
}

LXD_USER=$(id -un)
export PATH="$PATH:/snap/bin"

printf 'Installing LXD 6, Workshop and poppler-utils...\n'
sudo apt-get update
sudo env DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y poppler-utils
sudo snap wait system seed.loaded
sudo snap refresh lxd --channel=6/stable || sudo snap install lxd --channel=6/stable
if [ -z "$(sudo lxc storage list --format csv)" ]; then
    sudo lxd init --auto
fi
sudo usermod -aG lxd "$LXD_USER"
sudo snap install --classic workshop

if [ "$KEEP_WINDOWS_ACCESS" = 0 ]; then
    printf 'Turning off access to the Windows drives and programs in %s...\n' "$WSL_CONF"
    old=$(cat "$WSL_CONF" 2>/dev/null || true)
    new=$(printf '%s\n' "$old" | sed '/./,$!d' \
        | ini_set automount enabled false \
        | ini_set interop enabled false \
        | ini_set interop appendWindowsPath false)
    if [ -f "$WSL_CONF" ] && [ ! -e "$WSL_CONF.autowp-orig" ]; then
        sudo cp -p "$WSL_CONF" "$WSL_CONF.autowp-orig"
    fi
    printf '%s\n' "$new" | sudo tee "$WSL_CONF" >/dev/null
fi

if ! git config --get user.name >/dev/null || ! git config --get user.email >/dev/null; then
    cat <<'EOF'

note: git has no user.name or user.email, so auto-wp.py would not commit the
project it generates. Set them:
  git config --global user.name "Your Name"
  git config --global user.email "you@example.com"
EOF
fi

mem_gb=$(awk '/^MemTotal:/ { printf "%d", $2 / 1048576 + 0.5 }' "$MEMINFO")
cat <<EOF

Setup done. WSL has ${mem_gb:-?} GB of memory; the macOS VM of the same campaigns
has 24 GB. Next, in PowerShell on Windows:

  1. Restart the distro, so that the lxd group and /etc/wsl.conf apply:
       wsl --terminate $DISTRO
       wsl -d $DISTRO --cd ~
  2. Before a long campaign, keep the PC and WSL running: docs/usage.md,
     "Windows 11 (WSL2)".

Then generate a project here and follow way A of its README:
  cd $REPO && ./auto-wp.py --c --driver rmf --harness opencode <DIR>
EOF
