#!/bin/sh
# S1 of design/rust-cc.md §11.1: the three translation runs on sudo-rs
# (pristine + the Cargo.toml line; --dir=src/sudoers with the generated
# DeepModels and E1ms; the same on the patched SDK), and S1(b)/(c) on the
# fixture. Each run's full output goes to $OUT/s1/<run>.log; the error
# list by kind of item and by file is extracted by hand into
# ../../rust-cc-spike.md.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$OUT/s1"
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1
# each run's output, then any rustc ICE report it left in its tree (an ICE is a result of S1)
run() { name=$1; dir=$2; shift 2; (cd "$dir" && "$@") > "$OUT/s1/$name.log" 2>&1 || echo "rc=$?" >> "$OUT/s1/$name.log"
        for f in "$dir"/rustc-ice-*.txt; do [ -f "$f" ] && mv "$f" "$OUT/s1/$name.$(basename "$f")"; done; }
# (1) pristine package plus the one Cargo.toml line
rm -rf "$WORK/s1-pristine" && cp -a "$WORK/sudo-rs" "$WORK/s1-pristine"
(cd "$WORK/s1-pristine" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
run 1-pristine "$WORK/s1-pristine" cargo creusot
# (2)/(3) need the generated DeepModels and E1ms of §4.3, written by
# awp-rust-erase (PR 4 prototype): until it exists they are written by hand
# in $HERE/evidence/s1-annotated.patch and applied here.
if [ -f "$HERE/evidence/s1-annotated.patch" ]; then
  rm -rf "$WORK/s1-annot" && cp -a "$WORK/s1-pristine" "$WORK/s1-annot"
  git -C "$WORK/s1-annot" apply "$HERE/evidence/s1-annotated.patch"
  run 3-patched-dir "$WORK/s1-annot" cargo creusot
fi
# (b)/(c) the fixture
{ [ ! -d "$WORK/fixture" ] || chmod -R u+w "$WORK/fixture"; } && rm -rf "$WORK/fixture" && cp -R "$HERE/fixture" "$WORK/fixture" && chmod -R u+w "$WORK/fixture"   # the tree is read-only
(cd "$WORK/fixture" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
# Creusot v0.15.0 refuses a crate that does not use creusot_std ("The `creusot_std` crate is not
# loaded", first run 2026-12-31), and its prelude glob makes the std derives ambiguous (E0659, second
# run): one `extern crate` line beside the Cargo.toml line, recorded as a result of S1
printf '\n#[allow(unused_extern_crates)]\nextern crate creusot_std;\n' >> "$WORK/fixture/src/lib.rs"
run fixture "$WORK/fixture" cargo creusot
