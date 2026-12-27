#!/usr/bin/env bash
# Builds the reusable C base container autowp-c-base and its snapshot
# `ready` (tests.md 5.1). Takes hours (the Frama-C toolchain build).
#
#   tests/c/provision.sh
#
# Environment:
#   SKIP_TOOLCHAIN=1    skip step 3; /time-loop must then build the toolchain
#                       itself through frama-c-launch
#   FORCE=1             delete an existing autowp-c-base first
#   KEEP=1              keep a half-built base on failure (for debugging)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=../lib/lxc.sh
. "$HERE/../lib/lxc.sh"

BASE=autowp-c-base
# The toolchain is built from the same tools and sources a project gets:
# templates/c/tools/ and its bin/fetch-sources.sh. No host checkout is used.
TOOLS=$AUTOWP_REPO/templates/c/tools
TC_DST=/home/ubuntu/toolchain

[ -x "$TOOLS/bin/fetch-sources.sh" ] || die "$TOOLS/bin/fetch-sources.sh missing"
command -v claude >/dev/null || die "claude not found on the host PATH (tests.md 3.3)"
autowp_require_lxc
autowp_ensure_pool
autowp_ensure_network

if lxc info "$BASE" >/dev/null 2>&1; then
    if [ "${FORCE:-0}" = 1 ]; then
        lxc delete --force "$BASE"
    else
        die "$BASE already exists (FORCE=1 rebuilds it)"
    fi
fi

done_ok=0
provision_cleanup() {
    local status=$?
    if [ "$done_ok" != 1 ]; then
        if [ "${KEEP:-0}" = 1 ]; then
            echo "INFO: provision failed; KEEP=1, keeping half-built $BASE" >&2
        else
            echo "--- provision failed; deleting half-built $BASE" >&2
            lxc delete --force "$BASE" >/dev/null 2>&1 || true
        fi
    fi
    return "$status"
}
trap provision_cleanup EXIT
trap 'exit 130' INT TERM

img=$(autowp_image)
note "creating $BASE from $img"
autowp_init "$img" "$BASE"
lxc start "$BASE"
autowp_wait_ready "$BASE"
autowp_egress_check "$BASE"

# --- 1. packages -------------------------------------------------------------
note "step 1: packages"
autowp_exec_root "$BASE" bash -c 'export DEBIAN_FRONTEND=noninteractive
    apt-get update -q
    apt-get install -y -q git python3 tmux curl bubblewrap universal-ctags poppler-utils opam build-essential pkg-config \
        libgraphviz-dev graphviz \
        bear \
        autoconf automake autopoint gettext bison flex libtool \
        libdevmapper-dev libfreetype-dev libfuse3-dev liblzma-dev fonts-unifont \
        unzip rsync m4 libgmp-dev zlib1g-dev'
# Ubuntu 24.04's AppArmor profile for opam denies network sockets inside an
# LXD container (opam init: "Could not resolve host"); the README unloads it.
autowp_exec_root "$BASE" sh -c 'ln -sf /etc/apparmor.d/opam /etc/apparmor.d/disable/ &&
    apparmor_parser -R /etc/apparmor.d/opam'
pass C-prov.1

# --- 2. C tools layer (as auto-wp.py copies it into a project) ---------------
note "step 2: templates/c/tools into $TC_DST"
autowp_push "$BASE" "$TOOLS" "$TC_DST" --exclude='*~' .
pass C-prov.2

# --- 3. toolchain --------------------------------------------------------------
if [ "${SKIP_TOOLCHAIN:-0}" = 1 ]; then
    skip C-prov.3 "SKIP_TOOLCHAIN=1: /time-loop builds the toolchain through frama-c-launch"
