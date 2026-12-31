#!/bin/sh
# S1(b)/(c) of design/rust-cc.md §11.1 with the generated DeepModels of §4.3 *A `DeepModel` for
# fields*, on the installed Creusot (v0.15.0 + P1 + P2): the fixture plus one spec module
# (`#[cfg(creusot)] mod __awp_spec`) holding `awp-rust-erase deep-model`'s output.
#   c1  the fixture as it is: every type with a generated model, `Proj` refused by the
#       generator (projection, 9N1) and `Countdown` (a local `impl Iterator`) left as they are
#   c2  the same with `Countdown`'s and `Proj`'s items under `#[cfg(not(creusot))]`, so that the
#       rest can translate and prove
# Outputs: $OUT/s1c/<v>.log (`cargo creusot`: translation then why3find), the spec module
# $OUT/s1c/__awp_spec.rs, the generator's refusals, and `<v> rc=<n>` lines in summary.txt.
# The agreement twins of S1(c) are not in this script (not written yet).
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$OUT/s1c"
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1
: > "$OUT/s1c/summary.txt"

# the generator, built from the tree with its lock (stable features only; the slot's default
# toolchain is the pinned nightly)
rm -rf "$WORK/rust-erase" && cp -R "$HERE/rust-erase" "$WORK/rust-erase" && chmod -R u+w "$WORK/rust-erase"
(cd "$WORK/rust-erase" && cargo build --release --locked) > "$OUT/s1c/build-rust-erase.log" 2>&1
ERASE=$WORK/rust-erase/target/release/awp-rust-erase

TYPES="Span Version Name Q WithOs Level Tagged Flag Maybe Proj"
gen() {  # gen <lib.rs>: the spec module text on stdout, refusals in $OUT/s1c/refusals.txt
  { printf '#[cfg(creusot)]\n#[allow(unused_imports, non_snake_case)]\nmod __awp_spec {\n    use super::*;\n\n'
    "$ERASE" deep-model "$1" $TYPES 2> "$OUT/s1c/refusals.txt" | sed 's/^/    /; s/^    $//' || true
    printf '}\n'; }
}
fixture() {  # fixture <dir>: a writable copy with the creusot-std dependency and the extern line
  rm -rf "$1"; cp -R "$HERE/fixture" "$1"; chmod -R u+w "$1"
  (cd "$1" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
  printf '\n#[allow(unused_extern_crates)]\nextern crate creusot_std;\n' >> "$1/src/lib.rs"
  cp "$HOME/.local/share/creusot/why3find.json" "$1/"   # the prove stage needs it (`cargo creusot init`'s file)
}
run() {
  v=$1; d=$2; rc=0
  (cd "$d" && cargo creusot) > "$OUT/s1c/$v.log" 2>&1 || rc=$?
  for f in "$d"/rustc-ice-*.txt; do [ -f "$f" ] && mv "$f" "$OUT/s1c/$v.$(basename "$f")"; done
  [ -d "$d/verif" ] && (cd "$d" && find verif -type f | sort) > "$OUT/s1c/$v.verif-files.txt"
  echo "$v rc=$rc" >> "$OUT/s1c/summary.txt"
}

C1=$WORK/s1c-c1; fixture "$C1"
gen "$HERE/fixture/src/lib.rs" > "$OUT/s1c/__awp_spec.rs"
cat "$OUT/s1c/__awp_spec.rs" >> "$C1/src/lib.rs"
run c1 "$C1"

C2=$WORK/s1c-c2; fixture "$C2"
# perl, not python: the slot's package list has no python3
perl -0pi -e 's/^(pub struct Countdown\(|impl Iterator for Countdown|pub trait HasA|#\[derive\(PartialEq\)\]\npub struct Proj)/#[cfg(not(creusot))]\n$1/mg' "$C2/src/lib.rs"
[ "$(grep -c '^#\[cfg(not(creusot))\]$' "$C2/src/lib.rs")" = 4 ] || { echo "c2: expected 4 cfg lines" >> "$OUT/s1c/summary.txt"; exit 1; }
cat "$OUT/s1c/__awp_spec.rs" >> "$C2/src/lib.rs"
run c2 "$C2"
cp "$C2/src/lib.rs" "$OUT/s1c/c2-lib.rs"
cat "$OUT/s1c/summary.txt"
