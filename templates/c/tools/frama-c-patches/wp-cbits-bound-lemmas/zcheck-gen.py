#!/usr/bin/env python3
"""Generate the Z statement of a cbits axiom (design/wp-cbits-mask-partition.md §2.3).

    zcheck-gen.py [--patch FILE] [--table FILE] <axiom>               print the statement
    zcheck-gen.py [--patch FILE] [--table FILE] --check-file <axiom>  print Check_<axiom>.v
    zcheck-gen.py [--readme FILE] --rows      the README's axiom table: axiom, form, compared
    zcheck-gen.py [--patch FILE] --axioms     the axioms the patch adds, one per line
    zcheck-gen.py [--patch FILE] --declared F the axioms of the patch that the Why3 file F
                                              does not declare (exit 0 all declared, 3 none, 1 some)
    zcheck-gen.py [--readme FILE] [--table FILE] --signatures
                                              exit 1, naming each, when a signature is not that of
                                              a login of SIGNERS (next to the table)
    zcheck-gen.py [--patch FILE] --rebuild S  the file the patch makes of S, from the hunks read here

The axiom's text is read from cbits.mlw.patch as Why3 reads it (patch_axioms)
and translated token by token: the identity tokens are copied, every other
token must be the head of a row of z-translation.tsv. The first token that is
neither is named on standard error and the exit status is 1. No tool is run:
the comparison with the `_Z` lemma is Coq's (the check file).

Exit: 0 printed, 1 refused (an unknown token, a malformed axiom or table),
2 usage error.
"""
import datetime
import os
import re
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_']*\Z")
NAME = re.compile(r"[a-z][a-z0-9_]*\Z")
# Tokens of an axiom, longest operators first; anything else is refused.
TOKEN = re.compile(r"\s*(->|<->|/\\|\\/|<=|>=|<>|[A-Za-z_][A-Za-z0-9_']*|[0-9]+|[-+*=<>()\[\].:,|^%/~&!])")
# Copied unchanged: same meaning and precedence in Why3 and in Coq's Z_scope.
IDENTITY_OPS = {"+", "-", "*", "=", "<>", "<", "<=", "->", "/\\", "\\/", "(", ")"}
TABLE_HEADER = ["symbol", "arity", "why3", "z", "defined_at", "reviewed"]
PLACEHOLDERS = ["u", "v"]


class Refused(Exception):
    pass


def read_table(path):
    """symbol -> (arity, z template). Every row is checked, a bad one refuses all."""
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.read().split("\n")
    except OSError as e:
        raise Refused(f"cannot read the translation table {path}: {e.strerror}")
    if lines and lines[-1] == "":
        lines.pop()
    if not lines or lines[0].split("\t") != TABLE_HEADER:
        raise Refused(f"{path}: the header is not {' '.join(TABLE_HEADER)}")
    table = {}
    for n, line in enumerate(lines[1:], 2):
        cells = line.split("\t")
        if len(cells) != len(TABLE_HEADER) or any(c != c.strip() or not c for c in cells):
            raise Refused(f"{path}:{n}: a row has {len(TABLE_HEADER)} non-empty cells with no outer blanks")
        sym, arity, _why3, z, _at, _rev = cells
        if sym == "forall":
            if arity != "binder" or z != "forall … : Z,":
                raise Refused(f"{path}:{n}: the binder row is `forall binder … forall … : Z,`")
            table[sym] = ("binder", z)
            continue
        if not NAME.match(sym) or not arity.isdigit() or not 1 <= int(arity) <= len(PLACEHOLDERS):
            raise Refused(f"{path}:{n}: symbol {sym!r} or arity {arity!r} is malformed")
        if sym in table:
            raise Refused(f"{path}:{n}: symbol {sym} has two rows")
        k = int(arity)
        for i, ph in enumerate(PLACEHOLDERS):
            if len(re.findall(rf"\b{ph}\b", z)) != (1 if i < k else 0):
                raise Refused(f"{path}:{n}: the Z form of {sym} must use each of {PLACEHOLDERS[:k]} once")
        table[sym] = (arity, z)
    if "forall" not in table:
        raise Refused(f"{path}: no binder row (symbol forall)")
    return table


