#!/usr/bin/env bash
# Level 2, C (tests.md 5.2): auto-wp.py --c with the stock ubuntu:24.04
# python3 and git, then the README's clone step, in a fresh container.
#
#   tests/c/install-test.sh            KEEP=1 keeps the container
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# This test starts no harness session and moves no credential, so it runs
# under HARNESS=copilot too (lib/selection.sh).
# shellcheck disable=SC2034  # read by lib/selection.sh
AUTOWP_HARNESS_SCOPE=install
# shellcheck source=../lib/lxc.sh
. "$HERE/../lib/lxc.sh"

autowp_require_lxc
autowp_install_trap
autowp_ensure_pool
autowp_ensure_network

C=autowp-c-l2-$(autowp_timestamp)
autowp_launch_fresh "$C"
autowp_wait_ready "$C"
autowp_egress_check "$C"
autowp_push_project "$C"
info versions "$(autowp_exec_user "$C" 'python3 --version; git --version' | tr '\n' ' ')"

# The quick-start lines this test runs, from the directory containing foobar.
CLONE_URL=https://gitlab.freedesktop.org/gnu-grub/grub.git
RUN_LINES=("cd foobar" "git clone $CLONE_URL")

# --- C2.1 ------------------------------------------------------------------
set +e
out=$(autowp_exec_user "$C" "cd ~ && python3 auto-wp/auto-wp.py --c --harness '$HARNESS' foobar" 2>&1)
rc=$?
set -e
printf '%s\n' "$out" | sed 's/^/    | /'
if [ "$rc" -ne 0 ]; then
    fail C2.1 "auto-wp.py --c foobar exited $rc"
elif ! grep -qx '  skills:   28' <<<"$out"; then
    fail C2.1 "output lacks 'skills:   28'"
elif ! grep -qx '  commands: 3' <<<"$out"; then
    fail C2.1 "output lacks 'commands: 3'"
else
    pass C2.1
fi

