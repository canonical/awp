#!/usr/bin/env bash
# Create the Multipass VM of way B of a generated project's README, on macOS
# (Workshop runs only on Linux). It launches an arm64 Ubuntu instance with the
# sizes way B documents, puts your SSH public keys (~/.ssh/*.pub) in the VM so
# `ssh ubuntu@<ip>` works even when `multipass shell` cannot, copies this
# repository (the parent of bin/) into the VM as /home/ubuntu/<name>, gives the
# VM the host's git user.name and user.email so auto-wp.py's commit works, and,
# unless --no-setup is given, starts through cloud-init — in the background,
# because it can take longer than `multipass launch` waits and would otherwise
# time out while the VM is fine — the package update (`apt-get update` and
# `apt-get upgrade -y`) and the LXD 6, Workshop and poppler-utils (pdftotext,
# which the cc driver's corpus import needs) install. The VM is ready for way A
# of the README once that finishes (/var/lib/autowp-setup-done, log
# /var/log/autowp-setup.log): a project can be generated in the VM from the
# copied repository, or copied in.
#
#   bin/create-multipass-instance.sh [options] [NAME]
#
# NAME defaults to autowp. The disk holds the VM's LXD storage pool (the SDKs
# and the builds of the code under study), so it is the value to be generous
# with. The default RAM was raised to 24G and an 8 GiB swapfile is created:
# a code-blind Rocq model build spawns a `rocqworker` pool that reached 8.6 GiB
# on a 12G VM with no swap, and the kernel OOM-killed it (design/2026-12-17-fix
# §2). The swapfile is the cushion for a compile that spikes; §3's per-process
# guard is the real fix. The setup commands are way B step 1 of a generated
# project; the same ones can be run by hand in `multipass shell`. Needs the
# multipass client (https://multipass.run; on macOS, `brew install --cask
# multipass`).
#
# For an instance that already exists, make the same change with the operator
# commands (there is no way to resize a running VM's cloud-init):
#   multipass set local.autowp.memory=24G && multipass restart autowp
#   # then, in the VM, the same swapfile:
#   sudo fallocate -l 8G /swap.img && sudo chmod 600 /swap.img \
#     && sudo mkswap /swap.img && sudo swapon /swap.img \
#     && echo '/swap.img none swap sw 0 0' | sudo tee -a /etc/fstab
#
# Options:
#   --name NAME     instance name (default: autowp)
#   --cpus N        virtual CPUs (default: 6)
#   --memory SIZE   RAM, e.g. 24G (default: 24G)
#   --disk SIZE     disk, e.g. 150G (default: 150G)
#   --no-repo       do not copy this repository into the VM
#   --no-git-info   do not set a git identity in the VM from the host
#   --no-setup      launch only; do not install LXD and Workshop in the VM
#   --ssh-key FILE  authorize this public key in the VM instead of ~/.ssh/*.pub;
#                   repeat for several keys (e.g. a supervisor's role keys, so the
#                   VM never trusts a personal key)
#   -h, --help      this help
set -euo pipefail

# Way B's sizes (templates/{c,rust}/README.md). The image is the Ubuntu 24.04
# LTS alias; Multipass picks the arm64 revision on Apple Silicon.
IMAGE=${UBUNTU_RELEASE:-24.04}
NAME=autowp
CPUS=6
MEMORY=24G
DISK=150G
SETUP=1
COPY_REPO=1
GIT_INFO=1
SSH_KEYS=()
# Multipass waits 5 minutes for initialization by default; the LXD 6 and
# Workshop snaps installed through cloud-init can take longer, so `launch`
# would time out on a VM that is in fact fine. Wait up to 20 minutes.
LAUNCH_TIMEOUT=${LAUNCH_TIMEOUT:-1200}
# This is the source tree: the script lives in bin/, so its parent is the root.
REPO=$(cd "$(dirname "$0")/.." && pwd)
REPO_NAME=$(basename "$REPO")

