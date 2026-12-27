#!/usr/bin/env bash
# framac-identity.sh — the tool-identity gate of the cc driver.
#
# `frama-c -version` prints the stock version whether or not the local patches
# are installed, so the version alone identifies nothing. This gate prints one
# line and exits 0 only when the Frama-C on PATH was installed from a tree
# patched with exactly this project's frama-c-patches/:
#
#     34.0 (Selenium)+awp-patches-<first 12 hex digits of the patch-set digest>
#
# The patch-set digest is computed here, from the project's frama-c-patches/,
# over exactly the files bin/fetch-sources.sh applies, in a fixed order. The
# installed stamp is $(frama-c -print-share-path)/awp-patches.sha256, which
# bin/fetch-sources.sh writes into framac-src/ and every install recipe copies
# to the share directory (the frama-c-sdk SDK build, and the in-project build
# of the frama-c and frama-c-launch skills).
#
# Fails closed (exit 1, a message on stderr):
#   +UNKNOWN  frama-c not found, the installed stamp missing, or the project's
#             patch set unreadable
#   +DIRTY    the stamp differs from the project's digest, the version is not
#             34.0, or an axiom of the project's
#             frama-c-patches/wp-cbits-bound-lemmas/cbits.mlw.patch is absent
#             from the installed wp/why3/frama_c_wp/cbits.mlw
# Each axiom is looked for as a Why3 declaration (`axiom`, `lemma` or `goal`),
# outside every `(* … *)` comment; that check needs python3 and fails closed
# (+DIRTY) without it.
# The gate attests what the install step wrote: a stamp copied by hand passes.
#
# Usage: bin/framac-identity.sh        (from anywhere; reads the project of bin/)
# Exit:  0 identity established, 1 not established, 2 usage error.
set -uo pipefail
[ $# -eq 0 ] || { echo "usage: bin/framac-identity.sh" >&2; exit 2; }
cd "$(dirname "$0")/.." || exit 2

patch_digest() {
    [ -d frama-c-patches ] || return 1
    (cd frama-c-patches && export LC_ALL=C && sha256sum apply.sh 0*.patch \
        cabs2cil-c23-auto/cabs2cil-c23-auto.patch \
        wp-cbits-bound-lemmas/cbits.mlw.patch \
        wp-cbits-bound-lemmas/Cbits.v.realization) 2>/dev/null | sha256sum | cut -d' ' -f1
    # sha256sum fails on a missing file; the pipeline's status is the first
    # failing command's under pipefail.
}

fail() {  # fail <suffix> <version> <message...>
    local suffix=$1 version=$2; shift 2
    echo "${version}+${suffix}"
    printf 'framac-identity: %s\n' "$@" >&2
    exit 1
}

if ! command -v frama-c >/dev/null 2>&1; then
    fail UNKNOWN unknown "frama-c is not on PATH: install the patched Frama-C (bin/fetch-sources.sh, then the install step of the frama-c skill, or the frama-c-sdk SDK)"
fi
version=$(frama-c -version 2>/dev/null | head -n 1 | tr -d '\r')
[ -n "$version" ] || version=unknown
share=$(frama-c -print-share-path 2>/dev/null | head -n 1)
stamp_file="$share/awp-patches.sha256"
if [ -z "$share" ] || [ ! -f "$stamp_file" ]; then
    fail UNKNOWN "$version" "no installed stamp ${stamp_file:-<no share path>}: this Frama-C was not installed by a recipe that records its patch set" \
        "recovery: rebuild Frama-C from this project's frama-c-patches/ (bin/fetch-sources.sh, then the install step), or use a frama-c-sdk built from the same auto-wp revision"
fi
if ! project=$(patch_digest) || [ -z "$project" ] || [ "$project" = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855" ]; then
    fail UNKNOWN "$version" "cannot compute the patch-set digest of $(pwd)/frama-c-patches"
fi
installed=$(awk 'NR==1 {print $1}' "$stamp_file")
if [ "$installed" != "$project" ]; then
    fail DIRTY "$version" "the installed Frama-C was built from another patch set" \
        "installed stamp: ${installed:-<empty>}" \
        "project digest:  $project" \
        "recovery: regenerate the project with the revision of auto-wp.py that built the SDK, or rebuild Frama-C from the project's own frama-c-patches/ (bin/fetch-sources.sh, then the install step)"
fi
# Every axiom of the project's cbits.mlw.patch is declared in the installed theory (the names
# missing are printed). The declaration, not the word: Why3 comments `(* … *)` are removed first
# (nested ones included), then the text is read as one line, so a comment
# that names the lemma does not count and a colon on the next line does.
has_lemma() {
    "${ROCQ_PYTHON_BIN:-python3}" - "$1" "$2" <<'PYID'
import re, sys
try:
    text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
except OSError:
    sys.exit(1)
out, depth, i = [], 0, 0
while i < len(text):
    if text.startswith("(*", i) and not text.startswith("(*)", i):
        depth += 1
        i += 2
    elif depth and text.startswith("*)", i):
        depth -= 1
        i += 2
        out.append(" ")
    else:
        if not depth:
            out.append(text[i])
        i += 1
if depth:
    sys.exit(1)
flat = " ".join("".join(out).split())
# Every axiom the project's patch adds (its `+  axiom <name>:` lines) must be declared.
try:
    patch = open(sys.argv[2], encoding="utf-8", errors="replace").read()
except OSError:
    sys.exit(1)
names = re.findall(r"^\+\s+axiom\s+([A-Za-z_][A-Za-z0-9_']*)\s*:", patch, re.M)
missing = [n for n in names if not re.search(r"(?:^| )(?:axiom|lemma|goal) " + re.escape(n) + r" ?:", flat)]
if missing:
    print(" ".join(missing))
sys.exit(0 if names and not missing else 1)
PYID
}
if ! missing=$(has_lemma "$share/wp/why3/frama_c_wp/cbits.mlw" frama-c-patches/wp-cbits-bound-lemmas/cbits.mlw.patch 2>/dev/null); then
    fail DIRTY "$version" "the axioms ${missing:-of the cbits.mlw.patch of the project} are absent from $share/wp/why3/frama_c_wp/cbits.mlw: the wp-cbits-bound-lemmas patch is not installed, or an older one" \
        "installed stamp: $installed" "project digest:  $project" \
        "recovery: rebuild Frama-C from the project's own frama-c-patches/"
fi
case "$version" in
    34.0|34.0\ *) ;;
    *) fail DIRTY "$version" "frama-c -version is '$version', not 34.0: the patches are for Frama-C 34.0" ;;
esac
echo "${version}+awp-patches-${project:0:12}"
