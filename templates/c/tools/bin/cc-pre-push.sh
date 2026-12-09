#!/usr/bin/env bash
# cc-pre-push.sh — the push guard of the cc driver.
#
# The push policy (config/skills/time-loop/references/cc-cycle.md): nothing is
# pushed or published without a recorded human decision. git itself refuses a
# push until every <prefix>-cc7/ directory of the project has a DECISIONS.md
# whose row H6 is DECIDED, by a named person, with the outcome `push` and
# nothing else; only a human writes it. The file is read in one way
# (decisions_form below, the same text as rule C-C17 of bin/cc-lint.sh), and
# a file that is not in the one form that reading knows refuses the push:
#   - DECISIONS.md is one Markdown table: as a reader sees the file (HTML
#     comments and fenced code blocks blanked), the lines that hold a `|` are
#     one block of consecutive lines, each from a `|` in the first column to
#     a final `|`. A table without leading pipes, an indented or quoted row,
#     a second table and a `|` anywhere else refuse the push;
#   - the block starts with one header (first cell `ID`, every column named
#     once) and its delimiter row; no escaped pipe (a backslash before a
#     `|`), which a renderer shows inside a cell and this reading would cut;
#   - no HTML tag outside a comment (`<details>`, `<div hidden>`, `<table>`:
#     a reader cannot tell what it hides), and no comment left open;
#   - exactly one row H6, with as many cells as the header, and one line
#     only that reads as a row H6 in the whole text, counted or not: a second
#     one that is hidden, indented, quoted, without a leading pipe or written
#     `**H6**`, `<b>H6</b>` or `H&#54;` refuses the push;
#   - the By cell is not empty, `-`, or one of the words an agent signs with
#     (rigor-rule, MODEL-INPUT, CODE-DIFFERS, loop, coordinator, agent: the
#     list of rule C-C17 of bin/cc-lint.sh).
#
#   bin/cc-pre-push.sh --install     install the guard (run from the top of a work tree)
#   bin/cc-pre-push.sh --check       print push-guard: EFFECTIVE | INEFFECTIVE (<why>) | NO-REPOSITORY
#   bin/cc-pre-push.sh --hook ROOT   the form the hook calls: exit 0 only if H6 says push
#
# ROOT is the absolute path of the project root, which is the top of the MAIN
# work tree of the repository, also when the script runs in a linked
# worktree: the campaign's DECISIONS.md is the main work tree's, and a
# worktree's checkout never decides a push. In the main work tree ROOT is its
# own top; in a linked worktree it is the first entry of `git worktree list`,
# accepted only when that directory is a work tree of the same repository
# (with `git init --separate-git-dir` it is not: run the script in the main
# work tree). HOOKS is
# $(git rev-parse --path-format=absolute --git-common-dir)/hooks, the one hooks
# directory that the main work tree and every linked worktree share. When git
# reads hooks from elsewhere (a global or system core.hooksPath), --install sets
# core.hooksPath to HOOKS, an absolute path, in this repository's own
# configuration: a relative value would not resolve in a linked worktree. A
# work tree may still read its hooks elsewhere through its own configuration
# (extensions.worktreeConfig, `git config --worktree core.hooksPath`):
# --install removes that value in every work tree, says so, and exits 1 when
# one still reads its hooks elsewhere; --check is EFFECTIVE only when every
# work tree of the repository reads its hooks from HOOKS. A
# pre-push hook that is already there and is not the guard is renamed
# pre-push.chained and still runs after the guard, with the same arguments and
# input. No agent uses `git push --no-verify` or `git -c core.hooksPath=…`,
# which git cannot refuse. The hook runs `python3` from PATH, whatever
# ROCQ_PYTHON_BIN says: without python3 the push is refused.
#
# Exit: --hook 0 allowed, 1 refused; --install 0 installed or NO-REPOSITORY,
# 1 refused (a quote or newline in ROOT, a bare repository or a main work
# tree that cannot be found, pre-push.chained already present,
# pre-push.chained being the guard itself, or a work tree that still reads
# its hooks elsewhere);
# --check 0 EFFECTIVE or NO-REPOSITORY, 1 INEFFECTIVE; 2 usage error.
# --check is EFFECTIVE only when the hook is, byte for byte (cmp), the text
# --install writes: a hook that holds the guard line after `exit 0` is not,
# nor one with a NUL byte anywhere.
set -uo pipefail
PY=python3
usage() { echo "usage: bin/cc-pre-push.sh --install | --check | --hook ROOT" >&2; exit 2; }

