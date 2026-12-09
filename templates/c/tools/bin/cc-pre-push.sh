#!/usr/bin/env bash
# cc-pre-push.sh — the push guard of the cc driver.
#
# The push policy (config/skills/time-loop/references/cc-cycle.md): nothing is
# pushed or published without a recorded human decision. git itself refuses a
# push until every <prefix>-cc7/ directory of the project has a DECISIONS.md
# whose row H6 is DECIDED, by a named person, with the outcome `push` and
# nothing else; only a human writes it. The row is read as a reader sees the
# file, and a file that could be read in two ways refuses the push:
#   - a row inside an HTML comment, a fenced code block or an indented code
#     block (four spaces or a tab) does not count;
#   - exactly one row H6 may occur in the whole text, counted or not: a second
#     one that is hidden, indented, written `**H6**` or placed before the
#     table header refuses the push, and so does an HTML comment that is not
#     closed; the id is compared as a reader sees it (`<b>H6</b>` and `H&#54;`
#     are H6);
#   - the file holds one table header (a row whose first cell is `ID`), which
#     names no column twice, and the row H6 has as many cells as the header;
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
# --check is EFFECTIVE only when the hook is, byte for byte, the text
# --install writes: a hook that holds the guard line after `exit 0` is not.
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

def cells(line):
    """The cells of a table row. A line indented by four spaces or a tab is
    code, not a row."""
    if not re.match(r"^ {0,3}\|", line):
        return None
    s = line.strip()
    s = s[1:-1] if s.endswith("|") else s[1:]
    return [c.strip() for c in s.split("|")]

def raw_h6(text):
    """The lines of the raw text that a reader could take for a row H6,
    wherever they are: indented, quoted, in a comment or a code block, and
    with the id in emphasis or code marks, in HTML tags or written with a
    character entity."""
    n = 0
    for line in text.split("\n"):
        s = re.sub(r"^[\s>]+", "", line)
        if s.startswith("|"):
            first = html.unescape(re.sub(r"<[^>]*>", "", s[1:].split("|")[0]))
            if re.sub(r"[\s*_`~]", "", first) == "H6":
                n += 1
    return n

def visible(text):
    """Markdown as a reader sees it (the rule of bin/cc-lint.sh): HTML
    comments and the lines of fenced code blocks are blanked."""
    text = re.sub(r"<!--.*?-->", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.S)
    out, fence = [], None
    for l in text.split("\n"):
        m = re.match(r"^\s{0,3}(`{3,}|~{3,})", l)
        if fence is None and m:
            fence = m.group(1)[0] * len(m.group(1))
            out.append("")
            continue
        if fence is not None:
            if l.strip().startswith(fence) and set(l.strip()) <= {fence[0]}:
                fence = None
            out.append("")
            continue
        out.append(l)
    return out

for d in dirs:
    f = os.path.join(d, "DECISIONS.md")
    rel = os.path.relpath(f, root)
    if not os.path.isfile(f):
        refuse(f"{rel} does not exist; every campaign decides H6 (push or no-push) "
               "before any push")
    text = open(f, encoding="utf-8", errors="replace").read()
    if "<!--" in re.sub(r"<!--.*?-->", "", text, flags=re.S):
        refuse(f"{rel} holds an HTML comment that is not closed; a reader cannot tell "
               "which rows it hides")
    header, verdicts, headers = None, [], 0
    for line in visible(text):
        c = cells(line)
        if not c:
            continue
        if c[0] == "ID":
            # One table: a second header would let a row be read under either.
            headers += 1
            header = header or c
            continue
        if header and c and c[0] == "H6":
            if len(c) != len(header):
                refuse(f"row H6 of {rel} has {len(c)} cells and the header {len(header)}; "
                       "a reader cannot tell which cell is the outcome")
            row = dict(zip(header, c))
            verdicts.append((row.get("Status", ""), row.get("Outcome", ""), row.get("By", "")))
    if headers > 1:
        refuse(f"{rel} has {headers} header rows (first cell ID); keep one table")
    if header and len(set(header)) != len(header):
        refuse(f"the header of {rel} names a column twice")
    if len(verdicts) > 1:
        refuse(f"{rel} has {len(verdicts)} rows H6; keep exactly one")
    if not verdicts:
        refuse(f"{rel} has no row H6; decide H6 (push or no-push) before any push")
    if raw_h6(text) != 1:
        refuse(f"{rel} holds {raw_h6(text)} lines that read as a row H6 (in a comment, a code "
               "block, indented, or with a marked id) and only one counts; keep exactly "
               "one row H6 in the whole file")
    status, outcome, by = verdicts[0]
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

is_guard() { [ -f "$1" ] && sed -n 2p "$1" | grep -qx '# cc push guard'; }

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
        if [ -f "$hook" ] && [ "$(cat "$hook"; echo x)" = "$(guard_text; echo x)" ] && [ -x "$hook" ]; then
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
        elif [ "$(cat "$hook"; echo x)" != "$(guard_text; echo x)" ]; then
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
