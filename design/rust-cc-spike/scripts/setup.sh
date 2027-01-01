#!/bin/sh
# rust-cc spike: provision Creusot at the pin d58c6ef13 (2026-12-18, master) with the carried
# patches P1/P2 on an x86-64 Ubuntu host (design/rust-cc.md §11.1, §5.5, §5.6).
# Writes $OUT/setup.log and $OUT/versions.txt. Runs in a spike slot (sl-awp-test Q63).
set -eu
[ "$(uname -m)" = x86_64 ] || { echo "refused: the spike runs on x86-64" >&2; exit 64; }
HERE=$(cd "$(dirname "$0")/.." && pwd)
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
CREUSOT_PIN=d58c6ef13673db600733aa44a0baf1eb4af5b9e9   # the person's decision of 2026-12-31: the first commit with the fix of S1's ICE (was v0.15.0 fd4d85b2c)
SUDO_RS_PIN=e4cfa9cf7b71e287dd5046633c0f5276072d147d
mkdir -p "$WORK" "$OUT"
exec > "$OUT/setup.log" 2>&1
# The packages come from the spike slot's `spike-packages` (sl-awp-test Q63): no sudo here.
for p in build-essential git curl pkg-config libgmp-dev libpam0g-dev opam zlib1g-dev autoconf libcairo2-dev libexpat1-dev libgtk-3-dev libgtksourceview-3.0-dev; do
  dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q ' installed$' || { echo "missing package $p (run spike-packages)"; exit 65; }
done
command -v rustup >/dev/null || curl --proto '=https' -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal
. "$HOME/.cargo/env"
cd "$WORK"
[ -d creusot ] || git clone https://github.com/creusot-rs/creusot.git
git -C creusot fetch -q origin && git -C creusot reset -q --hard "$CREUSOT_PIN" && git -C creusot clean -fdq   # a rerun starts from the pin
# the carried patches, in order and one at a time (P8 builds on lines of P1 and P7): P1-P6, the
# stage-1 patches P7 and P8, P14 (trusted constants, the person's decision of 2026-12-31) and P15
# (the str iterators, creusot-str-iterator-spec-3.md) and patch P16 (a trusted static is an opaque
# constant, creusot-logging-spec-4.md)
for p in "$HERE"/patches/000[1-8]-*.patch "$HERE"/patches/0014-*.patch "$HERE"/patches/0015-*.patch "$HERE"/patches/0016-*.patch; do
  git -C creusot apply --check "$p"
  git -C creusot apply "$p"
  echo "applied $(basename "$p") sha256=$(sha256sum "$p" | cut -d' ' -f1)"
done
[ -d sudo-rs ] || git clone https://github.com/trifectatechfoundation/sudo-rs.git
git -C sudo-rs reset -q --hard "$SUDO_RS_PIN"
opam init -y --bare --disable-sandboxing || true
cd creusot && ./INSTALL     # installs the nightly of rust-toolchain, why3, why3find, provers
sh "$HERE/scripts/versions.sh"
