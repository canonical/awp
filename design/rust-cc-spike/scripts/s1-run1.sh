#!/bin/sh
# S1 run (1) on the pristine tree at the installed pin (review round 1, finding 4): sudo-rs plus
# the Cargo.toml line; and the same plus one `extern crate creusot_std;` (the line alone is
# refused: "the crate is not loaded"). Outputs: $OUT/s1-run1/{line,line-extern}.log.
. "$(dirname "$0")/lib.sh"
begin s1-run1
for v in line line-extern; do
  d=$WORK/s1-run1/$v; rm -rf "$d"; mkdir -p "$WORK/s1-run1"; cp -a "$WORK/sudo-rs" "$d"; rm -rf "$d/target"
  git -C "$d" checkout -q -- . && git -C "$d" clean -fdq
  (cd "$d" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
  [ "$v" = line-extern ] && printf '\n#[allow(unused_extern_crates)]\nextern crate creusot_std;\n' >> "$d/src/lib.rs"
  rc=0; (cd "$d" && cargo creusot --only coma) > "$OUT/s1-run1/$v.log" 2>&1 || rc=$?
  ice=no; for f in "$d"/rustc-ice-*.txt; do [ -f "$f" ] && { mv "$f" "$OUT/s1-run1/$v.$(basename "$f")"; ice=yes; }; done
  echo "$v rc=$rc ice=$ice errors=$(grep -c '^error' "$OUT/s1-run1/$v.log" || true)" >> "$OUT/s1-run1/summary.txt"
done
cat "$OUT/s1-run1/summary.txt"
