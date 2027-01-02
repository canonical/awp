#!/usr/bin/env bash
# cc-approve.sh — the interactive human approval of a barrier gate (spec §9
# of design/2026-12-16-fix.md).
#
#   bin/cc-approve.sh PREFIX <gate>     e.g. intent-unreviewed, outline-rejected
#   bin/cc-approve.sh PREFIX intent-unreviewed --as-agent-simulated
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
# hold) is refused. A decision already DECIDED is re-stamped when it is stale
# (decisions.md, *A decision does not outlive what it decided*: H2 with no
# human: row for the current digest of the architecture): the script prints
# the digest of the last human: row and the decision's By and Date, then
# appends the row and sets By and Date to the new approver. Nothing else that
# is DECIDED is approved again: the gate refuses the rest (it passes, so there
# is nothing to approve, or it offers no row). It appends one row and sets one
# decision; it never rewrites another row or another gate's file. Run from
# the project root.
#
# --as-agent-simulated (the simulated AO, design/intent-approval-gate.md §6):
# the approval of the intent by an agent that stands in for the person, on
# the person's standing instruction (the bench's AO). It asks nothing: it
# runs the same resolution and the same digest and staleness checks, then
# writes the gate's own ROW line with `human:agent-simulated` and sets H2 to
# DECIDED with By `agent-simulated`. It is run from outside the campaign's
# sessions, like the person path: it is in no role's tool set, it is staged
# into no sandbox, bin/cc-actor.sh never runs it, and the coordinator never
# runs it. Such an approval lifts the hold `intent-unreviewed`, and nothing
# more: cap H2 (R-INTENT) stays active, every report says that the approval
# was agent-simulated, and a person's later run of this script (without the
# flag) replaces it, appending the person's row and re-stamping H2. It never
# replaces a person's approval. Only `intent-unreviewed` has the mode: the
# outline has no cap that could carry the mark, and an H9.<n> or any other
# decision is never one this script sets. (An H9.<n> row DECIDED with By
# `agent-simulated` is written by the bench's own word from outside the
# campaign, not by this script: cc7-sl/references/decisions.md,
# *Agent-simulated H9.<n> rows*.)
#
# Exit: 0 done; 1 refused (a stale digest, a missing file, nothing the gate
# offers to approve); 2 usage error.
set -uo pipefail
# --- f3_loader (bash): the Python block below is the same text as in
# bin/cc-lint.sh; it refuses, before any gate is resolved, a project whose
# format-3 code cannot be verified (see the block's own comment). It runs
# with `python3 -I` and the script's arguments, and keeps the script's
# standard input as descriptor 3 (/dev/null when it is closed), since its
# own is the program: the hook after the block runs the verbs the format-3
# module owns (cc_f3.approve), which end the script with 10 + their exit
# code; every other verb goes on to the text below. Any other failure of
# the block ends the script with 1, as it always has.
{ exec 3<&0; } 2>/dev/null || exec 3</dev/null
"${ROCQ_PYTHON_BIN:-python3}" -I - "$@" <<'PYF3'
import sys
# The hook below uses none of the base names of the interface object.
F3_HOOKLESS = True
# --- f3_loader: the same text in bin/cc-lint.sh, bin/cc-actor.sh,
# bin/cc-model-check.sh and, inside a heredoc, the human approval scribe
# (tests/test_depth3.py test_loader_one_text compares the four copies).
# Depth format 3 of the cc driver keeps its code out of these scripts: it is
# in bin/cc_f3*.py, which only a project generated with
# `auto-wp.py --depth-format 3` holds (templates/depth3/). This block decides,
# before any mode runs, whether that code is loaded:
# - the format is read at the skill pin (the oldest commit that holds
#   config/skills/cleanroom-sl/SKILL.md), as depth_format reads it;
# - at a pinned format of 3 the module is read at the pin and run in a fresh
#   namespace; each hook is handed one interface object (the names of
#   F3_API_NAMES, those of F3_API_LINT, the pin, pin_text, f3_import). That the module uses nothing
#   else of the base program is checked by a test (tests/test_depth3.py
#   test_api): a lint of awp's own code, not a boundary. A module in the work
#   tree that differs from the pin's is refused;
# - when the history shows a sign of format 3, the skill pin must be the one
#   root commit, so that a history forged by a merge cannot move the pin to a
#   format of 2 (`pin-moved`); a rewrite that leaves one root is for the
#   bench's record of the generation commit to find;
# - at any other pinned format nothing is loaded, and a bin/cc_f3*.py in the
#   work tree is refused;
# - when the pin cannot be read, a project that shows any sign of format 3 (a
#   marker above 2, the revision marker, a bin/cc_f3*.py, in the work tree or
#   at HEAD) is refused as unverifiable; a project of format 1 or 2 shows
#   none and runs as before.
# Every refusal prints `format-3: <word> (<detail>)` on both streams and
# exits 1, in every mode. Run from the project root.
F3_MARKER = "config/skills/cleanroom-sl/references/depth-format"
F3_REVISION = "config/skills/cleanroom-sl/references/depth-format-3-revision"
F3_MODULE = "bin/cc_f3.py"
F3_KNOWN = 3
F3_API_NAMES = ("depth_format", "die")
# Names only bin/cc-lint.sh defines: in the other scripts each is a stand-in
# that refuses with api-missing when a module calls it.
F3_API_LINT = ("Baseline", "Campaign", "compute_sources", "Intent")