hook_mode() {
    local root=$1
    "$PY" - "$root" <<'PYHOOK'
import glob, html, os, re, sys
root = sys.argv[1]

def refuse(msg):
    print(f"cc push guard: {msg}", file=sys.stderr)
    sys.exit(1)

# Every campaign directory decides: one without DECISIONS.md has decided nothing.
dirs = sorted(d for d in glob.glob(os.path.join(glob.escape(root), "*-cc7")) if os.path.isdir(d))
if not dirs:
    refuse("no *-cc7/DECISIONS.md in the project; a push needs row H6 "
           "DECIDED with outcome push, written by a human")

# The words an agent signs a row with (rule C-C17 of bin/cc-lint.sh).
NOT_A_PERSON = {"", "-", "rigor-rule", "model-input", "code-differs", "loop", "coordinator", "agent"}

# --- decisions_form: the same text in bin/cc-lint.sh (rule C-C17) and in
# bin/cc-pre-push.sh (the push guard); tests/test_templates.py compares them.
def decisions_form(text):
    """The one reading of DECISIONS.md. Returns (problems, header, rows):
    the reasons the file is not in the canonical form, the cells of the
    header, and the cells of each row under it. The form is a positive one,
    and anything else is a problem:
      - HTML comments are closed, and outside them the file holds no HTML
        tag (`<details>`, `<div hidden>`, `<table>`, `<b>`): a reader cannot
        tell what a tag hides or shows;
      - as a reader sees the file (comments and fenced code blocks blanked),
        the lines that hold a `|` are one block of consecutive lines, each
        starts with `|` in the first column and ends with `|`, and none
        holds an escaped pipe: no table without leading pipes, no second
        table, no row apart from the table, no cell that a renderer cuts
        elsewhere;
      - the first line of the block is the header (first cell `ID`, every
        column named once), the second its delimiter row with as many
        cells, and no other line is a header or a delimiter row;
      - at most one line of the raw text reads as a row H6, wherever it is
        (hidden, indented, quoted, in a list, without a leading pipe, with
        a marked, tagged or entity-written id), and the row H6 has as many
        cells as the header."""
    problems = []
    def bad(msg):
        if msg not in problems:
            problems.append(msg)
    shown = re.sub(r"<!--.*?-->", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.S)
    if "<!--" in shown:
        bad("an HTML comment that is not closed")
    elif re.search(r"<[A-Za-z/!?]", shown):
        bad("an HTML tag outside a comment (a reader cannot tell what it hides or shows)")
    lines, fence = [], None
    for l in shown.split("\n"):
        m = re.match(r"^\s{0,3}(`{3,}|~{3,})", l)
        if fence is None and m:
            fence = m.group(1)[0] * len(m.group(1))
            lines.append("")
        elif fence is not None:
            if l.strip().startswith(fence) and set(l.strip()) <= {fence[0]}:
                fence = None
            lines.append("")
        else:
            lines.append(l)
    canonical = lambda l: re.fullmatch(r"\|.*\|[ \t\r]*", l) is not None
    delimiter = lambda c: all(re.fullmatch(r":?-+:?", x) for x in c)
    idx = [i for i, l in enumerate(lines) if "|" in l]
    header, rows = None, []
    if not idx:
        bad("no table")
    else:
        if idx != list(range(idx[0], idx[-1] + 1)):
            bad("lines with a `|` in more than one block (keep one table, and no `|` outside it)")
        if not all(canonical(lines[i]) for i in idx):
            bad("a line with a `|` that does not start with `|` in the first column and end with `|`")
        if any("\\|" in lines[i] for i in idx):
            bad("an escaped pipe in the table")
        table = [[c.strip() for c in lines[i].strip()[1:-1].split("|")] for i in idx if canonical(lines[i])]
        if len(table) < 2 or table[0][0] != "ID" or not delimiter(table[1]) or len(table[1]) != len(table[0]):
            bad("the table does not start with its header row (first cell `ID`) and a delimiter row "
                "of as many cells")
        else:
            header, rows = table[0], table[2:]
            if len(set(header)) != len(header):
                bad("the header names a column twice")
            if any(c[0] == "ID" for c in rows):
                bad(f"{1 + sum(c[0] == 'ID' for c in rows)} header rows (first cell `ID`); keep one table")
            if any(delimiter(c) for c in rows):
                bad("a second delimiter row; keep one table")
            for c in rows:
                if c[0] == "H6" and len(c) != len(header):
                    bad(f"row H6 has {len(c)} cells and the header {len(header)}")
            if sum(c[0] == "H6" for c in rows) > 1:
                bad(f"{sum(c[0] == 'H6' for c in rows)} rows H6; keep exactly one")
    n6 = 0
    for line in text.split("\n"):
        s = re.sub(r"^(?:[\s>]|[-+*]\s|\d+[.)]\s)+", "", line)
        if "|" in s:
            # The id as a reader sees it: without HTML tags, entities decoded
            # (`<b>H6</b>`, `H&#54;`), without emphasis or code marks.
            first = html.unescape(re.sub(r"<[^>]*>", "", (s[1:] if s.startswith("|") else s).split("|")[0]))
            if re.sub(r"[\s*_`~]", "", first) == "H6":
                n6 += 1
    if n6 > max(1, sum(c[0] == "H6" for c in rows)):
        bad(f"{n6} lines read as a row H6 (in a comment, a code block, indented, quoted, without a "
            "leading pipe, or with a marked id); keep exactly one in the whole file")
    return problems, header, rows
# --- end of decisions_form

for d in dirs:
    f = os.path.join(d, "DECISIONS.md")
    rel = os.path.relpath(f, root)
    if not os.path.isfile(f):
        refuse(f"{rel} does not exist; every campaign decides H6 (push or no-push) "
               "before any push")
    text = open(f, encoding="utf-8", errors="replace").read()
    problems, header, rows = decisions_form(text)
    if problems:
        refuse(f"{rel} is not in the form the push guard reads: {problems[0]}; DECISIONS.md is one "
               "Markdown table, every line of it from `|` to `|`, and nothing else that holds a `|`")
    verdicts = [dict(zip(header, c)) for c in rows if c[0] == "H6"]
    if len(verdicts) != 1:
        refuse(f"{rel} has {len(verdicts) or 'no'} row{'s' if len(verdicts) > 1 else ''} H6; decide H6 "
               "(push or no-push) on exactly one row before any push")
    status, outcome, by = (verdicts[0].get(k, "") for k in ("Status", "Outcome", "By"))
    # The outcome is exactly `push`: `pushing is forbidden`, `push-back` and
    # `push is forbidden until review` are not a decision to push. A decision
    # names the person who took it.
    if status != "DECIDED" or outcome != "push" or by.casefold() in NOT_A_PERSON:
        refuse(f"row H6 of {rel} is {status or '-'} / {outcome or '-'} / By {by or '-'}; "
               "a human must set it to DECIDED with the outcome push and their name")
sys.exit(0)
PYHOOK
}

