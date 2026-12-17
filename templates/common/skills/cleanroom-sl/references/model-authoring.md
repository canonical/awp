# Authoring and auditing the model `PREFIX-formal/`

Author B writes the model from two inputs only: the outline (`outline.json`)
and the architectural intent (`architecture.md`). It never sees the code.

## Layout

A Lake project in pure Lean 4. No Mathlib, unless a human has decided
otherwise.

```
PREFIX-formal/
├── lakefile.toml        (or lakefile.lean)
├── lean-toolchain
├── .gitignore           holds .lake/
├── <Root>.lean          imports every module
├── <Root>/<Section>.lean   one module per architecture section
├── <Root>/Contracts/…   one Contract value per outline function
├── <Root>/Oddities.lean the oddities, collected and labelled
├── README.md            the module map and the grade of every property
├── IDEALIZATIONS.md     one home line per idealization
└── AUDIT.md             written at promotion, never by Author B
```

- **One module per section** of the architecture: typed models of its data
  and state, and the invariants it states, proved where possible.
- **Contracts.** A structure such as

  ```lean
  structure Contract where
    name : String
    pre  : Prop
    post : Prop
  ```

  (refined as the model needs), one value per key of `fun` in the outline,
  collected in a list, with a count theorem:

  ```lean
  theorem total_count : allContracts.length = N := rfl
  ```

  where `N` is the number of entries of `fun` in your `outline.json`.
- **Oddities.** Every oddity of the outline, as a labelled definition or
  comment, so that step 3 can decide which are defects.

## Grades

`README.md` gives each property one grade:

| Grade | Meaning |
|---|---|
| `[thm]` | Lean proved it |
| `[def]` | Lean only states it (a definition the code may conform to) |
| `[assumed]` | an abstract field that step 3 will assume of the code |

Only a `[thm]` may later be recorded as proved of the C.

## Idealizations

An idealization is a property the model assumes of something it does not
model (for example the security fields of an abstract cipher). Each has one
home line in `IDEALIZATIONS.md`:

```
- I<n> — <name>: <statement>
```

and a **non-vacuity theorem** in the model: the assumed fields are
satisfiable (an instance exists). An idealization may be carried into the
Security Target as an environment assumption; it is never a proof about the
TOE. Do not number or rename an existing idealization: its line is bound by
digest to a human decision.

## Axioms

`#print axioms` on every `[thm]` may show only `propext`,
`Classical.choice`, `Quot.sound`, and the axioms named in
`IDEALIZATIONS.md`. No `sorry`, no `admit`, no other `axiom`.

## Working rules

- Write files with the file tools (Write, Edit), not through the shell. The
  shell is only for the commands your prompt lists: `lake -d model build`,
  `lake -d model build <Module>`, `lake -d model env lean
  .tmp/<File>.lean`, `lake -d model env lean model/<File>.lean`, `lean
  <File>.lean`. No other command is allowed, a pipe or a redirection
  included: the harness refuses most of them, and one that runs can be
  recorded as a breach, and then the session's product is discarded.
- A refusal concerns the one command that was refused. The commands of the
  list still run after it: a build or a check is never skipped because
  another command was refused.
- The `lean-lsp` tools work only on files of the Lean project under
  `model/` (`previous/` for the auditor). For a file of `.tmp/` they answer
  that no Lean project holds it, and `lean_run_code` can answer "No valid
  Lean project path found". A scratch file is checked with `lake -d model
  env lean .tmp/Check.lean`.
- A file that prints axioms holds `import` lines and its `#print axioms`
  lines. It is a scratch file, not part of the model: it goes to the
  stage's `.tmp/` (`.tmp/Check.lean`) and is checked with `lake -d model
  env lean .tmp/Check.lean`. The author keeps it out of `model/`, and the
  auditor writes nothing in `model/`.
- No tool deletes a file. A file of `model/` that is no longer needed is
  emptied and imported nowhere.
- The files the launcher wrote for the session (`.prompt.md`, `.refs/`,
  `.claude/`, `.opencode/`, `.mcp.json`, `opencode.json`, `.exit`) are
  read, never written: a write to one is recorded as a breach.
- The model needs no dependency: no `lake update`, no package that is
  fetched.
- Stay inside the stage. Temporary files go to the stage's `.tmp/`. No
  directory outside the stage is exempt, the Lean toolchain's included
  (`~/.elan`, `/usr`): a tool call that names a path there is recorded as a
  breach. A library declaration is looked up with `#check` or `#print`.
- `model/` in the stage may hold the model of record or your own work in
  progress: continue it.
- **A continue is not a no-op.** Check the staged model against
  `outline.json`, `architecture.md` and this reference, and complete or
  correct every part that does not meet them (a stub or missing contract, an
  absent section module, an ungraded property). A model left byte-identical
  because there was no `changes.txt` is the defect the campaign hit
  (`design/2026-12-17-2-fix.md` §5e).
- **`changes.txt`**, when present (a model change), lists, as computed by
  the launcher, the outline keys whose entry differs from the outline of
  record and the architecture headings whose section differs, and nothing
  else. Update the model for those changes; keep the rest.
- **`audit-findings.txt`**, when present, is the body of a model auditor
  that reported `Auditor: FAIL` (the failing checks and declarations, in the
  auditor's own words). A continue must **address every finding it names**,
  not only `changes.txt`: a model left byte-identical because there was no
  `changes.txt` is the defect the campaign hit
  (`design/2026-12-17-2-fix.md` §5e).

## The auditor

The model auditor is a different session that sees the inputs, the staged
model as `model/` and, on an update, the model of record as `previous/`. It
re-runs, itself:

1. `lake -d model build`: green, and no `sorry`;
2. `#print axioms` on every `[thm]` of `README.md`: only the allowed axioms;
3. the coverage counts: one contract per outline key (the count theorem
   matches the outline), one module per architecture section;
4. per idealization: one home line, and one non-vacuity theorem.

Its body, `audit-body.md`, starts with exactly one of

```
Auditor: PASS
Auditor: FAIL
```

on the first line, then one finding per line (each oracle re-run, its
result, and every defect found).

## `AUDIT.md`

Written at promotion, never by Author B or the auditor: a `# ` heading line,
a blank line, the seven head lines printed by `bin/cc-lint.sh --audit`

```
outline-sha256: <64 hex digits>
architecture-sha256: <64 hex digits>
model-sha256: <64 hex digits>
actors: <model author id> <model auditor id>
barrier: HELD | NOT-HELD | UNVERIFIED
prompts: TEMPLATE | DIVERGED
sandbox: yes | no
records: clean | R-USERFILES | R-STAGE | R-USERFILES R-STAGE
changed-modules: <paths of .lean files> | - | ALL
```

a blank line, then the auditor's body, unchanged. The linter recomputes the
head; any difference is a mismatch and the record is held or repaired.