else
    note "step 3: framac-coq8 toolchain (hours)"
    autowp_exec_user "$BASE" 'set -euo pipefail
        opam init --disable-sandboxing -y --bare
        opam switch create framac-coq8 ocaml-base-compiler.5.4.1 -y
        eval "$(opam env --switch=framac-coq8 --set-switch)"
        # Coq before Why3, Coq pinned to 8.20 (plain `coq` is Rocq 9.x now)
        # pinned: a plain install is upgraded to Coq 9.x when alt-ergo upgrades dune
        opam pin add -y coq 8.20.1
        opam install -y "why3>=1.8.2" "why3<1.9" "why3-coq>=1.8.2" "why3-coq<1.9" alt-ergo.2.6.4 z3
        # CVC5 1.2.0 static-gpl binary (the opam cvc5 package is only bindings);
        # 1.2.0 is the last version Why3 1.8.2 detects.
        case "$(uname -m)" in
            x86_64)  CVC5_ARCH=x86_64
                     CVC5_SHA256=ab9344e2dddda794669c888a3afcd99f25f2627e1d426bd7d08ecb267361b331 ;;
            aarch64) CVC5_ARCH=arm64
                     CVC5_SHA256=68ccc8e9f008b3a0195c67eed1e31ed069613dc3a736f5abb6ac866ffe7a84a1 ;;
            *) echo "unsupported architecture: $(uname -m)"; exit 1 ;;
        esac
        curl -fsSL -o /tmp/cvc5.zip "https://github.com/cvc5/cvc5/releases/download/cvc5-1.2.0/cvc5-Linux-$CVC5_ARCH-static-gpl.zip"
        echo "$CVC5_SHA256  /tmp/cvc5.zip" | sha256sum -c -
        unzip -q -o /tmp/cvc5.zip "cvc5-Linux-$CVC5_ARCH-static-gpl/bin/cvc5" -d /tmp/cvc5
        install -m 0755 "/tmp/cvc5/cvc5-Linux-$CVC5_ARCH-static-gpl/bin/cvc5" "$(opam var bin)/cvc5"
        rm -rf /tmp/cvc5.zip /tmp/cvc5
        cvc5 --version | grep -q '^This is cvc5 version 1\.2\.0'
        why3 config detect
        test -f "$(why3 --print-libdir)/coq/BuiltIn.vo"
        opam install -y yaml ppx_deriving_yaml ocamlgraph ppx_inline_test unionFind dune
        ~/toolchain/bin/fetch-sources.sh # framac-src/ with frama-c-patches/ applied, macsl/
        cd ~/toolchain/framac-src
        # opam has no frama-c.34.0: the dependencies come from the opam file of
        # the unpacked release tree; the binary run is the patched build
        opam install -y --deps-only ./
        dune build @install
        dune install --prefix "$(opam var prefix)" frama-c frama-c-wp frama-c-rtegen \
            frama-c-region frama-c-server qed
        # The patch-set stamp fetch-sources.sh wrote, for bin/framac-identity.sh
        # (the tool-identity gate of the cc driver; checked by C3.I).
        cp .awp-patches.sha256 "$(frama-c -print-share-path)/awp-patches.sha256"'
    ver=$(autowp_exec_user "$BASE" 'eval "$(opam env --switch=framac-coq8 --set-switch)"; frama-c -version')
    detect=$(autowp_exec_user "$BASE" 'eval "$(opam env --switch=framac-coq8 --set-switch)"; frama-c -wp-list-provers 2>&1')
    case "$ver" in 34.0*) pass C-prov.3-version ;; *) fail C-prov.3-version "frama-c -version: $ver" ;; esac
    for p in Alt-Ergo Z3 CVC5 Coq; do
        check "C-prov.3-detect-$p" "frama-c -wp-list-provers does not list $p" grep -qi "$p" <<<"$detect"
    done
    # The patched build ships the cbits bound lemmas (frama-c-patches/wp-cbits-bound-lemmas).
    check C-prov.3-patched "installed Frama-C share lacks the wp-cbits-bound-lemmas patch" \
        autowp_exec_user "$BASE" 'eval "$(opam env --switch=framac-coq8 --set-switch)"
            c="$(frama-c -print-share-path)/wp/why3/frama_c_wp/cbits.mlw"
            { grep -q land_le_l "$c" || grep -rqs land_le_l "$(frama-c -print-share-path)"; } \
            && grep -q land_lor_partition_u64 "$c"'
    check C-prov.3-stamp "installed Frama-C share lacks the patch-set stamp awp-patches.sha256" \
        autowp_exec_user "$BASE" 'eval "$(opam env --switch=framac-coq8 --set-switch)"
            grep -qE "^[0-9a-f]{64}$" "$(frama-c -print-share-path)/awp-patches.sha256"'
fi

