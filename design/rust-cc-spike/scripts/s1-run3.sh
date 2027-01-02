#!/bin/sh
# S1 run (3) of design/rust-cc.md §11.1, on the new pin (d58c6ef13 + P1 + P2): sudo-rs scoped to
# `--dir=src/sudoers`, with
#  - the generated `DeepModel`s (§4.3 *A `DeepModel` for fields*) of the types `init` lists, in a
#    spec file per module (E5: `mod __awp_spec;` as the module's last item; the spec file is
#    `#![cfg(creusot)]`, `use super::*;` and `awp-rust-erase deep-model`'s output);
#  - an E1m (`#[::creusot_std::macros::trusted]`, Q15) on every top-level `mod` outside the
#    scope that is not a macro module: common, cutils, defaults, exec, log, pam, system, su,
#    sudo, visudo (`sudoers` is the scope; `macros` and `gettext` hold `macro_rules!` only).
# The error list of this run is S1's list (by kind of item and by file) and the input of X1a
# and X1b. Outputs: $OUT/$RD/{annotated.diff,run3.log}, summary.txt.
set -eu
WORK=${WORK:-$HOME/rust-cc-spike}
OUT=${OUT:-$WORK/evidence}
HERE=$(cd "$(dirname "$0")/.." && pwd)
# `s1-run3.sh diag`: the diagnostic run (the person, 2026-12-31, not a decision): the decided E1s
# plus scripts/run3-e1-diagnostic.txt, the full `cargo creusot` (translation and proof), outputs
# in $OUT/run-diag/
# `s1-run3.sh stage1`: stage 1 (P1-P8, P14): the decided E1s plus the stage-1 rows of spec §10.1
# (scripts/run3-e1-stage1.txt), translation only, outputs in $OUT/s1-run3-stage1/;
# `s1-run3.sh stage1-diag`: DIAGNOSTIC ONLY, stage 1's lists plus scripts/run3-e1-k9.txt (the
# diagnostic run's 9 later rounds), the full `cargo creusot`, outputs in $OUT/run-stage1-diag/.
# Every run records its patch set (spec C3) in summary.txt, and P8's list of elaborated functions
# (route 3) in p8-list.txt.
MODE=${1:-}
RD=s1-run3; LISTS="$HERE/scripts/run3-e1.txt"
if [ "$MODE" = diag ]; then RD=run-diag; LISTS="$LISTS $HERE/scripts/run3-e1-diagnostic.txt"; fi
if [ "$MODE" = stage1 ]; then RD=s1-run3-stage1; LISTS="$LISTS $HERE/scripts/run3-e1-stage1.txt"; fi
if [ "$MODE" = stage1-diag ]; then RD=run-stage1-diag; LISTS="$LISTS $HERE/scripts/run3-e1-stage1.txt $HERE/scripts/run3-e1-k9.txt"; fi
# `s1-run3.sh p15`: P15 (`creusot-str-iterator-spec-3.md` C5): stage 1's lists, translation only,
# outputs in $OUT/s1-run3-p15/; `s1-run3.sh p15-diag`: DIAGNOSTIC ONLY (C6), stage 1's lists plus
# scripts/run3-e1-k5.txt (the k9 rows without P15's four), the full `cargo creusot`, outputs in
# $OUT/run-p15-diag/.
if [ "$MODE" = p15 ]; then RD=s1-run3-p15; LISTS="$LISTS $HERE/scripts/run3-e1-stage1.txt"; fi
if [ "$MODE" = p15-diag ]; then RD=run-p15-diag; LISTS="$LISTS $HERE/scripts/run3-e1-stage1.txt $HERE/scripts/run3-e1-k5.txt"; fi
# `s1-run3.sh p16`: patch P16 (`creusot-logging-spec-4.md` C4): stage 1's lists, translation only (the
# stop must stay E-d's), outputs in $OUT/s1-run3-p16/; `s1-run3.sh p16-diag`: DIAGNOSTIC ONLY, stage 1's
# lists plus scripts/run3-e1-k3.txt (k5 without `mod.rs 630` and `659`), the full `cargo creusot`,
# outputs in $OUT/run-p16-diag/, with K2's `statics-read.txt`, K3's `get` lint lines, K5's count and
# Q5's constants list (`const-invariants.sh`).
if [ "$MODE" = p16 ]; then RD=s1-run3-p16; LISTS="$LISTS $HERE/scripts/run3-e1-stage1.txt"; fi
if [ "$MODE" = p16-diag ]; then RD=run-p16-diag; LISTS="$LISTS $HERE/scripts/run3-e1-stage1.txt $HERE/scripts/run3-e1-k3.txt"; fi
# `s1-run3.sh probe <n>`: criterion C1 of the spec (review 1, M1): the stage-1 build, the decided
# E1s, the spec's eight stage-1 rows (run3-e1-stage1-spec.txt) **without the n-th**, and the k9 rows, translation only; outputs in
# $OUT/probe/row<n>/. The error of that run is the n-th row's evidence (scripts/probe.sh).
if [ "$MODE" = probe ]; then
  N=${2:?row}; RD=probe/row$N; mkdir -p "$OUT/$RD"
  grep -v '^#' "$HERE/scripts/run3-e1-stage1-spec.txt" | awk -v n="$N" 'NR != n' > "$OUT/$RD/stage1-without-row.txt"
  grep -v '^#' "$HERE/scripts/run3-e1-stage1-spec.txt" | awk -v n="$N" 'NR == n' > "$OUT/$RD/removed-row.txt"
  LISTS="$LISTS $OUT/$RD/stage1-without-row.txt $HERE/scripts/run3-e1-k9.txt"
