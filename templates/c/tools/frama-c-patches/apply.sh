#!/usr/bin/env bash
# Apply the out-of-tree Frama-C patches to a framac-src checkout, in the
# order of their numbers, then check that each one is really in the tree
# (--verify below); exit 1 otherwise.
# Usage: [FRAMAC_SRC=../framac-src] ./apply.sh [--check | --verify]
#   --check  : apply them in order to a scratch copy of the files they touch,
#              and leave the tree as it is. A patch that builds on an earlier
#              one (0013 on 0008, 0015 on 0013) is checked on top of it, as
#              the real run applies it. Exit 1 if one would conflict.
#   --verify : check that the tree holds every numbered patch: in a scratch
#              copy of the files they touch, the patches, last first, must
#              each reverse exactly. Exit 1 if one does not. Run it before
#              any later change to those files (the C23 patch).
# Each patch is applied with `git apply`, or with `patch -p1` when `git apply`
# refuses it; a patch that `patch` applies with fuzz may then fail --verify
# (port it by hand, see its header).
#
# `git apply` is always run with the tree as the top of its world (git_apply
# below). Inside a git repository -- a generated project is one, and the
# tree is its framac-src.tmp/ -- `git apply` from a subdirectory SKIPS every
# path of a `diff --git` patch that is outside that subdirectory, and exits 0
# having changed nothing: a silent fail-open.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="${FRAMAC_SRC:-$HERE/../framac-src}"
[ -d "$SRC/src/plugins/wp" ] || { echo "ERROR: '$SRC' is not a Frama-C source tree (no src/plugins/wp)"; exit 2; }
MODE=apply
case "${1:-}" in
    --check) MODE=check ;;
    --verify) MODE=verify ;;
    "") ;;
    *) echo "usage: $0 [--check | --verify]"; exit 2 ;;
esac

# git_apply DIR ARGS...: `git apply ARGS` with DIR as the top of the tree.
# GIT_CEILING_DIRECTORIES (the parent of DIR) stops git's search for an
# enclosing repository, so the patch paths are read from DIR, as GNU patch
# would; the GIT_* variables that name a repository are dropped for the same
# reason. A tree that is itself a repository (DIR/.git) is still one.
# (`git apply --directory` would need DIR's path inside the enclosing
# repository, and `--unsafe-paths` does not stop the skip.)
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

verify() {   # verify: the tree holds the numbered patches
    local p i bad=0 rev=()
    for (( i=${#PATCHES[@]}-1; i>=0; i-- )); do rev+=("${PATCHES[$i]}"); done
    for p in "${rev[@]}"; do copy_touched "$p" "$scratch"; done
    for p in "${rev[@]}"; do
        if git_apply "$scratch" --reverse "$p"; then echo "   in the tree: $(basename "$p")"
        else echo "   NOT IN THE TREE: $(basename "$p")"; bad=1; fi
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
        else echo "   WOULD CONFLICT (port by hand)"; rc=1; fi
    else
        if git_apply "$SRC" "$p" 2>/dev/null; then echo "   applied (git apply)"
        elif ( cd "$SRC" && patch -p1 < "$p" ); then echo "   applied (patch -p1)"
        else echo "   FAILED — port the hunk by hand (see patch header)"; exit 1; fi
    fi
done
if [ "$MODE" = check ]; then exit "$rc"; fi

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
echo "== check: every patch is in the tree =="
if ! verify; then
    echo "ERROR: a patch reported as applied is not in '$SRC'"; exit 1
fi
echo
echo "Now rebuild (WP is a dynamic plugin -> dune build @install is required):"
echo "  cd '$SRC' && eval \$(opam env --switch=framac-coq8 --set-switch) && dune build @install"