def f3_load():
    """(module or None, (word, detail) or None)."""
    import os as os_, re as re_, subprocess as sp_, sys as sys_, types as types_
    def run(*args):
        try:
            r = sp_.run(["git", "--no-replace-objects", "--no-optional-locks", *args],
                        capture_output=True, stdin=sp_.DEVNULL)
        except OSError:
            return None
        return r.stdout if r.returncode == 0 else None
    def text(b):
        return None if b is None else b.decode("utf-8", "replace").strip()
    def fmt_of(t):
        return int(t) if t is not None and re_.fullmatch(r"[1-9][0-9]{0,3}", t) else None
    def local_modules(d):
        b = os_.path.join(d, "bin")
        try:
            names = os_.listdir(b)
        except OSError:
            return []
        return sorted(os_.path.join("bin", n) for n in names if n.startswith("cc_f3"))
    top = text(run("rev-parse", "--show-toplevel"))
    where = pin = None
    if top is None or os_.path.realpath(top) != os_.path.realpath("."):
        where = "no repository" if top is None else "not the top of the repository"
    elif text(run("rev-parse", "--is-shallow-repository")) != "false":
        where = "shallow repository"
    else:
        pins = [x for x in (text(run("log", "--diff-filter=A", "--format=%H", "--",
                                     "config/skills/cleanroom-sl/SKILL.md")) or "").split("\n") if x.strip()]
        if pins:
            pin = pins[-1]
        else:
            where = "no skill pin"
    if pin is None:
        signs = []
        for d in dict.fromkeys(x for x in (".", top) if x):
            try:
                with open(os_.path.join(d, F3_MARKER), encoding="utf-8") as f:
                    if (fmt_of(f.read().strip()) or 0) > 2:
                        signs.append(os_.path.join(d, F3_MARKER))
            except OSError:
                pass
            if os_.path.exists(os_.path.join(d, F3_REVISION)):
                signs.append(os_.path.join(d, F3_REVISION))
            signs += [os_.path.join(d, m) for m in local_modules(d)]
        if top is not None:
            if (fmt_of(text(run("show", f"HEAD:./{F3_MARKER}"))) or 0) > 2:
                signs.append(f"HEAD:{F3_MARKER}")
            if run("cat-file", "-e", f"HEAD:./{F3_REVISION}") is not None:
                signs.append(f"HEAD:{F3_REVISION}")
            signs += [f"HEAD:{n}" for n in (text(run("ls-tree", "--name-only", "HEAD", "./bin/")) or "").split("\n")
                      if re_.fullmatch(r"(.*/)?cc_f3[^/]*", n)]
        if signs:
            return None, ("unverifiable", f"{where}: {signs[0]}; format 3 is read at the skill pin of a full "
                                          "clone, from the project root (`git fetch --unshallow`)")
        return None, None
    if run("log", "-1", "--full-history", "--format=%H", "--", F3_REVISION, F3_MODULE) not in (None, b""):
        roots = (text(run("rev-list", "--max-parents=0", "HEAD")) or "").split()
        if roots != [pin]:
            return None, ("pin-moved", f"the history holds format 3, and the skill pin {pin[:12]} is not its one "
                                       f"root commit ({len(roots)} root commits): the pin cannot be trusted")
    fmt = fmt_of(text(run("show", f"{pin}:{F3_MARKER}")))
    if fmt is not None and fmt > F3_KNOWN:
        return None, ("format-unsupported", f"the pin {pin[:12]} gives depth format {fmt}; these scripts know "
                                            f"the formats up to {F3_KNOWN}")
    local = local_modules(".")
    if fmt != 3:
        if local:
            return None, ("unexpected-module", f"{local[0]}: the pin {pin[:12]} is not of depth format 3, and no "
                                               "generator writes that file here")
        return None, None
    def pin_blob(path):
        return run("show", f"{pin}:{path}")
    blob = pin_blob(F3_MODULE)
    if blob is None:
        return None, ("module-missing", f"the pin {pin[:12]} is of depth format 3 and holds no {F3_MODULE}")
    for path in local:
        if not os_.path.isfile(path) or os_.path.islink(path):
            return None, ("module-changed", f"{path} is not a regular file")
        with open(path, "rb") as f:
            if f.read() != pin_blob(path):
                return None, ("module-changed", f"{path} differs from the pin {pin[:12]}; restore it with "
                                                f"`git checkout {pin[:12]} -- {path}`")
    # The module imports the standard library only, never a file of the
    # project: the project root leaves the search path first.
    while sys_.path and sys_.path[0] in ("", ".", os_.getcwd()):
        del sys_.path[0]
    def pin_text(path):
        return text(pin_blob(path))
    def f3_import(name):
        if not re_.fullmatch(r"cc_f3_[a-z0-9_]+", name):
            raise ValueError(name)
        b = pin_blob(f"bin/{name}.py")
        if b is None:
            raise ImportError(f"the pin {pin[:12]} holds no bin/{name}.py")
        ns_ = {"__name__": name, "__builtins__": __builtins__}
        exec(compile(b.decode("utf-8"), f"{pin[:12]}:bin/{name}.py", "exec"), ns_)
        return types_.SimpleNamespace(**{k: v for k, v in ns_.items() if not k.startswith("__")})
    ns = {"__name__": "cc_f3", "__builtins__": __builtins__}
    exec(compile(blob.decode("utf-8"), f"{pin[:12]}:{F3_MODULE}", "exec"), ns)
    module = types_.SimpleNamespace(**{k: v for k, v in ns.items() if not k.startswith("__")})
    g = globals()
    missing = [n for n in F3_API_NAMES if n not in g]
    if missing and g.get("F3_HOOKLESS") is not True:
        return None, ("api-missing", f"this script defines no {', '.join(missing)}, which the interface of the "
                                     "format-3 module names")
    def absent(name):
        def call(*args, **kwargs):
            sys_.stdout.write(f"format-3: api-missing (this script defines no {name})\n")
            sys_.stderr.write(f"format-3: api-missing (this script defines no {name})\n")
            sys_.exit(1)
        return call
    module.api = types_.SimpleNamespace(pin=pin, pin_text=pin_text, f3_import=f3_import,
                                        **{n: g[n] for n in F3_API_NAMES if n in g},
                                        **{n: g.get(n) or absent(n) for n in F3_API_LINT})
    return module, None

