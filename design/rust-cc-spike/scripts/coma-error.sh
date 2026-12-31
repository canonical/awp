#!/bin/sh
# The .coma syntax error (the person's request of 2026-12-31): the reproducer on the installed
# SDK (P1-P6) and on a plain d58c6ef13 build (no awp patch); then the diagnostic translation's
# proof step with the one bad module moved aside (diagnostic only).
. "$(dirname "$0")/lib.sh"
begin coma-error
crate repro "$HERE/checks/s-const-opaque.rs"; run repro
crate repro-e1m "$HERE/checks/s-const-opaque-e1m.rs"; run repro-e1m
WT=$WORK/creusot-plain
if [ ! -x "$WT/target/release/creusot-rustc" ]; then
  git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
  git -C "$WORK/creusot" worktree prune
  git -C "$WORK/creusot" worktree add --detach "$WT" d58c6ef13673db600733aa44a0baf1eb4af5b9e9 > "$OUT/coma-error/plain-build.log" 2>&1
  (cd "$WT" && cargo build --release -p creusot-rustc) >> "$OUT/coma-error/plain-build.log" 2>&1
fi
crate repro-plain "$HERE/checks/s-const-opaque.rs"; run repro-plain --creusot-rustc "$WT/target/release/creusot-rustc"
for v in repro repro-e1m repro-plain; do
  echo "$v unbound=$(grep -rc 'ERROR_UNBOUND' "$WORK/coma-error/$v/verif" 2>/dev/null | awk -F: '{n+=$2} END {print n+0}') syntax-error=$(grep -c 'syntax error' "$OUT/coma-error/$v.log")" >> "$OUT/coma-error/summary.txt"
  f=$(grep -rl 'ERROR_UNBOUND' "$WORK/coma-error/$v/verif" 2>/dev/null | head -1); [ -n "$f" ] && cp "$f" "$OUT/coma-error/$v-bad.coma"
done
# the proof step on the diagnostic translation, the bad module moved aside
P=$WORK/s1-run3
bad=$P/verif/sudo_rs_rlib/sudoers/entry/root_runas.coma
[ -f "$bad" ] && mv "$bad" "$OUT/coma-error/root_runas.coma.moved-aside"
echo "unbound-in-diag-translation=$(grep -rl 'ERROR_UNBOUND' "$P/verif" | wc -l)" >> "$OUT/coma-error/summary.txt"
grep -rl 'ERROR_UNBOUND' "$P/verif" > "$OUT/coma-error/unbound-files.txt" || true
for f in $(cat "$OUT/coma-error/unbound-files.txt"); do mv "$f" "$f.unbound"; done
rc=0; (cd "$P" && cargo creusot --only prove) > "$OUT/coma-error/diag-prove.log" 2>&1 || rc=$?
echo "diag-prove rc=$rc" >> "$OUT/coma-error/summary.txt"
cat "$OUT/coma-error/summary.txt"