die() { printf 'create-multipass-instance: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<'EOF'
usage: create-multipass-instance.sh [options] [NAME]

Create the arm64 Ubuntu VM of way B of a generated project's README, on macOS
(Workshop runs only on Linux). Unless --no-setup is given, the packages are
updated (apt-get update && apt-get upgrade -y), and LXD 6, Workshop and
poppler-utils are installed, through cloud-init — in the background, so
`multipass launch` does not time out — together with an 8 GiB swapfile, ready
for way A of the README; this repository is copied into it as
/home/ubuntu/<name>, to generate a project. The default RAM is 24G, for a
code-blind Rocq model build (design/2026-12-17-fix §2).

  --name NAME     instance name (default: autowp)
  --cpus N        virtual CPUs (default: 6)
  --memory SIZE   RAM, e.g. 24G (default: 24G)
  --disk SIZE     disk, e.g. 150G (default: 150G)
  --no-repo       do not copy this repository into the VM
  --no-git-info   do not set a git identity in the VM from the host
  --no-setup      launch only; do not install LXD and Workshop
  --ssh-key FILE  authorize this public key instead of ~/.ssh/*.pub (repeatable)
  -h, --help      this help
EOF
}

while [ $# -gt 0 ]; do
    case $1 in
        --name)   [ $# -ge 2 ] || die "--name needs a value"; NAME=$2; shift 2 ;;
        --cpus)   [ $# -ge 2 ] || die "--cpus needs a value"; CPUS=$2; shift 2 ;;
        --memory) [ $# -ge 2 ] || die "--memory needs a value"; MEMORY=$2; shift 2 ;;
        --disk)   [ $# -ge 2 ] || die "--disk needs a value"; DISK=$2; shift 2 ;;
        --no-repo) COPY_REPO=0; shift ;;
        --no-git-info) GIT_INFO=0; shift ;;
        --no-setup) SETUP=0; shift ;;
        --ssh-key) [ $# -ge 2 ] || die "--ssh-key needs a file"; SSH_KEYS+=("$2"); shift 2 ;;
        -h|--help) usage; exit 0 ;;
        -*) die "unknown option: $1 (try --help)" ;;
        *)  NAME=$1; shift ;;
    esac
done

[ -n "$NAME" ] || die "the instance name is empty"
command -v multipass >/dev/null 2>&1 \
    || die "the multipass client is not installed (https://multipass.run; on macOS: brew install --cask multipass)"
if multipass info "$NAME" >/dev/null 2>&1; then
    cat >&2 <<EOF
create-multipass-instance: a Multipass instance named '$NAME' already exists.
Recreate it with a clean VM by stopping, deleting and purging it:

  multipass stop $NAME
  multipass delete $NAME
  multipass purge

then run this script again; or pick another instance name with --name.
EOF
    exit 1
fi

# The host's git identity, so auto-wp.py's commit of the generated project has
# an author (otherwise git commits nothing and warns "Author identity
# unknown"). Prefer the global config, then the identity effective here.
GITCONFIG_B64=
if [ "$GIT_INFO" = 1 ]; then
    GIT_NAME=$(git config --global --get user.name 2>/dev/null \
        || git -C "$REPO" config --get user.name 2>/dev/null || true)
    GIT_EMAIL=$(git config --global --get user.email 2>/dev/null \
        || git -C "$REPO" config --get user.email 2>/dev/null || true)
    if [ -n "$GIT_NAME" ] || [ -n "$GIT_EMAIL" ]; then
        gitcfg=$'[user]\n'
        if [ -n "$GIT_NAME" ]; then gitcfg+=$'\t'"name = ${GIT_NAME}"$'\n'; fi
        if [ -n "$GIT_EMAIL" ]; then gitcfg+=$'\t'"email = ${GIT_EMAIL}"$'\n'; fi
        GITCONFIG_B64=$(printf '%s' "$gitcfg" | base64 | tr -d '\n')
    else
        printf 'note: no git user.name/user.email on the host; the VM gets none (--no-git-info)\n' >&2
    fi
fi

# Cloud-init carries the invoking user's SSH public keys, so `ssh ubuntu@<ip>`
# works even when `multipass shell` cannot (on macOS the daemon is refused by
# Local Network privacy: "No route to host"); the host's git identity as
# /home/ubuntu/.gitconfig; and, as way B step 1, LXD 6 (the Ubuntu image ships
# LXD as a snap; Workshop needs 6.8 or later), Workshop, and poppler-utils
# (pdftotext, used by the cc driver's cc-specs/import-cc-specs.py).
# --ssh-key replaces ~/.ssh/*.pub: only the keys named are authorized.
SCP_ID=()
if [ ${#SSH_KEYS[@]} -gt 0 ]; then
    KEYS=
    for k in "${SSH_KEYS[@]}"; do
        { [ -f "$k" ] && [ -r "$k" ]; } || die "--ssh-key: cannot read $k"
        # One key line per file: blank lines and # comments are skipped.
        lines=$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' -- "$k" || true)
        case $lines in
            -----BEGIN*PRIVATE\ KEY-----*) die "--ssh-key: $k is a private key; give the .pub file" ;;
        esac
        [ "$(printf '%s\n' "$lines" | grep -c .)" -le 1 ] \
            || die "--ssh-key: $k holds more than one key line; give one key per file"
        line=${lines%$'\r'}
        # Printable ASCII only, whatever the locale: a control character (a lone
        # CR is a YAML line break) or a Unicode line separator could carry
        # cloud-init directives into the VM.
        ( LC_ALL=C; case $line in *[!\ -~]*) exit 1 ;; esac ) \
            || die "--ssh-key: $k has a control or non-ASCII character"
        # type, base64 blob (every OpenSSH blob starts AAAA, its length prefix),
        # optional comment; no authorized_keys options.
        [[ $line =~ ^(ssh-[a-z0-9-]+|ecdsa-sha2-[a-z0-9-]+|sk-[a-z0-9@.-]+)\ AAAA[A-Za-z0-9+/]{12,}=*(\ .*)?$ ]] \
            || die "--ssh-key: $k is not an OpenSSH public key"
        KEYS=${KEYS:+$KEYS$'\n'}$line
        # scp below uses the matching private key when it sits beside the .pub.
        case $k in *.pub) [ -f "${k%.pub}" ] && [ -r "${k%.pub}" ] && SCP_ID+=(-i "${k%.pub}" -o IdentitiesOnly=yes) ;; esac
    done
else
    KEYS=$(cat "$HOME"/.ssh/*.pub 2>/dev/null || true)
fi
CLOUD_INIT=
cleanup() { if [ -n "$CLOUD_INIT" ]; then rm -f "$CLOUD_INIT"; fi; }
trap cleanup EXIT
if [ "$SETUP" = 1 ] || [ -n "$KEYS" ] || [ -n "$GITCONFIG_B64" ]; then
    CLOUD_INIT=$(mktemp "${TMPDIR:-/tmp}/autowp-multipass.XXXXXX")
    {
        printf '#cloud-config\n'
        if [ -n "$KEYS" ]; then
            printf 'ssh_authorized_keys:\n'
            # Each key is a single-quoted YAML scalar, so a comment such as
            # 'x: y' stays text.
            printf '%s\n' "$KEYS" | sed "s/'/''/g; s/.*/  - '&'/"
        fi
        if [ "$SETUP" = 1 ] || [ -n "$GITCONFIG_B64" ]; then
            printf 'runcmd:\n'
            if [ "$SETUP" = 1 ]; then
                cat <<'YAML'
  - |
    set -e
    fallocate -l 8G /swap.img || dd if=/dev/zero of=/swap.img bs=1M count=8192
    chmod 600 /swap.img
    mkswap /swap.img
    swapon /swap.img
    grep -q '^/swap.img ' /etc/fstab || printf '/swap.img none swap sw 0 0\n' >> /etc/fstab
  - |
    setsid bash -c 'set -e; export DEBIAN_FRONTEND=noninteractive; apt-get update; apt-get upgrade -y; snap refresh lxd --channel=6/stable || snap install lxd --channel=6/stable; lxd init --auto; usermod -aG lxd ubuntu; snap install --classic workshop; apt-get install -y poppler-utils; touch /var/lib/autowp-setup-done' >/var/log/autowp-setup.log 2>&1 </dev/null &
YAML
            fi
            if [ -n "$GITCONFIG_B64" ]; then
                printf '  - |\n'
                printf "    printf '%%s' '%s' | base64 -d > /home/ubuntu/.gitconfig\n" "$GITCONFIG_B64"
                printf '    chown ubuntu:ubuntu /home/ubuntu/.gitconfig\n'
                printf '    chmod 644 /home/ubuntu/.gitconfig\n'
            fi
        fi
    } >"$CLOUD_INIT"
