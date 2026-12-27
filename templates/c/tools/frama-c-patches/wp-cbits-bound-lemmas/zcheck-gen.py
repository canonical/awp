#!/usr/bin/env python3
"""Generate the Z statement of a cbits axiom (design/wp-cbits-mask-partition.md §2.3).

    zcheck-gen.py [--patch FILE] [--table FILE] <axiom>               print the statement
    zcheck-gen.py [--patch FILE] [--table FILE] --check-file <axiom>  print Check_<axiom>.v
    zcheck-gen.py [--readme FILE] --rows      the README's axiom table: axiom, form, compared

The axiom's text is read from the `+  axiom <name>:` lines of cbits.mlw.patch
and translated token by token: the identity tokens are copied, every other
token must be the head of a row of z-translation.tsv. The first token that is
neither is named on standard error and the exit status is 1. No tool is run:
the comparison with the `_Z` lemma is Coq's (the check file).

Exit: 0 printed, 1 refused (an unknown token, a malformed axiom or table),
2 usage error.
"""
import os
import re
import sys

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


def axiom_text(patch, name):
    """The text of `axiom <name>:` among the added lines of the patch."""
    try:
        with open(patch, encoding="utf-8") as f:
            lines = f.read().split("\n")
    except OSError as e:
        raise Refused(f"cannot read {patch}: {e.strerror}")
    found = []
    i = 0
    while i < len(lines):
        m = re.match(r"\+\s+axiom\s+([A-Za-z_][A-Za-z0-9_']*)\s*:(.*)\Z", lines[i])
        if m and m.group(1) == name:
            text = [m.group(2)]
            i += 1
            # Continuation lines: added lines that start no other declaration.
            while i < len(lines) and lines[i].startswith("+") and lines[i][1:].strip() \
                    and not re.match(r"\s*(axiom|lemma|goal|function|predicate|\(\*)\b", lines[i][1:]) \
                    and not lines[i][1:].lstrip().startswith("(*"):
                text.append(lines[i][1:])
                i += 1
            found.append(" ".join(text))
            continue
        i += 1
    if len(found) != 1:
        raise Refused(f"{patch}: axiom {name} is added {len(found)} times, not once")
    if "(*" in found[0] or "*)" in found[0]:
        raise Refused(f"axiom {name}: a comment inside the statement")
    return found[0]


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
                for ph, a in zip(PLACEHOLDERS, args):
                    z = re.sub(rf"\b{ph}\b", lambda _m: a, z)  # the text as is, no group references
                out.append(z)
                if len(toks) == i and not out[:-1]:
                    single = z
            else:
                raise Refused(f"token {t!r} is neither an identity token nor a table entry")
        if not out:
            raise Refused("empty parentheses")
        text = " ".join(out)
        return text, single is not None and single.startswith("(") and single.endswith(")")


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
    want_file = want_rows = False
    args = list(argv)
    rest = []
    while args:
        a = args.pop(0)
        if a == "--check-file":
            want_file = True
        elif a == "--rows":
            want_rows = True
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
    if want_rows and not rest and not want_file:
        try:
            rows = readme_rows(readme)
        except Refused as e:
            print(f"zcheck-gen: {e}", file=sys.stderr)
            return 1
        for r in rows:
            print(f"{r[0]}\t{r[1]}\t{r[4]}")
        return 0
    if want_rows or len(rest) != 1 or not NAME.match(rest[0]):
        print(__doc__.strip().split("\n\n")[1], file=sys.stderr)
        return 2
    name = rest[0]
    try:
        stmt = statement(patch, table, name)
    except Refused as e:
        print(f"zcheck-gen: {name}: {e}", file=sys.stderr)
        return 1
    sys.stdout.write(check_file(name, stmt) if want_file else stmt + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