F3, F3_REFUSAL = f3_load()
F3_API = F3.api if F3 is not None else None
if F3_REFUSAL is not None:
    print(f"format-3: {F3_REFUSAL[0]} ({F3_REFUSAL[1]})")
    sys.stderr.write(f"format-3: {F3_REFUSAL[0]} ({F3_REFUSAL[1]})\n")
    sys.exit(1)
# --- end of f3_loader
if F3 is not None: F3.approve(F3_API, sys.argv[1:])
PYF3
f3_rc=$?
exec 3<&-
case "$f3_rc" in
    0) ;;
    1[0-9]) exit $(( f3_rc - 10 )) ;;
    *) exit 1 ;;
esac
# --- end of f3_loader (bash)

# The name of the simulated AO: in the human: row, and as By of the decision.
SIMULATED=agent-simulated

usage() {
    echo "usage: bin/cc-approve.sh PREFIX <gate>" >&2
    echo "       bin/cc-approve.sh PREFIX intent-unreviewed --as-agent-simulated" >&2
    echo "  gate: intent-unreviewed | outline-rejected" >&2
    echo "  --as-agent-simulated: the simulated AO's approval (no questions; human:$SIMULATED)" >&2
    exit 2
}

simulated=""
case $# in
    2) ;;
    3) [ "$3" = --as-agent-simulated ] || usage; simulated=1 ;;
    *) usage ;;
esac
prefix="$1"
gate="$2"
if [ -n "$simulated" ] && [ "$gate" != intent-unreviewed ]; then
    echo "cc-approve: --as-agent-simulated approves intent-unreviewed only; $gate is a person's" >&2
    exit 2
fi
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

# The By and Date cells of the row `id` in the canonical table, tab-separated.
decision_by_date() {
    [ -f "$1" ] || return 0
    awk -v id="$2" '
        { n=split($0, a, "|")
          for (i=1;i<=n;i++) gsub(/^[ \t\r]+|[ \t\r]+$/, "", a[i])
          if (a[2]==id) { by=a[6]; date=a[7] } }
        END { if (by != "") print by "\t" date }' "$1"
}

# 0 when PREFIX-barrier.tsv has a human: row for `key` at `digest`: the
# predicate of cc-lint.sh (current_rows, then approved_by "human").
has_human_row() {
    awk -F'\t' -v k="$2" -v d="$3" '
        $1==k && $2==d && index($6, "human:")==1 { found=1 }
        END { exit(found ? 0 : 1) }' "$1"
}

