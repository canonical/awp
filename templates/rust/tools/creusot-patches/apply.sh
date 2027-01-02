#!/usr/bin/env bash
# Apply awp's carried Creusot patches to a Creusot source tree at the pin
# d58c6ef13673db600733aa44a0baf1eb4af5b9e9, in the order of their numbers,
# then check that each one is really in the tree (--verify below); exit 1
# otherwise. The creusot SDK (sdks/creusot/sdkcraft.yaml) runs it on its
# checkout before building; see README.md for what each patch does.
# Usage: CREUSOT_SRC=<tree> ./apply.sh [--check | --verify]
#   --check  : apply them in order to a scratch copy of the files they touch,
#              and leave the tree as it is. Exit 1 if one would conflict.
#   --verify : check that the tree holds every patch: in a scratch copy, the
#              patches, last first, must each reverse exactly. Exit 1 if one
#              does not.
# Each patch is applied with `git apply`, which takes no fuzz: a patch that
# does not apply exactly is not applied (rebase it by hand).
#
# `git apply` is always run with the tree as the top of its world (git_apply
# below). Inside a git repository, `git apply` from a subdirectory SKIPS every
# path of a `diff --git` patch that is outside that subdirectory, and exits 0
# having changed nothing: a silent fail-open.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="${CREUSOT_SRC:-$HERE/../creusot-src}"
if [ ! -f "$SRC/creusot/Cargo.toml" ] || [ ! -d "$SRC/creusot-std/src" ]; then
    echo "ERROR: '$SRC' is not a Creusot source tree (no creusot/Cargo.toml, no creusot-std/src)"
    exit 2
fi
MODE=apply
case "${1:-}" in
    --check) MODE=check ;;
    --verify) MODE=verify ;;
    "") ;;
    *) echo "usage: $0 [--check | --verify]"; exit 2 ;;
esac

# git_apply DIR ARGS...: `git apply ARGS` with DIR as the top of the tree.
# GIT_CEILING_DIRECTORIES (the parent of DIR) stops git's search for an
# enclosing repository, so the patch paths are read from DIR; the GIT_*
# variables that name a repository are dropped for the same reason. A tree
# that is itself a repository (DIR/.git) is still one.
git_apply() {
    local dir
    dir="$(cd "$1" && pwd -P)"; shift
    ( cd "$dir" \
      && unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_NAMESPACE \
      && GIT_CEILING_DIRECTORIES="$(dirname "$dir")" git apply "$@" )
}

# copy_touched PATCH DEST: copy from the tree to DEST each file PATCH names
# that DEST does not hold yet.
copy_touched() {
    local f
    while IFS= read -r f; do
        if [ ! -e "$2/$f" ] && [ -e "$SRC/$f" ]; then
            mkdir -p "$2/$(dirname "$f")"
            cp -p "$SRC/$f" "$2/$f"
        fi
    done < <(sed -n -e 's|^+++ b/||p' -e 's|^--- a/||p' "$1" | sed 's/\t.*//' | sort -u)
}

shopt -s nullglob
PATCHES=("$HERE"/0*.patch)
[ "${#PATCHES[@]}" -gt 0 ] || { echo "ERROR: no 0*.patch in $HERE"; exit 2; }
if [ "$MODE" != apply ]; then
    scratch=$(mktemp -d)
    trap 'rm -rf "$scratch"' EXIT
fi

verify() {   # the tree holds every patch
    local i bad=0
    for p in "${PATCHES[@]}"; do copy_touched "$p" "$scratch"; done
    for (( i=${#PATCHES[@]}-1; i>=0; i-- )); do
        if git_apply "$scratch" --reverse "${PATCHES[$i]}"; then echo "   in the tree: $(basename "${PATCHES[$i]}")"
        else echo "   NOT IN THE TREE: $(basename "${PATCHES[$i]}")"; bad=1; fi
    done
    return "$bad"
}

if [ "$MODE" = verify ]; then
    if verify; then exit 0; fi
    echo "ERROR: '$SRC' does not hold the patch set (a patch was skipped or changed)"; exit 1
fi

rc=0
for p in "${PATCHES[@]}"; do
    echo "== $(basename "$p") =="
    if [ "$MODE" = check ]; then
        copy_touched "$p" "$scratch"
        if git_apply "$scratch" "$p"; then echo "   would apply CLEAN"
        else echo "   WOULD CONFLICT (rebase it by hand)"; rc=1; fi
    else
        if git_apply "$SRC" "$p"; then echo "   applied (git apply)"
        else echo "   FAILED: rebase it by hand"; exit 1; fi
    fi
done
if [ "$MODE" = check ]; then exit "$rc"; fi

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
echo "== check: every patch is in the tree =="
if ! verify; then
    echo "ERROR: a patch reported as applied is not in '$SRC'"; exit 1
fi
