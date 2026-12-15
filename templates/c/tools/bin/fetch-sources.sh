#!/usr/bin/env bash
# Fetches the two source trees the C skills need that are too large to ship
# in this directory, and puts them where the skills expect them:
#
#   framac-src/  Frama-C 34.0 source (the release archive of frama-c.com,
#                checksum verified), with
#                frama-c-patches/ applied, and the digest of that patch set in
#                framac-src/.awp-patches.sha256 (the stamp the install step
#                copies for bin/framac-identity.sh). frama-c-launch builds and
#                installs it.
#   macsl/       the macsl Frama-C plugin, pinned to the commit below, with
#                frama-c-patches/macsl/ applied (its port to Frama-C 34.0: macsl has
#                no branch for 34.0 yet; decision D7 of design/frama-c-34-plan.md).
#
# Usage: bin/fetch-sources.sh      (needs curl, sha256sum, tar, git, patch, network)
# An existing framac-src/ or macsl/ is left as it is.
#
# In a workshop with the frama-c-sdk SDK, FRAMA_C_SDK_SRC names the same
# patched tree, read-only in the SDK: framac-src is then a symbolic link to
# it instead of a download (the SDK's build applied the same patches with
# this script). macsl/ is still cloned: the SDK ships only the built plugin
# (FRAMA_C_SDK_MACSL), and the skills that read macsl's sources want the tree.
set -euo pipefail
cd "$(dirname "$0")/.."   # the project root (this script is in bin/)

FRAMAC_VERSION=34.0
# The release archive of Frama-C 34.0. The checksum is OURS (decision D1 of
# design/frama-c-34-plan.md, 2026-12-15): two independent downloads of the
# archive gave it, and opam-repository had no frama-c.34.0 package yet.
# When opam publishes frama-c.34.0, compare its url { checksum } with this
# value; if they differ, stop and find out why.
FRAMAC_URL=https://www.frama-c.com/download/frama-c-34.0-Selenium.tar.gz
FRAMAC_SHA256=173af10e7f42f3a614b606c8a1c239cc47b769ce15041b25f606a2b8769c0617
MACSL_URL=https://github.com/canonical/macsl.git
MACSL_COMMIT=b7a472e2b6b944ffb2f70e66802ad5e162d74605
P=frama-c-patches

if [ -d framac-src ]; then
    echo "framac-src/ exists, kept"
elif [ -n "${FRAMA_C_SDK_SRC:-}" ] && [ -d "$FRAMA_C_SDK_SRC" ]; then
    ln -s "$FRAMA_C_SDK_SRC" framac-src
    echo "framac-src -> $FRAMA_C_SDK_SRC (the frama-c-sdk SDK's patched sources)"
else
    tmp=framac-src.tmp
    rm -rf "$tmp" "$tmp.tar.gz"
    curl -fsSL -o "$tmp.tar.gz" "$FRAMAC_URL"
    echo "$FRAMAC_SHA256  $tmp.tar.gz" | sha256sum -c --quiet
    mkdir "$tmp"
    tar -C "$tmp" --strip-components=1 -xzf "$tmp.tar.gz"
    rm "$tmp.tar.gz"
    FRAMAC_SRC=$tmp "$P"/apply.sh | grep -e "^==" -e applied   # 0001, 0002, 0008-0015
    (cd "$tmp" && git apply "../$P/cabs2cil-c23-auto/cabs2cil-c23-auto.patch")
    patch -s "$tmp/plugins/wp/share/why3/frama_c_wp/cbits.mlw" \
        < "$P/wp-cbits-bound-lemmas/cbits.mlw.patch"
    cat "$P/wp-cbits-bound-lemmas/Cbits.v.realization" \
        >> "$tmp/plugins/wp/share/coqwp/Cbits.v"
    find "$tmp" -name '*.orig' -delete
    grep -q land_le_l "$tmp/plugins/wp/share/why3/frama_c_wp/cbits.mlw"
    # The identity of the patch set just applied (bin/framac-identity.sh):
    # exactly the files applied above, in a fixed order. Each recipe that
    # installs Frama-C from this tree copies the stamp to
    # $(frama-c -print-share-path)/awp-patches.sha256.
    (cd "$P" && export LC_ALL=C && sha256sum apply.sh 0*.patch \
        cabs2cil-c23-auto/cabs2cil-c23-auto.patch \
        wp-cbits-bound-lemmas/cbits.mlw.patch \
        wp-cbits-bound-lemmas/Cbits.v.realization) | sha256sum | cut -d' ' -f1 \
        > "$tmp/.awp-patches.sha256"
    mv "$tmp" framac-src
    echo "framac-src/ ready: Frama-C $FRAMAC_VERSION with $P/ applied"
fi

if [ -d macsl ]; then
    echo "macsl/ exists, kept"
else
    git clone -q "$MACSL_URL" macsl
    git -C macsl checkout -q "$MACSL_COMMIT"
    for mp in frama-c-patches/macsl/0*.patch; do
        git -C macsl apply "../$mp"
    done
    echo "macsl/ ready at ${MACSL_COMMIT:0:7} with frama-c-patches/macsl/ applied"
fi
