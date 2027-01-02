#!/bin/sh
# S1 run (1)'s Creusot ICE (`Attribute::get_normal_item`, "entered unreachable code", reached from
# `creusot::ctx::gather_params_open_inv` in `translation::before_analysis`): which source shape
# triggers it, on the installed Creusot (v0.15.0 `fd4d85b2c` + P1 + P2), one crate per variant.
#   A  `#[cfg(..)]` on a fn parameter                          (the suspected trigger)
#   B  the same fn, no attribute on the parameter               (control)
#   C  `#[cfg_attr(..)]` on a fn parameter
#   D  A's fn inside an inline `mod` under `#[creusot_std::macros::trusted]` (an E1m, Q15)
#   E  upstream's regression test `tests/should_succeed/bug/cfg_param.rs` of the fix d58c6ef13
#   G  pristine sudo-rs + the Cargo.toml line, with the two `#[cfg(..)]` of
#      `src/system/audit.rs:382-383` removed (keeping the non-test parameter): does the package
#      then get past `before_analysis`, and what comes next
# Each variant's output is $OUT/repro/<v>.log, its ICE reports beside it, and one line
# `<v> rc=<n> ice=<yes|no>` in $OUT/repro/summary.txt.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
R=$WORK/repro
mkdir -p "$OUT/repro"
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1
: > "$OUT/repro/summary.txt"

crate() {  # crate <variant>: a fresh library crate depending on the installed creusot-std
  d=$R/$1; rm -rf "$d"; mkdir -p "$d/src"
  printf '[package]\nname = "repro_%s"\nversion = "0.0.0"\nedition = "2024"\n\n[lib]\npath = "src/lib.rs"\n' \
    "$(echo "$1" | tr 'A-Z' 'a-z')" > "$d/Cargo.toml"
  (cd "$d" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
}
run() {  # run <variant> <dir>
  v=$1; d=$2; rc=0
  (cd "$d" && cargo creusot) > "$OUT/repro/$v.log" 2>&1 || rc=$?
  ice=no
  for f in "$d"/rustc-ice-*.txt; do [ -f "$f" ] && { mv "$f" "$OUT/repro/$v.$(basename "$f")"; ice=yes; }; done
  grep -q 'entered unreachable code' "$OUT/repro/$v.log" && ice=yes
  echo "$v rc=$rc ice=$ice" >> "$OUT/repro/summary.txt"
}

HEAD='#![allow(unused)]
extern crate creusot_std;
'
crate A; printf '%s\npub fn f(#[cfg(unix)] x: u32) -> u32 { x }\n' "$HEAD" > "$R/A/src/lib.rs"; run A "$R/A"
crate B; printf '%s\npub fn f(x: u32) -> u32 { x }\n' "$HEAD" > "$R/B/src/lib.rs"; run B "$R/B"
crate C; printf '%s\npub fn f(#[cfg_attr(unix, allow(unused_mut))] mut x: u32) -> u32 { x }\n' "$HEAD" \
  > "$R/C/src/lib.rs"; run C "$R/C"
crate D; printf '%s\n#[creusot_std::macros::trusted]\nmod hatched {\n    pub fn f(#[cfg(unix)] x: u32) -> u32 { x }\n}\n' \
  "$HEAD" > "$R/D/src/lib.rs"; run D "$R/D"
crate E; cp "$HERE/repro/upstream-cfg_param.rs" "$R/E/src/lib.rs"; run E "$R/E"

# G: sudo-rs with the two attributes removed (a diagnostic copy; the pristine tree is untouched)
G=$WORK/repro/G; rm -rf "$G"; cp -a "$WORK/sudo-rs" "$G"
(cd "$G" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
sed -i -e '382s/^    #\[cfg(not(test))\] forbidden_user: &CurrentUser,$/    forbidden_user: \&CurrentUser,/' \
       -e '383{/^    #\[cfg(test)\] forbidden_user: &User,$/d}' "$G/src/system/audit.rs"
sed -n '378,386p' "$G/src/system/audit.rs" > "$OUT/repro/G.audit-rs-380.txt"
run G "$G"
G2=$WORK/repro/G2; rm -rf "$G2"; cp -a "$G" "$G2"; rm -rf "$G2/target"
printf '\n#[allow(unused_extern_crates)]\nextern crate creusot_std;\n' >> "$G2/src/lib.rs"
run G2 "$G2"
cat "$OUT/repro/summary.txt"
