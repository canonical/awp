#!/bin/sh
# rust-cc spike: record the versions of the provisioned tools (setup.sh's last step, also
# runnable alone). Writes $OUT/versions.txt. Every line is best effort: a tool that does not
# answer is recorded as such, never a failure.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
CREUSOT_PIN=d58c6ef13673db600733aa44a0baf1eb4af5b9e9   # revision 11 (was fd4d85b2c)
SUDO_RS_PIN=e4cfa9cf7b71e287dd5046633c0f5276072d147d
SW=$HOME/.local/share/creusot
mkdir -p "$OUT"
. "$HOME/.cargo/env"
try() { "$@" 2>&1 || echo "($* : rc=$?)"; }
{
  echo "creusot $CREUSOT_PIN+awp.10"   # <n> = the number of carried patch files (rust-cc.md §5.1)
  echo "carried patches: P1 second rebase (diagnostic items), P2 with as_os_str, P3 dyn Fn and FnOnce opaque, P4 trusted inherited contracts, P5 str valtree constants, P6 char switches, P7 reveal of local opaque types, P8 iterator bound elaboration, P14 trusted constants opaque, P15 str iterators (creusot-std)"
  echo "creusot HEAD $(git -C "$WORK/creusot" rev-parse HEAD 2>&1)"
  echo "creusot changed files (the patches): $(git -C "$WORK/creusot" status --short 2>&1 | tr '\n' ' ')"
  sha256sum "$HERE"/patches/*.patch | sed "s|$HERE/||"
  echo "toolchain in creusot/: $(cd "$WORK/creusot" && try rustup show active-toolchain)"
  echo "rustc in creusot/: $(cd "$WORK/creusot" && try rustc --version)"
  echo "cargo-creusot: $(ls -l "$HOME/.cargo/bin/cargo-creusot" 2>&1 | awk '{print $NF}')"
  echo "creusot-rustc: $(ls "$HOME/.cargo/bin/creusot-rustc" 2>&1)"
  echo "why3: $(try opam exec --switch="$SW" -- why3 --version)"
  echo "why3find: $(try opam exec --switch="$SW" -- why3find --version)"
  echo "provers (why3.conf):"
  grep -E '^(name|version) ' "$HOME/.config/creusot/why3.conf" 2>/dev/null | paste - - || echo "(no why3.conf)"
  echo "sudo-rs $SUDO_RS_PIN HEAD $(git -C "$WORK/sudo-rs" rev-parse HEAD 2>&1)"
  echo "host: $(uname -srm); $(nproc) cpus"
} > "$OUT/versions.txt"
