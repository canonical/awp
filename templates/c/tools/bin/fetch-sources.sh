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
#        bin/fetch-sources.sh --patch-tree DIR
#   applies frama-c-patches/ to DIR, an unpacked Frama-C 34.0 tree, checks
#   that every patch is in it and writes DIR/.awp-patches.sha256: the step
#   the download runs, alone (no network).
#
# Every `git apply` runs with the tree as the top of its world (GIT_CEILING_
# DIRECTORIES, see frama-c-patches/apply.sh): a generated project is a git
# repository, and `git apply` run inside it from framac-src.tmp/ skips every
# path of a `diff --git` patch and exits 0. The stamp is written only after
# a check that each patch is really in the tree.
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

# git_apply DIR ARGS...: `git apply ARGS` with DIR as the top of the tree,
# whatever repository encloses it (as in frama-c-patches/apply.sh).
git_apply() {
    local dir
    dir="$(cd "$1" && pwd -P)"; shift
    ( cd "$dir" \
      && unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_NAMESPACE \
      && GIT_CEILING_DIRECTORIES="$(dirname "$dir")" git apply "$@" )
}

C23="$P/cabs2cil-c23-auto/cabs2cil-c23-auto.patch"
MLW=plugins/wp/share/why3/frama_c_wp/cbits.mlw
COQ=plugins/wp/share/coqwp/Cbits.v

# patch_tree DIR: apply the patch set to DIR, check it is there, stamp DIR.
patch_tree() {
    local tree=$1 out
    rm -f "$tree/.awp-patches.sha256"
    # 0001, 0002, 0008-0017, 0019; apply.sh exits 1 unless each is in the tree.
    out=$(FRAMAC_SRC=$tree "$P"/apply.sh) || { printf '%s\n' "$out"; return 1; }
    printf '%s\n' "$out" | grep -e "^==" -e applied
    git_apply "$tree" "$(pwd -P)/$C23"
    # -F0: no fuzz, as for the git patches; -f: never ask, never assume reversed.
    patch -s -f -F0 "$tree/$MLW" < "$P/wp-cbits-bound-lemmas/cbits.mlw.patch"
    cat "$P/wp-cbits-bound-lemmas/Cbits.v.realization" >> "$tree/$COQ"
    find "$tree" -name '*.orig' -delete
    # The post-check: every patch is in the tree, or no stamp. The C23 patch
    # and the numbered ones reverse exactly (apply.sh --verify); so does the
    # cbits patch, every hunk of it, without fuzz; Cbits.v ends with the
    # realization.
    FRAMAC_SRC=$tree "$P"/apply.sh --verify "$(pwd -P)/$C23" >/dev/null \
        || { FRAMAC_SRC=$tree "$P"/apply.sh --verify "$(pwd -P)/$C23"; return 1; }
    patch -s -f -F0 -R --dry-run "$tree/$MLW" < "$P/wp-cbits-bound-lemmas/cbits.mlw.patch" >/dev/null \
        || { echo "ERROR: $MLW does not hold cbits.mlw.patch"; return 1; }
    local n; n=$(wc -l < "$P/wp-cbits-bound-lemmas/Cbits.v.realization")
    tail -n "$n" "$tree/$COQ" | cmp -s - "$P/wp-cbits-bound-lemmas/Cbits.v.realization" \
        || { echo "ERROR: $COQ does not end with Cbits.v.realization"; return 1; }
    # The soundness gate, tier 1 (wp-cbits-bound-lemmas/README.md, Admission): every axiom
    # of the patch is realised by one apply of a Zbits theorem or proved over Z; no stamp else.
    out=$(bash "$P/wp-cbits-bound-lemmas/coqwp-gate.sh" --tier1 "$tree/plugins/wp/share/coqwp" \
              "$P/wp-cbits-bound-lemmas") \
        || { printf '%s\n' "$out"; echo "ERROR: coqwp-gate.sh --tier1 refused the patched tree"; return 1; }
    printf '%s\n' "$out" | tail -1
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
    # Cloned and patched aside, moved into place only once checked: a
    # failed run leaves no macsl/ that the next run would keep.
    tmp=macsl.tmp
    rm -rf "$tmp"
    git clone -q "$MACSL_URL" "$tmp"
    git -C "$tmp" checkout -q "$MACSL_COMMIT"
    for mp in "$P"/macsl/0*.patch; do
        git_apply "$tmp" "$(pwd -P)/$mp"
    done
    # The post-check: each macsl patch is in the tree (macsl/ has one patch;
    # with more, they must touch distinct files for this check to hold).
    for mp in "$P"/macsl/0*.patch; do
        git_apply "$tmp" --check --reverse "$(pwd -P)/$mp" \
            || { echo "ERROR: $tmp/ does not hold $mp"; exit 1; }
    done
    mv "$tmp" macsl
    echo "macsl/ ready at ${MACSL_COMMIT:0:7} with frama-c-patches/macsl/ applied"
fi
