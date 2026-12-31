#!/bin/sh
# S1 run (3) of design/rust-cc.md §11.1, on the new pin (d58c6ef13 + P1 + P2): sudo-rs scoped to
# `--dir=src/sudoers`, with
#  - the generated `DeepModel`s (§4.3 *A `DeepModel` for fields*) of the types `init` lists, in a
#    spec file per module (E5: `mod __awp_spec;` as the module's last item; the spec file is
#    `#![cfg(creusot)]`, `use super::*;` and `awp-rust-erase deep-model`'s output);
#  - an E1m (`#[::creusot_std::macros::trusted]`, Q15) on every top-level `mod` outside the
#    scope that is not a macro module: common, cutils, defaults, exec, log, pam, system, su,
#    sudo, visudo (`sudoers` is the scope; `macros` and `gettext` hold `macro_rules!` only).
# The error list of this run is S1's list (by kind of item and by file) and the input of X1a
# and X1b. Outputs: $OUT/s1-run3/{annotated.diff,run3.log}, summary.txt.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$OUT/s1-run3"
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1
: > "$OUT/s1-run3/summary.txt"
ERASE=$WORK/rust-erase/target/release/awp-rust-erase
[ -x "$ERASE" ] || { echo "run s1c.sh first (it builds awp-rust-erase)" >> "$OUT/s1-run3/summary.txt"; exit 1; }
D=$WORK/s1-run3; rm -rf "$D"; cp -a "$WORK/sudo-rs" "$D"; rm -rf "$D/target"
git -C "$D" checkout -q -- . && git -C "$D" clean -fdq
(cd "$D" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")

spec() {  # spec <file.rs> <Type>...: E5 in the file, its spec file beside it
  f=$1; shift
  dir=${f%.rs}; mkdir -p "$D/$dir"
  { printf '#![cfg(creusot)]\n#![allow(unused_imports)]\nuse super::*;\n\n'
    "$ERASE" deep-model "$D/$f" "$@"; } > "$D/$dir/__awp_spec.rs" 2>> "$OUT/s1-run3/refusals.txt"
  printf '\nmod __awp_spec;\n' >> "$D/$f"
}
spec src/sudoers/basic_parser.rs Span
spec src/sudoers/ast.rs Authenticate EnvironmentControl ExecControl Tag Qualified
spec src/sudoers/tokens.rs ChDir Args
spec src/common/path.rs SudoPath

for m in common cutils defaults exec log pam system su sudo visudo; do
  perl -0pi -e "s/^(pub\\(crate\\) mod $m;|mod $m;)\$/#[::creusot_std::macros::trusted]\\n\$1/m" "$D/src/lib.rs"
done
echo "e1m-lines=$(grep -c '^#\[::creusot_std::macros::trusted\]$' "$D/src/lib.rs")" >> "$OUT/s1-run3/summary.txt"
git -C "$D" add -A -N . && git -C "$D" diff -- src > "$OUT/s1-run3/annotated.diff"

rc=0; (cd "$D" && cargo creusot --only coma) > "$OUT/s1-run3/run3.log" 2>&1 || rc=$?
for f in "$D"/rustc-ice-*.txt; do [ -f "$f" ] && mv "$f" "$OUT/s1-run3/run3.$(basename "$f")"; done
[ -d "$D/verif" ] && (cd "$D" && find verif -type f -name '*.coma' | sort) > "$OUT/s1-run3/coma-files.txt"
echo "run3 rc=$rc errors=$(grep -c '^error' "$OUT/s1-run3/run3.log" || true)" >> "$OUT/s1-run3/summary.txt"
cat "$OUT/s1-run3/summary.txt"
