#!/bin/sh
# sdk9-provers.sh <regen|amd64|arm64|restore> (creusot-sdk-plan.md §7 step 1 (b), (c); R6, CS6):
# the prover set of a job, on the sdk9 install (run under sdk9-env.sh):
#   regen  Alt-Ergo, Z3, CVC5            (patch P15's proof files are regenerated with these)
#   amd64  Alt-Ergo, Z3, CVC5, CVC4      (the SDK's amd64 set: Colibri2 stripped)
#   arm64  Alt-Ergo, Z3, CVC5            (the SDK's arm64 set: no CVC4, no Colibri2)
# Each set is made the same way the SDK does it (§3.2): the prover list of the Creusot data dir's
# why3find.json (the file every spike crate copies) AND of the tree's root why3find.json (the file
# upstream's why3 harness symlinks, why3tests/tests/why3.rs:84) is cut to the set, and the
# binaries of the other provers are moved out of the data dir's bin/ (the PATH Creusot and the
# harness give why3find, why3.rs:192). `restore` puts back the binaries and both files, and checks
# each file byte-equal to its original (the root file also against git). Appends to
# $OUT/provers.txt. Exit 0 only when the set is in place (or restored) as stated.
set -eu
SET=${1:?set}
SW=$HOME/.local/share/creusot
C=$WORK/creusot
ST=$WORK/prover-stash
mkdir -p "$ST/bin" "$OUT"
LOG=$OUT/provers.txt
ALL='"provers": [ "alt-ergo", "z3", "cvc5", "cvc4", "colibri2" ],'
# the originals, once
[ -f "$ST/root.why3find.json" ] || cp "$C/why3find.json" "$ST/root.why3find.json"
[ -f "$ST/data.why3find.json" ] || cp "$SW/why3find.json" "$ST/data.why3find.json"
for f in "$ST/root.why3find.json" "$ST/data.why3find.json"; do
  grep -qF "$ALL" "$f" || { echo "$SET: $f does not hold the five-prover line" >> "$LOG"; exit 3; }
done
restore() {
  for b in "$ST"/bin/*; do [ -e "$b" ] || [ -L "$b" ] || continue; mv "$b" "$SW/bin/"; done
  cp "$ST/root.why3find.json" "$C/why3find.json"; cp "$ST/data.why3find.json" "$SW/why3find.json"
  cmp -s "$ST/root.why3find.json" "$C/why3find.json" && cmp -s "$ST/data.why3find.json" "$SW/why3find.json" \
    && git -C "$C" diff --quiet -- why3find.json \
    || { echo "restore: why3find.json NOT byte-equal to the original" >> "$LOG"; exit 4; }
}
case "$SET" in
  regen|arm64) LIST='"provers": [ "alt-ergo", "z3", "cvc5" ],'; DROP="colibri2 cvc4";;
  amd64) LIST='"provers": [ "alt-ergo", "z3", "cvc5", "cvc4" ],'; DROP="colibri2";;
  restore) restore; echo "restore ok: root and data why3find.json byte-equal to the originals (root also to git); bin: $(ls "$SW/bin" | tr '\n' ' ')" >> "$LOG"; exit 0;;
  *) echo "unknown set $SET" >&2; exit 64;;
esac
restore
for p in $DROP; do
  for b in "$SW"/bin/"$p" "$SW"/bin/"$p"-*; do
    if [ -e "$b" ] || [ -L "$b" ]; then mv "$b" "$ST/bin/"; fi
  done
done
sub() { perl -pe 'BEGIN { $a = shift @ARGV; $b = shift @ARGV } s/\Q$a\E/$b/' "$ALL" "$LIST" "$1"; }   # literal, no regex
sub "$ST/root.why3find.json" > "$C/why3find.json"
sub "$ST/data.why3find.json" > "$SW/why3find.json"
grep -qF "$LIST" "$C/why3find.json" && grep -qF "$LIST" "$SW/why3find.json" || { echo "$SET: list not written" >> "$LOG"; exit 5; }
left=""
for p in $DROP; do
  ls "$SW/bin" | grep -qi "^$p" && left="$left $p"
  grep -q "\"$p\"" "$C/why3find.json" "$SW/why3find.json" && left="$left $p(json)"
done
[ -z "$left" ] || { echo "$SET: still present:$left" >> "$LOG"; exit 6; }
echo "$SET ok: $LIST bin: $(ls "$SW/bin" | tr '\n' ' ') stashed: $(ls "$ST/bin" | tr '\n' ' ')" >> "$LOG"
