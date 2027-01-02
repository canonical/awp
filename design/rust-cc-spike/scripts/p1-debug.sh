#!/bin/sh
# Diagnosis, not a check: on the new pin, S1(c) c2 reports `T: DeepModel` not satisfied for
# `Q<T>`'s derived PartialEq, which P1 exists to supply. This builds a second creusot-rustc
# (d58c6ef13 + P1 + P2 + options/p1-debug.patch, which only prints what P1 computes) in a side
# worktree and runs the minimal `Q<T>` crate with it. The installed SDK is not changed.
# Outputs: $OUT/p1-debug/{build.log,q.log}.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
PIN=d58c6ef13673db600733aa44a0baf1eb4af5b9e9
mkdir -p "$OUT/p1-debug"
. "$HOME/.cargo/env"
WT=$WORK/creusot-p1dbg
git -C "$WORK/creusot" worktree remove --force "$WT" 2>/dev/null || rm -rf "$WT"
git -C "$WORK/creusot" worktree prune
git -C "$WORK/creusot" worktree add --detach "$WT" "$PIN" > "$OUT/p1-debug/build.log" 2>&1
git -C "$WT" apply "$HERE"/patches/0001-*.patch "$HERE"/patches/0002-*.patch
git -C "$WT" apply "$HERE"/options/p1-debug.patch
(cd "$WT" && cargo build --release -p creusot-rustc) >> "$OUT/p1-debug/build.log" 2>&1
Q=$WORK/p1-debug/q; rm -rf "$Q"; mkdir -p "$Q/src"
printf '[package]\nname = "p1q"\nversion = "0.0.0"\nedition = "2024"\n' > "$Q/Cargo.toml"
cat > "$Q/src/lib.rs" <<'EOF'
#![allow(unused)]
extern crate creusot_std;

#[derive(PartialEq)]
pub enum Q<T> {
    A(T),
    B(T),
}

#[cfg(creusot)]
mod __awp_spec {
    use super::*;
    impl<T: ::creusot_std::model::DeepModel> ::creusot_std::model::DeepModel for Q<T> {
        type DeepModelTy = (::creusot_std::logic::Int, (::core::option::Option<<T as ::creusot_std::model::DeepModel>::DeepModelTy>, ::core::option::Option<<T as ::creusot_std::model::DeepModel>::DeepModelTy>));

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            match self {
                Self::A(f0) => (0, (::core::option::Option::Some(f0.deep_model()), ::core::option::Option::None)),
                Self::B(f0) => (1, (::core::option::Option::None, ::core::option::Option::Some(f0.deep_model()))),
            }
        }
    }
}
EOF
(cd "$Q" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
rc=0; (cd "$Q" && cargo creusot --only coma --creusot-rustc "$WT/target/release/creusot-rustc") > "$OUT/p1-debug/q.log" 2>&1 || rc=$?
echo "q rc=$rc" > "$OUT/p1-debug/summary.txt"
grep -a 'awp-p1-debug' "$OUT/p1-debug/q.log" | head -40