# Why3 keywords that start (or end) a top-level declaration: an axiom's text runs
# from its `:` to the first of them, as Why3 reads it.
KEYWORDS = {"axiom", "lemma", "goal", "function", "predicate", "constant", "use", "clone", "type",
            "let", "val", "meta", "theory", "module", "end", "import", "export", "scope",
            "namespace", "inductive", "coinductive", "exception"}
LEX = re.compile(r"[A-Za-z_][A-Za-z0-9_']*|[0-9][0-9A-Za-z_]*|\S")


def comment_spans(text):
    """The spans of the Why3 comments (* ... *) of text, nested ones merged. `(*)` opens
    nothing, outside a comment (the operator) or inside. An unbalanced comment is refused."""
    spans, depth, i, start = [], 0, 0, 0
    while i < len(text):
        if text.startswith("(*)", i):   # the operator outside a comment, nothing inside (Why3's lexer)
            i += 3
        elif text.startswith("(*", i):
            if not depth:
                start = i
            depth += 1
            i += 2
        elif text.startswith("*)", i):
            if not depth:
                raise Refused("a `*)` closes no comment")
            depth -= 1
            i += 2
            if not depth:
                spans.append((start, i))
        else:
            i += 1
    if depth:
        raise Refused("a comment is not closed")
    return spans


def odd_blank(c):
    """A control character other than TAB, LF and CR (NUL, VT, FF, U+001C-U+001F, DEL, ...) or
    a blank that is not an ASCII one (U+00A0, U+2000-U+200B, U+FEFF, ...): Why3 refuses each,
    Python's \\s and split() would read some as a space."""
    if ord(c) < 0x20 or ord(c) == 0x7F:
        return c not in "\t\n\r"
    return ord(c) > 127 and (c.isspace() or unicodedata.category(c) in ("Zs", "Zl", "Zp", "Cf", "Cc"))


def parse_patch(patch, text=None):
    """The hunks of a unified patch of one file that only adds lines:
    [(old start, old length, [(kind, line)])], kind `add` or `ctx`. Every line is consumed:
    the first line is the `--- ` header, the second `+++ `, then hunks only, to the end.
    Text before the header (a normal, ed or context diff, a headerless hunk: GNU patch would
    apply it), a removed line, a `\\ No newline` line, a second file, a count that does not
    match and a non-ASCII blank are refused. text: the patch's text, else read from patch."""
    if text is None:
        try:
            with open(patch, encoding="utf-8", newline="") as f:
                text = f.read()
        except (OSError, UnicodeDecodeError) as e:
            raise Refused(f"cannot read {patch}: {e.__class__.__name__}")
    bad = [c for c in text if odd_blank(c)]
    if bad:
        raise Refused(f"{patch}: a non-ASCII blank or control character (U+{ord(bad[0]):04X})")
    lines = text.split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    if len(lines) < 2 or not lines[0].startswith("--- ") or not lines[1].startswith("+++ "):
        raise Refused(f"{patch}: the first two lines are not the `--- `/`+++ ` header "
                      "(text before the header would be applied by patch, unread)")
    i = 2
    hunks = []
    while i < len(lines):
        m = re.fullmatch(r"@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@(?: .*)?", lines[i])
        if not m:
            raise Refused(f"{patch}:{i + 1}: not a hunk header: {lines[i][:40]!r}")
        start = int(m.group(1))
        old = int(m.group(2) if m.group(2) is not None else 1)
        new = int(m.group(4) if m.group(4) is not None else 1)
        length = old
        i += 1
        hunk = []
        while old or new:
            if i >= len(lines):
                raise Refused(f"{patch}: a hunk is cut short")
            ln = lines[i]
            if ln.startswith(" ") or ln == "":
                hunk.append(("ctx", ln[1:]))
                old, new = old - 1, new - 1
            elif ln.startswith("+"):
                hunk.append(("add", ln[1:]))
                new -= 1
            elif ln.startswith("-"):
                raise Refused(f"{patch}:{i + 1}: the patch removes a line; it may only add axioms")
            else:
                raise Refused(f"{patch}:{i + 1}: not a line of the hunk: {ln[:40]!r}")
            if old < 0 or new < 0:
                raise Refused(f"{patch}:{i + 1}: the hunk counts do not match")
            i += 1
        hunks.append((start, length, hunk))
    if not hunks:
        raise Refused(f"{patch}: no hunk")
    return hunks


