"""Depth format 3, the approval of the corpus (revision 5).

`bin/cc-approve.sh PREFIX corpus-unreviewed [--as-agent-simulated]` and the
check `bin/cc-approve.sh PREFIX intent-unreviewed` makes first. The script's
loader runs this file at the skill pin (cc_f3.approve), in its own process,
which runs with `python3 -I`; like the rest of bin/cc-approve.sh it is a
human-run scribe: in no role's tool set, staged into no sandbox, never run by
bin/cc-actor.sh or by the coordinator.

corpus-unreviewed:
1. the gate, `bin/cc-lint.sh --corpus PREFIX`, must fail on nothing but the
   hold corpus-unreviewed itself;
2. `bin/cc-lint.sh --f3-corpus approve-check PREFIX` runs in an environment
   built here, not the caller's: only PATH (the fixed APPROVAL_PATH), LC_ALL,
   LANG, an empty HOME and TMPDIR of its own, and the Python that runs this
   file; no proxy, no trust store of the caller, no PYTHON*, GIT_* or
   CC_CORPUS_* variable. It fetches every kept row again from its locator
   (no redirect, no seam), makes each text again from those bytes with the
   recorded extractor (and decides the fetch's refusals again), checks each
   tree row against the documents of the baseline and the baseline's anchor
   against its committed text, and makes the names list again with
   `ctags --options=NONE`;
3. the packet is printed: the record, the refused seeds, the redaction
   counts, the baseline, the tools, the rows of a wiki (R-WIKI-DATE);
4. the person answers (approve, name, write), or, with
   --as-agent-simulated, nothing is asked and the name is agent-simulated;
5. the record of what is bound is written to
   PREFIX-intent/corpus-approval/<sha256>.tsv and the row
   `corpus <sha256 of CORPUS.tsv> documentation <sha256 of the record> -
   human:<name> <date>` is appended to PREFIX-barrier.tsv.

A network that does not answer is the hold corpus-refetch-unavailable: no row
is written, exit 3, and the approval may be run again. A simulated approval
keeps the cap R-CORPUS-ORIGIN (bin/cc-lint.sh --state), which only a person's
row on the same digest lifts. A simulated approval is refused when a person
approved the corpus earlier on another baseline.

intent-unreviewed, run by a person: while the current CORPUS.tsv has no
person's row, the corpus is printed and the person approves it first (the
flow above), or no intent row is written. Then the verb goes back to the base
text. The simulated AO's intent approval is not checked here.

Exit: 0 done; 1 refused; 2 usage; 3 corpus-refetch-unavailable.
"""

import datetime
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

# The PATH of the approval's check: fixed here, never the caller's, so that a
# gs or a ctags the campaign put on PATH is not the one that runs. The system
# directories come first; /usr/local/bin and /opt/homebrew/bin, which a user
# may write on macOS, follow them (for gs and Universal Ctags there), and the
# path of every tool is printed and written in the record.
APPROVAL_PATH = "/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin:/opt/homebrew/bin"
CHECK_SECONDS = 3600
# The two FAIL lines of C-S1 that an approval answers: no row, or rows that no
# longer bind the files.
APPROVAL_FAILS = ("FAIL C-S1 corpus: not approved", "FAIL C-S1 corpus: the approval of ")
APPROVED_BY = "INFO C-S1 corpus: approved by "


def say(msg):
    print(msg)
    sys.stdout.flush()


def refuse(msg, code=1):
    sys.stdout.flush()
    sys.stderr.write(f"cc-approve: {msg}\n")
    return code


def ask(question):
    """One line from the terminal the script was given (file descriptor 3,
    which the bash block keeps before the loader reads its program), read a
    byte at a time so that the base text reads the next answer."""
    sys.stdout.write(question)
    sys.stdout.flush()
    out = b""
    while True:
        try:
            b = os.read(3, 1)
        except OSError:
            return ""
        if not b or b == b"\n":
            return out.decode("utf-8", "replace").strip()
        out += b


