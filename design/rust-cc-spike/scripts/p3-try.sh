#!/bin/sh
# SUPERSEDED (2026-12-31): the person chose a newer pin, not P3-cfg; kept as the record of the P3-cfg
# evidence run at the old pin (evidence/win-2026-12-31/batch2/p3-try/).
# Evidence for the person's choice "P3-cfg or a newer pin" (design/rust-cc-spike.md, *The ICE*):
# does the backport P3-cfg (options/p3-cfg-param-attrs.patch, upstream d58c6ef13 on the pin) remove
# S1 run (1)'s ICE, and what does run (1) then give? This builds a second `creusot-rustc` in a
# side worktree of the pin with P1 + P2 + P3-cfg and passes it with `cargo creusot --creusot-rustc`.
# The installed SDK (P1 + P2) is not changed; P3-cfg is not adopted by this run.
# Outputs: $OUT/p3-try/build.log, <v>.log for v in A (the reproducer) and 1-pristine (sudo-rs
# with the Cargo.toml line) and 1-pristine-x (plus the `extern crate` line), and `<v> rc=<n> ice=<yes|no>` lines in summary.txt.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
PIN=fd4d85b2c237ef93147e99f6a0c04acfc89a6a17
mkdir -p "$OUT/p3-try"
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1
: > "$OUT/p3-try/summary.txt"

WT=$WORK/creusot-p3
if [ ! -x "$WT/target/release/creusot-rustc" ]; then
  git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
  git -C "$WORK/creusot" worktree prune
  git -C "$WORK/creusot" worktree add --detach "$WT" "$PIN" > "$OUT/p3-try/build.log" 2>&1
  git -C "$WT" apply "$HERE"/patches/0001-*.patch "$HERE"/patches/0002-*.patch "$HERE"/options/p3-cfg-param-attrs.patch
  (cd "$WT" && cargo build --release -p creusot-rustc) >> "$OUT/p3-try/build.log" 2>&1
fi
git -C "$WT" diff --stat >> "$OUT/p3-try/build.log"
P3=$WT/target/release/creusot-rustc

run() {  # run <variant> <dir>
  v=$1; d=$2; rc=0
  (cd "$d" && cargo creusot --creusot-rustc "$P3") > "$OUT/p3-try/$v.log" 2>&1 || rc=$?
  ice=no
  for f in "$d"/rustc-ice-*.txt; do [ -f "$f" ] && { mv "$f" "$OUT/p3-try/$v.$(basename "$f")"; ice=yes; }; done
  grep -q 'entered unreachable code' "$OUT/p3-try/$v.log" && ice=yes
  echo "$v rc=$rc ice=$ice" >> "$OUT/p3-try/summary.txt"
}

# the reproducer A of s1-repro.sh
A=$WORK/p3-try/A; rm -rf "$A"; mkdir -p "$A/src"
printf '[package]\nname = "repro_a"\nversion = "0.0.0"\nedition = "2024"\n' > "$A/Cargo.toml"
printf '#![allow(unused)]\nextern crate creusot_std;\n\npub fn f(#[cfg(unix)] x: u32) -> u32 { x }\n' > "$A/src/lib.rs"
(cd "$A" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
run A "$A"

# S1 run (1): pristine sudo-rs plus the Cargo.toml line
P=$WORK/p3-try/s1-pristine; rm -rf "$P"; cp -a "$WORK/sudo-rs" "$P"
(cd "$P" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
run 1-pristine "$P"
# the same plus one `extern crate creusot_std;` (v0.15.0 refuses a crate that does not use it)
X=$WORK/p3-try/s1-pristine-x; rm -rf "$X"; cp -a "$P" "$X"; rm -rf "$X/target"
printf '\n#[allow(unused_extern_crates)]\nextern crate creusot_std;\n' >> "$X/src/lib.rs"
run 1-pristine-x "$X"
cat "$OUT/p3-try/summary.txt"
