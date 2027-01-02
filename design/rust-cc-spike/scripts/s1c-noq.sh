#!/bin/sh
# S1(c), third variant (after s1c.sh's c2 met a Creusot ICE in the `__refines` of `Q<T>`'s derived
# PartialEq, `translation::traits::logic_refinement_term`, "Failed to normalize
# `<Q<T> as DeepModel>::DeepModelTy`" under a param env with `T: PartialEq` and no
# `T: DeepModel`): c3 is c2 with `Q` also under `#[cfg(not(creusot))]` and no generated model
# for it, so that the other shapes translate and prove.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$OUT/s1c"
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1
ERASE=$WORK/rust-erase/target/release/awp-rust-erase
[ -x "$ERASE" ] || { echo "run s1c.sh first (it builds awp-rust-erase)"; exit 1; }
D=$WORK/s1c-c3; rm -rf "$D"; cp -R "$HERE/fixture" "$D"; chmod -R u+w "$D"
(cd "$D" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
printf '\n#[allow(unused_extern_crates)]\nextern crate creusot_std;\n' >> "$D/src/lib.rs"
cp "$HOME/.local/share/creusot/why3find.json" "$D/"
perl -0pi -e 's/^(pub struct Countdown\(|impl Iterator for Countdown|pub trait HasA|#\[derive\(PartialEq\)\]\npub struct Proj|#\[derive\(PartialEq\)\]\npub enum Q<T>)/#[cfg(not(creusot))]\n$1/mg' "$D/src/lib.rs"
[ "$(grep -c '^#\[cfg(not(creusot))\]$' "$D/src/lib.rs")" = 5 ] || { echo "c3: expected 5 cfg lines"; exit 1; }
{ printf '#[cfg(creusot)]\n#[allow(unused_imports, non_snake_case)]\nmod __awp_spec {\n    use super::*;\n\n'
  "$ERASE" deep-model "$HERE/fixture/src/lib.rs" Span Version Name WithOs Level Tagged Flag Maybe | sed 's/^/    /; s/^    $//'
  printf '}\n'; } >> "$D/src/lib.rs"
cp "$D/src/lib.rs" "$OUT/s1c/c3-lib.rs"
rc=0; (cd "$D" && cargo creusot) > "$OUT/s1c/c3.log" 2>&1 || rc=$?
for f in "$D"/rustc-ice-*.txt; do [ -f "$f" ] && mv "$f" "$OUT/s1c/c3.$(basename "$f")"; done
[ -d "$D/verif" ] && (cd "$D" && find verif -type f -name '*.coma' | sort) > "$OUT/s1c/c3.verif-files.txt"
echo "c3 rc=$rc" >> "$OUT/s1c/summary.txt"
grep -E '^(Proved|Failed|Unproved|error)' "$OUT/s1c/c3.log" | head -40
