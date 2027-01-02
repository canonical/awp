#!/bin/sh
# A side build of Creusot at the pin with P1-P6 only (no stage-1 patch, no P14): the baseline of
# U1 and of P14's comparison. Built once, in $WORK/creusot-p1p6; the SDK ($WORK/creusot) is unchanged.
. "$(dirname "$0")/lib.sh"
mkdir -p "$OUT/side-p1p6"; L=$OUT/side-p1p6/build.log
WT=$WORK/creusot-p1p6
if [ ! -x "$WT/target/release/creusot-rustc" ]; then
  git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
  git -C "$WORK/creusot" worktree prune
  git -C "$WORK/creusot" worktree add --detach "$WT" d58c6ef13673db600733aa44a0baf1eb4af5b9e9 > "$L" 2>&1
  for p in "$HERE"/patches/000[1-6]-*.patch; do git -C "$WT" apply "$p" >> "$L" 2>&1; done
  (cd "$WT" && cargo build --release -p creusot-rustc) >> "$L" 2>&1
fi
echo "side-p1p6 creusot-rustc=$([ -x "$WT/target/release/creusot-rustc" ] && echo built || echo missing) patches=$(git -C "$WT" diff --stat | tail -1)" > "$OUT/side-p1p6/summary.txt"
cat "$OUT/side-p1p6/summary.txt"