def yes(question):
    return ask(question) in ("y", "Y", "yes", "YES")


def clean_env(home):
    return {"PATH": APPROVAL_PATH, "LC_ALL": "C", "LANG": "C", "HOME": home, "TMPDIR": home,
            "ROCQ_PYTHON_BIN": sys.executable}


def run(args, env, seconds=600):
    try:
        return subprocess.run(args, capture_output=True, text=True, env=env, stdin=subprocess.DEVNULL,
                              timeout=seconds)
    except subprocess.TimeoutExpired:
        return subprocess.CompletedProcess(args, 3, "UNAVAILABLE the check did not end in time\n", "")


def manifest(K, prefix):
    """The lines of the packet that show the record."""
    _, rows = K.read_corpus(prefix)
    out = ["The record (id, class, status, locator, bytes, redacted, license):"]
    for r in rows:
        out.append("  " + "  ".join(str(r.get(k, "?")) for k in ("id", "class", "status", "locator", "bytes",
                                                                    "redacted", "license")))
    seeds = K.paths(prefix)["seeds"]
    out.append("The seeds (class, url, source):")
    out += ["  " + l.replace("\t", "  ") for l in (seeds.read_text().split("\n")[1:] if seeds.is_file() else []) if l]
    blocked = [r for r in rows if str(r.get("status", "")).startswith("blocked")]
    out.append(f"Refused: {len(blocked)} rows blocked; redacted words in kept rows: "
               f"{sum(int(r['redacted']) for r in rows if K.kept(r) and str(r.get('redacted', '')).isdigit())}")
    out.append("The screener: no corpus screener in this revision; no document is staged")
    for r in rows:
        if K.kept(r) and str(r.get("locator", "")).startswith("git:"):
            out.append(f"R-WIKI-DATE {r['id']}: the cut-off of a wiki rests on commit dates, which its authors set")
    return out


def person_baselines(K, prefix):
    """The pristine tree (its baseline and toe.json lines) bound by a
    person's earlier approvals, last first."""
    out = []
    for a in reversed(K.barrier_corpus_rows(prefix)):
        if a["approved_by"].startswith("human:") and a["approved_by"] != K.SIMULATED:
            b = K.binding_of(prefix, a)
            tree = tree_of_record(b or [])
            if tree:
                out.append(tree)
    return out


def tree_of_record(lines):
    """The baseline and toe lines of a record, as one text, or None."""
    got = [l for l in lines if l.startswith(("baseline\t", "toe\t"))]
    return "\n".join(got) if len(got) == 2 else None


def gate(prefix, env):
    """(the lint's output, its FAIL lines but those an approval answers, the
    approvers whose row binds the files as they are)."""
    g = run(["bin/cc-lint.sh", "--corpus", prefix], env)
    lines = g.stdout.split("\n")
    other = [l for l in lines if l.startswith("FAIL ") and not l.startswith(APPROVAL_FAILS)]
    if g.returncode not in (0, 1) and not other:
        other = [l for l in lines[-3:] if l] or [f"bin/cc-lint.sh --corpus {prefix} exited {g.returncode}"]
    bound = [l[len(APPROVED_BY):].split(" ")[0] for l in lines if l.startswith(APPROVED_BY)]
    return g, other, bound


