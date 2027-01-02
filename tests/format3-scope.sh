#!/usr/bin/env bash
# format3-scope.sh — the base templates a depth-format-3 change may touch.
#
#   tests/format3-scope.sh BASE_REF
#
# Depth format 3 lives in templates/depth3/ and in the format-3 module the
# four shared scripts load (templates/depth3/common/tools/bin/cc_f3*.py). A
# change of format 3 is one that touches templates/depth3/, whatever its
# branch is called: the CI job `format3-scope` runs this on every pull
# request. Such a change touches no other file under templates/ than the
# four shared scripts, whose only allowed change is hook lines
# (tests/test_depth3.py test_hooks). A change that touches nothing under
# templates/depth3/ (a change of format 2, which says "changes format-2
# code" in its title when it changes the four scripts) passes at once. Run
# from the repository root.
set -euo pipefail

[ $# -eq 1 ] || { echo "usage: tests/format3-scope.sh BASE_REF" >&2; exit 2; }
base=$(git merge-base "$1" HEAD) || { echo "format3-scope: no merge base with $1" >&2; exit 2; }
if [ -z "$(git diff --name-only "$base" HEAD -- templates/depth3)" ]; then
    echo "format3-scope: OK (no change under templates/depth3/: not a change of format 3)"
    exit 0
fi
allowed='^templates/common/tools/bin/(cc-lint|cc-actor|cc-model-check|cc-approve)\.sh$'
outside=$(git diff --name-only "$base" HEAD -- templates/ ':(exclude)templates/depth3' | grep -Ev "$allowed" || true)
if [ -n "$outside" ]; then
    echo "format3-scope: this format-3 change touches base templates outside templates/depth3/:" >&2
    printf '%s\n' "$outside" | sed 's/^/  /' >&2
    echo "format3-scope: put the format-3 text in templates/depth3/ (a fork .f3.md, or a new file)," >&2
    echo "format3-scope: or make the base change its own pull request, titled \"changes format-2 code\"" >&2
    exit 1
fi
echo "format3-scope: OK (no base template outside templates/depth3/ but the four scripts)"
