#!/bin/sh
# S1 of design/rust-cc.md §11.1: the three translation runs on sudo-rs
# (pristine + the Cargo.toml line; --dir=src/sudoers with the generated
# DeepModels and E1ms; the same on the patched SDK), and S1(b)/(c) on the
# fixture. Each run's full output goes to $OUT/s1/<run>.log; the error
# list by kind of item and by file is extracted by hand into
# ../../rust-cc-spike.md. NOT RUN YET.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$OUT/s1"
. "$HOME/.cargo/env"
run() { name=$1; dir=$2; shift 2; (cd "$dir" && "$@") > "$OUT/s1/$name.log" 2>&1 || echo "rc=$?" >> "$OUT/s1/$name.log"; }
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
rm -rf "$WORK/fixture" && cp -a "$HERE/fixture" "$WORK/fixture"
(cd "$WORK/fixture" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
run fixture "$WORK/fixture" cargo creusot