def corpus(api, prefix, simulated):
    K = api.f3_import("cc_f3_corpus")
    p = K.paths(prefix)
    if not os.access("bin/cc-lint.sh", os.X_OK):
        return refuse("run from the project root (bin/cc-lint.sh not found)", 2)
    if not p["corpus"].is_file():
        return refuse(f"{p['corpus']}: no corpus (bin/cc-corpus.sh fetch {prefix})")
    barrier = Path(f"{prefix}-barrier.tsv")
    if not barrier.is_file():
        return refuse(f"{barrier}: no such file")
    digest = K.file_sha(p["corpus"])
    home = tempfile.mkdtemp(prefix="cc-approve.")
    try:
        env = clean_env(home)
        _, other, bound = gate(prefix, env)
        # Only a row whose record binds the files as they are counts: one that
        # no longer binds is approved again.
        if any(b != K.SIMULATED for b in bound):
            say(f"cc-approve: the corpus {digest[:12]} is approved by a person: nothing to approve")
            return 0
        if simulated and bound:
            say(f"cc-approve: the corpus {digest[:12]} is approved by the simulated AO: nothing to approve")
            return 0
        if other:
            for l in other:
                say(l)
            return refuse(f"the gate bin/cc-lint.sh --corpus {prefix} fails: nothing is approved")
        say(f"cc-approve: the approval's check runs with PATH={APPROVAL_PATH} and {sys.executable}")
        chk = run(["bin/cc-lint.sh", "--f3-corpus", "approve-check", prefix], env, CHECK_SECONDS)
    finally:
        shutil.rmtree(home, ignore_errors=True)
    lines = [l for l in chk.stdout.split("\n") if l]
    for l in lines:
        if l.startswith(("tool\t", "DIFF ", "UNAVAILABLE ", "ANCHOR ")):
            say(l.replace("\t", " "))
    anchor = next((l[len("ANCHOR "):] for l in lines if l.startswith("ANCHOR ")), None)
    if chk.returncode == 3:
        say(f"cc-approve: hold corpus-refetch-unavailable: a locator could not be fetched again; nothing is "
            f"written, and bin/cc-approve.sh {prefix} corpus-unreviewed may be run again")
        return 3
    if chk.returncode != 0:
        for l in chk.stderr.strip().split("\n")[-3:]:
            if l:
                say(l)
        return refuse("the corpus is not the one its locators, its bytes and the pristine tree give: "
                      "nothing is approved")
    bound = [l for l in lines if l.split("\t")[0] in K.BINDING_KEYS]
    record = "".join(l + "\n" for l in bound + [l for l in lines if l.startswith("tool\t")])
    if K.file_sha(p["corpus"]) != digest or f"corpus\t{digest}" not in bound:
        return refuse(f"{p['corpus']} changed during the check: nothing is approved")
    base = tree_of_record(bound) or "-"
    earlier = person_baselines(K, prefix)
    changed = bool(earlier) and earlier[0] != base
    # A baseline whose anchor is not the committed one is accepted only as a
    # person approved it: by a person now, or, for the simulated AO, when a
    # person's earlier approval bound this very baseline.
    unverified = anchor is not None and not (earlier and earlier[0] == base)
    for l in manifest(K, prefix):
        say(l)
    def shown(tree):
        parts = [l.split("\t")[1:] for l in tree.split("\n")] + [[], []]
        return (f"The baseline (kind, anchor, digest): {' '.join(parts[0])}; the scope (source_dir, scope_dir, "
                f"digest of toe.json's baseline keys): {' '.join(parts[1])}")
    say(shown(base))
    if changed:
        say("A person approved the corpus earlier on another pristine tree. " + shown(earlier[0]))
    say("")
    if simulated:
        if changed:
            return refuse("baseline-changed: a person approved the corpus on another baseline; the simulated AO "
                          "does not approve a new one")
        if unverified:
            return refuse(f"baseline-unverified: {anchor}; the simulated AO does not approve a baseline no "
                          "person approved")
        name = "agent-simulated"
        say("cc-approve: --as-agent-simulated: the approval of a simulated AO, not of a person; it lifts the hold "
            "corpus-unreviewed, cap R-CORPUS-ORIGIN stays active, and a person's "
            f"bin/cc-approve.sh {prefix} corpus-unreviewed lifts it")
    else:
        if changed and not yes("The baseline is not the one you approved before. Approve the new one? [y/N] "):
            say("cc-approve: nothing written")
            return 0
        if unverified and not yes(f"The baseline's anchor is not the committed one ({anchor}). Approve this "
                                  "baseline? [y/N] "):
            say("cc-approve: nothing written")
            return 0
        if not yes(f"Approve {p['corpus']} (sha256 {digest}) as corpus-unreviewed? [y/N] "):
            say("cc-approve: nothing written")
            return 0
        name = ask("Your name for the human row (human:<name>)? ")
        if not name:
            return refuse("a name is required: nothing written")
        if name == "agent-simulated":
            return refuse("agent-simulated is the simulated AO, not a name: use --as-agent-simulated")
        if any(ch in name for ch in "\t\r\n") or any(ord(ch) < 32 for ch in name):
            return refuse("a name holds a tab or a control character: nothing written")
    rec = K.sha(record.encode())
    cells = ["corpus", digest, "documentation", rec, "-", f"human:{name}", datetime.date.today().isoformat()]
    say(f"The row to append to {barrier}:")
    say("  " + "\t".join(cells))
    if not simulated and not yes("Write this row? [y/N] "):
        say("cc-approve: nothing written")
        return 0
    if K.file_sha(p["corpus"]) != digest:
        return refuse(f"{p['corpus']} changed while you read it: nothing written")
    d = K.approval_dir(prefix)
    d.mkdir(parents=True, exist_ok=True)
    (d / f"{rec}.tsv").write_text(record, encoding="utf-8")
    old = barrier.read_bytes()
    barrier.write_bytes(old + (b"" if old.endswith(b"\n") or not old else b"\n") + ("\t".join(cells) + "\n").encode())
    say("")
    say("cc-approve: re-running the gate")
    again = subprocess.run(["bin/cc-lint.sh", "--corpus", prefix], capture_output=True, text=True,
                           stdin=subprocess.DEVNULL)
    sys.stdout.write(again.stdout)
    say(f"cc-approve: gate exit {again.returncode}")
    return 0


