#!/usr/bin/env bash
# Download, one after the other, the SDKs (.sdk files) a run of the SDK
# workflow (.github/workflows/sdks.yml) kept as artifacts, into the
# current directory.
#
# Usage: bin/download-sdk-from-github.sh [--grep PATTERN] RUN_ID
#        bin/download-sdk-from-github.sh --help
#
# RUN_ID is the number in https://github.com/canonical/awp/actions/runs/RUN_ID;
# $AWP_REPO (owner/name) names another repository than canonical/awp.
#
# Options, before or after RUN_ID:
#   --grep PATTERN, --grep=PATTERN
#       download only the artifacts whose name matches PATTERN, a regular
#       expression searched anywhere in the name (Python's re.search, which
#       reads a pattern such as frama-c, ^rocq- or 'lean|creusot' as
#       `grep -E` does). If no SDK artifact matches, the script lists the
#       run's SDK artifact names and exits 1.
#   -h, --help
#       print this help and exit.
#
# Example: download only the Frama-C SDKs of run 12345678901:
#   bin/download-sdk-from-github.sh 12345678901 --grep frama-c
#
# GitHub serves artifacts only to an authenticated client, also for a public
# repository: the token is $GITHUB_TOKEN, else $GH_TOKEN, else `gh auth token`
# (a fine-grained token with read access to Actions is enough). The build
# logs a failed job keeps (logs-*) are not SDKs and are always skipped. An
# existing .sdk of the same name is replaced. Before each download it checks
# that the current directory has room for the zip and its .sdk (twice the
# size, plus 256 MiB), and stops otherwise: a full run is about 10 GiB. Needs
# curl, unzip and python3. Exit status: 0 when at least one SDK was
# downloaded, 1 on a failure (no match included), 2 on a usage error.
set -euo pipefail

REPO=${AWP_REPO:-canonical/awp}
API=https://api.github.com/repos/$REPO/actions

die() { echo "download-sdk-from-github: $*" >&2; exit 1; }
usage() {
    echo "download-sdk-from-github: $*" >&2
    echo "usage: $0 [--grep PATTERN] RUN_ID   (the number in https://github.com/$REPO/actions/runs/RUN_ID; --help for more)" >&2
    exit 2
}
# --help prints the comment at the top of this file (its one source), without '# '.
help() { awk 'NR == 1 {next} /^#/ {sub(/^# ?/, ""); print; next} {exit}' "${BASH_SOURCE[0]}"; }

RUN='' PATTERN='' grep_set=0
while [ $# -gt 0 ]; do
    case $1 in
        -h|--help) help; exit 0 ;;
        --grep|--grep=*)
            [ "$grep_set" -eq 0 ] || usage "--grep is given more than once"
            grep_set=1
            if [ "$1" = --grep ]; then
                [ $# -ge 2 ] || usage "--grep needs a PATTERN"
                PATTERN=$2
                shift
            else
                PATTERN=${1#--grep=}
            fi
            [ -n "$PATTERN" ] || usage "--grep needs a non-empty PATTERN" ;;
        -*) usage "unknown option '$1'" ;;
        *)  [ -z "$RUN" ] || usage "one RUN_ID only, not '$RUN' and '$1'"
            RUN=$1 ;;
    esac
    shift
done
[ -n "$RUN" ] || usage "no RUN_ID"
[[ $RUN =~ ^[0-9]+$ ]] || usage "RUN_ID must be a number, not '$RUN'"
for t in curl unzip python3; do
    command -v "$t" >/dev/null || die "$t is not installed"
done

TOKEN=${GITHUB_TOKEN:-${GH_TOKEN:-}}
if [ -z "$TOKEN" ] && command -v gh >/dev/null; then
    TOKEN=$(gh auth token 2>/dev/null || true)
fi
[ -n "$TOKEN" ] || die "no token: set GITHUB_TOKEN (GitHub refuses artifact downloads without one)"

