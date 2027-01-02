#!/bin/sh
# Q5's tightening (`design/creusot-logging-spec-answers.md` §1.2): list every constant of a run's
# translation whose type has a non-trivial invariant, that is every `axiom const_<X>_spec: inv_<T> …`
# Creusot wrote (Creusot emits one only when the type's invariant is not trivial; spec-4 §9.2).
# Usage: const-invariants.sh <verif dir>. One line per distinct axiom, then `const-invariants=<n>`.
set -eu
V=${1:?verif dir}
find "$V" -name '*.coma' -exec grep -ho 'axiom const_[A-Za-z0-9_]*_spec: inv_[A-Za-z0-9_]* *const_[A-Za-z0-9_]*' {} + 2>/dev/null | sort -u > "${TMPDIR:-/tmp}/const-inv.$$" || true
cat "${TMPDIR:-/tmp}/const-inv.$$"
echo "const-invariants=$(wc -l < "${TMPDIR:-/tmp}/const-inv.$$" | tr -d ' ')"
rm -f "${TMPDIR:-/tmp}/const-inv.$$"