def read_hunks(patch, text=None):
    return [h for _s, _n, h in parse_patch(patch, text)]


def rebuild(patch, stock_path):
    """The file the patch makes of stock_path, from the hunks read here: each hunk at the
    line its header names, its context equal to the stock's (no offset, no fuzz)."""
    try:
        with open(stock_path, encoding="utf-8", newline="") as f:
            stock = f.read()
    except (OSError, UnicodeDecodeError) as e:
        raise Refused(f"cannot read {stock_path}: {e.__class__.__name__}")
    src = stock.split("\n")
    last_nl = bool(src) and src[-1] == ""
    if last_nl:
        src.pop()
    out, pos = [], 0
    for start, length, hunk in parse_patch(patch):
        at = start - 1 if length else start
        if at < pos or at > len(src):
            raise Refused(f"a hunk at line {start} overlaps the previous one or lies past the end")
        out += src[pos:at]
        pos = at
        for kind, ln in hunk:
            if kind == "ctx":
                if pos >= len(src) or src[pos] != ln:
                    raise Refused(f"the context of the hunk at line {start} is not the stock's line {pos + 1}")
                out.append(ln)
                pos += 1
            else:
                out.append(ln)
    out += src[pos:]
    return "\n".join(out) + ("\n" if last_nl else "")


def patch_axioms(patch, patch_text=None):
    """The axioms the patch adds, {name: text}, read as Why3 reads them. Fail closed: the
    added text of a hunk is complete `axiom <name>: <text>` declarations only (no other
    declaration keyword, at any column, several per line or the name on the next line
    included); an axiom's text runs to the next declaration keyword, which must be in the
    hunk; a context line inside it, a comment inside it or a string is refused."""
    out = {}
    for hunk in read_hunks(patch, patch_text):
        text, kinds = "", []
        for kind, ln in hunk:
            text += ln + "\n"
            kinds += [kind] * (len(ln) + 1)
        spans = comment_spans(text)
        blank = list(text)
        for a, b in spans:
            for k in range(a, b):
                if blank[k] != "\n":
                    blank[k] = " "
        toks = [(m.group(0), m.start(), m.end(), kinds[m.start()]) for m in LEX.finditer("".join(blank))]
        for t in toks:
            if t[3] == "add" and (t[0] == '"' or t[0] == "@"):
                raise Refused("a string or an attribute in the added text")
            if t[3] == "add" and not t[0].isascii():
                raise Refused(f"a non-ASCII character in the added text, outside a comment: {t[0]!r}")
        j = 0
        while j < len(toks):
            tok, _s, _e, kind = toks[j]
            if kind != "add":
                j += 1
                continue
            if tok != "axiom":
                raise Refused(f"{tok!r} in the added text: the added text is `axiom <name>:` "
                              "declarations only")
            ls = text.rfind("\n", 0, toks[j][1]) + 1
            if text[ls:toks[j][1]].strip():
                raise Refused("an `axiom` that does not start its line")
            if j + 2 >= len(toks) or not NAME.match(toks[j + 1][0]) or toks[j + 2][0] != ":" \
                    or "\n" in text[toks[j][1]:toks[j + 2][1]]:
                raise Refused("an `axiom` without `<name>:` on its line (lower case, digits, `_`)")
            name = toks[j + 1][0]
            if name in out:
                raise Refused(f"axiom {name} is added twice")
            k = j + 3
            while k < len(toks) and toks[k][0] not in KEYWORDS:
                if toks[k][3] != "add":
                    raise Refused(f"axiom {name}: a context line continues its text")
                k += 1
            if k >= len(toks):
                raise Refused(f"axiom {name}: its end (the next declaration) is not in the hunk")
            if k == j + 3:
                raise Refused(f"axiom {name}: no text")
            a, b = toks[j + 3][1], toks[k - 1][2]
            if any(sa < b and a < sb for sa, sb in spans):
                raise Refused(f"axiom {name}: a comment inside its text")
            out[name] = " ".join(text[a:b].split())
            j = k
    if not out:
        raise Refused(f"{patch}: the patch adds no axiom")
    return out


def axiom_text(patch, name):
    axioms = patch_axioms(patch)
    if name not in axioms:
        raise Refused(f"{patch}: no axiom {name}")
    return axioms[name]


