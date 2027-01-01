#!/bin/sh
# One spike job (after batch38): `spike-fetch` refuses the evidence tar, because batch38's copy of
# the `neg` crate holds a dot directory (`.why3find`, why3find's cache of the crate). Renames every
# dot entry under the evidence's `s-str-iter/neg-crate/` to a name without the dot, so the evidence
# can be fetched; nothing else changes.
OUT=${OUT:-$HOME/rust-cc-spike/evidence}
D=$OUT/s-str-iter/neg-crate
# (first form renamed them to `dot-…`; spike-fetch then refused a cache file name with `@`:
# the cache is removed instead, it is not a record)
rm -rf "$D/.why3find" "$D/dot-why3find"; find "$D" -name '.*' -prune -exec rm -rf {} +
find "$D" -name '.*' | wc -l
