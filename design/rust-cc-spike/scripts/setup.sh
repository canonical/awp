#!/bin/sh
# rust-cc spike: provision Creusot v0.15.0 (fd4d85b2c) with the carried
# patches P1/P2 on an x86-64 Ubuntu host (design/rust-cc.md §11.1, §5.5, §5.6).
# Writes $OUT/setup.log and $OUT/versions.txt. NOT RUN YET (see ../../rust-cc-spike.md).
set -eu
[ "$(uname -m)" = x86_64 ] || { echo "refused: the spike runs on x86-64" >&2; exit 64; }
HERE=$(cd "$(dirname "$0")/.." && pwd)
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
CREUSOT_PIN=fd4d85b2c237ef93147e99f6a0c04acfc89a6a17
SUDO_RS_PIN=e4cfa9cf7b71e287dd5046633c0f5276072d147d
mkdir -p "$WORK" "$OUT"
exec > "$OUT/setup.log" 2>&1
sudo apt-get install -y build-essential git curl pkg-config libgmp-dev libpam0g-dev opam zlib1g-dev
command -v rustup >/dev/null || curl --proto '=https' -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal
. "$HOME/.cargo/env"
cd "$WORK"
[ -d creusot ] || git clone https://github.com/creusot-rs/creusot.git
git -C creusot checkout -q "$CREUSOT_PIN"
git -C creusot apply --check "$HERE"/patches/0001-*.patch "$HERE"/patches/0002-*.patch
git -C creusot apply "$HERE"/patches/0001-*.patch "$HERE"/patches/0002-*.patch
[ -d sudo-rs ] || git clone https://github.com/trifectatechfoundation/sudo-rs.git
git -C sudo-rs checkout -q "$SUDO_RS_PIN"
opam init -y --bare --disable-sandboxing || true
cd creusot && ./INSTALL     # installs the nightly of rust-toolchain, why3, why3find, provers
{
  echo "creusot $CREUSOT_PIN+awp.2"
  sha256sum "$HERE"/patches/*.patch
  cargo creusot --version
  rustup show active-toolchain
  why3 --version
  echo "sudo-rs $SUDO_RS_PIN"
} > "$OUT/versions.txt"