# The repository whose work tree the current directory is the top of, or
# nothing (status 1). ROOT is the top of its MAIN work tree, whichever work
# tree this runs in; status 2 when it cannot be found (a bare repository, or a
# linked worktree of a repository made with --separate-git-dir).
repo_state() {
    local here top main gitdir common list
    here=$(pwd -P)
    top=$(git rev-parse --show-toplevel 2>/dev/null) || return 1
    top=$(cd "$top" && pwd -P) || return 1
    [ "$top" = "$here" ] || return 1
    common=$(git rev-parse --path-format=absolute --git-common-dir) || return 1
    gitdir=$(git rev-parse --path-format=absolute --git-dir) || return 1
    HOOKS="$common/hooks"
    READ_FROM=$(git rev-parse --path-format=absolute --git-path hooks)
    if [ "$gitdir" = "$common" ]; then
        # This is the main work tree (also with --separate-git-dir, where
        # `git worktree list` names the git directory instead).
        ROOT=$top
        return 0
    fi
    # A linked worktree: the first entry of the list is the main work tree,
    # or the bare repository (`bare` on its second line), or, with
    # --separate-git-dir, the git directory, which is no work tree.
    list=$(git worktree list --porcelain 2>/dev/null) || return 2
    main=$(printf '%s\n' "$list" | sed -n '1s/^worktree //p')
    if [ -z "$main" ] || [ "$(printf '%s\n' "$list" | sed -n 2p)" = bare ]; then
        return 2
    fi
    ROOT=$(cd "$main" 2>/dev/null && pwd -P) || return 2
    [ "$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null)" = "$ROOT" ] || return 2
    [ "$(git -C "$ROOT" rev-parse --path-format=absolute --git-dir 2>/dev/null)" = "$common" ] || return 2
    return 0
}