fi
mkdir -p "$OUT/$RD"
. "$HOME/.cargo/env"
export RUST_BACKTRACE=1
: > "$OUT/$RD/summary.txt"; : > "$OUT/$RD/e9.txt"
# the patch set APPLIED when the caller names it (the sdk9 jobs' applied.txt, creusot-p1-narrowed-review-1.md m2),
# else the folder's content as before
if [ -n "${SDK9_APPLIED:-}" ] && [ -f "$SDK9_APPLIED" ]; then
  echo "patch-set: $(sed -n 's/^applied \([0-9]*\)-[^ ]* sha256=\(.\{12\}\).*/\1=\2/p' "$SDK9_APPLIED" | tr '\n' ' ')" >> "$OUT/$RD/summary.txt"
else
  echo "patch-set: $(cd "$HERE/patches" && for p in 0*.patch; do printf '%s=%s ' "${p%%-*}" "$(sha256sum "$p" | cut -c1-12)"; done)" >> "$OUT/$RD/summary.txt"
fi
echo "e1-lists: $(for l in $LISTS; do printf '%s ' "$(basename "$l")"; done)" >> "$OUT/$RD/summary.txt"; : > "$OUT/$RD/specs.txt"; : > "$OUT/$RD/refusals.txt"
ERASE=$WORK/rust-erase/target/release/awp-rust-erase
[ -x "$ERASE" ] || { echo "run s1c.sh first (it builds awp-rust-erase)" >> "$OUT/$RD/summary.txt"; exit 1; }
D=$WORK/s1-run3; rm -rf "$D"; cp -a "$WORK/sudo-rs" "$D"; rm -rf "$D/target"
git -C "$D" checkout -q -- . && git -C "$D" clean -fdq
(cd "$D" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")

# E1 `trusted` on in-scope keys Creusot cannot take (scripts/run3-e1.txt; review round 1 finding
# 19: `analyze`'s nested `include`/`process` form a call cycle no variant lifts). E1 `trusted` is
# allowed on an `Item::Fn` or `ImplItem::Fn`, before its pristine attributes; each is a
# `TOOL-LIMIT` row. Inserted before the named pristine line, checked, with its indentation.
cat $LISTS | grep -v '^#' | sort -k1,1 -k2,2nr | while read -r f l want; do
  got=$(sed -n "${l}p" "$D/$f" | sed 's/^ *//')
  [ "$got" = "$want" ] || { echo "e1: $f:$l is not '$want'" >> "$OUT/$RD/summary.txt"; exit 1; }
  perl -i -pe 'if ($. == '"$l"') { my ($ind) = /^(\s*)/; print "$ind#[::creusot_std::macros::trusted]\n" }' "$D/$f"
  echo "e1-trusted $f:$l" >> "$OUT/$RD/summary.txt"
done

# The generated `DeepModel`s of the types `init` lists (§4.3 *A `DeepModel` for fields*), in a
# spec file per module (E5). Out-of-scope derived types get none: the E1m inherited-contract
# crash is P4's (decision (b') of 2026-12-31; generated models there are a fallback only).
spec() {  # spec <file.rs> <Type>...: E5 in the file, its spec file beside it
  f=$1; shift
  case "$f" in */mod.rs|src/lib.rs) dir=$(dirname "$f");; *) dir=${f%.rs};; esac
  mkdir -p "$D/$dir"
  { printf '#![cfg(creusot)]\n#![allow(unused_imports)]\nuse super::*;\n\n'
    "$ERASE" deep-model "$D/$f" "$@"; } > "$D/$dir/__awp_spec.rs" 2>> "$OUT/$RD/refusals.txt"
  printf '\nmod __awp_spec;\n' >> "$D/$f"
  echo "spec $f $#" >> "$OUT/$RD/specs.txt"
}
spec src/sudoers/basic_parser.rs Span
spec src/sudoers/ast.rs Authenticate EnvironmentControl ExecControl Tag Qualified
spec src/sudoers/tokens.rs ChDir Args
spec src/common/path.rs SudoPath
# SudoString's written model, option (b) of 2026-12-31: `inner` without its trailing NUL, open as far
# as `inner` is visible (`open(super)`, the module `common::string`)
# (`src/common/string.rs:21-27`, `:90-96`); the E1m row of its two written comparisons
# (`:112-124`) is the person's (rust-cc.md, A6)
mkdir -p "$D/src/common/string"
cat > "$D/src/common/string/__awp_spec.rs" <<'SPEC'
#![cfg(creusot)]
#![allow(unused_imports)]
use super::*;
use ::creusot_std::macros::pearlite;

