#!/usr/bin/env bash
# framac-provers.sh — print the project's prover list, the one source of it.
#
# The list is the `provers` key of config/auto-wp.json, written when the
# project was generated (`auto-wp.py --provers`). A project generated before
# the key existed has none: the list is then alt-ergo,z3, what every script
# used until 0.12.0. The other bin/framac-*.sh scripts call this instead of
# naming provers.
#
# Usage:
#   framac-provers.sh            the list as -wp-prover takes it: alt-ergo,z3
#   framac-provers.sh --first    its first prover: alt-ergo
#   framac-provers.sh --with P   the list, with P appended unless it is in
#                                it: `--with coq` for the Coq escalation
#   framac-provers.sh --names    for a report: Alt-Ergo / Z3
#
# AUTOWP_PROVERS=<list> overrides the manifest for one call (a test hook, and
# the way to compare two lists; a campaign keeps the project's list).
# Exit: 0, or 2 on a usage error or a list that is not `name[,name...]`.
set -euo pipefail

DEFAULT="alt-ergo,z3"
manifest="$(cd "$(dirname "$0")/.." && pwd)/config/auto-wp.json"

list=${AUTOWP_PROVERS:-}
if [ -z "$list" ] && [ -f "$manifest" ]; then
    # auto-wp.py writes one key per line: `  "provers": "z3,cvc5,coq",`.
    list=$(sed -n 's/^[[:space:]]*"provers"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$manifest" | head -1)
fi
[ -n "$list" ] || list=$DEFAULT
if ! [[ "$list" =~ ^[A-Za-z0-9._:-]+(,[A-Za-z0-9._:-]+)*$ ]]; then
    echo "framac-provers.sh: not a prover list: $list" >&2; exit 2
fi

case "${1:-}" in
    "")      echo "$list" ;;
    --first) echo "${list%%,*}" ;;
    --with)
        [ $# -eq 2 ] && [[ "$2" =~ ^[A-Za-z0-9._:-]+$ ]] || { echo "usage: framac-provers.sh --with PROVER" >&2; exit 2; }
        case ",$list," in *",$2,"*) echo "$list" ;; *) echo "$list,$2" ;; esac ;;
    --names)
        out=""
        IFS=, read -ra names <<<"$list"
        for p in "${names[@]}"; do
            case "$p" in
                alt-ergo*) n="Alt-Ergo" ;; z3*) n="Z3" ;; cvc5*) n="CVC5" ;; cvc4*) n="CVC4" ;;
                coq*) n="Coq" ;; *) n=$p ;;
            esac
            out="${out:+$out / }$n"
        done
        echo "$out" ;;
    *) echo "usage: framac-provers.sh [--first | --with PROVER | --names]" >&2; exit 2 ;;
esac
