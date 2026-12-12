#!/usr/bin/env bash
# Download, one after the other, every SDK (.sdk file) a run of the SDK
# workflow (.github/workflows/sdks.yml) kept as an artifact, into the
# current directory.
#
#   bin/download-sdk-from-github.sh RUN_ID
#
# RUN_ID is the number in https://github.com/canonical/awp/actions/runs/RUN_ID.
# GitHub serves artifacts only to an authenticated client, also for a public
# repository: the token is $GITHUB_TOKEN, else $GH_TOKEN, else `gh auth token`
# (a fine-grained token with read access to Actions is enough). The build
# logs a failed job keeps (logs-*) are not SDKs and are skipped. An existing
# .sdk of the same name is replaced. Before each download it checks that the
# current directory has room for the zip and its .sdk (twice the size, plus
# 256 MiB), and stops otherwise: a full run is about 10 GiB. Needs curl,
# unzip and python3.
set -euo pipefail

REPO=${AWP_REPO:-canonical/awp}
API=https://api.github.com/repos/$REPO/actions

die() { echo "download-sdk-from-github: $*" >&2; exit 1; }

[ $# -eq 1 ] || die "usage: $0 RUN_ID   (the number in https://github.com/$REPO/actions/runs/RUN_ID)"
RUN=$1
[[ $RUN =~ ^[0-9]+$ ]] || die "RUN_ID must be a number, not '$RUN'"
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

grep -v -P '^\d+\tlogs-' "$TMP/list" > "$TMP/sdks" || true
total=$(wc -l < "$TMP/sdks")
[ "$total" -gt 0 ] || die "run $RUN kept no SDK artifact"
sum=$(awk -F'\t' '$4 == "no" {s += $3} END {printf "%d", s / 1048576}' "$TMP/sdks")
echo "run $RUN: $total SDK artifact(s), $sum MiB to download"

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
