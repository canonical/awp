#!/usr/bin/env bash
# cc-approve.sh — the interactive human approval of a barrier gate (spec §9
# of design/2026-12-16-fix.md).
#
#   bin/cc-approve.sh PREFIX <gate>     e.g. intent-unreviewed, outline-rejected
#
# A **human-run scribe**, never a judge and never callable by a session: it
# is in no role's tool set, it is staged into no sandbox, and bin/cc-actor.sh
# never runs it. It asks the questions and writes exactly what the person
# answered, so that no one hand-edits PREFIX-barrier.tsv:
#
#   1. it resolves the gate to its file and digest (for `intent-unreviewed`,
#      PREFIX-architecture.md and its sha256), prints the file, its digest,
#      the admissible sources digest, the advisory intent review and, for the
#      architecture, the C-B8 to C-B10 lines of the gate (components, their
#      lifecycles, properties and references), and asks the person to open them;
#   2. it asks, in order, showing the default at each step: approve the file?
#      the name for the human row? the decision to set to DECIDED? and a
#      final echo of the exact 7 cells with `Write this row? [y/N]`;
#   3. on `y` it appends the row (the date is its own) and sets the decision;
#      on `n` it writes nothing;
#   4. it re-runs bin/cc-lint.sh --barrier PREFIX and prints the result.
#
# The digest is computed here; a stale digest (the file changed since the
# hold) is refused, and so is a decision already DECIDED. It appends one row
# and sets one decision; it never rewrites another row or another gate's
# file. Run from the project root.
#
# Exit: 0 done; 1 refused (a stale digest, a decision already DECIDED, a
# missing file, nothing the gate offers to approve); 2 usage error.
set -uo pipefail

usage() {
    echo "usage: bin/cc-approve.sh PREFIX <gate>" >&2
    echo "  gate: intent-unreviewed | outline-rejected" >&2
    exit 2
}

[ $# -eq 2 ] || usage
prefix="$1"
gate="$2"
case "$gate" in
    intent-unreviewed) key=architecture; file="$prefix-architecture.md"; decision=H2 ;;
    outline-rejected)  key=outline;      file="$prefix-fun.json";        decision="" ;;
    *) usage ;;
esac

lint=bin/cc-lint.sh
[ -x "$lint" ] || { echo "cc-approve: run from the project root ($lint not found)" >&2; exit 2; }
barrier="$prefix-barrier.tsv"
[ -f "$file" ] || { echo "cc-approve: $file: no such file" >&2; exit 1; }
[ -f "$barrier" ] || { echo "cc-approve: $barrier: no such file" >&2; exit 1; }
decisions="$prefix-cc7/DECISIONS.md"

sha256() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'
    else shasum -a 256 "$1" | awk '{print $1}'; fi
}

# 0 when the row of `id` in the canonical table of DECISIONS.md is DECIDED.
decision_is_decided() {
    [ -f "$1" ] || return 1
    awk -v id="$2" '
        { n=split($0, a, "|")
          for (i=1;i<=n;i++) gsub(/^[ \t\r]+|[ \t\r]+$/, "", a[i])
          if (a[2]==id && a[5]=="DECIDED") found=1 }
        END { exit(found ? 0 : 1) }' "$1"
}

# Set the Status/By/Date cells of the row `id` in place, keeping the table.
set_decision() {
    local f="$1" id="$2" name="$3" date="$4" tmp
    tmp=$(mktemp "${f}.XXXXXX") || return 1
    if awk -v id="$id" -v name="$name" -v date="$date" '
            { n=split($0, a, "|")
              for (i=1;i<=n;i++) gsub(/^[ \t\r]+|[ \t\r]+$/, "", a[i])
              if (a[2]==id) {
                  a[5]="DECIDED"; a[6]=name; a[7]=date
                  line="|"
                  for (i=2;i<=n-1;i++) line=line " " a[i] " |"
                  print line
                  next
              }
              print }' "$f" >"$tmp"; then
        mv "$tmp" "$f"
    else
        rm -f "$tmp"
        return 1
    fi
}

digest=$(sha256 "$file")
[ -n "$digest" ] || { echo "cc-approve: cannot compute the digest of $file" >&2; exit 1; }