# --- 4. Agent harnesses (no credentials) and git --------------------------------
# Claude Code always; OpenCode and Antigravity CLI too when their binaries are
# on the host, so the base serves HARNESS=claude, opencode and agy runs alike.
note "step 4: Claude Code, OpenCode, Antigravity CLI and git identity"
claude_bin=$(readlink -f "$(command -v claude)")
autowp_exec_user "$BASE" 'mkdir -p ~/.local/bin ~/.claude'
lxc file push "$claude_bin" "$BASE/home/ubuntu/.local/bin/claude" --uid 1000 --gid 1000 --mode 0755
autowp_exec_user "$BASE" 'python3 - <<EOF
import json, os
p = os.path.expanduser("~/.claude.json")
json.dump({"hasCompletedOnboarding": True, "projects": {}}, open(p, "w"), indent=2)
s = os.path.expanduser("~/.claude/settings.json")
json.dump({"skipDangerousModePermissionPrompt": True}, open(s, "w"), indent=2)
EOF
grep -q DISABLE_AUTOUPDATER ~/.profile || echo "export DISABLE_AUTOUPDATER=1" >> ~/.profile
git config --global user.name "auto-wp test"
git config --global user.email "autowp-test@localhost"'
host_ver=$(claude --version 2>/dev/null | head -1)
guest_ver=$(autowp_exec_user "$BASE" 'DISABLE_AUTOUPDATER=1 claude --version 2>/dev/null | head -1')
check C-prov.4-claude "container claude '$guest_ver' differs from host '$host_ver'" test "$host_ver" = "$guest_ver"
if command -v opencode >/dev/null; then
    opencode_bin=$(readlink -f "$(command -v opencode)")
    lxc file push "$opencode_bin" "$BASE/home/ubuntu/.local/bin/opencode" --uid 1000 --gid 1000 --mode 0755
    autowp_exec_user "$BASE" 'mkdir -p ~/.config/opencode
cat > ~/.config/opencode/opencode.json <<JSON
{"\$schema": "https://opencode.ai/config.json",
 "permissions": [
     {"action": "*", "resource": "*", "effect": "allow"},
     {"action": "read", "resource": "*.env", "effect": "allow"},
     {"action": "read", "resource": "*.env.*", "effect": "allow"}
 ]}
JSON
cat > ~/.config/opencode/cli.json <<JSON
{"highlights": false}
JSON
opencode service set disabled true'
    host_ver=$(opencode --version 2>/dev/null | head -1)
    guest_ver=$(autowp_exec_user "$BASE" 'opencode --version 2>/dev/null | head -1')
    check C-prov.4-opencode "container opencode '$guest_ver' differs from host '$host_ver'" test "$host_ver" = "$guest_ver"
else
    skip C-prov.4-opencode "opencode not on the host PATH"
fi
if command -v agy >/dev/null; then
    agy_bin=$(readlink -f "$(command -v agy)")
    autowp_exec_root "$BASE" install -d -m 755 /opt/autowp/agy/bin
    lxc file push "$agy_bin" "$BASE/opt/autowp/agy/bin/agy" --uid 0 --gid 0 --mode 0755
    autowp_exec_root "$BASE" ln -sf /opt/autowp/agy/bin/agy /usr/local/bin/agy
    autowp_exec_user "$BASE" 'mkdir -p ~/.gemini/antigravity-cli/cache
cat > ~/.gemini/antigravity-cli/cache/onboarding.json <<JSON
{"consumerOnboardingComplete": true, "enterpriseOnboardingComplete": false, "onboardingComplete": true}
JSON
cat > ~/.gemini/antigravity-cli/settings.json <<JSON
{"modelProvider": "gemini", "trustedWorkspaces": []}
JSON'
    host_ver=$(agy --version 2>/dev/null | head -1)
    guest_ver=$(autowp_exec_user "$BASE" 'agy --version 2>/dev/null | head -1')
    check C-prov.4-agy "container agy '$guest_ver' differs from host '$host_ver'" test "$host_ver" = "$guest_ver"
else
    skip C-prov.4-agy "agy not on the host PATH"
fi
check C-prov.4-git "git identity not set" autowp_exec_user "$BASE" 'git config --global user.email >/dev/null'

# --- 5. snapshot ---------------------------------------------------------------
if autowp_summary; then
    lxc stop "$BASE"
    lxc snapshot "$BASE" ready
    done_ok=1
    echo "INFO: $BASE/ready created"
else
    exit 1
fi