# 0 when that human: row is a person's: one that is not human:agent-simulated.
has_person_row() {
    awk -F'\t' -v k="$2" -v d="$3" -v s="human:$SIMULATED" '
        $1==k && $2==d && index($6, "human:")==1 && $6!=s { found=1 }
        END { exit(found ? 0 : 1) }' "$1"
}

# The cells 1 to 4 of the last human:agent-simulated row for `key` at
# `digest`, tab-separated, or nothing: the row a person's approval replaces.
simulated_row() {
    awk -F'\t' -v k="$2" -v d="$3" -v s="human:$SIMULATED" '
        $1==k && $2==d && $6==s { r=$1 "\t" $2 "\t" $3 "\t" $4 }
        END { if (r != "") print r }' "$1"
}

# The digest of the last human: row for `key` in PREFIX-barrier.tsv, or nothing.
last_human_digest() {
    awk -F'\t' -v k="$2" '
        $1==k && length($2)==64 && $2 !~ /[^0-9a-f]/ && index($6, "human:")==1 { d=$2 }
        END { if (d != "") print d }' "$1"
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
# A person replaces the simulated AO's approval of the text as it is now
# (the gate passes on it, or fails for another reason, and offers no row):
# the person's row repeats the cells of the simulated row.
replace=""
if [ -z "$simulated" ] && [ "$key" = architecture ] && ! has_person_row "$barrier" "$key" "$digest"; then
    replace=$(simulated_row "$barrier" "$key" "$digest")
fi
if [ "$gate_rc" -eq 0 ] && [ -z "$replace" ]; then
    echo "cc-approve: the gate passes: nothing to approve for $gate" >&2
    exit 0
fi
row=$(printf '%s\n' "$out" | awk -v k="$key" 'index($0, "ROW " k "\t")==1 { print; exit }')
if [ -n "$replace" ]; then
    IFS=$'\t' read -r _ r_sha r_origin r_src <<<"$replace"
elif [ -n "$row" ]; then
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

# A decision already DECIDED is approved again only when it is stale: no
# human: row for the digest the file has now (cc-lint.sh decision_state). A
# gate that offers the ROW line has none; the check is repeated here so that
# a fresh DECIDED decision is never re-stamped.
restamp=""
if [ -n "$replace" ]; then
    IFS=$'\t' read -r old_by old_date <<<"$(decision_by_date "$decisions" "$decision")"
    restamp="$key ${digest:0:12} is approved by human:$SIMULATED only (a simulated AO; $decision By ${old_by:--} ${old_date:--}): your approval replaces it"
elif [ -n "$decision" ] && decision_is_decided "$decisions" "$decision"; then
    if has_human_row "$barrier" "$key" "$digest"; then
        echo "cc-approve: $decision is DECIDED and $key has a human: row for ${digest:0:12}: nothing to do" >&2
        exit 1
    fi
    old=$(last_human_digest "$barrier" "$key")
    IFS=$'\t' read -r old_by old_date <<<"$(decision_by_date "$decisions" "$decision")"
    restamp="$decision is DECIDED but stale (no human: row for ${digest:0:12}; last approved ${old:0:12}"
    [ -n "$old" ] || restamp="${restamp}-"
    restamp="$restamp by ${old_by:--} ${old_date:--}): re-approving"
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
if [ -n "$restamp" ]; then
    echo "cc-approve: $restamp"
fi
if [ -n "$intent" ]; then
    echo
    echo "The identified lines of the intent (rules C-B8 to C-B10):"
    printf '%s\n' "$intent"
fi
echo
if [ -n "$simulated" ]; then
    # The simulated AO: no questions. The name and the decision are fixed.
    echo "cc-approve: --as-agent-simulated: the approval of a simulated AO, not of a person;"
    echo "cc-approve: it lifts the hold, cap $decision (R-INTENT) stays active, and a person's"
    echo "cc-approve: bin/cc-approve.sh $prefix $gate replaces it"
    name="$SIMULATED"
    dec="$decision"
    date=$(date +%F)
    cells=("$key" "$digest" "$r_origin" "$r_src" "-" "human:$name" "$date")
    echo "The row to append to $barrier:"
    printf '  %s\n' "$(IFS=$'\t'; echo "${cells[*]}")"
else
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
    # For the intent the simulated AO's name is written by the flag only, so
    # that its row always comes with H2 By agent-simulated. The outline has no
    # flag: the bench's AO still types the name there (its row carries it).
    if [ "$name" = "$SIMULATED" ] && [ "$gate" = intent-unreviewed ]; then
        echo "cc-approve: $SIMULATED is the simulated AO, not a name: use --as-agent-simulated" >&2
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
fi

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
