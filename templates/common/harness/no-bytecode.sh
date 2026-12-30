# No Python bytecode in the project, for every harness (2026-12-30). A session
# that imported bin/time-loop-watchdog.py left bin/__pycache__/*.pyc behind and
# the campaign's gate hash, which covers bin/ in full, failed as tampered.
# PYTHONDONTWRITEBYTECODE=1 for every login (pam_env reads /etc/environment)
# and every shell (profile.d, bash.bashrc), so the harness and each of its
# tool shells inherit it. Idempotent: `workshop refresh` runs it again.
(
    set -eu
    line=PYTHONDONTWRITEBYTECODE=1
    grep -qx "$line" /etc/environment 2>/dev/null || printf '%s\n' "$line" >> /etc/environment
    printf 'export %s\n' "$line" > /etc/profile.d/autowp-no-bytecode.sh
    chmod 644 /etc/profile.d/autowp-no-bytecode.sh
    grep -qx "export $line" /etc/bash.bashrc 2>/dev/null || printf 'export %s\n' "$line" >> /etc/bash.bashrc
)
