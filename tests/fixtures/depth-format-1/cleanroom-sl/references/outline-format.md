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

### Behaviour, not purpose

A field is **behaviour** when it survives as a fact about a run of the
function; it is **purpose** when it gives a reason the function exists, an
intent, or a quality/security judgment. Purpose language is not allowed
(except the `assumptions` "must"/"should" above). The vocabulary to look
for: "so that …", "in order to …", "to avoid/to prevent/to catch/to
detect/to ensure/to guarantee …", "for compatibility with …", "is meant to
…", "deliberately …", "in the hope …", "aims to …", "should …", "must …",
and quality words ("securely", "correctly", "properly", "safely", "is a
bug", "is weaker than").

Worked examples, from real rejections:

| ✗ rejected (purpose/intent) | ✓ rewritten (behaviour) |
|---|---|
| Fills the block with garbage **to catch missing assignments**. | Overwrites every byte of the block with the same filler byte value. |
| …**is meant to be called before** the loop starts. | Blocks on the node's ready semaphore until it is posted, then reads the node's running flag. |
| **Deliberately ignores** the callback **so that the compiler does not warn**. | Receives a request and a status code, uses neither, and performs no other action. |
| **Because the file is only an optimization**, write errors are ignored. | Every error from opening, writing and renaming is dropped without being reported. |
| assumptions: the fallback seed **is weaker than** the operating system seed. | assumptions: The caller must have a valid loop and a valid uv instance. |

## The function list

The list of functions is extracted **mechanically** by the coordinator, never
by Author A: `PREFIX-cc7/repro/functions.txt`, one name per line, the names
of the functions defined in files under the scope. The extraction does not
know the build configuration, so on the first pass Author A describes every
listed name. Once the build of step 3 has shown which names it leaves out
(code under `#if 0`, an unbuilt port, tests), they go to
`PREFIX-cc7/repro/functions-excluded.txt`; an entry for such a name is
allowed and not required.

The depth report (`bin/cc-lint.sh --depth`) leaves out the names of that
list, so a shorter list means less debt, and no agent types it. After step
3 it comes from the build. Before step 3 it may only be the output of a
command stored beside it, `PREFIX-cc7/repro/functions-excluded.cmd` with
its output in `functions-excluded.log`: the function extraction of phase 1
over the compile database of the project's own build. Without one there is
no early list; a person narrows the scope with `--fresh --dir=<subtree>`.
`--depth` prints `excluded: <n> names (<12 hex>)`, and the `O#` row of a
promotion repeats it. The linter cannot prove where a list came from: this
is visibility, not a check.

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

Its answer is `answer.md` in the stage: the first line is exactly `accepted`
or `rejected`; when rejected, one line per entry to rewrite,

```
<key>: <reason>
```

where `<key>` is the outline key and each reason **names the field**
(`description`, `input`, `output` or `assumptions`) and **quotes the
offending words**, e.g. `description gives a purpose ("so that it stands
out in a trace") instead of just what the function does`. After a rejection
Author A re-audits **every** entry against the rule and fixes the flagged
ones first, so that the whole file is consistent in one pass — not only the
flagged entries — and a **new** screener reads the whole file again. Three
rejections in a row are the hold `outline-rejected`.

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