impl ::creusot_std::model::DeepModel for SudoString {
    type DeepModelTy = ::creusot_std::logic::Seq<char>;

    #[::creusot_std::macros::logic(open(super))]
    fn deep_model(self) -> Self::DeepModelTy {
        pearlite! { self.inner@.subsequence(0, self.inner@.len() - 1) }
    }
}
SPEC
printf '\nmod __awp_spec;\n' >> "$D/src/common/string.rs"
echo "spec src/common/string.rs 1 (written, option b)" >> "$OUT/$RD/specs.txt"
echo "spec-files=$(wc -l < "$OUT/$RD/specs.txt") models=$(awk '{n+=$3} END {print n}' "$OUT/$RD/specs.txt")" >> "$OUT/$RD/summary.txt"

# E9 (the person's decision of 2026-12-31, review round 1 finding 18): `#[check(ghost)]` on each
# `deref`/`deref_mut` of a `Deref`/`DerefMut` impl, in scope and out of it, at the line
# `awp-rust-erase deref-ghost` names, with that line's indentation
for f in $(cd "$D" && git ls-files 'src/*.rs'); do
  for l in $("$ERASE" deref-ghost "$D/$f" | sort -rn); do
    # the per-impl contract (the person's decision of 2026-12-31): structural and proved in
    # scope (`Hostname`: `*result == self.0`), `ensures(true)` under an E1m
    case "$f" in src/sudoers/tokens.rs) c='*result == self.0';; *) c='true';; esac
    perl -i -pe 'if ($. == '"$l"') { my ($ind) = /^(\s*)/; print "$ind#[::creusot_std::macros::check(ghost)]\n$ind#[::creusot_std::macros::ensures('"$c"')]\n" }' "$D/$f"
    echo "e9 $f:$l" >> "$OUT/$RD/e9.txt"
  done
done
echo "e9-lines=$(wc -l < "$OUT/$RD/e9.txt" 2>/dev/null || echo 0)" >> "$OUT/$RD/summary.txt"


for m in common cutils defaults exec log pam system su sudo visudo; do
  perl -0pi -e "s/^(pub\\(crate\\) mod $m;|mod $m;)\$/#[::creusot_std::macros::trusted]\\n\$1/m" "$D/src/lib.rs"
done
echo "e1m-lines=$(grep -c '^#\[::creusot_std::macros::trusted\]$' "$D/src/lib.rs")" >> "$OUT/$RD/summary.txt"
git -C "$D" add -A -N . && git -C "$D" diff -- src > "$OUT/$RD/annotated.diff"

