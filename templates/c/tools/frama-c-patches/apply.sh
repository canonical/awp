#!/usr/bin/env bash
# Apply the out-of-tree Frama-C patches to a framac-src checkout of
# Frama-C 34.0 (Selenium), in the order of their numbers.
# Usage: [FRAMAC_SRC=../framac-src] ./apply.sh [--check]
#   --check : apply them in order to a scratch copy of the files they touch,
#             and leave the tree as it is. A patch that builds on an earlier
#             one (0013 on 0008, 0015 on 0013) is checked on top of it, as
#             the real run applies it.
# Each patch is applied with `git apply`, which takes no fuzz: a patch that
# does not apply exactly is not applied (port it by hand, see its header).
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="${FRAMAC_SRC:-$HERE/../framac-src}"
if [ ! -d "$SRC/plugins/wp/src" ]; then
    if [ -d "$SRC/src/plugins/wp" ]; then
        echo "ERROR: '$SRC' is a Frama-C source tree of the layout before 34.0 (src/plugins/wp): these patches are for Frama-C 34.0"
    else
        echo "ERROR: '$SRC' is not a Frama-C 34.0 source tree (no plugins/wp/src)"
    fi
    exit 2
fi
DRY=0; [ "${1:-}" = "--check" ] && DRY=1

shopt -s nullglob
if [ "$DRY" = 1 ]; then
    scratch=$(mktemp -d)
    trap 'rm -rf "$scratch"' EXIT
fi
for p in "$HERE"/0*.patch; do
    echo "== $(basename "$p") =="
    if [ "$DRY" = 1 ]; then
        # Copy each file the patch names from the tree, unless an earlier
        # patch already put it in the scratch copy.
        while IFS= read -r f; do
            if [ ! -e "$scratch/$f" ] && [ -e "$SRC/$f" ]; then
                mkdir -p "$scratch/$(dirname "$f")"
                cp -p "$SRC/$f" "$scratch/$f"
            fi
        done < <(sed -n 's|^+++ b/||p' "$p" | sed 's/\t.*//')
        if ( cd "$scratch" && git apply "$p" ); then echo "   would apply CLEAN"
        else echo "   WOULD CONFLICT (port by hand)"; fi
    else
        if ( cd "$SRC" && git apply "$p" ); then echo "   applied (git apply)"
        else echo "   FAILED: port the hunk by hand (see the patch header)"; exit 1; fi
    fi
done
echo
echo "Now rebuild (WP is a dynamic plugin -> dune build @install is required):"
echo "  cd '$SRC' && eval \$(opam env --switch=framac-coq8 --set-switch) && dune build @install"