# The gate the person's row must make pass; it also offers the exact ROW
# line, so nothing here is typed by hand.
out=$("$lint" --barrier "$prefix" 2>&1)
gate_rc=$?
if [ "$gate_rc" -eq 0 ]; then
    echo "cc-approve: the gate passes: nothing to approve for $gate" >&2
    exit 0
fi
if [ -n "$decision" ] && decision_is_decided "$decisions" "$decision"; then
    echo "cc-approve: $decision is already DECIDED in $decisions: nothing to do" >&2
    exit 1
fi

row=$(printf '%s\n' "$out" | awk -v k="$key" 'index($0, "ROW " k "\t")==1 { print; exit }')
if [ -n "$row" ]; then
    IFS=$'\t' read -r _ r_sha r_origin r_src _ _ r_date <<<"$row"
    r_date=${r_date%% *}
else
    case "$key" in
        outline) r_sha="$digest"; r_origin=code; r_src=- ;;
        *) echo "cc-approve: the gate offers no row for $key: nothing to approve" >&2; exit 1 ;;
    esac
fi

# A digest the gate offered for an older text than the file now holds is a
# stale approval: never write it.
if [ "$r_sha" != "$digest" ]; then
    echo "cc-approve: stale digest for $key: the gate offers $r_sha, $file now has $digest" >&2
    echo "cc-approve: the text changed since the hold; read it again" >&2
    exit 1
fi

reviews=$(printf '%s\n' "$out" | grep '^INFO C-B5 intent review of this digest: ' || true)
# The identified lines of the intent (design/more-proofs-4.md §3.2): what the
# person should know of the components, their lifecycles, the properties and
# the references before approving the text.
intent=""
if [ "$key" = architecture ]; then
    intent=$(printf '%s\n' "$out" | grep -E '^(FAIL|WARN) C-B(8|9|10) ' || true)
fi

echo "gate:    $gate"
echo "file:    $file"
echo "sha256:  $digest"
echo "origin:  $r_origin"
if [ "$r_src" != "-" ]; then
    echo "sources: $r_src  (the admissible sources digest)"
fi
if [ -n "$reviews" ]; then
    printf '%s\n' "$reviews"
fi
if [ -n "$intent" ]; then
    echo
    echo "The identified lines of the intent (rules C-B8 to C-B10):"
    printf '%s\n' "$intent"
fi
echo
echo "Open $file (and the sources) before you answer."
echo

printf 'Approve %s (sha256 %s) as %s? [y/N] ' "$file" "$digest" "$gate"
read -r ok || ok=""
case "$ok" in y|Y|yes|YES) ;; *) echo "cc-approve: nothing written"; exit 0 ;; esac

printf 'Your name for the human row (human:<name>)? '
read -r name || name=""
if [ -z "$name" ]; then
    echo "cc-approve: a name is required: nothing written" >&2
    exit 1
fi

dec=""
if [ -n "$decision" ]; then
    printf 'Decision to set to DECIDED in DECISIONS.md (%s)? ' "$decision"
    read -r dec || dec=""
    [ -n "$dec" ] || dec="$decision"
fi

date=$(date +%F)
cells=("$key" "$digest" "$r_origin" "$r_src" "-" "human:$name" "$date")
echo
echo "The row to append to $barrier:"
printf '  %s\n' "$(IFS=$'\t'; echo "${cells[*]}")"
printf 'Write this row? [y/N] '
read -r write || write=""
case "$write" in y|Y|yes|YES) ;; *) echo "cc-approve: nothing written"; exit 0 ;; esac

# The file could have changed while the person read it: refuse rather than
# write a row for a text no one approved.
now=$(sha256 "$file")
if [ "$now" != "$digest" ]; then
    echo "cc-approve: $file changed while you read it (was $digest, now $now): nothing written" >&2
    exit 1
fi

printf '%s\n' "$(IFS=$'\t'; echo "${cells[*]}")" >>"$barrier"
if [ -n "$dec" ]; then
    set_decision "$decisions" "$dec" "$name" "$date" || {
        echo "cc-approve: the row is written but $decisions could not be updated" >&2
        exit 1
    }
fi

echo
echo "cc-approve: re-running the gate"
"$lint" --barrier "$prefix"
echo "cc-approve: gate exit $?"
