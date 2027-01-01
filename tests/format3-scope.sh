#!/usr/bin/env bash
# format3-scope.sh — the base templates a depth-format-3 change may touch.
#
#   tests/format3-scope.sh BASE_REF
#
# Depth format 3 lives in templates/depth3/ and in the format-3 module the
# four shared scripts load (templates/depth3/common/tools/bin/cc_f3*.py). A
# change of format 3 (a branch named feat/depth-format-3-*; the CI job
# `format3-scope` runs this on such a pull request) touches no other file
# under templates/ than the four shared scripts, whose only allowed change
# is hook lines (tests/test_depth3.py test_hooks). This lists the files under
# templates/ that the branch changes since its merge base with BASE_REF,
# templates/depth3/ and the four scripts excepted, and exits 1 when there is
# one. A change of format 2 is another branch, with "changes format-2 code"
# in its title, and is not checked here. Run from the repository root.
set -euo pipefail

[ $# -eq 1 ] || { echo "usage: tests/format3-scope.sh BASE_REF" >&2; exit 2; }
base=$(git merge-base "$1" HEAD) || { echo "format3-scope: no merge base with $1" >&2; exit 2; }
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