# The token goes in a header file, not on the command line, so `ps` does not show it.
# The work directory is here, on the filesystem the SDKs land on.
TMP=$(mktemp -d ./.download-sdk.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
printf 'Authorization: Bearer %s\n' "$TOKEN" > "$TMP/auth"
chmod 600 "$TMP/auth"
api() {
    curl -fsSL -H @"$TMP/auth" -H "Accept: application/vnd.github+json" \
         -H "X-GitHub-Api-Version: 2022-11-28" "$@"
}

# The run's artifacts, every page: "id<TAB>name<TAB>size<TAB>expired" per line.
page=1
: > "$TMP/list"
while :; do
    api "$API/runs/$RUN/artifacts?per_page=100&page=$page" > "$TMP/page.json" \
        || die "cannot list the artifacts of run $RUN (wrong number, or the token cannot read $REPO)"
    n=$(python3 -I -c '
import json, sys
d = json.load(open(sys.argv[1]))
for a in d.get("artifacts", []):
    print(a["id"], a["name"], a["size_in_bytes"], "yes" if a["expired"] else "no", sep="\t")
' "$TMP/page.json" | tee -a "$TMP/list" | wc -l)
    [ "$n" -eq 100 ] || break
    page=$((page + 1))
done

# The SDK artifacts (not logs-*) and, with --grep, only those whose name
# matches. The pattern reaches Python as an argument, never a shell.
python3 -I -c '
import re, sys
listing, sdks, pattern = sys.argv[1:4]
rows = [l.rstrip("\n").split("\t") for l in open(listing) if l.strip()]
rows = [r for r in rows if not r[1].startswith("logs-")]
if pattern:
    try:
        rx = re.compile(pattern)
    except re.error as e:
        print("download-sdk-from-github: invalid --grep PATTERN %r: %s" % (pattern, e), file=sys.stderr)
        sys.exit(2)
    kept = [r for r in rows if rx.search(r[1])]
    if rows and not kept:
        print("download-sdk-from-github: no SDK artifact of the run matches %r; its SDK artifacts are:" % pattern, file=sys.stderr)
        for r in rows:
            print("    " + r[1], file=sys.stderr)
        sys.exit(1)
    rows = kept
with open(sdks, "w") as f:
    for r in rows:
        print(*r, sep="\t", file=f)
' "$TMP/list" "$TMP/sdks" "$PATTERN" || exit $?
total=$(( $(wc -l < "$TMP/sdks") ))
[ "$total" -gt 0 ] || die "run $RUN kept no SDK artifact"
sum=$(awk -F'\t' '$4 == "no" {s += $3} END {printf "%d", s / 1048576}' "$TMP/sdks")
matching=''
[ -z "$PATTERN" ] || matching=" matching '$PATTERN'"
echo "run $RUN: $total SDK artifact(s)$matching, $sum MiB to download"

got=0 skipped=0 k=0
while IFS=$'\t' read -r id name size expired; do
    k=$((k + 1))
    if [ "$expired" = yes ]; then
        echo "[$k/$total] $name: expired, skipped"
        skipped=$((skipped + 1))
        continue
    fi
    echo "[$k/$total] $name ($((size / 1048576)) MiB)"
    free=$(df -Pk . | awk 'NR == 2 {print $4}')
    need=$(( (2 * size) / 1024 + 262144 ))
    [ "$free" -ge "$need" ] || die "only $((free / 1024)) MiB free here, $name needs $((need / 1024)) MiB: free space, then run again (downloaded so far: $got)"
    rm -f "$TMP/a.zip"
    # The API answers with a redirect to the storage; -L follows it.
    api -o "$TMP/a.zip" "$API/artifacts/$id/zip" < /dev/null \
        || die "download of $name failed"
    unzip -o -q "$TMP/a.zip" -d "$TMP/out" < /dev/null || die "$name is not a valid zip"
    found=0
    while IFS= read -r -d '' f; do
        mv -f "$f" "./$(basename "$f")"
        echo "    $(basename "$f")"
        found=1
    done < <(find "$TMP/out" -type f -name '*.sdk' -print0)
    rm -rf "$TMP/out"
    [ "$found" -eq 1 ] || die "$name holds no .sdk file"
    got=$((got + 1))
done < "$TMP/sdks"

echo "done: $got downloaded, $skipped expired, into $(pwd)"
[ "$got" -gt 0 ] || exit 1

# The upload command, in green on a terminal (plain text in a log or a pipe).
green='' reset=''
if [ -t 1 ]; then green=$'\e[32m' reset=$'\e[0m'; fi
echo
echo "In order to upload to the store type:"
# shellcheck disable=SC2016  # $f is for the user's shell, not this one
printf '%s%s%s\n' "$green" 'for f in *.sdk; do echo "== $f"; sdkcraft upload "$f" --release latest/edge || break; done' "$reset"
