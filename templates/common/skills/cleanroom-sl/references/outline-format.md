# The outline `PREFIX-fun.json` and the screener's answer

The outline is the first input of the model. It describes what the code
**does**, in English. It is written by Author A, who reads the C, so it
crosses the barrier only after a code-blind screener (or a human) has
accepted it as descriptive English.

## Shape

```json
{
  "fun": {
    "<function name>": {
      "description": "…", "input": "…", "output": "…", "assumptions": "…"
    }
  },
  "oddities": { "<function name>": "…" }
}
```

- **One key per function name** defined in the scope. A name defined several
  times (a static function in two files) has **one** entry that describes
  each definition and names its file.
- **The four fields** are non-empty strings of descriptive English:
  - `description`: what the function does, step by step if needed;
  - `input`: its parameters and the state it reads;
  - `output`: its result and the state it writes;
  - `assumptions`: what it takes for granted of its caller or environment.
- **Not allowed in a field:** formal notation (quantifiers, ACSL or Lean
  syntax), a code block, a copy of the code, and any statement of what the
  function *should* do or whether it is secure. A field says what the code
  does, even when that looks wrong.
- **Oddities.** Behaviours that looked wrong are recorded under `oddities`,
  keyed by a function of `fun`, as an observation with its source location
  (`file:line: …`) and without a verdict ("returns before freeing the
  buffer", not "leaks memory, a bug").

## The function list

The list of functions is extracted **mechanically** by the coordinator, never
by Author A: `PREFIX-cc7/repro/functions.txt`, one name per line, the names
of the functions defined in files under the scope. The extraction does not
know the build configuration, so on the first pass Author A describes every
listed name. Once the build of step 3 has shown which names it leaves out
(code under `#if 0`, an unbuilt port, tests), they go to
`PREFIX-cc7/repro/functions-excluded.txt`; an entry for such a name is
allowed and not required.

## The screener

The screener is code-blind: it sees the outline as `outline.json` in its
stage and this file, nothing else. It cannot tell whether a description is
accurate; it checks that the outline is fit to cross the barrier:

- each entry reads as a description of behaviour;
- no entry states intent or a security judgment ("must", "should",
  "securely", "correctly validates"), except that in `assumptions` "must"
  and "should" describe what the function takes for granted of its caller
  ("the caller must pass a readable buffer"): that is a description, and
  is not a reason to reject;
- no entry copies code (statements, expressions, macro bodies);
- no field holds formal notation.

Its answer is `answer.md` in the stage:

```
accepted
```

or

```
rejected
<key>: <reason>
<key>: <reason>
```

one line per entry to rewrite, with the outline key and a short reason. After
a rejection Author A rewrites those entries and a **new** screener reads the
whole file again. Three rejections in a row are the hold `outline-rejected`.

## Rules of `bin/cc-lint.sh --outline FILE [--functions LIST [--exclude LIST]]`

| Check | Rule | Severity |
|---|---|---|
| C-O0 | The file is a JSON object with exactly the keys `fun` and `oddities`, both objects, and no object of the file repeats a key (JSON keeps the last one silently) | FAIL, precondition |
| C-O1 | Every entry of `fun` is an object with exactly the four keys `description`, `input`, `output`, `assumptions`, each a non-empty string | FAIL |
| C-O2 | Every key of `oddities` is a key of `fun`, and its value is a non-empty string | FAIL |
| C-O3 | With `--functions LIST` (one name per line; duplicates ignored): every key of `fun` is in the list (no invented function), and every name of the list that is not in the `--exclude` list is a key of `fun` (no missing function). An empty list fails: the extraction found nothing (a `ctags` that is not Universal Ctags prints nothing and exits 0) | FAIL |
| C-O4 | No math in a `fun` field. FAIL: `∀`, `∃`, `⊢`, `\forall`, `\exists`, `\result`, `\valid`, or a line starting with `theorem` or `lemma`. WARN: `:=`, which also occurs in quoted C | FAIL / WARN |
| C-O5 | Counts of `fun` entries that contain a source file name, and of those that contain `->`, `::`, `#include` or `#define` | INFO |

C-O5 is not a failure: such content can be legitimate, and it is what the
screener reads first. The oddities are source-anchored by design and are not
scanned.