ONLY="--only coma"; case "$MODE" in diag|stage1-diag|p15-diag|p16-diag) ONLY="";; esac; [ -z "$ONLY" ] && cp "$HOME/.local/share/creusot/why3find.json" "$D/"   # the prove step needs it
rm -f "$OUT/$RD/p8-list.txt"; export CREUSOT_AWP_P8_LIST="$OUT/$RD/p8-list.txt"   # P8's route-3 record
rc=0; (cd "$D" && cargo creusot $ONLY) > "$OUT/$RD/run3.log" 2>&1 || rc=$?
unset CREUSOT_AWP_P8_LIST
[ -d "$D/verif" ] && echo "error-unbound-files=$(grep -rl 'ERROR_UNBOUND' "$D/verif" 2>/dev/null | wc -l) syntax-error=$(grep -c 'syntax error' "$OUT/$RD/run3.log")" >> "$OUT/$RD/summary.txt"
for f in "$D"/rustc-ice-*.txt; do [ -f "$f" ] && mv "$f" "$OUT/$RD/run3.$(basename "$f")"; done
[ -d "$D/verif" ] && (cd "$D" && find verif -type f -name '*.coma' | sort) > "$OUT/$RD/coma-files.txt"
echo "run3 rc=$rc errors=$(grep -c '^error' "$OUT/$RD/run3.log" || true)" >> "$OUT/$RD/summary.txt"
# Patch P16's records, in every mode from patch P16 on (impl review 1, m5): K2's list of the statics read
# (suffixes kept, so two statics of one name show), K3's `get` lint, K5, Q5's constants list, the freed
# functions' modules
if [ -d "$D/verif" ]; then
  find "$D/verif" -name '*.coma' -exec grep -ho "constant static_[A-Za-z0-9_']*" {} + | sort -u > "$OUT/$RD/statics-read.txt"
  echo "statics-read=$(tr '\n' ' ' < "$OUT/$RD/statics-read.txt")" >> "$OUT/$RD/summary.txt"
  k2=ok
  grep -q "'" "$OUT/$RD/statics-read.txt" && k2="UNEXPECTED: a suffixed name (two statics of one name)"
  for n in $(sed 's/constant static_//' "$OUT/$RD/statics-read.txt"); do
    c=$(grep -rE "^\s*(pub(\([a-z]+\))? )?static $n\s*:" "$D/src" | wc -l)
    [ "$c" = 1 ] || k2="UNEXPECTED: $c statics named $n in the crate"
  done
  echo "k2 statics-read $k2" >> "$OUT/$RD/summary.txt"
  # K3 (impl review 1, m4: the invocation line is eight lines below the lint)
  grep -A10 'calling unspecified function `get`' "$OUT/$RD/run3.log" | grep -o 'src/sudoers/mod.rs:[0-9]*' | sort | uniq -c > "$OUT/$RD/get-lint.txt" || true
  echo "get-lint=$(tr -s ' ' < "$OUT/$RD/get-lint.txt" | tr '\n' ';')" >> "$OUT/$RD/summary.txt"
  echo "k3 get-lint-sites=$(grep -c . "$OUT/$RD/get-lint.txt") lints=$(grep -c 'calling unspecified function `get`' "$OUT/$RD/run3.log")" >> "$OUT/$RD/summary.txt"
  echo "k5 axiom-static=$(find "$D/verif" -name '*.coma' -exec grep -c 'axiom static_' {} + | awk -F: '{n+=$NF} END {print n+0}')" >> "$OUT/$RD/summary.txt"
  # K5b (impl review 1, m3): modules where a constant's invariant is an axiom and a static is read
  for f in $(find "$D/verif" -name '*.coma'); do grep -q 'constant static_' "$f" && grep -q 'axiom const_[A-Za-z0-9_]*_spec' "$f" && echo "${f#$D/}"; done > "$OUT/$RD/k5b.txt"
  echo "k5b modules=$(grep -c . "$OUT/$RD/k5b.txt")" >> "$OUT/$RD/summary.txt"
  sh "$HERE/scripts/const-invariants.sh" "$D/verif" > "$OUT/$RD/const-invariants.txt" 2>&1 && tail -1 "$OUT/$RD/const-invariants.txt" >> "$OUT/$RD/summary.txt"
  # implementation review 2, n5: K3 judged (the three logging sites, when the run reaches them)
  if [ "$(grep -c . "$OUT/$RD/get-lint.txt")" = 3 ]; then echo "k3 get-lint as-expected" >> "$OUT/$RD/summary.txt"
  elif [ "$(grep -c . "$OUT/$RD/get-lint.txt")" = 0 ]; then echo "k3 get-lint n/a (the run stops before the logging sites)" >> "$OUT/$RD/summary.txt"
  else echo "k3 get-lint UNEXPECTED: $(tr '\n' ';' < "$OUT/$RD/get-lint.txt")" >> "$OUT/$RD/summary.txt"; fi
  find "$D/verif" -name 'match_user*.coma' -o -name 'match_group_alias*.coma' -o -name '*specify_host_user_runas*.coma' | sort > "$OUT/$RD/freed-coma.txt"
  for f in $(cat "$OUT/$RD/freed-coma.txt"); do cp "$f" "$OUT/$RD/$(basename "$f")"; done
else
  # implementation review 2, n5: a mode that does not translate says so
  echo "k2 k3 k5 k5b n/a (no translation: the run stops before writing verif/)" >> "$OUT/$RD/summary.txt"
fi
cat "$OUT/$RD/summary.txt"