def declared(path, names):
    """The names among `names` that `path` (a whole Why3 file) does not declare as an
    `axiom`, `lemma` or `goal`, comments removed and the text read as one line."""
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            text = f.read()
    except OSError as e:
        raise Refused(f"cannot read {path}: {e.strerror}")
    try:
        spans = comment_spans(text)
    except Refused as e:
        raise Refused(f"{path}: {e}")
    parts, last = [], 0
    for a, b in spans:
        parts += [text[last:a], " "]
        last = b
    flat = " ".join(("".join(parts) + text[last:]).split())
    return [n for n in names if not re.search(r"(?:^| )(?:axiom|lemma|goal) " + re.escape(n) + r" ?:", flat)]


LOGIN = re.compile(r"[a-z0-9][a-z0-9-]{0,38}\Z", re.ASCII)
SIGNATURE = re.compile(r"(?P<who>[a-z0-9][a-z0-9-]{0,38}) (?P<date>[0-9]{4}-[0-9]{2}-[0-9]{2})\Z", re.ASCII)


def read_signers(path):
    """The logins of the SIGNERS file: one per line, `#` comments and blank lines aside.
    A line that is not a login refuses the whole file."""
    try:
        with open(path, encoding="ascii") as f:
            lines = f.read().split("\n")
    except (OSError, UnicodeDecodeError) as e:
        raise Refused(f"cannot read the signers file {path}: {e.__class__.__name__}")
    out = set()
    for n, ln in enumerate(lines, 1):
        if not ln or ln.startswith("#"):
            continue
        if not LOGIN.match(ln):
            raise Refused(f"{path}:{n}: not a login ([a-z0-9][a-z0-9-]{{0,38}}): {ln[:40]!r}")
        out.add(ln)
    return out


def signer_refusal(cell, signers, today=None):
    """None if cell is `<login> <YYYY-MM-DD>`, the login listed in SIGNERS and the date a real
    one not after today (UTC); else why not. An allow-list: anything else is refused."""
    if cell == "PENDING-PERSON":
        return "is PENDING-PERSON: no person has checked it yet"
    m = SIGNATURE.match(cell)
    if not m:
        return f"{cell!r} is not `<login> <YYYY-MM-DD>` (login: lower-case ASCII letters, digits, `-`)"
    if m.group("who") not in signers:
        return f"{cell!r}: {m.group('who')} is not a login of the SIGNERS file"
    try:
        d = datetime.date.fromisoformat(m.group("date"))
    except ValueError:
        return f"{cell!r}: {m.group('date')} is not a date"
    if d > (today or datetime.datetime.now(datetime.timezone.utc).date()):
        return f"{cell!r}: the date is after today"
    return None


def signature_findings(readme, table, signers_path=None):
    """Each `reviewed` cell of the translation table and each `compared` cell of the axiom
    table that is not `mechanical` must be the signature of a login of SIGNERS (README,
    Admission). signers_path: default, the SIGNERS file next to the table."""
    f = []
    try:
        signers = read_signers(signers_path or os.path.join(os.path.dirname(os.path.abspath(table)), "SIGNERS"))
    except Refused as e:
        return [str(e)]
    try:
        with open(table, encoding="utf-8") as fh:
            rows = [ln.split("\t") for ln in fh.read().split("\n")[1:] if ln]
    except OSError as e:
        return [f"cannot read {table}: {e.strerror}"]
    for r in rows:
        why = signer_refusal(r[-1], signers) if len(r) == len(TABLE_HEADER) else "a malformed row"
        if why:
            f.append(f"z-translation.tsv, row {r[0]}: reviewed {why}")
    try:
        axrows = readme_rows(readme)
    except Refused as e:
        return f + [str(e)]
    for r in axrows:
        if r[4] != "mechanical":
            why = signer_refusal(r[4], signers)
            if why:
                f.append(f"README axiom table, row {r[0]}: compared {why}")
    return f


