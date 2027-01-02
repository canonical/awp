#!/usr/bin/env bash
# The occurrences of trusted, opaque, law, builtin and intrinsic items and of
# extern_spec! in a Creusot tree's creusot-std/src, one line each:
# <file>\t<line>\t<text>, files relative to creusot-std/src, sorted. The SDK
# build compares them with the first three columns of creusot-std-trusted.tsv
# (the committed, read list), so a change of creusot-std's trusted surface,
# by a patch or by a new pin, cannot be built without that list's update.
#   trusted-list.sh <creusot source tree>
# The pattern is matched as a substring, never as a word: as a word it would
# miss `trusted_trivial_if_param_trivial`. It over-includes comments and
# prose, which the list's kind column marks.
set -euo pipefail
cd "$1/creusot-std/src"
LC_ALL=C grep -rnE '#!?\[.*(trusted|opaque|law|builtin|intrinsic)|extern_spec' . \
    | sed 's|^\./||' | LC_ALL=C sort -t: -k1,1 -k2,2n \
    | awk '{ i = index($0, ":"); f = substr($0, 1, i - 1); r = substr($0, i + 1);
             j = index(r, ":"); printf "%s\t%s\t%s\n", f, substr(r, 1, j - 1), substr(r, j + 1) }'