# --- C2.2 (README check) and running its lines --------------------------------
# The in-container block of the quick start (step 2) is the one that starts
# with `cd foobar`; it must start with the lines run here and end with claude.
readme_block=$(autowp_exec_user "$C" "awk '
    /^## Quick start/ { q = 1; next }
    q && /^## / { exit }
    q && /^\`\`\`/ { if (inb) { inb = 0; if (keep) exit; next } inb = 1; first = 1; next }
    q && inb && first { first = 0; keep = (\$0 == \"cd foobar\") }
    q && inb && keep { print }' ~/foobar/README.md" || true)
head_lines=$(printf '%s\n' "$readme_block" | head -n "${#RUN_LINES[@]}")
last_line=$(printf '%s\n' "$readme_block" | tail -n 1)
expected=$(printf '%s\n' "${RUN_LINES[@]}")
case $HARNESS in
    claude) expected_start="claude --dangerously-skip-permissions"; install_url=https://claude.ai/install.sh ;;
    opencode) expected_start=opencode; install_url=https://github.com/anomalyco/opencode/releases/download/ ;;
    agy) expected_start="agy --dangerously-skip-permissions"; install_url=https://storage.googleapis.com/antigravity-public/antigravity-cli/ ;;
    copilot) expected_start="copilot --disable-builtin-mcps --sync-session=off"; install_url=https://github.com/github/copilot-cli/releases/download/ ;;
esac
if ! autowp_exec_user "$C" 'test -f ~/foobar/README.md'; then
    fail C2.2 "foobar/README.md does not exist"
elif [ "$head_lines" != "$expected" ]; then
    fail C2.2 "in-container quick-start block does not start with the lines run: $(echo "$readme_block" | head -3 | tr '\n' '|')"
elif [ "$last_line" != "$expected_start" ]; then
    fail C2.2 "in-container quick-start block does not end with $HARNESS: '$last_line'"
elif ! autowp_exec_user "$C" \
        "grep -qF '$install_url' ~/foobar/README.md"; then
    fail C2.2 "README does not document the $HARNESS installer"
else
    pass C2.2
    info C2.2 "the rest of the block (tools, remote, $HARNESS) is not run at level 2 (covered by level 3)"
fi

# Run the README lines (all but 'claude') in one shell, from ~.
script="cd ~"
for l in "${RUN_LINES[@]}"; do script="$script && $l"; done
set +e
clone_out=$(autowp_exec_user "$C" "$script" 2>&1)
clone_rc=$?
set -e
printf '%s\n' "$clone_out" | tail -5 | sed 's/^/    | /'

# --- C2.3 ------------------------------------------------------------------
if [ "$clone_rc" -ne 0 ]; then
    fail C2.3 "git clone exited $clone_rc: $(echo "$clone_out" | tail -2 | tr '\n' ' ')"
elif [ "$(autowp_exec_user "$C" 'git -C ~/foobar/grub rev-parse --is-inside-work-tree' 2>/dev/null)" != true ]; then
    fail C2.3 "foobar/grub is not a git work tree"
elif [ "$(autowp_exec_user "$C" 'git -C ~/foobar/grub rev-parse --show-toplevel')" != /home/ubuntu/foobar/grub ]; then
    fail C2.3 "foobar/grub is not the top of its own work tree"
else
    pass C2.3
    info C2.3 "grub commit $(autowp_exec_user "$C" 'git -C ~/foobar/grub rev-parse --short HEAD')"
fi

# --- C2.4 ------------------------------------------------------------------
top=$(autowp_exec_user "$C" 'git -C ~/foobar rev-parse --show-toplevel' 2>/dev/null || true)
if [ "$top" != /home/ubuntu/foobar ]; then
    fail C2.4 "foobar is not a git work tree (toplevel: '$top')"
elif autowp_exec_user "$C" 'cd ~/foobar && git ls-files --error-unmatch grub >/dev/null 2>&1'; then
    fail C2.4 "grub/ is tracked by foobar"
elif autowp_exec_user "$C" 'test -e ~/foobar/.gitmodules'; then
    fail C2.4 "foobar has a .gitmodules"
elif [ "$(autowp_exec_user "$C" 'git -C ~/foobar rev-list --all 2>/dev/null | wc -l')" != 1 ]; then
    # auto-wp.py commits the generated project as its one baseline commit
    # (auto-wp.md, the initial commit); the clone adds none to foobar.
    fail C2.4 "foobar does not have exactly one commit (auto-wp.py's baseline)"
else
    pass C2.4
fi

# --- C2.5 ------------------------------------------------------------------
before=$(autowp_manifest "$C" /home/ubuntu/foobar grub .git)
set +e
again=$(autowp_exec_user "$C" "cd ~ && python3 auto-wp/auto-wp.py --c --harness '$HARNESS' foobar" 2>&1)
again_rc=$?
set -e
after=$(autowp_manifest "$C" /home/ubuntu/foobar grub .git)
if [ "$again_rc" -ne 1 ]; then
    fail C2.5 "second run exited $again_rc, expected 1"
elif [ "$before" != "$after" ]; then
    fail C2.5 "second run changed foobar: $(diff <(echo "$before") <(echo "$after") | head -5 | tr '\n' ' ')"
else
    pass C2.5
    info C2.5 "second run said: $(echo "$again" | head -1)"
fi

# --- C2.6: the fips driver (fips-skill-spec.md 8) ------------------------------
set +e
fips_out=$(autowp_exec_user "$C" "cd ~ && python3 auto-wp/auto-wp.py --c --driver fips --level 2 --harness '$HARNESS' fipsbar" 2>&1)
fips_rc=$?
set -e
printf '%s\n' "$fips_out" | sed 's/^/    | /'
if [ "$fips_rc" -ne 0 ]; then
    fail C2.6 "auto-wp.py --driver fips --level 2 exited $fips_rc"
elif ! grep -qxF '  driver:   fips (FIPS 140-3 level 2)' <<<"$fips_out"; then
    fail C2.6 "output lacks the fips driver line"
elif ! grep -qxF '  skills:   28' <<<"$fips_out"; then
    fail C2.6 "output lacks 'skills:   28'"
elif ! grep -qxF '  commands: 3' <<<"$fips_out"; then
    fail C2.6 "output lacks 'commands: 3'"
elif ! autowp_exec_user "$C" \
        'test -f ~/fipsbar/config/commands/fips.md && test -f ~/fipsbar/config/commands/ebios.md && test -f ~/fipsbar/config/commands/time-loop.md && test ! -e ~/fipsbar/config/commands/rmf.md'; then
    fail C2.6 "fipsbar/config/commands/ is not ebios, fips, time-loop (rmf.md must be absent)"
elif autowp_exec_user "$C" "python3 -c \"import json,sys; m=json.load(open('/home/ubuntu/fipsbar/config/auto-wp.json')); sys.exit(0 if (m.get('driver')=='fips' and m.get('fips_level')==2) else 1)\""; then
    pass C2.6
    info C2.6 "manifest: driver=fips, fips_level=2"
else
    fail C2.6 "the manifest lacks driver=fips / fips_level=2"
fi

# --- C2.7: the cc driver (cc driver spec 12) --------------------------------
set +e
cc_out=$(autowp_exec_user "$C" "cd ~ && python3 auto-wp/auto-wp.py --c --driver cc --harness '$HARNESS' ccbar" 2>&1)
cc_rc=$?
set -e
printf '%s\n' "$cc_out" | sed 's/^/    | /'
if [ "$cc_rc" -ne 0 ]; then
    fail C2.7 "auto-wp.py --driver cc exited $cc_rc"
elif ! grep -qxF '  driver:   cc (CC:2022 EAL7-ready, simulated)' <<<"$cc_out"; then
    fail C2.7 "output lacks the cc driver line"
elif ! grep -qxF '  skills:   28' <<<"$cc_out"; then
    fail C2.7 "output lacks 'skills:   28'"
elif ! grep -qxF '  commands: 3' <<<"$cc_out"; then
    fail C2.7 "output lacks 'commands: 3'"
elif ! autowp_exec_user "$C" \
        'test -f ~/ccbar/config/commands/cc.md && test ! -e ~/ccbar/config/commands/rmf.md && test ! -e ~/ccbar/config/commands/fips.md && test -f ~/ccbar/cc-specs/MANIFEST.tsv && test -x ~/ccbar/.git/hooks/pre-push'; then
    fail C2.7 "ccbar lacks cc.md, cc-specs/MANIFEST.tsv or the push guard, or has rmf.md/fips.md"
elif autowp_exec_user "$C" "python3 -c \"import json,sys; m=json.load(open('/home/ubuntu/ccbar/config/auto-wp.json')); sys.exit(0 if (m.get('driver')=='cc' and 'fips_level' not in m) else 1)\""; then
    pass C2.7
    info C2.7 "manifest: driver=cc, no fips_level"
else
    fail C2.7 "the manifest lacks driver=cc, or has fips_level"
fi

# --- C2.8: the sandbox of the code-blind sessions (barrier.md, The sandbox) ---
# Whether bwrap can create a user namespace in this container is not known in
# advance (an unprivileged LXD container needs security.nesting, a workshop
# may differ): the check passes when the probe runs and answers, and reports
# the answer. `sandbox: no` means every Lean session of a campaign here is
# UNVERIFIED at best (cap R-SANDBOX). Under copilot a container without a
# Copilot login answers `sandbox: no (no-credential: ...)`.
# bubblewrap as the generated workshop installs it (its setup-base hook,
# templates/common/harness/cc-sandbox.sh); a plain container has none.
autowp_exec_root "$C" sh -c 'command -v bwrap >/dev/null || DEBIAN_FRONTEND=noninteractive apt-get install -y -q bubblewrap >/dev/null' || true
# Under copilot: the CLI as the workshop installs it (pinned, checked against
# the release's SHA256SUMS.txt), and a placeholder CC_COPILOT_TOKEN, since the
# probe builds the sandbox and starts no session, so no login is needed and
# none is moved into the container (the launch record says env-token).
sb_env=
if [ "$HARNESS" = copilot ]; then
    autowp_exec_root "$C" bash /home/ubuntu/auto-wp/templates/common/harness/copilot.sh >/dev/null 2>&1 || true
    sb_env="CC_COPILOT_TOKEN=placeholder-no-session"
fi
set +e
sb_out=$(autowp_exec_user "$C" "command -v bwrap >/dev/null && bwrap --version; cd ~/ccbar && $sb_env bin/cc-actor.sh sandbox model-author" 2>&1)
sb_rc=$?
set -e
printf '%s\n' "$sb_out" | sed 's/^/    | /'
if [ "$HARNESS" != claude ] && [ "$HARNESS" != opencode ] && [ "$HARNESS" != copilot ]; then
    pass C2.8
    info C2.8 "harness $HARNESS starts no code-blind session: the probe does not apply"
elif grep -qxF 'sandbox: yes' <<<"$sb_out" && [ "$sb_rc" -eq 0 ]; then
    pass C2.8
    info C2.8 "sandbox available: $(grep -m1 '^sandbox-bwrap: ' <<<"$sb_out")"
elif grep -q '^sandbox: no (' <<<"$sb_out" && [ "$sb_rc" -eq 1 ]; then
    pass C2.8
    info C2.8 "SANDBOX NOT AVAILABLE in this container: $(grep -m1 '^sandbox: no' <<<"$sb_out")"
else
    fail C2.8 "bin/cc-actor.sh sandbox model-author exited $sb_rc without a sandbox: line"
fi

# --- C2.9: a Rocq model (design/proove-with-rocq.md 7.4, level 2) ---
# A `--model-language rocq` project: its manifest says rocq, the probe of a
# Rocq model role answers (in a container without the rocq SDK: `sandbox: no
# (rocq is not installed)`), and with a Rocq toolchain the probe answers
# `sandbox: yes` wherever C2.8 found the sandbox (the specification asks for
# yes; where bwrap cannot create a namespace, C2.8 already reports it) and
# bin/cc-model-check.sh passes on the Rocq twin of the skeleton. The plain
# container of this test has no rocq SDK, so there the step checks the
# manifest and the answer only: the deviation is reported as INFO.
rq_out=$(autowp_exec_user "$C" "cd ~ && python3 auto-wp/auto-wp.py --c --driver cc --model-language rocq --harness '$HARNESS' ccrocq" 2>&1)
printf '%s\n' "$rq_out" | sed 's/^/    | /'
set +e
rq_probe=$(autowp_exec_user "$C" "cd ~/ccrocq && grep -q '\"model_language\": \"rocq\"' config/auto-wp.json && echo manifest-rocq; $sb_env bin/cc-actor.sh sandbox model-author; if command -v rocq >/dev/null; then cp -r config/skills/cc7-sl/references/skeleton/rocq/toy-analysis-formal /tmp/ccrocq-model && bin/cc-model-check.sh /tmp/ccrocq-model; echo model-check-exit \$?; else echo no-rocq; fi" 2>&1)
set -e
printf '%s\n' "$rq_probe" | sed 's/^/    | /'
if ! grep -qx manifest-rocq <<<"$rq_probe"; then
    fail C2.9 "ccrocq/config/auto-wp.json does not say model_language rocq"
elif [ "$HARNESS" != claude ] && [ "$HARNESS" != opencode ] && [ "$HARNESS" != copilot ]; then
    pass C2.9
    info C2.9 "harness $HARNESS starts no code-blind session: the probe does not apply"
elif ! grep -q '^sandbox: \(yes\|no (\)' <<<"$rq_probe"; then
    fail C2.9 "bin/cc-actor.sh sandbox model-author printed no sandbox: line in a Rocq project"
elif grep -qx no-rocq <<<"$rq_probe"; then
    pass C2.9
    info C2.9 "no Rocq toolchain in this container, so not the sandbox: yes the specification asks for: $(grep -m1 '^sandbox: ' <<<"$rq_probe")"
elif grep -qxF 'sandbox: yes' <<<"$sb_out" && ! grep -qxF 'sandbox: yes' <<<"$rq_probe"; then
    fail C2.9 "the sandbox works here for a Lean role and not for a Rocq role: $(grep -m1 '^sandbox: ' <<<"$rq_probe")"
elif grep -qx 'MODEL-CHECK PASS' <<<"$rq_probe" && grep -qx 'model-check-exit 0' <<<"$rq_probe"; then
    pass C2.9
    info C2.9 "Rocq: $(grep -m1 '^sandbox: ' <<<"$rq_probe"); $(grep -m1 '^identity: ' <<<"$rq_probe")"
else
    fail C2.9 "bin/cc-model-check.sh does not pass on the Rocq twin of the skeleton"
fi

autowp_summary
