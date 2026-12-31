#!/bin/sh
# Grep-level pre-counts for S8 on a sudo-rs checkout (no Creusot, no syn).
# An approximation: the S8 figures of record come from rustdoc JSON and
# awp-rust-erase in the spike. Usage: s8-grep.sh <sudo-rs dir>
set -eu
cd "$1"
for f in $(find src/sudoers -name '*.rs' -not -path '*/test/*' | sort); do
  printf '%-34s fn=%-4s unsafe=%-3s extern=%-3s vec!=%-3s derive=%-3s for=%s\n' "$f" \
    "$(grep -cE '^\s*(pub(\([a-z]+\))? )?(const )?fn ' "$f")" "$(grep -c '\bunsafe\b' "$f")" \
    "$(grep -cE '\bextern\b' "$f")" "$(grep -c 'vec!' "$f")" "$(grep -c '#\[derive' "$f")" \
    "$(grep -cE '^\s*for .* in ' "$f")"
done
echo "N1 hits (expected none):"
grep -rnE '__awp|__creusot|creusot_std|\bsnapshot\b|cfg\(creusot\)' src/ || true