def intent(api, prefix):
    """The person's intent approval: the corpus first, when it has no
    person's row for its digest. None hands the verb back to the base text."""
    K = api.f3_import("cc_f3_corpus")
    f = K.paths(prefix)["corpus"]
    if not f.is_file():
        return None
    digest = K.file_sha(f)
    home = tempfile.mkdtemp(prefix="cc-approve.")
    try:
        _, _, bound = gate(prefix, clean_env(home))
    finally:
        shutil.rmtree(home, ignore_errors=True)
    if any(b != K.SIMULATED for b in bound):
        return None
    say(f"cc-approve: the corpus {f} (sha256 {digest}) is "
        f"{'approved by the simulated AO only' if bound else 'not approved, or its approval no longer binds it'}"
        ": a person approves it before the intent, or with it")
    for l in manifest(K, prefix):
        say(l)
    if not yes("Approve the corpus first? [y/N] "):
        return refuse("the intent row is not written while the corpus is not approved by a person "
                      f"(bin/cc-approve.sh {prefix} corpus-unreviewed)")
    rc = corpus(api, prefix, False)
    if rc != 0:
        return rc
    home = tempfile.mkdtemp(prefix="cc-approve.")
    try:
        _, _, bound = gate(prefix, clean_env(home))
    finally:
        shutil.rmtree(home, ignore_errors=True)
    if not any(b != K.SIMULATED for b in bound):
        return refuse("the corpus is not approved by a person: the intent row is not written")
    return None


def main(api, argv):
    """argv: PREFIX VERB [--as-agent-simulated]. An exit code, or None to
    hand the verb back to the base text."""
    if len(argv) > 3 or (len(argv) == 3 and argv[2] != "--as-agent-simulated"):
        if argv[1] == "intent-unreviewed":
            # The base text's usage, refused here before any check.
            return refuse("usage: bin/cc-approve.sh PREFIX intent-unreviewed [--as-agent-simulated]", 2)
        return refuse("usage: bin/cc-approve.sh PREFIX corpus-unreviewed [--as-agent-simulated]", 2)
    prefix, verb, simulated = argv[0], argv[1], len(argv) == 3
    if verb == "corpus-unreviewed":
        return corpus(api, prefix, simulated)
    if verb == "intent-unreviewed" and not simulated:
        return intent(api, prefix)
    return None
