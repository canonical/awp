#!/bin/sh
# The first SDK's tree (creusot-sdk-plan.md R2, the person's answer to Q-A of 2027-01-01): Creusot
# at the pin d58c6ef13 with the nine files P1-P7, P14 and patch P15, in name order, WITHOUT P8;
# then ./INSTALL as the spike's setup.sh does. Run under sdk9-env.sh (its own HOME and $WORK).
#   setup-sdk9.sh [<patch P15 file> [<sudo-rs commit>]]
# The P15 file defaults to patches/0015-*.patch; the sudo-rs commit to the spike's e4cfa9cf (v0.2.15);
# §7 step 7 passes the bench's 86f38748. Writes $OUT/setup.log, $OUT/applied.txt (name, sha256),
# $OUT/tree-status.txt (`git status --porcelain` after the patches) and $OUT/versions.txt.
set -eu
[ "$(uname -m)" = x86_64 ] || { echo "refused: the spike runs on x86-64" >&2; exit 64; }
HERE=$(cd "$(dirname "$0")/.." && pwd)
P15=${1:-$(ls "$HERE"/patches/0015-*.patch)}
CREUSOT_PIN=d58c6ef13673db600733aa44a0baf1eb4af5b9e9
SUDO_RS_PIN=${2:-e4cfa9cf7b71e287dd5046633c0f5276072d147d}
mkdir -p "$WORK" "$OUT"
exec > "$OUT/setup.log" 2>&1
for p in build-essential git curl pkg-config libgmp-dev libpam0g-dev opam zlib1g-dev autoconf libcairo2-dev libexpat1-dev libgtk-3-dev libgtksourceview-3.0-dev; do
  dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q ' installed$' || { echo "missing package $p (run spike-packages)"; exit 65; }
done
. "$HOME/.cargo/env"
echo "HOME=$HOME WORK=$WORK OUT=$OUT CARGO_HOME=$CARGO_HOME RUSTUP_HOME=$RUSTUP_HOME"
echo "cargo-creusot on PATH before INSTALL: $(command -v cargo-creusot || echo none)"
cd "$WORK"
[ -d creusot ] || git clone -q https://github.com/creusot-rs/creusot.git
git -C creusot fetch -q origin && git -C creusot reset -q --hard "$CREUSOT_PIN" && git -C creusot clean -fdq   # a rerun starts from the pin
: > "$OUT/applied.txt"
# P1 from $SDK9_P1 when set (a reworked file, applied in its place), else patches/0001-*.patch
P1=${SDK9_P1:-$(ls "$HERE"/patches/0001-*.patch)}
for p in "$P1" "$HERE"/patches/000[2-7]-*.patch "$HERE"/patches/0014-*.patch "$P15"; do
  git -C creusot apply --check "$p"
  git -C creusot apply "$p"
  echo "applied $(basename "$p") sha256=$(sha256sum "$p" | cut -d' ' -f1)" | tee -a "$OUT/applied.txt"
done
[ "$(wc -l < "$OUT/applied.txt")" = 9 ] || { echo "expected nine files"; exit 66; }
git -C creusot status --porcelain > "$OUT/tree-status.txt"
[ -d sudo-rs ] || git clone -q https://github.com/trifectatechfoundation/sudo-rs.git
git -C sudo-rs fetch -q origin || true
git -C sudo-rs reset -q --hard "$SUDO_RS_PIN"
echo "sudo-rs HEAD $(git -C sudo-rs rev-parse HEAD)"
opam init -y --bare --disable-sandboxing || true
cd creusot && ./INSTALL     # the nightly of rust-toolchain, why3, why3find, the provers, into this HOME
echo "cargo-creusot after INSTALL: $(command -v cargo-creusot)"
sh "$HERE/scripts/sdk9-versions.sh"