def tokens(text):
    out: list[str] = []
    pos = 0
    text = text.rstrip()
    while pos < len(text):
        m = TOKEN.match(text, pos)
        if not m:
            raise Refused(f"unreadable text at: {text[pos:pos + 20]!r}")
        t = m.group(1)
        # A literal with a leading `-` is one token where `-` cannot be binary.
        if t.isdigit() and out and out[-1] == "-" and (len(out) == 1 or not (
                IDENT.match(out[-2]) or out[-2].isdigit() or out[-2].lstrip("-").isdigit() or out[-2] in (")", "]"))):
            out[-1] = "-" + t
        else:
            out.append(t)
        pos = m.end()
    return out


def binder(toks):
    """forall v… : int [trigger]. -> (variables, body tokens)."""
    if not toks or toks[0] != "forall":
        raise Refused("the axiom does not start with forall")
    i, names = 1, []
    while i < len(toks) and IDENT.match(toks[i]):
        names.append(toks[i])
        i += 1
    if not names or toks[i:i + 2] != [":", "int"]:
        raise Refused("the binder is not `forall v… :int`")
    if len(set(names)) != len(names):
        raise Refused("a variable is bound twice")
    i += 2
    if i < len(toks) and toks[i] == "[":
        depth = 0
        while i < len(toks):
            depth += {"[": 1, "]": -1}.get(toks[i], 0)
            i += 1
            if depth == 0:
                break
        if depth:
            raise Refused("the trigger is not closed")
    if i >= len(toks) or toks[i] != ".":
        raise Refused("no `.` after the binder")
    body = toks[i + 1:]
    if not body:
        raise Refused("the axiom has no body")
    return names, body


def outer_parens(text):
    """True when text is one parenthesis: its first `(` closes at its last character."""
    if not (text.startswith("(") and text.endswith(")")):
        return False
    depth = 0
    for i, c in enumerate(text):
        depth += {"(": 1, ")": -1}.get(c, 0)
        if depth == 0:
            return i == len(text) - 1
    return False


class Translator:
    def __init__(self, table, bound):
        self.table, self.bound = table, set(bound)

    def atom(self, toks, i):
        """One argument of an application: (text, next index, wrapped)."""
        if i >= len(toks):
            raise Refused("an application lacks an argument")
        t = toks[i]
        if t == "(":
            depth, j = 0, i
            while j < len(toks):
                depth += {"(": 1, ")": -1}.get(toks[j], 0)
                if depth == 0:
                    break
                j += 1
            if depth:
                raise Refused("unbalanced parentheses")
            inner, wrapped = self.seq(toks[i + 1:j])
            return (inner if wrapped else f"({inner})"), j + 1, True
        if t in self.bound or t.isdigit():
            return t, i + 1, False
        if t.startswith("-") and t[1:].isdigit():
            raise Refused(f"the literal {t} as an argument needs parentheses")
        raise Refused(f"token {t!r} as an argument is neither a variable, a literal nor a parenthesis")

    def seq(self, toks):
        """Translate a token sequence. wrapped: it is one table form already in parentheses."""
        out, i, single = [], 0, None
        while i < len(toks):
            t = toks[i]
            if t in self.bound or t.lstrip("-").isdigit() or t in IDENTITY_OPS - {"(", ")"}:
                out.append(t)
                i += 1
            elif t == "(":
                text, i, _ = self.atom(toks, i)
                out.append(text)
            elif t in self.table and t != "forall":
                arity, z = self.table[t]
                args, i = [], i + 1
                for _ in range(int(arity)):
                    a, i, _ = self.atom(toks, i)
                    args.append(a)
                # One pass over the template: an argument that holds `u` or `v` is never
                # substituted again (a bound variable named u or v is not captured).
                amap = dict(zip(PLACEHOLDERS, args))
                z = re.sub(r"\b(" + "|".join(PLACEHOLDERS) + r")\b", lambda m: amap[m.group(1)], z)
                out.append(z)
                if len(toks) == i and not out[:-1]:
                    single = z
            else:
                raise Refused(f"token {t!r} is neither an identity token nor a table entry")
        if not out:
            raise Refused("empty parentheses")
        text = " ".join(out)
        return text, single is not None and outer_parens(single)


def statement(patch, table_path, name):
    table = read_table(table_path)
    names, body = binder(tokens(axiom_text(patch, name)))
    clash = [v for v in names if v in table or v in ("Z", "forall")]
    if clash:
        raise Refused(f"the bound variable {clash[0]} is a table symbol")
    text, _ = Translator(table, names).seq(body)
    return f"forall {' '.join(names)} : Z, {text}"


