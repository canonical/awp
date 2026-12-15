#!/usr/bin/env bash
# Fetches the two source trees the C skills need that are too large to ship
# in this directory, and puts them where the skills expect them:
#
#   framac-src/  Frama-C 32.1 source (the release archive that opam's
#                frama-c.32.1 package uses, checksum verified), with
#                frama-c-patches/ applied, and the digest of that patch set in
#                framac-src/.awp-patches.sha256 (the stamp the install step
#                copies for bin/framac-identity.sh). frama-c-launch builds and
#                installs it.
#   macsl/       the macsl Frama-C plugin, pinned to the commit below.
#
# Usage: bin/fetch-sources.sh      (needs curl, sha256sum, tar, git, patch, network)
# An existing framac-src/ or macsl/ is left as it is.
#        bin/fetch-sources.sh --patch-tree DIR
#   applies frama-c-patches/ to DIR, an unpacked Frama-C 32.1 tree, checks
#   that every patch is in it and writes DIR/.awp-patches.sha256: the step
#   the download runs, alone (no network).
#
# frama-c-patches/apply.sh runs `git apply` with the tree as the top of its
# world (GIT_CEILING_DIRECTORIES): a generated project is a git repository,
# and `git apply` run inside it from framac-src.tmp/ skips every path of a
# `diff --git` patch and exits 0. The stamp is written only after a check
# that each patch is really in the tree.
#
# In a workshop with the frama-c-sdk SDK, FRAMA_C_SDK_SRC names the same
# patched tree, read-only in the SDK: framac-src is then a symbolic link to
# it instead of a download (the SDK's build applied the same patches with
# this script). macsl/ is still cloned: the SDK ships only the built plugin
# (FRAMA_C_SDK_MACSL), and the skills that read macsl's sources want the tree.
set -euo pipefail
cd "$(dirname "$0")/.."   # the project root (this script is in bin/)

FRAMAC_VERSION=32.1
# url { src checksum } of opam's frama-c.32.1 package
FRAMAC_URL=https://www.frama-c.com/download/frama-c-32.1-Germanium.tar.gz
FRAMAC_SHA256=dd5d6e89df5dde6a40b38bead302d0a5b9860b1c3b65bcd85360a778087c13e2
MACSL_URL=https://github.com/canonical/macsl.git
MACSL_COMMIT=b7a472e2b6b944ffb2f70e66802ad5e162d74605
P=frama-c-patches

C23="$P/cabs2cil-c23-auto/cabs2cil-c23-auto.patch"
MLW=src/plugins/wp/share/why3/frama_c_wp/cbits.mlw
COQ=src/plugins/wp/share/coqwp/Cbits.v

# patch_tree DIR: apply the patch set to DIR, check it is there, stamp DIR.
patch_tree() {
    local tree=$1 out n c23
    c23="$(pwd -P)/$C23"
    rm -f "$tree/.awp-patches.sha256"
    # 0001, 0002, 0008-0015; apply.sh exits 1 unless each is in the tree
    # (apply.sh --verify, run before the C23 patch changes cabs2cil.ml).
    out=$(FRAMAC_SRC=$tree "$P"/apply.sh) || { printf '%s\n' "$out"; return 1; }
    printf '%s\n' "$out" | grep -e "^==" -e applied
    (cd "$tree" && patch -s -p0 < "$c23")
    patch -s "$tree/$MLW" < "$P/wp-cbits-bound-lemmas/cbits.mlw.patch"
    cat "$P/wp-cbits-bound-lemmas/Cbits.v.realization" >> "$tree/$COQ"
    find "$tree" -name '*.orig' -delete
    # The post-check: every patch is in the tree, or no stamp. The C23 patch
    # reverses (it is the last change of its file), the cbits patch declares
    # land_le_l, Cbits.v ends with the realization.
    (cd "$tree" && patch -s -R -N --dry-run -p0 < "$c23" >/dev/null) \
        || { echo "ERROR: $C23 is not in $tree"; return 1; }
    grep -q land_le_l "$tree/$MLW" \
        || { echo "ERROR: $MLW has no land_le_l: cbits.mlw.patch is not applied"; return 1; }
    n=$(wc -l < "$P/wp-cbits-bound-lemmas/Cbits.v.realization")
    tail -n "$n" "$tree/$COQ" | cmp -s - "$P/wp-cbits-bound-lemmas/Cbits.v.realization" \
        || { echo "ERROR: $COQ does not end with Cbits.v.realization"; return 1; }
    # The identity of the patch set just applied (bin/framac-identity.sh):
    # exactly the files applied above, in a fixed order. Each recipe that
    # installs Frama-C from this tree copies the stamp to
    # $(frama-c -print-share-path)/awp-patches.sha256.
    (cd "$P" && export LC_ALL=C && sha256sum apply.sh 0*.patch \
        cabs2cil-c23-auto/cabs2cil-c23-auto.patch \
        wp-cbits-bound-lemmas/cbits.mlw.patch \
        wp-cbits-bound-lemmas/Cbits.v.realization) | sha256sum | cut -d' ' -f1 \
        > "$tree/.awp-patches.sha256"
}

if [ "${1:-}" = --patch-tree ]; then
    [ -n "${2:-}" ] && [ -d "$2" ] || { echo "usage: $0 --patch-tree DIR"; exit 2; }
    patch_tree "$2"
    echo "$2: Frama-C $FRAMAC_VERSION with $P/ applied, stamp written"
    exit 0
fi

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
    patch_tree "$tmp"
    mv "$tmp" framac-src
    echo "framac-src/ ready: Frama-C $FRAMAC_VERSION with $P/ applied"
fi

if [ -d macsl ]; then
    echo "macsl/ exists, kept"
else
    git clone -q "$MACSL_URL" macsl
    git -C macsl checkout -q "$MACSL_COMMIT"
    echo "macsl/ ready at ${MACSL_COMMIT:0:7}"
fi