# The work trees of the repository that exist on disk, one per line.
work_trees() {
    git worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p' | while IFS= read -r wt; do
        [ -d "$wt" ] && git -C "$wt" rev-parse --show-toplevel >/dev/null 2>&1 && printf '%s\n' "$wt"
    done
    # With --separate-git-dir the list names the git directory, not ROOT.
    printf '%s\n' "$ROOT"
}

# The first work tree that does not read its hooks from HOOKS, with where it
# reads them, or nothing.
stray_work_tree() {
    work_trees | sort -u | while IFS= read -r wt; do
        from=$(git -C "$wt" rev-parse --path-format=absolute --git-path hooks 2>/dev/null)
        if [ "$from" != "$HOOKS" ]; then
            printf '%s reads its hooks from %s\n' "$wt" "${from:-<unknown>}"
            break
        fi
    done
}

# repo_or_exit: NO-REPOSITORY and exit 0, or the refusal of a bare repository.
repo_or_exit() {
    repo_state
    case $? in
        0) return 0 ;;
        1) echo "push-guard: NO-REPOSITORY"; exit 0 ;;
        *) echo "push-guard: refused: the repository has no main work tree to read DECISIONS.md from (a bare repository), or it cannot be found from here (run in the main work tree)" >&2; exit 1 ;;
    esac
}

guard_text() {
    printf '%s\n' '#!/bin/sh' '# cc push guard' \
        "'$ROOT/bin/cc-pre-push.sh' --hook '$ROOT' </dev/null || exit 1" \
        'h=$(dirname "$0")/pre-push.chained' \
        '[ -x "$h" ] && exec "$h" "$@"' \
        'exit 0'
}

# A hook this script wrote, by its second line; NUL bytes are dropped first,
# so that a guard with one is rewritten, not chained after the new guard.
is_guard() { [ -f "$1" ] && tr -d '\000' < "$1" | sed -n 2p | grep -qx '# cc push guard'; }

# Byte for byte the text --install writes. Not "$(cat …)": a command
# substitution drops NUL bytes and trailing newlines.
same_as_guard() { guard_text | cmp -s -- "$1" -; }