def readme_rows(path):
    """The rows of the README's axiom table: [axiom, form, axiom statement, proof statement, compared]."""
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.read().split("\n")
    except OSError as e:
        raise Refused(f"cannot read {path}: {e.strerror}")
    try:
        start = lines.index("### Axiom table")
    except ValueError:
        raise Refused(f"{path}: no section `### Axiom table`")
    head = "| axiom | form | axiom statement | proof statement | compared |"
    if lines[start + 1:start + 3] != [head, "|---|---|---|---|---|"]:
        raise Refused(f"{path}: the axiom table does not start with {head}")
    rows = []
    for line in lines[start + 3:]:
        if not line.startswith("|"):
            break
        if not line.endswith(" |") or line.count("|") != 6:
            raise Refused(f"{path}: a row of the axiom table has not five cells: {line[:60]}")
        cells = [c.strip() for c in line[1:-1].split("|")]
        rows.append([c[1:-1] if len(c) > 1 and c.startswith("`") and c.endswith("`") and c.count("`") == 2 else c
                     for c in cells])
    if not rows:
        raise Refused(f"{path}: the axiom table is empty")
    return rows


def check_file(name, stmt):
    return (
        "Require Import ZArith Lia.\n"
        "Open Scope Z_scope.\n"
        f"Definition stmt_{name} : Prop := {stmt}.\n"
        f"Require AwpZ.{name}_Z.\n"
        f"Lemma check_{name} : stmt_{name}.\n"
        f"Proof. exact AwpZ.{name}_Z.{name}_Z. Qed.\n"
        f"Print Assumptions check_{name}.\n")


def main(argv):
    patch = os.path.join(HERE, "cbits.mlw.patch")
    table = os.path.join(HERE, "z-translation.tsv")
    readme = os.path.join(HERE, "README.md")
    modes, rest, decl = [], [], None
    args = list(argv)
    while args:
        a = args.pop(0)
        if a in ("--check-file", "--rows", "--axioms", "--signatures"):
            modes.append(a)
        elif a in ("--declared", "--rebuild") and args:
            modes.append(a)
            decl = args.pop(0)
        elif a in ("--patch", "--table", "--readme") and args:
            v = args.pop(0)
            if a == "--patch":
                patch = v
            elif a == "--table":
                table = v
            else:
                readme = v
        elif a.startswith("-"):
            print(f"zcheck-gen: unknown option {a}", file=sys.stderr)
            return 2
        else:
            rest.append(a)
    mode = modes[0] if len(modes) == 1 else None
    usage = len(modes) > 1 or (mode in ("--rows", "--axioms", "--signatures", "--declared", "--rebuild") and rest) \
        or (mode in (None, "--check-file") and (len(rest) != 1 or not NAME.match(rest[0])))
    if usage:
        print(__doc__.strip().split("\n\n")[1], file=sys.stderr)
        return 2
    try:
        if mode == "--rows":
            for r in readme_rows(readme):
                print(f"{r[0]}\t{r[1]}\t{r[4]}")
            return 0
        if mode == "--axioms":
            for n in patch_axioms(patch):
                print(n)
            return 0
        if mode == "--declared":
            names = list(patch_axioms(patch))
            missing = declared(decl, names)
            print(f"declared {len(names) - len(missing)} of {len(names)}")
            for n in missing:
                print(n)
            return 0 if not missing else 3 if len(missing) == len(names) else 1
        if mode == "--rebuild":
            sys.stdout.buffer.write(rebuild(patch, decl).encode("utf-8"))
            return 0
        if mode == "--signatures":
            f = signature_findings(readme, table)
            for x in f:
                print(f"zcheck-gen: {x}", file=sys.stderr)
            if f:
                print(f"zcheck-gen: {len(f)} signature(s) are not a person's: the maintainer checks each "
                      "row and signs it (README, Admission)", file=sys.stderr)
            return 1 if f else 0
        name = rest[0]
        stmt = statement(patch, table, name)
    except Refused as e:
        print(f"zcheck-gen: {(rest[0] + ': ') if rest else ''}{e}", file=sys.stderr)
        return 1
    sys.stdout.write(check_file(name, stmt) if mode == "--check-file" else stmt + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