fi

printf 'Creating Multipass instance %s (Ubuntu %s, %s CPUs, %s RAM, %s disk)...\n' \
    "$NAME" "$IMAGE" "$CPUS" "$MEMORY" "$DISK"
launch=(multipass launch "$IMAGE" --name "$NAME" --cpus "$CPUS" --memory "$MEMORY" --disk "$DISK" --timeout "$LAUNCH_TIMEOUT")
if [ -n "$CLOUD_INIT" ]; then
    launch+=(--cloud-init "$CLOUD_INIT")
fi
"${launch[@]}"

# The instance's main IPv4, read by column name from the CSV header (the
# column order varies with the Multipass version; the field is IPv4 or Ipv4).
ip=$(multipass list --format csv 2>/dev/null | awk -F, -v name="$NAME" '
    NR == 1 { for (i = 1; i <= NF; i++) { gsub(/\r/, "", $i); if ($i == "IPv4" || $i == "Ipv4") col = i } ; next }
    $1 == name && col { print $col; exit }' || true)

# Copy this repository into the VM so a project can be generated there (way B
# step 2). scp rides the key cloud-init just put in the VM; `multipass
# transfer` needs the daemon's own SSH, which macOS Local Network privacy can
# block, so it is only the fallback.
if [ "$COPY_REPO" = 1 ]; then
    printf 'Copying %s into the VM as /home/ubuntu/%s...\n' "$REPO" "$REPO_NAME"
    copied=0
    if [ -n "$ip" ] && [ -n "$KEYS" ]; then
        scp -r -q ${SCP_ID[@]+"${SCP_ID[@]}"} -o UserKnownHostsFile=/dev/null \
            -o StrictHostKeyChecking=no -o LogLevel=ERROR "$REPO" "ubuntu@$ip:/home/ubuntu/" \
            && copied=1
    fi
    if [ "$copied" != 1 ]; then
        multipass transfer -r "$REPO" "$NAME:/home/ubuntu/" && copied=1
    fi
    [ "$copied" = 1 ] || printf 'warning: could not copy %s into the VM; copy it by hand\n' "$REPO" >&2
fi

printf '\nInstance %s created%s.\n\n' "$NAME" "${ip:+ (IP $ip)}"
cat <<EOF
Next steps (way B of the generated project's README):
  1. Enter the VM:
EOF
if [ -n "$ip" ] && [ -n "$KEYS" ]; then
SSH_HINT="ssh ubuntu@$ip"
if [ ${#SCP_ID[@]} -gt 0 ]; then printf -v SSH_HINT 'ssh -i %q ubuntu@%s' "${SCP_ID[1]}" "$ip"; fi
cat <<EOF
       $SSH_HINT       or:
       multipass shell $NAME
     'multipass shell' fails with "ssh connection failed: No route to host"
     on macOS when Local Network privacy refuses the multipass daemon: run it
     from the Mac's own console, or turn it on in System Settings > Privacy &
     Security > Local Network for the terminal and for the multipass daemon.
EOF
elif [ -n "$ip" ]; then
cat <<EOF
       ssh ubuntu@$ip        (needs your public key in the VM)
       multipass shell $NAME
     'multipass shell' fails with "No route to host" on macOS (Local Network
     privacy): run it from the Mac's own console.
EOF
else
cat <<EOF
       multipass shell $NAME
EOF
fi
if [ "$SETUP" = 1 ]; then
cat <<EOF
     The packages are updated (apt-get update && apt-get upgrade -y), and
     LXD 6, Workshop and poppler-utils (pdftotext, for the cc driver) are
     installed, in the background (they can take longer than 'multipass launch'
     waits). Inside the VM, wait for it to finish, then leave and re-enter the
     shell so the new 'lxd' group applies:
       until [ -e /var/lib/autowp-setup-done ]; do sleep 5; done    # log: /var/log/autowp-setup.log
EOF
else
cat <<EOF
     Update the VM and install LXD 6, Workshop and poppler-utils (way B step 1):
       sudo apt-get update && sudo apt-get upgrade -y
       sudo snap refresh lxd --channel=6/stable || sudo snap install lxd --channel=6/stable
       sudo lxd init --auto
       sudo usermod -aG lxd "\$USER"
       sudo snap install --classic workshop
       sudo apt-get install -y poppler-utils
     then leave the shell and open it again, so the group change applies.
EOF
fi
if [ "$COPY_REPO" = 1 ]; then
cat <<EOF
  2. This script copied the repository to /home/ubuntu/$REPO_NAME. Generate the
     project in the VM from it (auto-wp.py runs on Linux):
       cd ~/$REPO_NAME && ./auto-wp.py --c --driver rmf --harness opencode <DIR>
     or copy a project generated on the Mac:
       multipass transfer -r <DIR> $NAME:
     Do not use 'multipass mount' (SSHFS under a workshop mount).
  3. In the VM, from the project directory, follow way A of its README.
  4. Keep the Mac awake for the whole campaign, e.g. 'caffeinate -s'.
EOF
else
cat <<EOF
  2. Get the project into the VM's own filesystem:
       multipass transfer -r <DIR> $NAME:
     Do not use 'multipass mount' (SSHFS under a workshop mount). Generating
     the project in the VM is also fine: auto-wp.py runs on Linux.
  3. In the VM, from the project directory, follow way A of its README.
  4. Keep the Mac awake for the whole campaign, e.g. 'caffeinate -s'.
EOF
fi

cat <<EOF

To delete the '$NAME' multipass instance type:
    multipass delete $NAME
    multipass purge
EOF
