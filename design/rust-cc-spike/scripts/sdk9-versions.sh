#!/bin/sh
# The version record of an sdk9 tree (setup-sdk9.sh's last step; also runnable alone under
# sdk9-env.sh). Writes $OUT/versions.txt. Best effort per line, as versions.sh.
set -u
SW=$HOME/.local/share/creusot
mkdir -p "$OUT"
. "$HOME/.cargo/env"
try() { "$@" 2>&1 || echo "($* : rc=$?)"; }
{
  echo "creusot d58c6ef13673db600733aa44a0baf1eb4af5b9e9+awp.9"   # <n> = the number of carried files (rust-cc.md §5.1)
  echo "carried patches (the first SDK, creusot-sdk-plan.md R2): P1-P7, P14, patch P15; no P8"
  cat "$OUT/applied.txt" 2>/dev/null
  echo "creusot HEAD $(git -C "$WORK/creusot" rev-parse HEAD 2>&1)"
  echo "toolchain in creusot/: $(cd "$WORK/creusot" && try rustup show active-toolchain)"
  echo "rustc in creusot/: $(cd "$WORK/creusot" && try rustc --version)"
  echo "cargo-creusot: $(command -v cargo-creusot 2>&1)"
  echo "why3: $(try opam exec --switch="$SW" -- why3 --version)"
  echo "why3find: $(try opam exec --switch="$SW" -- why3find --version)"
  echo "data/bin: $(ls "$SW/bin" 2>&1 | tr '\n' ' ')"
  echo "provers (why3.conf):"
  grep -E '^(name|version) ' "$HOME/.config/creusot/why3.conf" 2>/dev/null | paste - - || echo "(no why3.conf)"
  echo "data why3find.json provers: $(grep '"provers"' "$SW/why3find.json" 2>&1)"
  echo "sudo-rs HEAD $(git -C "$WORK/sudo-rs" rev-parse HEAD 2>&1)"
  echo "host: $(uname -srm); $(nproc) cpus"
} > "$OUT/versions.txt"
