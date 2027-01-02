#!/bin/sh
# Review round 1, finding 14: is P1's `translation/traits.rs` hunk needed at d58c6ef13? Builds a
# second creusot-rustc (d58c6ef13 + P1 without that hunk + P2) in a side worktree and runs S1(c)'s
# c2 crate with it. The installed SDK is not changed. Outputs: $OUT/p1-nohunk/{build.log,c2.log}.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
PIN=d58c6ef13673db600733aa44a0baf1eb4af5b9e9
mkdir -p "$OUT/p1-nohunk"
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1
WT=$WORK/creusot-nohunk
git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
git -C "$WORK/creusot" worktree prune
git -C "$WORK/creusot" worktree add --detach "$WT" "$PIN" > "$OUT/p1-nohunk/build.log" 2>&1
git -C "$WT" apply --include=creusot/src/ctx.rs "$HERE"/patches/0001-*.patch
git -C "$WT" apply "$HERE"/patches/0002-*.patch
git -C "$WT" diff --stat >> "$OUT/p1-nohunk/build.log"
(cd "$WT" && cargo build --release -p creusot-rustc) >> "$OUT/p1-nohunk/build.log" 2>&1
[ -d "$WORK/s1c-c2" ] || { echo "run s1c.sh first" > "$OUT/p1-nohunk/summary.txt"; exit 1; }
C=$WORK/p1-nohunk/c2; rm -rf "$C"; mkdir -p "$WORK/p1-nohunk"; cp -R "$WORK/s1c-c2" "$C"; rm -rf "$C/target" "$C/verif"
(cd "$C" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")   # the copied relative path no longer resolves
rc=0; (cd "$C" && cargo creusot --only coma --creusot-rustc "$WT/target/release/creusot-rustc") > "$OUT/p1-nohunk/c2.log" 2>&1 || rc=$?
ice=no; for f in "$C"/rustc-ice-*.txt; do [ -f "$f" ] && { mv "$f" "$OUT/p1-nohunk/c2.$(basename "$f")"; ice=yes; }; done
grep -q 'internal compiler error\|Failed to normalize' "$OUT/p1-nohunk/c2.log" && ice=yes
echo "c2-without-traits-hunk rc=$rc ice=$ice" > "$OUT/p1-nohunk/summary.txt"
cat "$OUT/p1-nohunk/summary.txt"
