# Shared by the S2–S11 scripts (sourced). A check writes $OUT/<check>/<variant>.log and one
# line `<variant> rc=<n> ice=<yes|no>` in $OUT/<check>/summary.txt.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1

begin() {  # begin <check>
  CHECK=$1; mkdir -p "$OUT/$CHECK"; : > "$OUT/$CHECK/summary.txt"
}
crate() {  # crate <variant> <src file>: a fresh library crate on the installed creusot-std
  d=$WORK/$CHECK/$1; rm -rf "$d"; mkdir -p "$d/src"
  printf '[package]\nname = "%s_%s"\nversion = "0.0.0"\nedition = "2024"\n\n[lib]\npath = "src/lib.rs"\n' \
    "$CHECK" "$(echo "$1" | tr 'A-Z-' 'a-z_')" > "$d/Cargo.toml"
  (cd "$d" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
  cp "$HOME/.local/share/creusot/why3find.json" "$d/"
  cp "$2" "$d/src/lib.rs"
  rm -f "$OUT/$CHECK/$1.rs"; cp "$2" "$OUT/$CHECK/$1.rs"; chmod u+w "$OUT/$CHECK/$1.rs"
}
run() {  # run <variant> [<cargo creusot args>...]: translation and proof
  v=$1; shift; d=$WORK/$CHECK/$v; rc=0
  (cd "$d" && cargo creusot "$@") > "$OUT/$CHECK/$v.log" 2>&1 || rc=$?
  ice=no
  for f in "$d"/rustc-ice-*.txt; do [ -f "$f" ] && { mv "$f" "$OUT/$CHECK/$v.$(basename "$f")"; ice=yes; }; done
  [ -d "$d/verif" ] && (cd "$d" && find verif -type f | sort) > "$OUT/$CHECK/$v.verif-files.txt"
  echo "$v rc=$rc ice=$ice" >> "$OUT/$CHECK/summary.txt"
}
