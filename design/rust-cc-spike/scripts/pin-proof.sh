#!/bin/sh
# The pin move's proof (the person's decision of 2026-12-31): the reproducer A of s1-repro.sh
# (`#[cfg(unix)]` on a fn parameter) crashes at the parent of the fix and not at the fix, on the
# same nightly. Run after setup.sh installed the new pin (d58c6ef13 + P1 + P2): the parent
# 8d926278f is built as a second `creusot-rustc` in a side worktree, unpatched, and passed with
# `cargo creusot --creusot-rustc`; the installed SDK is not changed.
# (At the old pin fd4d85b2c the crash is evidence/win-2026-12-31/repro/A.*, the same variant.)
# Outputs: $OUT/pin-proof/{build.log,<v>.log}, `<v> rc=<n> ice=<yes|no>` in summary.txt.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
PARENT=8d926278f5cd028737050df9687928c1099e8c27
mkdir -p "$OUT/pin-proof"
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1
: > "$OUT/pin-proof/summary.txt"
git -C "$WORK/creusot" rev-parse HEAD > "$OUT/pin-proof/installed-head.txt"

WT=$WORK/creusot-parent
if [ ! -x "$WT/target/release/creusot-rustc" ]; then
  git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
  git -C "$WORK/creusot" worktree prune
  git -C "$WORK/creusot" worktree add --detach "$WT" "$PARENT" > "$OUT/pin-proof/build.log" 2>&1
  (cd "$WT" && cargo build --release -p creusot-rustc) >> "$OUT/pin-proof/build.log" 2>&1
fi
sed -n 's/^channel.*/&/p' "$WT/rust-toolchain" "$WORK/creusot/rust-toolchain" >> "$OUT/pin-proof/build.log"

mk() {  # mk <dir>: the reproducer A
  rm -rf "$1"; mkdir -p "$1/src"
  printf '[package]\nname = "repro_a"\nversion = "0.0.0"\nedition = "2024"\n' > "$1/Cargo.toml"
  printf '#![allow(unused)]\nextern crate creusot_std;\n\npub fn f(#[cfg(unix)] x: u32) -> u32 { x }\n' > "$1/src/lib.rs"
  (cd "$1" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
}
run() {  # run <variant> <dir> [<cargo creusot args>...]: translation only
  v=$1; d=$2; shift 2; rc=0
  (cd "$d" && cargo creusot --only coma "$@") > "$OUT/pin-proof/$v.log" 2>&1 || rc=$?
  ice=no
  for f in "$d"/rustc-ice-*.txt; do [ -f "$f" ] && { mv "$f" "$OUT/pin-proof/$v.$(basename "$f")"; ice=yes; }; done
  grep -q 'entered unreachable code' "$OUT/pin-proof/$v.log" && ice=yes
  echo "$v rc=$rc ice=$ice" >> "$OUT/pin-proof/summary.txt"
}
mk "$WORK/pin-proof/parent"; run parent-8d926278f "$WORK/pin-proof/parent" --no-check-version --creusot-rustc "$WT/target/release/creusot-rustc"
mk "$WORK/pin-proof/fix"; run fix-d58c6ef13 "$WORK/pin-proof/fix"
cat "$OUT/pin-proof/summary.txt"