case "${1:-}" in
    --hook)
        [ $# -eq 2 ] || usage
        hook_mode "$2"
        exit $?
        ;;
    --install)
        [ $# -eq 1 ] || usage
        repo_or_exit
        case "$ROOT" in
            *"'"*|*$'\n'*) echo "push-guard: refused: the project root holds a quote or a newline" >&2; exit 1 ;;
        esac
        hook="$HOOKS/pre-push"
        if [ -e "$hook" ] && ! is_guard "$hook" && [ -e "$HOOKS/pre-push.chained" ]; then
            echo "push-guard: refused: $hook is not the guard and $HOOKS/pre-push.chained exists; nothing changed" >&2
            exit 1
        fi
        if is_guard "$HOOKS/pre-push.chained"; then
            echo "push-guard: refused: $HOOKS/pre-push.chained is the guard itself and would call itself; remove it" >&2
            exit 1
        fi
        # A work tree's own configuration (extensions.worktreeConfig) overrides
        # the repository's: remove core.hooksPath there, then check every work
        # tree again. `git config --worktree` is the repository's configuration
        # itself when the extension is off, so it is used only when it is on.
        if [ "$(git config --bool extensions.worktreeConfig 2>/dev/null)" = true ]; then
            work_trees | sort -u | while IFS= read -r wt; do
                if git -C "$wt" config --worktree --get core.hooksPath >/dev/null 2>&1; then
                    was=$(git -C "$wt" config --worktree --get core.hooksPath)
                    git -C "$wt" config --worktree --unset-all core.hooksPath &&
                        echo "push-guard: removed core.hooksPath ($was) from the configuration of the work tree $wt"
                fi
            done
        fi
        # Read again: removing this work tree's own value may have been enough.
        READ_FROM=$(git rev-parse --path-format=absolute --git-path hooks)
        if [ "$READ_FROM" != "$HOOKS" ]; then
            git config core.hooksPath "$HOOKS" || exit 1
            echo "push-guard: core.hooksPath was $READ_FROM; set to $HOOKS for this repository"
        fi
        stray=$(stray_work_tree)
        if [ -n "$stray" ]; then
            echo "push-guard: refused: the work tree $stray, not from $HOOKS; a push from it would skip the guard" >&2
            exit 1
        fi
        mkdir -p "$HOOKS" || exit 1
        if [ -e "$hook" ] && ! is_guard "$hook"; then
            mv "$hook" "$HOOKS/pre-push.chained" || exit 1
            echo "push-guard: the existing pre-push hook now runs after the guard, as pre-push.chained"
        fi
        if [ -f "$hook" ] && same_as_guard "$hook" && [ -x "$hook" ]; then
            echo "push-guard: installed (unchanged) $hook"
            exit 0
        fi
        guard_text > "$hook.tmp.$$" && chmod 755 "$hook.tmp.$$" && mv "$hook.tmp.$$" "$hook" || exit 1
        echo "push-guard: installed $hook"
        ;;
    --check)
        [ $# -eq 1 ] || usage
        repo_state
        case $? in
            0) ;;
            1) echo "push-guard: NO-REPOSITORY"; exit 0 ;;
            *) echo "push-guard: INEFFECTIVE (the repository has no main work tree, or it cannot be found from here)"; exit 1 ;;
        esac
        hook="$HOOKS/pre-push"
        why=""
        if [ "$READ_FROM" != "$HOOKS" ]; then
            why="git reads hooks from $READ_FROM, not $HOOKS"
        elif [ ! -f "$hook" ]; then
            why="no $hook"
        elif [ ! -x "$hook" ]; then
            why="$hook is not executable"
        elif ! grep -qxF "'$ROOT/bin/cc-pre-push.sh' --hook '$ROOT' </dev/null || exit 1" "$hook"; then
            why="$hook does not hold the guard line for $ROOT (moved project, or another hook)"
        elif ! same_as_guard "$hook"; then
            # The guard line alone proves nothing: after `exit 0`, or inside
            # `if false`, it never runs. Only the text --install writes counts.
            why="$hook is not the hook --install writes (edited: the guard line may never run); run --install"
        elif is_guard "$HOOKS/pre-push.chained"; then
            why="$HOOKS/pre-push.chained is the guard itself"
        else
            stray=$(stray_work_tree)
            [ -z "$stray" ] || why="the work tree $stray, not from $HOOKS"
        fi
        if [ -n "$why" ]; then
            echo "push-guard: INEFFECTIVE ($why)"
            exit 1
        fi
        echo "push-guard: EFFECTIVE"
        ;;
    *) usage ;;
esac
