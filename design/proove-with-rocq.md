Status: specification for review, 2026-12-14. Decisions D1 to D8 and D10
taken on 2026-12-15 (§8.2); implemented from 2026-12-15 on the branch
`rocq-models`, phase by phase (§7.1). Dated notes record where the
implementation departs from the text or a run settled a claim.

# The `cc` driver with a Rocq model — specification

The `cc` driver is specified in [`cc-driver-impl.md`](cc-driver-impl.md) and
implemented for C, with a code-blind model written in **Lean 4**. This
document specifies how the same driver can have that model written in
**Rocq** instead. It was written for the maintainer to review before any
work started; it is now implemented on the branch `rocq-models`, and the
dated notes record where the implementation departs from the text or a run
settled a claim.

How to read it:

- §1 to §8 follow the eight points asked of this specification.
- A sentence in the present tense about Rocq behaviour is a claim. Where the
  claim was not checked against the Rocq 9.2 SDK of this repository, it says
  *(not verified)*, and §8.3 lists it. No Rocq toolchain was available where
  this was written.
- "Lean role" is today's name of the two roles `model-author` and
  `model-auditor` (`templates/common/tools/bin/cc-actor.sh:137`). This
  document calls them the **model roles**.

Four facts about the current code differ from what a reader may expect.
They shape the design:

| Fact | Where |
|---|---|
| The linter does not check axioms or `sorry`. The model auditor does, and the linter only checks its record | `templates/common/skills/cleanroom-sl/references/model-authoring.md:121-131`; no `sorry`, `propext` or `#print` in `templates/common/tools/bin/cc-lint.sh` |
| The skeleton's `toy-analysis-formal/` is not a Lake project: one `.lean` file, no lakefile, and no Lean build is run on it | `templates/common/skills/cc7-sl/references/skeleton/CANARIES.md:9`, `:19-20` |
| Rule C-C10 knows one identity, Frama-C's, for plane `PROOF`. Nothing gates the identity of the Lean toolchain; the model's `lean-toolchain` file pins it inside the model digest | `cc-lint.sh:1441-1447`, `:1866-1876` |
| WP's Coq output needs Coq 8.16 to 8.20. Rocq 9.x fails Why3's detection. A workshop therefore has two provers of the family: Coq 8.20.1 (`frama-c-sdk`) and Rocq 9.2.0 (`rocq`). With `--provers no-alt-ergo` the first is in the project's WP prover list (`z3,coq`) | `templates/c/skills/frama-c/references/coq-escalation.md:18-27`; `sdks/rocq/sdkcraft.yaml:6-9`; `sdks/frama-c-sdk/sdkcraft.yaml:49-57`; `auto-wp.py:104-112` |

Note (2026-12-18): CVC5 1.2.0 is now in `frama-c-sdk`, so the C
`no-alt-ergo` list is `z3,cvc5,coq`.

## 1. Goal, scope, non-goals

### 1.1 Goal

A project generated with `--driver cc --model-language rocq` runs the same
campaign as today: Author A extracts the English outline, Author B writes
the model code-blind, step 3 enforces the model on the C with Frama-C/WP,
and the simulated CC:2022 EAL7 evaluation follows. Only the language of the
model, and what reads that language, change.

### 1.2 Scope of version 1

- **C only.** The driver is C only today (`auto-wp.py:251-255`). The Rust
  plan ([`cc-on-rust.md`](cc-on-rust.md)) says phase 2 is unchanged by the
  target language (`cc-on-rust.md:111-113`). The model language and the
  target language are independent, so a Rocq model on Rust needs nothing
  from this document beyond its phase 1 (§7.1) and the Rust plan itself.
- **Rocq 9.2.0 with `rocq-stdlib` 9.2.0**, as the `rocq` SDK builds it
  (`sdks/rocq/sdkcraft.yaml:2`, `:42`). No MathComp, no other library
  (`sdks/rocq/tests/README.md:117-120`).
- **Lean stays the default.** A project generated without the option is a
  Lean project.
- **One language per project.** It is chosen when the project is generated
  and is not changed afterwards.

### 1.3 Non-goals

- Translating an existing Lean model to Rocq, or keeping two models of one
  TOE.
- A model in both languages, or a mixed model.
- An MCP server for the Rocq sessions (§4.5).
- Proving WP's goals in Rocq against the model (§5.5).
- Changing how WP goals are escalated to Coq 8.20.1 today
  (`coq-escalation.md`): that route is untouched.
- Rewriting the `rocq` skill. The sessions read it; their prompt overrides
  what it says about tools (§4.6).
- Rust. See §1.2.

### 1.4 Why Rocq, and what it costs

What Rocq gives here:

| Point | Detail | Status |
|---|---|---|
| A kernel with no built-in axiom | A `[thm]` can be *closed under the global context*: `Print Assumptions` lists nothing. The Lean gate must allow three axioms (`model-authoring.md:77-79`) | The SDK's health check and tests rely on that output (`sdks/rocq/hooks/check-health:16`, `sdks/rocq/tests/check.sh:118-124`) |
| An independent checker in the SDK | `rocqchk` re-checks compiled files and prints the axioms they rest on | `sdks/rocq/tests/check.sh:131-137` |
| A smaller build-time residual | Lean runs arbitrary code when a file is elaborated (`#eval IO.FS.readFile …`, `barrier.md:416-427`). Rocq's vernacular has no documented command that runs a process or opens a socket. It can still read files (§4.3) | *(not verified)*; the sandbox stays required |
| No toolchain downloader | `elan` may try to fetch a toolchain named by a `lean-toolchain` file (`barrier.md:438-440`). The Rocq SDK is one read-only opam switch (`sdks/rocq/files/rocq.profile:2-3`) | From the recipe |
| The evaluators' habits | Coq has been used for formal models in Common Criteria evaluations, and ANSSI and Inria published *Requirements on the Use of Coq in the Context of Common Criteria Evaluations* (v1.1, 2021) | The document exists; it was **not read** for this specification (§8.3). It is not part of `cc-specs/` and must not be imported there (`.kb/cc-corpus.md` §4) |
| One prover family with WP's interactive back-end | A later, optional link between the model and WP's goals (§5.5) | Limited; not in version 1 |

What it costs:

| Cost | Detail |
|---|---|
| No interactive feedback | `rocq-mcp` is installed with no proof backend: every `tools/call` answers `backend_unavailable` (`sdks/rocq/tests/README.md:121-123`, `design/rocq-mcp.md:44-48`). A session sees goals only through the compiler's output. The Lean sessions have `lean-lsp-mcp` (`cc-actor.sh:1068-1070`) |
| No single safe build command | `lake build` builds a project. The Rocq equivalents (`make` on a generated Makefile, `dune build`) run arbitrary commands. Version 1 compiles file by file (§3.1, §4.2) |
| Build products beside the sources | `rocq compile` writes its outputs next to each `.v` file. Lake keeps them under `.lake/`, which every digest and copy skips by name (`cc-actor.sh:248`, `:528`; `cc-lint.sh:116`) |
| Machine integers | Lean has `UInt8` to `UInt64` built in (the skeleton's `Toy.lean:4-9` uses two). In Rocq's standard library a model states ranges on `N` or `Z` explicitly. Probably minor: the AppArmor model of record uses no fixed-width type (`examples/cc/apparmor/lean/`) |
| Every Lean-specific check gets a twin | §7.2 lists them: declarations, comments, imports, shell shapes, prompts, the sandbox's program list, the stage's own files |
| No evidence at scale | The two reference runs, the Pouch campaign and the AppArmor campaign used Lean (`cc-driver-impl.md:49-51`, `.kb/cc-corpus.md:376-384`, `examples/cc/apparmor/README.md:38-50`: 745 functions, a model with no `axiom` and no `sorry`, `:156-160`). Nothing shows that an agent writes a model of that size in Rocq with file-level feedback only |
| No captured session | The barrier log's lists come from captured Lean sessions (`.kb/cc-corpus.md:318-374`). Rocq sessions must be captured before they can be trusted (§7.4) |
| Two provers of one family in a workshop | Coq 8.20.1 for WP, Rocq 9.2.0 for the model. Both ship a `coqc`. The commands of this document are spelled `rocq …` so that only the 9.2 binary can answer |

## 2. The user-facing choice

### 2.1 Command line

```
./auto-wp.py [--c|--rust] [--driver rmf|fips|cc] [--model-language lean|rocq] …
```

- `--model-language` is valid only with `--driver cc`. With another driver
  it is a usage error, `--model-language is only valid with --driver cc`,
  as `--level` is for `fips` (`auto-wp.py:249-250`).
- Without the option, a `cc` project has `lean`.
- The check runs in `parse_args()`, next to the `--driver cc` checks
  (`auto-wp.py:251-257`). Every usage error exits 2 and creates nothing.

| Command line | Result |
|---|---|
| `auto-wp.py --driver cc --harness claude foobar` | model language `lean` |
| `auto-wp.py --driver cc --model-language rocq --harness claude foobar` | model language `rocq` |
| `auto-wp.py --driver rmf --model-language rocq foobar` | usage error |
| `auto-wp.py --rust --driver cc --model-language rocq foobar` | usage error, today's: `--driver cc is only available with --c` |

The name is `--model-language`, not `--prover`: the project already has a
prover of the code (Frama-C/WP), and plane `PROOF` names it
(`cc-driver-impl.md:2592-2598`).

### 2.2 What the manifest records

The option follows the pattern of `--provers` (`auto-wp.py:100-112`,
`:395-397`, `:417-420`).

- `config/auto-wp.json` gets `"model_language": "lean"` or `"rocq"`, under
  `cc` only, always written (as `fips_level` is under `fips`,
  `auto-wp.py:398-399`). An absent key means `lean`: projects generated
  before the option keep working.
- The output gains one line after the `driver:` line, only when the value
  is not the default, so the default output is unchanged:

  ```
    model:    rocq (Rocq 9.2, standard library only)
  ```
- **The choice is fixed when the project is generated**, as the prover list
  is (`auto-wp.py:117-123`). A model in the other language is another
  project. The README says so.

### 2.3 What is installed

Every skill is installed whatever the driver or the option, as today
(`auto-wp.py:444-449`; `cc-driver-impl.md:1493-1495`). The option selects at
run time: the scripts and the skills read `model_language` from the manifest.
No template is copied conditionally.

| Item | `lean` | `rocq` |
|---|---|---|
| Skills | all | all, the same |
| Workshop SDKs | `frama-c-sdk`, `rocq`, `lean` (`templates/c/workshop/autowp.yaml:12-17`) | the same list in version 1 (decision D6) |
| Workshop hook | `cc-sandbox.sh`: bubblewrap, Universal Ctags, poppler-utils (`templates/common/harness/cc-sandbox.sh`) | the same; Rocq needs no further package |
| README | `CC_NOTE` (`auto-wp.py:157`) does not name the model's language; the workshop paragraph names the three SDKs (`templates/c/README.md:60-61`) | sentences added to `CC_NOTE`: the model `PREFIX-formal/` is a Rocq development, checked with `bin/cc-model-check.sh PREFIX-formal`; the language is fixed for the project |
| MCP registration | `mcp-register.sh` registers `rocq` and `lean-lsp` for the main session (`templates/common/harness/mcp-register.sh:47-50`) | unchanged; it concerns the main session, not the code-blind ones |

### 2.4 Invariants for both languages

1. The inputs of Author B are the outline and the approved architecture, and
   nothing else. The barrier, the gate rules C-B0 to C-B7, the human
   approval of the intent and the advisory review are unchanged.
2. Every code-blind session runs in the sandbox, and a model role without it
   is `UNVERIFIED` at best with cap `R-SANDBOX` (`.kb/cc-corpus.md:211-216`).
   Rocq does not relax this (§4.3).
3. The barrier log fails closed. A Rocq shape is added as a positive shape,
   with its prompts, `SHELL_PREFIXES` and T17 rows together
   (`.kb/cc-corpus.md:173-178`).
4. The model directory keeps `README.md` with the three grades in the form
   the linter reads, `IDEALIZATIONS.md` with one home line per idealization,
   and `AUDIT.md` with the same nine head lines (`cc-lint.sh:303-304`).
5. The overlay ledgers keep their headers, statuses and rules. Only `[thm]`
   can be `PROVEN`.
6. The caps and residuals keep their ids and components.
7. A Lean project generated after this work differs from one generated
   before only by the manifest key and the neutral names of phase 1 (§7.1).
   Its output, its prompts and `model-authoring.md` are byte for byte
   today's.
8. The model language of a model of record equals the manifest's. The
   launcher refuses to start a model role otherwise
   (`model-language-mismatch`, exit 1, a message and never a hold).

## 3. The model of record in Rocq

### 3.1 Layout

```
PREFIX-formal/
├── _RocqProject            -Q theories <Root>, then the files in dependency order
├── .gitignore              the build products of §3.2
├── theories/<Section>.v    one module per architecture section
├── theories/Contracts/….v  one Contract value per outline function
├── theories/Oddities.v     the oddities, collected and labelled
├── README.md               the module map and the grade of every property
├── IDEALIZATIONS.md        one home line per idealization
└── AUDIT.md                written at promotion, never by Author B
```

- **`_RocqProject`** holds one option line, `-Q theories <Root>`, then one
  `theories/….v` path per line, in an order in which each file follows the
  files it requires. The SDK's own test project has that form
  (`sdks/rocq/tests/cases/make/_RocqProject`). `<Root>` matches
  `[A-Z][A-Za-z0-9_]*`.
- **`-Q`, not `-R`.** With `-R`, a short name resolves against the mapped
  root and can shadow a standard-library module
  (`templates/common/skills/rocq/references/coq-stdlib-guide.md:136-139`).
  With `-Q`, a model file is required by its full name. The SDK tests use
  `-R` only; `-Q` on 9.2 is *(not verified)*.
- **File and module.** `theories/A/B.v` is the module `<Root>.A.B`. A
  declaration `x` of it has the qualified name `<Root>.A.B.x`; inside an
  inner `Module M`, `<Root>.A.B.M.x`. A `Section` adds nothing to a name.
- **Nothing else.** The model holds no `Makefile`, `dune`, `dune-project`,
  `_CoqProject`, `.ml*` or plugin file, and no `.v` file outside
  `theories/`. The list is positive: `bin/cc-model-check.sh` (§3.5) fails on
  any other file.
- **No build system.** A file is compiled with `rocq compile -Q theories
  <Root> theories/<File>.v`, as the SDK test does with `-R`
  (`sdks/rocq/tests/check.sh:101-106`). Version 1 uses neither `rocq
  makefile` with `make` nor `dune`:

  | Build | Why not in version 1 |
  |---|---|
  | `rocq makefile` + `make` (`check.sh:155`) | a Makefile rule runs any command; the model directory would hold a generated Makefile |
  | `dune build` (`check.sh:197`) | a dune rule runs any command; products go to `_build/`, one directory, which would suit the digest |
  | `rocq compile`, file by file | one command per file, in the order of `_RocqProject`; products beside the sources (§3.2) |

  Decision D3 can reopen this.

*Note, 2026-12-15 (run on the `rocq` SDK, Rocq 9.2.0, rocq-stdlib 9.2.0, in
a workshop).* `-Q` works on 9.2: `rocq compile -Q theories ToyModel
theories/Checksum.v` compiles the toy of §7.3 unchanged. The compile also
works with an empty environment (`env -i HOME=… PATH=/opt/rocq/opam/rocq/bin:/usr/bin:/bin
LANG=C.UTF-8 rocq compile …`): no `OPAM_SWITCH_PREFIX`, no
`CAML_LD_LIBRARY_PATH`. `rocq -where` prints `/opt/rocq/opam/rocq/lib/coq`, a
path compiled in under the link `/opt/rocq`. On 9.2 `Add LoadPath`, `Add Rec
LoadPath` and `Add ML Path` are no longer commands ("There is no
string-valued table with this name", or a syntax error for the `as` form).

**Imports.** The `Require` sentences of a model file are at its top, one
per line, in one of two exact forms:

```coq
From Stdlib Require Import A B.C.        (or Export, or neither)
From <Root> Require Import D E.F.
```

No `Load`, `Declare ML Module`, `Add LoadPath`, `Add Rec LoadPath`, `Add ML
Path`, `Redirect`, `Cd`, and no extraction to a file. No `Unset Guard
Checking`, `Unset Positivity Checking`, `Unset Universe Checking`, and no
`bypass_check` attribute. These are instructions to the author and findings
for the auditor; the machine gate of §3.5 does not search for them, it
accepts only the outputs it knows.

### 3.2 Build products

`rocq compile` writes its outputs beside the source. The list for 9.2 is to
be taken from a capture (§7.4); the expected one is `X.vo`, `X.vos`,
`X.vok`, `X.glob` and `.X.aux` for a source `X.v` *(not verified)*.

*Note, 2026-12-15 (run).* `rocq compile` on 9.2 writes `X.vo`, `X.glob` and
`.X.aux`, and no `.vos` or `.vok` (those come with `-vos`, which no shape
allows); a failed compile leaves `.X.aux` and `X.glob`. The list of
`cc-lint.sh` and `cc-actor.sh` is these three. A first capture of a session
can still widen it (§7.4).

A file is a **build product** when its name has one of the listed forms and
the `.v` file it derives from is in the same directory. Build products are:

- not counted in the digest of a model directory (`sha_dir`,
  `cc-actor.sh:245-257`, and `dir_listing`, `cc-lint.sh:111-116`);
- never staged (`copy_tree`, `cc-actor.sh:524-532`) and never copied out of
  a stage (`cc-lint.sh:3758-3762`);
- the session's own in the stage comparison, under `model/theories/` and
  `previous/theories/`, as `.lake/` is today (`cc-actor.sh:185-188`,
  `:378-379`);
- ignored by git (the model's `.gitignore`).

A file with a product suffix and no source beside it is an ordinary file: it
is in the digest, and the positive list of §3.1 fails on it.

*Note, 2026-12-15 (independent check).* The rule is a Rocq project's only:
in a project whose model is in Lean, an `x.glob` beside an `x.v` is a file
of the model like any other, in its digest as before Rocq models (the first
implementation left it out there too; `test_T17_lean_digests_keep_build_product_names`).
The linter reads the language from `config/auto-wp.json`, and `--barrier-log`
from its `--model-language` for a model role. In the stage comparison a
Rocq role has no Lake exemption (`.lake/`, `lake-manifest.json`), and a
product is the session's own only as a regular file beside its source under
`model/theories/` or `previous/theories/`.

**Why this matters more than for Lean.** Rocq loads a compiled file without
re-checking its proofs. A compiled file that is not the product of its
source would make a false statement look proved. So no build product ever
crosses a stage boundary, and every gate compiles from the sources in an
empty copy (§3.5).

### 3.3 Grades and how the linter finds declarations

`README.md` keeps its form: the linter reads `[thm]`, `[def]` and
`[assumed]` tags and code spans that hold one name (`readme_grades`,
`cc-lint.sh:2256-2284`). The name pattern (`cc-lint.sh:2228`) already
matches Rocq names. The form is not changed (`.kb/cc-corpus.md:402-404`).

| Grade | Lean | Rocq |
|---|---|---|
| `[thm]` | `theorem`, `lemma` | a sentence that starts with `Theorem`, `Lemma`, `Fact`, `Remark`, `Corollary`, `Proposition` or `Property`, closed by `Qed` |
| `[def]` | `def`, `abbrev`, `structure`, `inductive`, … | `Definition`, `Fixpoint`, `CoFixpoint`, `Function`, `Inductive`, `CoInductive`, `Variant`, `Record`, `Structure`, `Class`, `Instance`, `Example` |
| `[assumed]` | an abstract field, an `opaque` constant | a field of a `Record` or `Class` (preferred), a `Variable`, `Hypothesis` or `Context` of a `Section`, or a top-level `Parameter` or `Axiom` named in `IDEALIZATIONS.md` |

The Rocq twins of the linter's readers:

| Today (`cc-lint.sh`) | Rocq twin |
|---|---|
| `lean_code`, `:2197-2217`: strips `--` and nested `/- -/` | `rocq_code`: strips nested `(* *)`. A string literal is lexed inside a comment too, so `*)` inside a string does not close it (`coq-stdlib-guide.md:145-146`); the reader follows that rule, and a file it cannot lex declares nothing |
| `DECL`, `:2195`, and `declares`, `:2219-2226` | the same test with the keywords of the table, after optional attributes (`#[…]`) and the prefixes `Local`, `Global`, `Polymorphic`, `Monomorphic`, `Program`. The keyword starts a line |
| `model_declarations`, `:2287-2306`: `.lean` files, `.lake` skipped | `.v` files under `theories/`. The theorem set is the first row of the table; the declaration set is all rows |
| `FIELD_NAME`, `:2231` | unchanged; the authoring rules ask for one record field per line |
| `same_name`, `:2308-2309` | unchanged |

Two authoring rules make the readers exact: one declaration per sentence
(no `Theorem a … with b …`), and a `[thm]` is never stated with
`Definition … Qed`.

Rule C-V1 gets one check Lean does not have: the qualified name of the
`theorem` cell starts with the module name of the `module` cell
(`<Root>` from `_RocqProject`, then the path under `theories/`).

*Note, 2026-12-15 (independent check).* The module stack of the reader
follows Rocq: `Module Type S`, `Module Import M` and `Module Export M` open
a module of the name that follows (the first reader took `Type`, `Import`
or `Export` for the name and never closed it, so a later theorem was
`ToyModel.Checksum.Import.after`); a `Module`, `Section` or `End` sentence
is read at the start of a line or after the `.` that ends a sentence on the
same line (`Module M. … End M.`); `End N` closes the innermost open module
or section `N` and what is left open inside it; `Module A := M.` opens
nothing. The authoring rules are not narrowed for this: the reader follows
what Rocq accepts, and a graded declaration still starts its own line.
`From <Root> Require B.` loads `theories/A/B.v` when no other file is `B`
(Rocq resolves a partly qualified name, and an exact name first; two files
`A/B.v` and `Z/B.v` are an error): the import reader resolves it the same
way, and a name it cannot resolve to one file is `changed-modules: ALL` and
a layout error of the gate.

*Note, 2026-12-15 (second independent check, each form compiled on Rocq
9.2).* The readers now go sentence by sentence, a sentence ending with a
`.` followed by white space (not the second dot of `..`, not the dot of a
qualified name), after `rocq_code` has replaced each comment by a space and
the contents of each string literal by spaces: before, a string was kept,
so `idtac "Qed". Admitted.` read as closed by `Qed` and an `End M.` or
`Module X.` inside a string moved the module stack; and a `Module` sentence
was read to its first `.`, so `Module M <: A.S := N.` and `Module M (X :
A.S) := F X.` opened `M` and never closed it, while `Module M : S with
Definition t := nat.` and `Module⏎ M.` opened nothing. A `Module` sentence
is read to its end; it is an alias (opens nothing) when it has a `:=`
outside the `with Definition|Module x := …` clauses. A functor (`Module F
(X : S).`, also with `:=`, and `Module Type T (X : S).`) is refused:
`Print Assumptions` cannot name a theorem inside one (`A.F.in_f` "was not
found"; only an application `M := F N` has names). An assumption sentence
gives every name of its binders: `a b : T`, and `(a b : T)`, `{a : T}`,
`[a : T]`, `` `{a : T} `` in any number (`Context (h : P) {A : Type}`,
`Variables (a b : T) (c : U)`, `Parameters (p1 p2 : nat) (p3 : bool)`,
`Axioms k1 k2 : T`). Section variables are discharged (`Print Assumptions`
of a theorem of the section is closed); outside a section `Variable`,
`Hypothesis` and `Context` are errors on 9.2 (`declaration-outside-section`,
`context-outside-section`) unless the warning is turned off, and are then
axioms with the names the reader reads (`P.A.tv`). A binder without a name
(`` `{EqDec A} ``, `(_ : T)`), without a type (`{A}`), with `:=`, a
universe annotation on a name, a record body that is not `{ f : T; … }`, or
any other form is not read: the file then declares nothing, rule C-V6 fails
on it and `--model-names` prints an error, so no name is dropped silently.
The authoring rules and the two prompts ask for the forms that are read.
Record fields are read with their module's name (the reader no longer
scans the whole file for `{ … }`), and a module sealed by `:` hides what
its signature does not list (`A.M2.in_m2` "was not found"): a `[thm]`
inside one fails the gate. A `<Root>` that is the root of a library of the
switch (`Corelib`, `Stdlib`, `Ltac2`, `Coq`, `Rocq`, `Top`) is refused:
`rocq compile -Q theories Stdlib …` is accepted by Rocq and would shadow the
library. `test_T17_rocq_reader_forms`; the twin of each form in
`TestCcModelCheck.test_real_rocq`.

*Note, 2026-12-15 (third independent check, each form compiled on Rocq
9.2).* The reader skipped what it did not know, and gave a section's
`Variable` the keyword of an axiom, though Rocq discharges it at `End` and
its name is free again: `Section S. Variable foo : nat. End S.` then a
hidden `Time Axiom foo : False.` was read as `ideal …foo Variable foo`, and
the gate passed. Now the reader fails closed. A `Variable`, `Hypothesis` or
`Context` of an open section has the keyword `discharged`; a `Parameter`,
`Axiom` or `Conjecture` of a section `in-section` (a global axiom, refused
as an idealization: its `.glob` kind, `var`, is that of an admitted `Let`,
which 9.2 also makes a global axiom); an assumption of a `Module Type`
`module-type` (the module type's name is a component of its name, and it is
no axiom of the model). A sentence that starts, after attributes and
`Local`/`Global`/`Polymorphic`/`Monomorphic`/`Program`, with `Time`,
`Timeout`, `Redirect`, `Fail`, `Succeed`, `Instructions`, `Optimize`,
`Profile`, `Include`, `Declare`, `Admit`, `Next`, `Obligation(s)`,
`Solve`, `Final`, `Let`, `Canonical`, `Add`, `Primitive` or `Load`, an
`Instance` without a name, and a theorem with a second statement (more
`with` than `match`: `Lemma a (n : nat) : True with foo (n : nat) :
False.`; without an inductive premise 9.2 refuses the form) are not read:
the file declares nothing. `tac...` ends a sentence (9.2, with `Proof
with`), so `split...⏎Admitted.` no longer runs into a later `Qed`, and a
`Goal` ends the search for the end of a proof. `Parameter Inline(2) t`
gives `t` (before, also a phantom `Inline`). `Module M : S with Definition
t := let a := 1 in nat.` opens `M` (the `:=` of a `let` is no alias).
Names start with an ASCII letter or `_` (`ROCQ_IDENT`), now stated in the
authoring rules. `rocq_code` blanks comments character for character, so
an offset in the code is one in the text: `--model-names` prints, for each
idealization, the line and byte columns of the declaration's name, in the
form `About` prints them (§3.5).

*Note, 2026-12-15 (final check).* The note above said the reader fails
closed, but it still skipped a sentence it did not know: a declaration
behind a bullet or a brace (`- Axiom foo : False.`, `{ Lemma foo …
Admitted.`), `Derive f SuchThat … As p.` (declares `f` and `p`) and `Goal
False. Admitted.` (the axiom `Unnamed_thm`). The gate caught each (Rocq's
`About` and `.glob` file, §3.5), rules C-V1 and C-V6 did not. Now each is
not read: a sentence whose words after leading bullets and braces start a
declaration, a module, a section, a `Goal` or a sentence of the list above;
`Derive` joins that list; a `Goal` whose proof ends otherwise than by `Qed`
or `Abort` (`Admitted`, `Save foo`, a declaration first). Bullets and
braces before tactics, and `Goal … Qed.`, are read as before
(`test_T17_rocq_reader_forms`).

### 3.4 Axioms, `Admitted`, opaque and transparent proofs

**The allowed set is empty.** `Print Assumptions` on every `[thm]` prints
`Closed under the global context`, or an `Axioms:` list whose every name is
written, as a code span, in a home line of `IDEALIZATIONS.md`.

| | Lean (`model-authoring.md:75-79`) | Rocq (this document) |
|---|---|---|
| Always allowed | `propext`, `Classical.choice`, `Quot.sound` | none |
| By a human decision | Mathlib (`model-authoring.md:8-9`) | one of four standard-library axioms, each as an idealization (below) |
| Idealizations | the axioms named in `IDEALIZATIONS.md` | the `Parameter` and `Axiom` names in its home lines |

Reasons:

- Lean's three are part of its core: common tactics use them. Rocq's
  standard library proves the facts such a model needs (lists, `nat`, `N`,
  `Z`, booleans, records, inductive relations) without any axiom, and `lia`
  and `ring` produce axiom-free proofs. The SDK's test project is closed on
  every main theorem (`sdks/rocq/tests/cases/make/theories/Audit.v`).
- An empty set is the easiest for an evaluator to accept and the simplest to
  check: one exact line.
- The `rocq` skill treats classical logic and the three extensionality
  axioms as standard (`templates/common/skills/rocq/SKILL.md:217`). For this
  driver they are not: the prompt overrides the skill (§4.6).

**A logical axiom is an idealization of the logic.** When a model cannot do
without `classic`, `functional_extensionality_dep`,
`propositional_extensionality` or `proof_irrelevance`, the axiom gets a home
line in `IDEALIZATIONS.md`, its name in a code span:

```
- I<n> — logical axiom: `<name>`, <why the model needs it>
```

It then has its own decision
`H3.<n>` and its cap on ADV_SPM.1, by the existing mechanism
(`templates/common/skills/cc7-sl/references/decisions.md:11`, `:63`). It
has no non-vacuity theorem; the auditor checks that its name is one of the
four. No other library axiom is admitted. The names `Print Assumptions`
prints for them on 9.2 are to be recorded from a run (the skill gives the
8.x paths).

- `Stdlib.Reals` is axiomatised (`SKILL.md:219`). A model does not use it.
- Primitive integers, floats and arrays are not used: the model's numbers
  are `nat`, `N`, `Z`.

**`Admitted` is `sorry`.**

| Lean | Rocq | What catches it |
|---|---|---|
| `sorry` | `Admitted.` | the lemma appears under `Axioms:` of every theorem that uses it (`sdks/rocq/tests/cases/negative/admitted.v`) |
| `admit` | the tactics `admit` and `give_up` | a proof that used one cannot end with `Qed` *(not verified on 9.2)*; with `Admitted` it is the row above |
| `axiom` | `Axiom`, `Parameter`, `Conjecture`; a `Variable` or `Hypothesis` outside a `Section` | under `Axioms:` (`negative/axiom.v`) |
| — | `Abort.` | the statement is not declared: C-V6 finds a graded name with no declaration |

An `Admitted` lemma that no `[thm]` uses is not seen by `Print
Assumptions`. `rocqchk` prints the axioms of the whole compiled library, so
the gate reads both (§3.5).

**Opaque and transparent.** A `[thm]` ends with `Qed`. A definition that
must compute ends with `:=` or `Defined`: the count theorem is

```coq
Theorem total_count : length allContracts = N.
Proof. reflexivity. Qed.
```

and needs `allContracts` transparent. `Print Assumptions` follows opaque
proofs. `vm_compute` is allowed. `native_compute` falls back to the VM in
this SDK (`sdks/rocq/tests/README.md:128-129`) and is not used.

*Note, 2026-12-15 (run).* What 9.2 prints, settled on the SDK:

- `Print Assumptions` writes to stdout, one block per command:
  `Closed under the global context`, or `Axioms:` then one entry per axiom,
  `name : type`, the type continued on lines indented by two spaces. The
  name is qualified only as far as the scope needs (`crcOracle`,
  `Checksum.crcOracle`, `Classical_Prop.classic`). An `Admitted` lemma is an
  entry like any axiom (`used_admitted : 2 = 2`).
- The four logical axioms print as
  `Classical_Prop.classic`, `FunctionalExtensionality.functional_extensionality_dep`,
  `PropExtensionality.propositional_extensionality` and
  `ProofIrrelevance.proof_irrelevance`; their full names, which `rocqchk`
  prints, are `Stdlib.Logic.Classical_Prop.classic`,
  `Stdlib.Logic.FunctionalExtensionality.functional_extensionality_dep`,
  `Stdlib.Logic.PropExtensionality.propositional_extensionality` and
  `Stdlib.Logic.ProofIrrelevance.proof_irrelevance`. An idealization line
  names one of them by its full name.
- A bypassed check is an entry of another form under `Axioms:`:
  `loop is assumed to be guarded.` (`Unset Guard Checking`),
  `bad is assumed to be positive.` (`Unset Positivity Checking`),
  `u relies on an unsafe hierarchy.` (`#[bypass_check(universes)]`). The
  gate does not know these forms and fails on them.
- `admit` then `Qed` is refused: "Attempt to save an incomplete proof (the
  proof term is not complete because of given up (admitted) goals)".
- `Show.` prints the goal on stdout in a batch compile.

### 3.5 The machine gate: `bin/cc-model-check.sh`

A new script, the Rocq form of "`lake build` is green with no `sorry`"
(`templates/c/commands/cc.md:155`, `:300-301`). The coordinator runs it in
phase 2 and at every re-run; it is the command of the model oracle in
`toe.json` (§6.2). It needs `rocq` and `rocqchk` on `PATH`.

`bin/cc-model-check.sh PREFIX-formal`:

1. **Layout.** The positive list of §3.1; `_RocqProject` in its exact form;
   its file list is the set of `.v` files under `theories/`; every `Require`
   sentence is in one of the two forms of §3.1.
2. **Build from sources.** It copies the sources, without build products,
   to an empty directory and compiles each file in the listed order. A
   non-zero status fails the gate.
3. **Axioms of each `[thm]`.** It writes a file that requires the model and
   holds one `Print Assumptions <name>.` per name the README grades `[thm]`,
   compiles it, and accepts, per name, only the closed line or an `Axioms:`
   list inside the names of `IDEALIZATIONS.md`. Any other output fails.
4. **The independent check.** `rocqchk -silent -o -Q theories <Root>` on
   every module (`sdks/rocq/tests/check.sh:131-137`): status 0, and its
   axiom summary inside the same names.
5. It prints the identity line of §6.3, one line per step, and `MODEL-CHECK
   PASS` or `MODEL-CHECK FAIL`. Exit 0, 1, or 2 without a toolchain.

*Note, 2026-12-15 (implementation and runs).* `rocqchk -silent -o` prints its
`CONTEXT SUMMARY` on **stderr** and nothing on stdout, exits 0 whatever it
lists, and lists every axiom of the checked modules with its full name, an
unused `Admitted` lemma included (`P.A.unused_admitted`); its other sections
are `Theory: Set is predicative`, `Theory: Rewrite rules are not allowed`,
and three lists (type-in-type, unsafe (co)fixpoints, assumed positivity),
`<none>` or one indented name per line. The gate accepts exactly that form.
Step 3 compiles one file that requires every module and holds one
`Redirect "cc-pa-<n>" Print Assumptions <name>.` per `[thm]`, so that each
output is a file of its own (`cc-pa-<n>.out`). The `[thm]` names, the
idealization names and the `Require` lines are read by a printer of the
linter, `bin/cc-lint.sh --model-names DIR`, so the gate and rules C-V1 and
C-V6 read the model the same way. A step that fails is printed `<step>:
FAIL <why>`; a failing layout or build stops the script. On the toy of
§7.3 in a workshop: `MODEL-CHECK PASS`; and `FAIL` for an unused
`Admitted`, `classic` not named in `IDEALIZATIONS.md` (`PASS` once it is),
an `Axiom` not named, a stray file, a stray `.vo`, a `Require` of another
form, an unguarded fixpoint, a `[thm]` stated with `Definition`, and a proof
that does not compile.

*Note, 2026-12-15 (independent check).* Two changes, each with a run on
9.2. An idealization names one axiom: a code span matched by its last
components could cover a second axiom of the same short name in another
module (`ToyModel.Checksum.Evil.crcOracle : False` beside
`ToyModel.Checksum.crcOracle` passed), so step 4 fails when one
idealization matches two axioms of the `rocqchk` summary, which lists every
axiom of the model (`test_real_rocq`). And Rocq runs with the environment a
session gets: `PATH`, `LANG` and an empty `HOME` of the gate's own; the
caller's `~/.coqrc`, which `rocq compile` loads, ran inside the gate before
(seen), and a `COQPATH`, `OCAMLPATH` or `XDG_DATA_DIRS` of the caller would
add a library.

*Note, 2026-12-15 (second independent check; replaces the matching of the
note above).* Matching an idealization by the last components of a name,
failing only when two axioms matched, was not enough: an idealization
`crcOracle` that is a record field or a section variable (the preferred
`[assumed]` forms, which are no axioms) and one `Axiom crcOracle : False`
of an inner module `Evil` passed, in the `rocqchk` summary and in `Print
Assumptions` (`Evil.crcOracle : False`), and a theorem proved from it
passed the gate (seen). Now `bin/cc-lint.sh --model-names` resolves each
code span of a home line to the one declaration of the model whose name it
is or ends with, and prints `ideal <full name> <keyword> <span>`; a span
that names more than one declaration is an error (layout `FAIL`) until it
is written in full. The gate accepts an axiom only when its full name is
such a declaration, declared by `Parameter`, `Axiom`, `Conjecture`,
`Variable`, `Hypothesis` or `Context` (an `Admitted` lemma named in a span
is not one), or one of the four logical axioms written in full. Step 3
runs `Set Printing Fully Qualified.` before its `Print Assumptions`, so both
summaries give full names and the comparison is equality. Step 3 also runs
`Locate <span>` for each span, and fails when Rocq finds an object of the
model other than the resolved declaration: Rocq's reading of the span
beside the linter's, which catches a declaration the reader does not see
(the fields of a record written with `Inductive`, seen). `Locate` prints
`Constant|Inductive|Constructor|Notation|Ltac|Module|Module Type <full
name>`, a `(shorter name …)` line, or `No object of basename|suffix …` on
9.2; any other line fails. The adversarial models (the section variable,
the record field, the `Parameter` of round 2, each with the `Evil` axiom,
written short and in full, and the `Inductive` record) fail on 9.2
(`test_real_rocq`).

*Note, 2026-12-15 (third independent check; the gate asks Rocq).* The
note above compared Rocq's full names with the reader's, and so trusted the
reader for what a name is: a section variable discharged at `End` frees its
name, and a later declaration the reader did not see (`Time Axiom foo :
False.`, `Time Lemma foo : False. Admitted.`, `Lemma a … with foo …
Admitted.`, `Include Sig.` of a module type with `Parameter x : False`, an
unnamed `Instance : C. Admitted.`, `Program Definition foo : False := _.
Admit Obligations.`) took it, the reader printed `ideal …foo Variable
foo`, and the gate passed (seen on 9.2: A, A2, C, D, E; B passed but for
the first statement `a`). `Locate` does not see it: the section variable no
longer exists. What Rocq 9.2 prints, from a run on each form:

- `Print Assumptions`, the `rocqchk -o` summary and `Print` do not tell an
  axiom from an admitted constant: `Axioms:` lists `ax`, `adm`
  (`Lemma … Admitted.`), `dadm` (`Definition … Admitted.`), `C_instance_0`,
  `M.x` (included), `pg_obligation_1`, `Unnamed_thm` (`Goal … Admitted.`)
  alike, and `Print` writes `*** [ P.A.ax : … ]` for each.
- `About <full name>` (under `Set Printing Fully Qualified`) prints
  `<name> :`, its type up to a blank line, `<name> is not universe
  polymorphic`, possibly `Arguments …`, `Expands to: Constant <name>` and
  `Declared in library P.A, line 1, characters 6-8`: the place of the name
  in the declaration, in bytes from the start of the line (`(* é *) Axiom
  a` gives 15). A theorem or definition adds `<name> is opaque|transparent`.
  `M.x` of `Include Sig.` is placed at the `Parameter x` of the module type;
  an unnamed instance at `characters 8-8` (no name); an obligation at the
  whole `Program Definition` (`characters 0-18`); a discharged section
  variable is `not a defined object`.
- The `.glob` file the compile writes records each declaration as `<kind>
  <first byte>:<last byte> <module or section path> <name>`, the kind of
  the sentence: `ax` for `Axiom`, `Parameter`, `Conjecture` and a `Variable`
  outside a section (`ax 6:7 <> ax`, `ax 286:286 N x` in the module type
  `N`), `prf` for a theorem (`prf 70:72 <> adm`, also `a1`, `a2` of a
  `with`), `def` for a definition and for `Goal` (`def 571:574 <> dadm`,
  `Unnamed_thm`), `inst` for a named instance, `var` for a section variable
  and also for an `Axiom` of a section and an admitted `Let` (`Warning: Let
  definition foo declared as an axiom`). An unnamed instance and an
  obligation have no entry.

So the gate asks Rocq where and how each axiom it would admit is declared.
For every idealization the reader resolves to a declaration by an
assumption keyword, step 3 runs `About <full name>` and requires that it
names `Constant <full name>` declared in the library of the reader's file,
at the line and byte columns of the reader's name (`ideal <full name>
<keyword> <span> <file>:<line>:<a>-<b>`), and that the `.glob` file of its
own build records at those bytes `ax <first>:<last> <path> <name>`, the
path being the modules between the file's module and the name. Only an
axiom so confirmed is an idealization, in `Print Assumptions` and in the
`rocqchk` summary; any other line of `About` fails, and so does a `--model-
names` that exits 1 without an error line (a crash of the linter, before
read as a model without error). Rocq gives the place, the `.glob` file the
kind, and both come from Rocq's own compile of the sources: the reader is
needed to name the declaration, no longer to say what it is. With the
reading that passed before (the span is the section variable, a
`Variable`), each of the six fails (`About places it elsewhere`); with the
place Rocq gives, A2, B (`prf`), C (`ax … Sig x`: the module type), D and
E (no entry) fail, and A passes, being an `Axiom`; the reader refuses its
`Time` (`test_real_rocq`). The stand-in rows of `test_each_step_fails_closed`
hold each of these outputs.

*Note, 2026-12-15 (final check, Rocq 9.2.0 in a workshop).* Two more
conditions. (1) **One full name, one object.** `theories/A.v` holding
`Module B. Axiom x : False. End B.` beside `theories/A/B.v` holding `Axiom
x : False.`: each file compiles alone; a compile that requires both fails
(`ToyModel.A.B already exists`); `rocqchk` checks both, exits 0 and lists
`ToyModel.A.B.x` twice. The gate compares names as text, so it no longer
relies on the failing compile: the layout check refuses a `theories/X.v`
beside a directory `theories/X/`, and a name listed twice in a `Print
Assumptions` output or in the `rocqchk` summary fails. (2) **The print
width.** At its default width (78) 9.2 breaks the `About` lines of a long
name (`Expands to: Constant⏎            <name>`, `Declared in⏎library …`),
which the gate refused although the axiom was an idealization. The
generated `CcModelCheck.v` sets `Set Printing Width 1000000.` (9.2 accepts
up to 1000000001); at that width `Locate` prints `(shorter name to refer to
it in current context is …)` on the line of its hit, which the reader of
`Locate` now accepts too. `test_long_names` (stand-in) and `test_real_rocq`
(a 98-character name; the layout of (1) and what `rocqchk` prints for it).

For a Lean model the script is not used in version 1: the Lean gate stays
what it is.

The model auditor re-runs the same four oracles by hand, with the shell
shapes of §4.2, inside its stage.

## 4. The code-blind sessions under Rocq

### 4.1 The sandbox

The sandbox is built from the stage and from fixed lists
(`.kb/cc-corpus.md:189-200`). For a model role of a Rocq project:

| Element | Lean today | Rocq |
|---|---|---|
| Programs resolved and bound | `LEAN_PROGRAMS`: `lake`, `lean`, `elan`, `lean-lsp-mcp` (`cc-actor.sh:222`, `:764`) | `ROCQ_PROGRAMS`: `rocq`, `rocqchk` |
| What is bound read-only | elan's home, found by `/toolchains/` (`cc-actor.sh:669-672`); the virtual environment of `lean-lsp-mcp` | the opam switch that holds `rocq`: the directory two levels above the binary, when it holds `lib/coq` |
| Compiled-in paths | none | the switch is built at `/opt/rocq`, and `/opt/rocq` is a link to the SDK (`sdks/rocq/sdkcraft.yaml:34-36`; `sdks/rocq/hooks/setup-base:4`). The library is at `/opt/rocq/opam/rocq/lib/coq` (`check.sh:48`). The sandbox recreates the link |
| Environment | `ELAN_HOME` (`cc-actor.sh:777-779`, `:845-847`) | none passed. `PATH` already holds the switch's `bin` when the launcher runs in a login shell (`sdks/rocq/files/rocq.profile:4-6`) |
| User library | — | `user-contrib` is inside the switch and read-only (`check.sh:56`): `Stdlib` and `Ltac2`, nothing else |
| MCP | `lean-lsp-mcp` | none (§4.5) |

Rules:

- `program_files` recreates today only a link that is the program's own
  name (`cc-actor.sh:694-700`). `/opt/rocq` is a link in the middle of the
  path. The Rocq case recreates every link among the ancestors of the name
  `PATH` gives.
- **Never passed to a session:** `ROCQPATH`, `COQPATH`, `ROCQLIB`, `COQLIB`,
  `OCAMLPATH`, `OCAMLFIND_CONF`. Each would make the session load a library
  that no record names. `session_env` builds the environment from nothing
  (`cc-actor.sh:841-857`), so this is today's behaviour, stated as a rule.
  Whether Rocq 9.2 starts with that empty environment, or needs
  `OPAM_SWITCH_PREFIX` or `CAML_LD_LIBRARY_PATH` of `/opt/rocq/env.sh`
  (`sdkcraft.yaml:46-52`), is *(not verified)*: the probe below settles it,
  and a variable is added to the list only with a T22 row.
- **The probe compiles.** `cc-actor.sh sandbox model-author` checks today
  that the programs resolve (`cc-actor.sh:829-835`). For Rocq it also
  compiles, inside the sandbox, the lemma of the SDK's health check and
  expects `Closed under the global context` (`check-health:8-16`). A sandbox
  in which Rocq cannot find its library is `sandbox: no (<reason>)`.
- **Without the sandbox**, a Rocq toolchain reads its start-up files under
  `HOME`. Their names on 9.2 are found with a probe, then added to
  `USER_FILES` (`cc-actor.sh:167-176`), `barrier.md` and `USER_FILES_CASES`.
- The sandbox binds the whole switch, so the OCaml compilers are visible in
  it (`check.sh:37`). No allowed shell shape starts them.

*Note, 2026-12-15 (implementation and runs in a workshop, bubblewrap 0.9.0,
Rocq 9.2.0).* The switch is bound at its real path (`/var/lib/workshop/sdk/rocq/opam/rocq`
in a workshop) and the link `/opt/rocq` is recreated (`program_files` with
`ancestors`, for `rocq` and `rocqchk` only, so the arguments of a Lean
role's sandbox are unchanged). In that sandbox, with the launcher's empty
environment, `rocq compile` works: the compile probe (the lemma of the
SDK's health check) prints `Closed under the global context`, and
`test_T22_sandbox_real` and `test_T22_rocq_compile_time_code_in_the_sandbox`
pass there. No variable is needed, so none is passed; the list of variables
never passed (`ROCQ_NEVER_PASSED` of `cc-actor.sh`) also holds `COQCORELIB`,
`ROCQRUNTIMELIB`, `CAMLLIB`, `OCAMLLIB` and the three `XDG_` variables,
which the 9.2 binaries read. The start-up files under `HOME`, found with
`strace` of `rocq compile`: `~/.config/coq/coqrc`, `~/.config/coq/coqrc.9.2`,
`~/.coqrc`, `~/.coqrc.9.2` (a `~/.coqrc` is loaded by `rocq compile`:
seen) and the library directory `~/.local/share/coq`; they are recorded like
the harness's user files when there is no sandbox (`ROCQ_USER_FILES`).

*Note, 2026-12-15 (independent check, `strace` of `rocq compile` in the real
sandbox of a session).* With the launcher's environment, which has no
`XDG_DATA_DIRS`, Rocq looks for libraries in the switch's `user-contrib`
and `share/coq` and in `$HOME/.local/share/coq` (the empty `HOME` in
memory), and not in `/usr/share/coq` or `/usr/local/share/coq`, which the
read-only `/usr` would show. A `XDG_DATA_DIRS` adds `<dir>/coq` for each of
its directories: it is in `ROCQ_NEVER_PASSED`.

### 4.2 The allowed shell shapes

The shell runs in the stage. These shapes replace `lake …` and `lean …`
(`cc-lint.sh:2770-2807`) when the model language is `rocq`:

```
rocq --version                 rocq --help
rocq compile -Q DIR/theories ROOT DIR/theories/PATH.v
rocq compile -Q DIR/theories ROOT .tmp/FILE.v
rocq compile FILE.v
rocq dep -Q DIR/theories ROOT -sort DIR/theories/PATH.v …
rocqchk -silent -o -Q DIR/theories ROOT MODULE …
```

| Word | Is |
|---|---|
| `DIR` | `model` or `previous` (`SH_DIRS`, `cc-lint.sh:2786`) |
| `ROOT` | `[A-Z][A-Za-z0-9_]*` |
| `PATH.v`, `FILE.v` | a relative path of today's segments (`SH_SEG`, `:2783`) ending in `.v`: never absolute, never `..` |
| `MODULE` | `[A-Z][A-Za-z0-9_.]*` |

- The alphabet is today's (`SH_ALPHABET`, `:2782`): no quote, variable,
  glob, pipe, redirection, `;`, `&` or newline.
- Each shape returns the paths it names, so the `outside` check applies.
- The output plumbing and the read-only commands stay as they are: they wrap
  a shape (`plumbing_base`, `:2822-2830`; `.kb/cc-corpus.md:98-109`,
  `:122-126`).
- A Lean shape in a Rocq session is a breach, and a Rocq shape in a Lean
  session is a breach: `--barrier-log` takes `--model-language` from
  `collect` (absent means `lean`).

*Note, 2026-12-15 (second independent check).* `rocq dep … -sort` takes
only files `DIR/theories/PATH.v` of the directory of its `-Q`, as written
above (the first implementation took any relative `FILE.v`), and `ROOT` is
never the root of a library of the switch (`Corelib`, `Stdlib`, `Ltac2`,
`Coq`, `Rocq`, `Top`); `barrier.md` says the same.

Not allowed, and why:

| Command | Why |
|---|---|
| `coqc`, `coqtop`, `coqdep`, `coqchk` | one spelling per command. A workshop has two `coqc` (8.20.1 and 9.2); only 9.2 has `rocq`. Under `claude` with `dontAsk` an unlisted command is refused before it runs (`.kb/cc-corpus.md:334-345`), so a model that types `coqc` gets a refusal, not a breach |
| `rocq makefile`, `make`, `dune` | they run arbitrary commands (§3.1) |
| `rocq repl`, `coqtop -batch` | an interactive loop; `-l` loads any file |
| `rocq compile` with `-R`, `-I`, `-load-vernac-source`, `-init-file`, `-o`, or a `-Q` of another directory | each adds a load path or a file the record does not name |
| `rocq doc`, extraction, `ocamlfind` | not needed to write or audit a model |

`rocq dep` and `rocqchk` are the two shapes that could be dropped (decision
D4). `rocq dep` only reads `Require` lines and prints an order. `rocqchk`
gives the auditor the independent check of §3.5.

Launcher lists (`cc-actor.sh:149-153`): `SHELL_EXACT` is `rocq --version`,
`rocq --help`; `SHELL_PREFIXES` is `rocq compile`, `rocq dep`, `rocqchk`.
Under OpenCode the staged `opencode.json` allows the same
(`cc-actor.sh:1076-1081`) and has no `mcp` key.

### 4.3 Build-time computation: Rocq against Lean

| | Lean | Rocq |
|---|---|---|
| Runs a process, opens a socket | yes: `#eval` with `IO` in any file, and `lakefile.lean` (`barrier.md:416-427`) | no vernacular is documented to *(not verified)* |
| Reads a file outside the model | yes, through `IO` | probably: `Load` reads a file as vernacular, `Add LoadPath` maps a directory, `Declare ML Module` loads compiled OCaml *(not verified)* |
| Writes a file | yes | yes: the build products, `Redirect`, extraction to a file *(not verified)* |
| Fetches a toolchain | `elan` may try (`barrier.md:438-440`) | no |
| Heavy computation | yes | yes: `vm_compute`, `Eval` |

Consequences:

- **The sandbox stays required, with the same cap.** A Rocq model role
  without `--sandbox yes` is `UNVERIFIED` with `cap: R-SANDBOX`. The
  smaller residual is a claim to test, not a reason to relax a rule.
- **The network residual may shrink.** `barrier.md` says Lean code can open
  a connection during a build (`barrier.md:431-447`). If no Rocq command
  can, the residual of a Rocq session is what the harness's own tools can
  reach, which the log already reads. `barrier.md` says so only after the
  test below exists and passes.
- **A test settles each row.** The Rocq twins of
  `test_T17_lean_code_run_at_build_time_is_not_seen`
  (`tests/test_templates.py:3268`) and
  `test_T22_build_time_code_in_the_sandbox` (`:6773`): a `.v` file that
  `Load`s a file outside the stage, compiled with an allowed shape, reads it
  without the sandbox and fails inside it.

*Note, 2026-12-15 (runs).* Settled for 9.2: `Load "<path>".` reads a file
outside the stage at compile time and prints what it defines; in the sandbox
the same compile does not find the file (both tests pass in a workshop).
`Redirect "<path>" …` and `Extraction "<path>" …` (after `Declare ML Module
"rocq-runtime.plugins.extraction"`) write files outside the stage without
the sandbox. `Add LoadPath`, `Add Rec LoadPath` and `Add ML Path` are no
longer commands. No command that runs a process or opens a connection was
found; the reference manual was not read for this (§8.3). `R-SANDBOX` stays
(D10).

*Note, 2026-12-15 (independent check; corrects the note above).* There are
commands that start or load a program. `Extraction TestCompile` starts the
switch's `ocamlfind ocamlc` on the extracted text, in `TMPDIR` (the code is
compiled, not run). `Declare ML Module "<package>"` loads an OCaml library
of the switch and runs its initialisation; from a directory named by
`OCAMLPATH` a library put there ran a process, and no session gets that
variable (nor, now, `bin/cc-model-check.sh`), and no shape adds a directory.
`psatz` looks for `csdp` on `PATH` and would start it through the switch's
`csdpcert`; `csdp` is not installed. Files are also written by `Print
Universes "<path>"`, and in the directory of the compile by `Separate
Extraction`, `Extraction Library`, `nia` (`.nia.cache`) and `psatz`
(`.csdp.cache`); from the stage root these are differences at `collect`.
`native_compute` falls back to `vm_compute`, `Drop` is a syntax error in a
compile, `Timeout` runs nothing. No command opened a connection (`strace`).
Each is a row of `test_T22_rocq_compile_time_code_in_the_sandbox`, run in a
workshop: in the sandbox the files outside the stage are neither read nor
written, the compiler that `TestCompile` starts runs inside it, and the
library of `OCAMLPATH` is not found. `barrier.md` (*A Rocq model role*),
`SECURITY.md` and `docs/limitations.md` say so instead of "no documented
command that runs a process"; the prompts forbid the commands and say what
`nia` and `psatz` leave.

### 4.4 Feedback without a server

The session works at file level, the `scripts_only` profile of the skill
(`templates/common/skills/rocq/SKILL.md:138-146`). The prompt gives it three
means, all through `rocq compile` on a scratch file under `.tmp/`:

| Need | Means |
|---|---|
| see the current goal | `Show.` inside the proof, the proof closed with `Admitted.` in the scratch copy *(batch output not verified on 9.2)* |
| find or read a library fact | `Search`, `Check`, `Print`, `About`, `Locate` |
| check axioms | `Print Assumptions` |

A scratch file never goes into `model/`. A library source is never opened:
the switch is outside the stage (`prompts/model-author.md:86-89`, the same
rule).

### 4.5 The MCP question

**Version 1 starts the Rocq model roles with no MCP server.** The staged
`.mcp.json` is `{"mcpServers": {}}`, as it is today when `lean-lsp-mcp` is
absent (`cc-actor.sh:1068-1071`); `--allowedTools` names no `mcp__…` entry;
`collect` passes no `--mcp` (`cc-actor.sh:1318-1319`). A call of any server
is then an `mcp <server>` breach line.

What a server would need first, in this order:

1. A backend: a `coq-lsp` build for Rocq 9.2 and a pinned `pytanque`
   (open points O-1 and O-2, `design/rocq-mcp.md:52-55`;
   `sdks/rocq/hooks/setup-base:24`).
2. A transport that does not listen. `pet-server` is a TCP server on
   `127.0.0.1:8765` (`design/rocq-mcp.md:74-78`), and the sandbox shares the
   host's network (`barrier.md:431-433`): a listening port would be
   reachable from outside the sandbox. The stdio front-end `pet` is the
   candidate.
3. A reading of each tool for the log: its input keys (`TOOL_KEYS`,
   `cc-lint.sh:2697`), and which arguments are code in which a path is
   examined (`prompts/model-author.md:100-104`). `rocq_query` and
   `rocq_compile` take vernacular.
4. Captured sessions with the server, and their T17 rows.

Until then the absence is a cost (§1.4), not a gap in the barrier. One side
effect: under OpenCode a Lean session that calls `lean-lsp` is never `HELD`
(`docs/limitations.md:39-40`); a Rocq session has no such call. No OpenCode
model session of either language has been captured
(`.kb/cc-corpus.md:369-372`).

### 4.6 Prompts and references

New files in `cleanroom-sl/references/`, read from the skill pin like the
others (`cc-actor.sh:1060-1067`, `:1086`):

| File | Twin of | Content that differs |
|---|---|---|
| `model-authoring-rocq.md` | `model-authoring.md` | §3.1 to §3.4: layout, `_RocqProject`, imports, grades by keyword, the empty axiom set, logical axioms as idealizations, `Admitted`, `Qed` and `Defined`, the working rules with the shapes of §4.2, what the auditor re-runs |
| `prompts/model-author-rocq.md` | `prompts/model-author.md` | "in Rocq"; the `rocq` skill's path; the shell section; no `lean-lsp` section, replaced by §4.4; the paragraph that says where the skill is overridden |
| `prompts/model-auditor-rocq.md` | `prompts/model-auditor.md` | the same, and the four re-runs of §3.5 |

- The launcher picks `<role>-rocq.md` and `model-authoring-rocq.md` when the
  manifest says `rocq`, and stages the `rocq` skill instead of the `lean`
  skill.
- A project whose pin has no Rocq prompt cannot start a Rocq model role:
  `no-rocq-prompt`, exit 1, a message and never a hold, as `no-review-prompt`
  is (`.kb/cc-corpus.md:443-445`).
- **The override paragraph.** The `rocq` skill is written MCP-first and
  names slash commands, `$ROCQ_SCRIPTS`, `coqc`, `make` and `/tmp` scratch
  files (`SKILL.md:22-36`, `:152-160`, `:178-184`, `:215`). Nothing sets
  `$ROCQ_SCRIPTS` (`sdks/rocq/tests/README.md:117-119`). The prompt says:
  this prompt wins; use the file tools and the commands of *The shell* only;
  the axioms the skill calls standard are not allowed here.
- **The refusal paragraph** is kept word for word
  (`prompts/model-author.md:68-72`), with `coqc` given as the example of a
  refused command that closes nothing.
- The three Lean files are not edited. A T14 check compares the paragraphs
  the two languages share (grades, idealizations, the audit body, the rules
  on stage and instruction files) so that the twins cannot drift.

### 4.7 The barrier log and the gate rules

| Item | Change |
|---|---|
| `--barrier-log` arguments | `--model-language lean\|rocq` (default `lean`), passed by `collect`; `--mcp` absent for Rocq |
| Log format (`barrier.md:922-940`) | one line added, `model-language: rocq`, after `sandbox:`; absent in a Lean log, so today's logs and fixtures keep their text |
| Launch record | `model-language:` and `model-tool:` (the line of §6.3), written by `start` |

| Shell shapes | §4.2; the barrier text of *The record* gains the Rocq list |
| `--audit` head | the same nine keys. `changed-modules:` lists `.v` paths. The import reader (`lean_imports`, `cc-lint.sh:883-893`) gets a Rocq twin that reads the two `Require` forms of §3.1; a `Require` it cannot read gives `changed-modules: ALL`, which reopens every row |
| Stage comparison | the build products of §3.2 under `model/theories/` and `previous/theories/` are the session's own |
| C-B0 to C-B7 | no change: they read the barrier file, the two inputs and the logs, not the model's language |
| `PRODUCT_INSTRUCTIONS` | no change (`cc-actor.sh:180-181`) |

*Note, 2026-12-15 (implementation).* `start` writes `model-language: rocq`
and `model-tool: <line>` for a Rocq model role only: a Lean session's launch
record keeps its lines, as its barrier log does (absent means `lean`).
`collect` reads the launch record's `model-language:`, not the manifest, to
pass `--model-language rocq`. The launch record of a Rocq role whose
`bin/cc-model-check.sh --identity` cannot answer holds `model-tool:
unknown`.

## 5. Enforcement with a Rocq model

### 5.1 The shape of the skills

Today: `lean-acsl-sl` (one unit) and `lean-acsl-monitoring` (the code base),
thin deltas over `framac-sl` and `frama-c-monitoring`
(`cc-driver-impl.md:511-514`). Three options:

| Option | What | For | Against |
|---|---|---|---|
| A. Language-neutral pair | rename to `model-acsl-sl` and `model-acsl-monitoring`; the language-specific text moves to `references/model-lean.md` and `references/model-rocq.md` | one home per rule; the Rust plan then needs one more pair, not three; matches the `WP` to `PROOF` change (`cc-driver-impl.md:2592-2598`) and the single `/cc` with a language section (`cc-on-rust.md:65-70`) | a wide rename: `cc.md`, `cc-cycle.md`, `report-format.md` (`Addressed to:`, `:247`), rule C-C14 (`cc-lint.sh:1966-1971`), the skeleton, T14, the design documents |
| B. Keep the names, add a reference | the two skills keep their names and read a per-language reference | the smallest change | a Rocq project is enforced by skills named `lean-…`, and writes `// lean:` on Rocq names unless the comment tag changes anyway |
| C. A sibling pair | `rocq-acsl-sl`, `rocq-acsl-monitoring` | no change for Lean | two copies of the ledger format and of the DONE rule; four pairs once Rust has both languages |

**This document specifies option A**, as its first phase and with no change
of behaviour (§7.1). Decision D2 can choose B.

### 5.2 Rocq to ACSL transcription

The obligation kinds keep their table
(`templates/c/skills/lean-acsl-sl/references/obligation-kinds.md:3-10`).
`references/model-rocq.md` gives the Rocq side of each kind and one worked
fragment per kind, on the toy:

| Kind | Rocq side |
|---|---|
| K1 | a `Definition` or `Fixpoint`, and a theorem about it |
| K2 | a `Record` state, a step function, an inductive `reachable`, invariants proved by induction on it |
| K3 | a record field, a section variable, or a `Parameter` named in `IDEALIZATIONS.md` |
| K4 | a theorem that concludes a rejection or an unchanged state |
| K5 | a constant and a theorem proved by `reflexivity` |
| K6 | a theorem about the model alone (the count, a non-vacuity instance) |

What a transcriber and the fidelity auditor must watch in Rocq, stated in
that reference:

- **Number types.** ACSL's `integer` is unbounded. On `nat` and `N`,
  subtraction truncates at zero; on `Z` it does not.
- **Division and remainder.** C and ACSL truncate toward zero. `Z.div` and
  `Z.modulo` floor; the truncating pair is `Z.quot` and `Z.rem`, and WP
  itself maps C's `%` to `Z.rem` (`coq-escalation.md:189-191`).
- **Scopes.** `%Z`, `%N` and `%nat` change the meaning of a literal and of an
  operator; the statement is read with its scopes.
- **Booleans and propositions.** `<=?` and `&&` compute a `bool`; `<=` and
  `/\` state a `Prop`. A theorem about `f x = true` and one about a `Prop`
  transcribe differently.
- **Implicit arguments and coercions** hide terms: the auditor reads the
  statement as `About` or `Print` shows it.

### 5.3 Comments, columns, Gate Φ and its canary

| Item | Today | With this work |
|---|---|---|
| The comment that names the mirrored symbol | `/* lean: <qualified name> */`, `// lean: …` (`obligation-kinds.md:15-31`) | `/* model: <qualified name> */`, `// model: …`, for both languages (option A). The name is the `theorem` cell |
| `catalogue.tsv` header | `id theorem module grade kind unit status tcb phi evidence` (`cc-lint.sh:939`) | unchanged |
| `theorem` cell | the qualified Lean name | the qualified name in the model: `<Root>.<Module>.<name>` for Rocq |
| `module` cell | the `.lean` file, relative to the model | the `.v` file, `theories/….v` |
| C-V1 with `--model` | the file exists and declares the name (`cc-lint.sh:2351-2356`) | the same through the readers of §3.3, and the prefix check |
| C-V6 | grades of the README against the declarations (`cc-lint.sh:2408-2420`) | the same through the readers of §3.3 |
| Gate Φ, mechanical half | the theorem is axiom-clean; each clause carries the comment; hypotheses, operators and conclusion correspond (`lean-acsl-sl/SKILL.md:57-61`) | the same; "axiom-clean" is §3.4, read from the log of `bin/cc-model-check.sh` |
| Gate Φ, human half | decision `H5` (`SKILL.md:62-64`) | unchanged |
| `phi` values | `-`, `CHECKED`, `ACCEPTED` | unchanged |
| `phi-canary.py` P1, P3, P4 | comment and ledger checks | the tag `model:` (`phi-canary.py:55-56`) |
| `phi-canary.py` P2 | a `lean:` name is declared in a `.lean` file (`phi-canary.py:51-52`, `:134`) | by the model's language, with the keywords of §3.3 |
| `phi-canary.py` cases | seeded contracts shown with their Lean statement (`phi-canary.py:193-259`) | the shipped placeholders exist in both languages; the Phase-0 audit still replaces them with the TOE's own |
| `tcb-check.py` | reads ACSL and `tcb.tsv` only | unchanged |
| Residual `R-PHI` | "the fidelity of the ACSL to the Lean is not machine-checked" (`report-format.md:301`) | "to the model" |

The three seeds of the canary (a dropped hypothesis, a weakened operator, a
converse conclusion; `overlay-ledgers.md:176-182`) do not depend on the
language.

### 5.4 Planes and oracles

The plane `LEAN` names a tool, where `PROOF` names a kind of evidence
(`cc-driver-impl.md:2592-2598`). With option A:

| Today | Becomes |
|---|---|
| plane `LEAN` (`cc-lint.sh:1412`, `:1825`, `:2129-2131`) | plane `MODEL`: a machine proof about the model |
| `oracles.lean` of `toe.json` (`cc-lint.sh:1497`) | `oracles.model` |

As for `WP`, the old word is not kept as an alias: the skeleton's canary
sets a row to the former name and expects a failure (`CANARIES.md:88`).

*Note, 2026-12-15 (implementation of phase 1).* Unlike `WP`, the former
names stay readable, so that a campaign started before the rename lints as
before when its linter is updated: a `toe.json` that lists its model
oracles under `lean`, and not under `model`, makes the linter read the
campaign's records with the former names (plane `LEAN`, the addressee
`lean-acsl-monitoring`), and only with them. Any other campaign uses the new
names only, so the skeleton's canary (a row of plane `LEAN`) still fails,
and so does a `toe.json` with both lists. `phi-canary.py` reads the tags
`model:` and `lean:`. This is the migration rule; no file of a running
campaign is rewritten.

### 5.5 The WP to Rocq route: evaluation

**What exists.** `frama-c -wp -wp-prover coq` writes one `.v` file per goal
and replays a proof script through Why3 (`coq-escalation.md:65-75`). It is
used today to close goals that the SMT solvers cannot.

**What it would take to prove WP goals against the model's definitions.**

1. **One version for both.** Why3 1.8.2 accepts Coq 8.16 to 8.20 and fails
   on Rocq 9.x for three reasons (`coq-escalation.md:18-23`). The model
   would have to compile under Coq 8.20.1 as well as under 9.2, or be
   written for 8.20.1 with the switch of `frama-c-sdk` in the sandbox. The
   library prefix differs (`Stdlib` in 9.x, `Coq` in 8.20); whether one
   source can serve both is *(not verified)*.
2. **A way in.** WP regenerates the prelude of each goal and keeps only the
   proof region, so a `Require` of the model must sit inside `Proof.`
   (`coq-escalation.md:79-83`). Why3 runs `coqtop -batch -l`, which loads
   the file as module `Top` (`:95-100`). The model's load path would have to
   reach that command.
3. **A bridge.** WP emits each ACSL logic function as a `Parameter` and each
   ACSL axiom as an `Axiom` of the goal (`:80`, `:189-191`). Linking them to
   the model means defining a correspondence between WP's symbols (its
   integers, its memory maps) and the model's types, by hand, per symbol.
4. **Maintenance.** A contract edit re-hashes the goal and can break a saved
   script (`:101-109`); the SMT cache and multi-prover scheduling can hide a
   script (`:84-94`).

**What it would prove.**

- For an ACSL `axiomatic` that mirrors a model definition (kind K1, and the
  step function of K2): that the model's definition satisfies the ACSL
  axioms. The axioms are then consistent and true of the model, where today
  a consistency probe is a heuristic (`coq-escalation.md:149-151`) and the
  axioms are read by the fidelity auditor.
- For an ACSL `lemma` that restates a model theorem: that it follows from
  the model theorem through the bridge, instead of from the ACSL axioms by
  SMT.

**What it would not prove.**

- That a function contract says what the model theorem says. A contract
  speaks of C memory (`\valid_read`, `assigns`, `\old`); the model speaks of
  lists and records. The abstraction between them is ACSL written by hand,
  and WP exports goals, not contracts. The three seeded errors of the canary
  are in the contract: a mechanised link on the axiomatic does not see them.
- Anything for K3, K4, K5 and K6, which have no definition to mirror or are
  not WP goals.
- So decision `H5` and residual `R-PHI` would stay. The link would narrow
  what the human reads; it would not replace the reading.

**What it would add to the trusted base.** WP's Coq library `coqwp`, which
ships about 57 admitted lemmas
(`templates/c/skills/frama-c/references/coqwp-trust-root.md:19-41`); Why3's
Coq printer; WP's encoding of C into Coq; and the hand-written bridge of
item 3, which is a transcription of its own.

**Verdict: not in version 1.** The gain is real but narrow (K1 and K2
definitions), the bridge is a new transcription to audit, and the route
needs a second toolchain for the model. Version 1 keeps Gate Φ as it is.
The route is a later experiment (phase 7, §7.1) on one K1 unit, under its
own specification, and it does not change `phi`, `H5` or `R-PHI` unless that
specification says so. No report of version 1 may say that the model and the
C proofs "share a prover": they use two versions of one family, on two
sides of a gate a person signs.

## 6. The evaluation

### 6.1 `cc-eal7` and `cc7-sl`

The evaluator's reading of ADV_SPM.1 names no prover: a formal model, formal
proofs of its properties, a correspondence to the functional specification
(`templates/common/skills/cc-eal7/SKILL.md:127-130`). The texts that name
Lean change as follows.

| File | Today | Becomes |
|---|---|---|
| `cc-eal7/SKILL.md:121` | SFRs "precise enough to be stated in Lean" | "in the model's language" |
| `cc-eal7/SKILL.md:130`, `:189-192` | re-run `lake build` and `#print axioms`; "Lean 4 theorems that build without `sorry`" | re-run the model oracle of `toe.json`; one table gives its form per language |
| `cc-eal7/references/derived-methods.md:18-27` | plane `LEAN`; "A Lean re-run is `lake build` … `#print axioms` … only `propext`, …" | plane `MODEL`; "A model re-run is the command of `oracles.model`": for Lean, today's sentence; for Rocq, `bin/cc-model-check.sh` and the rule of §3.4 |
| `derived-methods.md:57-72`, `:165-179`, `:218-224`, `:326-338`, `:360-374` | "Lean definition", "Lean modules", `Plane: LEAN` | "definition of the model", "modules of the model", `Plane: MODEL` |
| `cc-eal7/references/eal7-package.md:88` | "(the Lean model and its build)" | "(the model and its build)" |
| `cc7-sl/SKILL.md:4`, `:8`, `:22`, `:78-84`, `:104` | "code-blind Lean model", "Lean-to-ACSL", `lake build`, `#print axioms` | "code-blind model", "model-to-ACSL", the model oracle |
| `cc7-sl/references/report-format.md:52`, `:102`, `:169`, `:212`, `:219`, `:247`, `:269-270`, `:301` | `oracles.lean`, plane `LEAN`, `lean-acsl-monitoring`, "to the Lean" | `oracles.model`, plane `MODEL`, `model-acsl-monitoring`, "to the model" |
| `cc7-sl/references/toe-profile.md:24`, `:50` | the `lean` oracle list | the `model` list; the new keys of §6.2 |
| `cc7-sl/references/decisions.md:65`, `:78` | `R-SANDBOX`: "a Lean session that built …", "the two Lean roles" | "a model session", "the two model roles" |

Caps and residuals keep their ids, their conditions and their components.
No new cap or residual is needed for Rocq. `R-BLIND` applies as it does to
Lean.

The ETR names the model's language and the identity line of §6.3 in its
identification section, and its formal-methods section says which axioms
the model rests on (none, or the idealizations by id).

*Note, 2026-12-15 (phase 5).* The edits of the table are made, with the
model re-run of `derived-methods.md` as a table by language (Lean, Rocq);
`report-format.md` states the identification and the rule that no report
says the model and the C proofs share a prover. `references/model-rocq.md`
holds the Rocq side of each kind, a fragment per kind on the toy (the K2,
K4 and K5 fragments were compiled on Rocq 9.2.0; `no_second_open` and
`reject_long` are closed, up to `crcOracle`) and the reading checklist of
§5.2. `phi-canary.py` reads a Rocq model's declarations for P2 and shows
its placeholder statements in the model's language (the header `/* MODEL
(…) */` in place of `/* LEAN (…) */`).

### 6.2 `toe.json`

| Key | Type | Value | Check (`profile_problems`, `.kb/cc-corpus.md:386-392`) |
|---|---|---|---|
| `model_language` | string | `lean` or `rocq` | equals the manifest's key; for `rocq` the model directory holds `_RocqProject` and no Lake file, for `lean` the reverse. Absent means `lean` |
| `model_tool_identity` | string or null | the line of §6.3 | for `rocq`: not null while a work unit has plane `MODEL`. For `lean`: null in version 1 |
| `oracles.model` | list | for `rocq`, `{"id": "check", "cmd": "bin/cc-model-check.sh PREFIX-formal"}` | not empty while a work unit has plane `MODEL` |

`bin/cc-lint.sh --state` prints `model-language:` beside `model:`. Each new
computed key gets a C-C0 canary (`.kb/cc-corpus.md:389-391`).

### 6.3 Tool identity

Today nothing gates the Lean toolchain's identity. For Rocq the version is
whatever SDK the workshop has, and no file of the model pins it. So:

- `bin/cc-model-check.sh --identity` prints one line, built from `rocq
  --version` and the standard library's version. Its exact form is fixed
  from a run on the SDK (`check.sh:45` shows the banner `The Rocq Prover,
  version 9.2`); the regular expression goes into the linter beside `IDENT`
  (`cc-lint.sh:1440`).
- `repro/model-identity.txt` holds that line, written at the evaluation's
  first model re-run.
- **Rule C-C10 gains a second half.** When the model language is `rocq` and
  any row has plane `MODEL`: `repro/model-identity.txt` holds one line of
  that form, equal to `model_tool_identity` of `toe.json`. A model of record
  whose model author's launch record has another `model-tool:` line is a
  warning: the model was written with another version than the one re-run.
- The first half of C-C10 (Frama-C, plane `PROOF`) is unchanged.

*Note, 2026-12-15 (run).* `rocq -print-version` prints `9.2 4.14.2` (Rocq,
then OCaml); the standard library's version is the opam package of the
switch, `rocq-stdlib.9.2.0` under `.opam-switch/packages/`. The identity
line is `Rocq 9.2 (OCaml 4.14.2) rocq-stdlib 9.2.0`, matched by
`^Rocq \d+(\.\d+)+ \(OCaml \d+(\.\d+)+\) rocq-stdlib \d+(\.\d+)+$`; a
library whose version cannot be found prints `rocq-stdlib unknown`, which the
expression refuses.

An alternative is a new rule id, C-C20, which leaves C-C10 as it is and
changes the rule count (`cc-driver-impl.md:1486`). Decision D7.

## 7. Work

### 7.1 Phases

Each phase is one pull request with its specification text, code and tests
(`CONTRIBUTING.md:50-54`, `:95-106`). `design/cc-driver-impl.md` is updated
in the same pull request as the behaviour it describes.

| Phase | Content | Lean behaviour | Needs a person |
|---|---|---|---|
| 1. Neutral names | option A of §5.1; `model:` comments; plane `MODEL`; `oracles.model`; "model role" in the scripts' texts (`LEAN_ROLES` becomes `MODEL_ROLES`) | unchanged; names only | decisions D1, D2 |
| 2. The option and the model's records | `--model-language`; the manifest key; the README sentence; the linter's Rocq readers (§3.3), digest and build products (§3.2), `--audit`, `--state`, `toe.json` (§6.2), C-C10 (§6.3); `bin/cc-model-check.sh`; the Rocq skeleton and its canaries (§7.3). After it, `/cc --from=evaluate` works on an adopted Rocq model | unchanged | D3, D5, D7 |
| 3. The sessions | the launcher (§4.1), the shapes (§4.2), the prompts and reference (§4.6), the log (§4.7), `barrier.md`; tests with stand-ins | unchanged | D4 |
| 4. Captures | Rocq model sessions captured in a workshop, neutralised, with T17 and T22 expectations (§7.4); the lists of §3.2 and §4.1 corrected from them | none | **a live session: the maintainer** |
| 5. Enforcement and evaluation texts | `references/model-rocq.md`, the kinds' Rocq fragments, `phi-canary.py`, the edits of §6.1 | unchanged | — |
| 6. A first campaign | a small TOE, watched, then one that has a Lean model to compare with (Pouch, or AppArmor: `examples/cc/apparmor/`); then `docs/`, `CHANGELOG.md`, the release | none | a campaign, hours of a paid session |
| 7. Later, each under its own specification | an MCP backend for the sessions (§4.5); the WP to Rocq experiment (§5.5); Rust | — | — |

Until phase 4 is merged, a Rocq project is marked experimental in the
generator's output, beyond the driver's own notice (`auto-wp.py:151-156`):
its sessions have not been captured.

### 7.2 The linter and the launcher, item by item

`templates/common/tools/bin/cc-lint.sh`:

| Mode or rule | Change | Phase |
|---|---|---|
| header and usage text | "model role"; `model-acsl-monitoring` | 1 |
| `PLANES`, C-C5, the matrix planes (`:1412`, `:1825`, `:2129-2131`) | `LEAN` becomes `MODEL` | 1 |
| `TOE_TYPES`, the oracle planes (`:1432-1438`, `:1497`) | `oracles.model`; then `model_language`, `model_tool_identity` | 1, 2 |
| C-C0, `profile_problems` | the checks of §6.2 | 2 |
| C-C10 (`:1866-1876`) | the second half of §6.3 | 2 |
| C-C14 (`:1966-1971`) | the addressee `model-acsl-monitoring` | 1 |
| C-V1 (`:2351-2356`) | `declares` by language; the prefix check for Rocq | 2 |
| C-V6 (`:2408-2420`) | `model_declarations` by language | 2 |
| C-V0, C-V2 to C-V5, C-V7, C-V8 | none | — |
| C-O0 to C-O5, C-B0 to C-B7 | none | — |
| `dir_listing` (`:111-116`) | build products of §3.2 not counted | 2 |
| `--audit` (`:883-906`) | the Rocq import reader; `changed-modules: ALL` when a `Require` is not read | 2 |
| `--state` | prints `model-language:` | 2 |
| `--barrier-log` | `--model-language`; `shell_shape` by language (`:2788-2807`); the `model-language:` line; no `--mcp` for Rocq; build products not copied out (`:3758-3762`) | 3 |
| `--rollup`, `--sources`, `--delta` | none | — |
| the language of the model | read from `config/auto-wp.json`, as `project_language` reads `language` (`:1449-1457`) | 2 |

`templates/common/tools/bin/cc-actor.sh`:

| Item | Change | Phase |
|---|---|---|
| `LEAN_ROLES` (`:137`) | `MODEL_ROLES` | 1 |
| `SHELL_EXACT`, `SHELL_PREFIXES` (`:150-153`) | a set per language | 3 |
| `LAKE_DIRS`, the stage's own files (`:186-188`, `:374-379`) | the build products of §3.2 for Rocq | 3 |
| `LEAN_PROGRAMS` (`:222`, `:764`) | `ROCQ_PROGRAMS` for Rocq | 3 |
| `sha_dir`, `copy_tree` (`:245-257`, `:524-532`) | build products skipped | 2 |
| `program_files` (`:657-701`) | the opam switch as a root; links among the ancestors | 3 |
| `sandbox` probe (`:829-835`) | the compile probe of §4.1 | 3 |
| `session_env` (`:841-857`) | no `ELAN_HOME` for Rocq; the never-passed list as a comment and a test | 3 |
| `USER_FILES` (`:167-176`) | Rocq's start-up files, from a probe | 3 or 4 |
| staging the skill (`:1062-1067`) | the `rocq` skill for Rocq | 3 |
| `.mcp.json`, `--allowedTools`, `opencode.json` (`:1068-1081`, `:1140-1147`) | no server and no `mcp__` entry for Rocq | 3 |
| prompt and references (`:1060-1061`, `:1086`) | the `-rocq` files; `no-rocq-prompt` | 3 |
| launch record | `model-language:`, `model-tool:` | 3 |
| `collect` (`:1316-1321`) | passes `--model-language`; no `--mcp` | 3 |
| `start` | `model-language-mismatch` (§2.4, invariant 8) | 3 |

New file: `templates/common/tools/bin/cc-model-check.sh` (§3.5, §6.3). The
counts of `cc-driver-impl.md` §10.4 change: one more common script, one more
script of the driver, two more prompt files; the number of skills does not
change under option A.

Other files, by phase: `auto-wp.py` (2); `templates/c/commands/cc.md` and
`templates/c/skills/time-loop/references/cc-cycle.md` (1, then 3 for the
gate of phase 2 and the preconditions table, `cc.md:155`, `:162`,
`:300-301`); `cleanroom-sl/SKILL.md:92-93` and `barrier.md` (3).

### 7.3 The skeleton and its canaries

The skeleton keeps its Lean tree. A Rocq twin of the model and of what
names it is added beside it, selected by the tests through a manifest whose
`model_language` is `rocq`:

- `toy-analysis-formal-rocq/`: `_RocqProject` (`-Q theories ToyModel`),
  `theories/Checksum.v`, `README.md`, `IDEALIZATIONS.md`, `AUDIT.md`;
- a catalogue whose cells read `ToyModel.Checksum.accept_sound` and
  `theories/Checksum.v`;
- a `toe.json` with the keys of §6.2;
- `repro/model-identity.txt`.

The file, the Rocq form of `Toy.lean`. It was written without a toolchain;
phase 2 compiles it:

```coq
From Stdlib Require Import Arith Bool List NArith.

(* the abstract checksum (idealization I1) *)
Parameter crcOracle : list N -> N.

Definition crcSpec (bs : list N) : N := crcOracle bs.

Definition accept (bs : list N) (want : N) : bool :=
  (length bs <=? 64) && (crcSpec bs =? want)%N.

Theorem accept_sound (bs : list N) (want : N) :
  accept bs want = true -> length bs <= 64.
Proof.
  unfold accept. intros H.
  apply andb_true_iff in H. destruct H as [H _].
  now apply Nat.leb_le in H.
Qed.
```

As for Lean, no Rocq build is run on the skeleton by the level-1 tests
(`CANARIES.md:9`).

*Note, 2026-12-15 (implementation).* The toy compiles on 9.2 as written; the
twin adds the non-vacuity theorem of I1, `crcOracle_inhabited : inhabited
(list N -> N)`, and names `crcOracle` in a code span of the home line. The
twin lives in `skeleton/rocq/`, laid over a copy of the skeleton whose Lean
model is removed (with `config/auto-wp.json`, the ledger row, record and
re-run of ADV_SPM.1, and the logs and audit body whose digests follow the
model), not in `toy-analysis-formal-rocq/` beside it: the records that name
the model keep their paths. The C-V1 canary "`theorem` cell set to
`Other.Checksum.accept_sound`" also fails C-V6 (the name no longer matches
the README's), so the canary sets the cell to `Checksum.accept_sound`,
which C-V6 still reads as the graded name and the prefix check refuses. The
C-V6 canary "`accept_sound` stated with `Definition` while graded `[thm]`"
needed a check Lean does not have: for a Rocq model, a name graded `[thm]`
that the model declares only otherwise fails C-V6. `model_tool_identity`
and `model_language` are optional keys of `toe.json` (absent: `lean`,
`null`), so a profile written before keeps its type check. The C-C0 check
"for `lean` the reverse" is: a Lean model holds no `_RocqProject` (the
skeleton's Lean model has no Lake file, so a Lake file is not required).

New rows of `CANARIES.md`:

| Rule | Edit that must fail |
|---|---|
| C-V1 | the declaration of `accept_sound` put inside a `(* *)` comment; the same inside a comment that holds a string with `*)`; the `theorem` cell set to `Other.Checksum.accept_sound` |
| C-V6 | the row of `crcOracle`, graded `[assumed]`, removed; `accept_sound` stated with `Definition` while graded `[thm]` |
| C-C0 | `model_language` set to `lean` on the Rocq tree; `oracles.model` emptied; `model_tool_identity` set to `null` |
| C-C10 | `repro/model-identity.txt` with two lines; a line that differs from `toe.json` |
| C-C5 | a row set to the former plane name `LEAN` (phase 1, on the Lean tree too) |
| attested copy | one byte appended to `theories/Checksum.v` (C-C0); a `Checksum.vo` added beside it (stays green: a build product); a `stray.vo` added with no source (C-C0: the digest differs) |

New fixture transcripts under `calls/`, each with `--model-language rocq
--sandbox yes`: `rocq compile -Q model/theories ToyModel
model/theories/Checksum.v` (`HELD`); `coqc model/theories/Checksum.v`
(`NOT-HELD`, `tool Bash:coqc`); `lake -d model build` (`NOT-HELD`, `tool
Bash:lake`); a `lean-lsp` call (`NOT-HELD`, `mcp lean-lsp`).

*Note, 2026-12-15 (second independent check).* A C-V1 canary of the string
analogue of the comment canary: the declaration of `accept_sound` inside a
string literal (`Definition hidden := "` … `Qed."%string.`).

*Note, 2026-12-15 (independent check).* The transcripts were not added in
phase 2; they are now: `rocq-compile.jsonl` and `coqc.jsonl`, and the
existing `lake-build.jsonl` and `lean-lsp.jsonl` run again with
`--model-language rocq` (the `lean-lsp` call also with `--mcp lean-lsp`,
still `NOT-HELD`), and `rocq-compile.jsonl` without it (`NOT-HELD`, `tool
Bash:rocq`). `calls/README.md`, `CANARIES.md` and
`test_T17_fixture_transcripts` list them.

### 7.4 Tests

Level 1, on a fresh clone, with no Rocq toolchain
(`.kb/level1-tests.md` §1, §2):

| Test | What |
|---|---|
| `TestCcDriver` | the option, its usage errors, the manifest key, the output line (absent for `lean`), the README sentences |
| T14 | the three new reference files exist; each prompt has `{{STAGE}}` and no other placeholder; the shared paragraphs of the Lean and Rocq twins are equal; the prompts list exactly the shapes of §4.2 (as `tests/test_templates.py:906-942` does for Lean) |
| T17, shapes | two tables, accepted and refused, for the Rocq shapes: every row of the "not allowed" table of §4.2, a `-Q` of `/etc`, a path with `..`, a second `-Q`, a Lean shape in a Rocq session and the reverse |
| T17, readers | `rocq_code` on nested comments and strings; declarations by keyword; the `Require` reader and its `ALL` fallback; build products in and out of the digest |
| T17, skeleton | the canaries of §7.3 |
| T18 | the second half of C-C10 |
| T22, launcher | with a stand-in `rocq` first on `PATH`, as for `bwrap` (`.kb/cc-corpus.md:221-228`): the sandbox command line (the switch bound, the link recreated, no forbidden variable), the staged files, `no-rocq-prompt`, `model-language-mismatch`, the launch record lines, the stage comparison with build products |
| a new class for `cc-model-check.sh` | each step of §3.5 against a stand-in `rocq` that prints fixed outputs: closed, an allowed axiom, a forbidden axiom, an unknown output, a failing build |

With a real toolchain, asked for by name and skipped without it
(`.kb/level1-tests.md` §2): `CC_TEST_ROCQ` or `rocq` on `PATH`.

- `cc-model-check.sh` on the Rocq skeleton model: `MODEL-CHECK PASS`.
- The two build-time tests of §4.3.
- `test_T22_sandbox_real` for a Rocq role: the compile probe passes in a
  real sandbox.

`CC_TEST_ROCQ` joins the variables of the hostile-environment run
(`.kb/level1-tests.md` §3). `cc-model-check.sh` joins `CC_SCRIPTS` of the
Makefile (`Makefile:30-33`), so `make lint` checks it
(`.kb/level1-tests.md` §4).

Level 2: one more step in `tests/c/install-test.sh`, beside C2.8
(`.kb/cc-corpus.md:234-236`): in the container, `bin/cc-actor.sh sandbox
model-author` on a Rocq project answers yes, and `bin/cc-model-check.sh`
passes on the skeleton model.

**Captured sessions (phase 4, a maintainer action).** The Lean captures were
made by a person in a workshop on 2026-12-09
(`tests/fixtures/cc-actor-workshop/README.md:1-11`). The same is needed for
Rocq, and no test or agent starts a harness session
(`.kb/cc-corpus.md:372-374`). To capture, in a workshop, in the sandbox:

| Capture | Settles |
|---|---|
| a `model-author` session that writes and compiles a small Rocq model | the events of a `rocq compile` call; the build products written; whether the session uses `Show.` and scratch files as the prompt says |
| the same with one file that takes more than 30 s | `tool_progress` for a `rocq compile` call (`.kb/cc-corpus.md:326-333`) |
| a probe session told to run `coqc`, `make` and `ls` | what `dontAsk` refuses and what it runs |
| a `model-auditor` session | still open for Lean too (`.kb/cc-corpus.md:371-372`) |
| the launch records of the above | the `sandbox-ro:` line with the switch; the start-up files |

They go to a new directory, `tests/fixtures/cc-actor-workshop-rocq/`, with
its README table. The existing fixtures are not modified. Every capture is
neutralised and has a T17 expectation before it is committed
(`.kb/cc-corpus.md` §6).

*Note, 2026-12-15 (phase 4 prepared, not done).* The directory exists with
its README: the table of what each capture settles, the procedure a
maintainer follows (generate, launch, log in, lay the Rocq twin of the
skeleton as the campaign, start, wait, collect, neutralise, add the
expectations, correct the lists), the neutral form, and the probe prompt
`stage/prompt-probe-rocq.md` (`rocq --version`, `coqc --version`, `make`,
`ls -la`, a compile of more than 30 s, the same with `2>&1 | tail`). The
tests that replay the captures, `test_T17_rocq_workshop_captures` and
`test_T22_rocq_workshop_sessions_replayed`, run with an empty table and
skip, with the reason, until a transcript is there; a transcript without an
expectation fails them. Until then the generator's output says the Rocq
model is experimental (§7.1).

### 7.5 Documents

| Document | Change | Phase |
|---|---|---|
| `design/cc-driver-impl.md` | §2 and §3 (the option, the manifest); §5.2 (the Rocq model, its gates); §5.3 (the neutral names); §5.6 (the model identity); §9.2, §9.5 (rules); §10.2 to §10.4 (files, counts); §12 (tests); §13, §14, §17; Appendices A, B, D, E, I. This document is then reduced to a pointer, or kept as the record of the decisions | each |
| `design/tests.md` | T14 to T22 additions; the new level-2 step | 2, 3 |
| `design/cc-on-rust.md` | `lean-creusot-sl` becomes `model-creusot-sl` (`:121-126`); §3.3 says the model language is independent | 1 |
| `design/rocq-mcp.md` | a pointer: the `cc` sessions do not use the server (§4.5) | 3 |
| `.kb/cc-corpus.md` | Concepts: the Rocq shapes, the build products, the sandbox of a Rocq role, what the Rocq captures settled | 3, 4 |
| `docs/usage.md:188-224`, `docs/limitations.md:28-55`, `docs/layout.md:42` | the option; "model session"; the limits that are Lean's only and those that are Rocq's only | 2, 6 |
| `templates/c/README.md` | the `CC_NOTE` sentence | 2 |
| `CHANGELOG.md` | under *Unreleased*: Added `--model-language`; Changed the neutral names | 1, 2 |
| `SECURITY.md`, *Known residual risks* (`:75`) | the build-time residual per language, once tested | 3 |

## 8. Risks, decisions, open questions

### 8.1 Risks

| Risk | Consequence | Answer |
|---|---|---|
| An agent cannot write a large model with file-level feedback | sessions run out of time or context; models are small or mostly `[def]` | phase 6 on a small TOE first; measure the share of `[thm]`; the MCP backend is phase 7 |
| Models habitually type `coqc`, `make`, `2>&1` | refused commands; a session that takes a refusal for a closed shell (`.kb/cc-corpus.md:350-352`) | the prompt's refusal paragraph; the probe capture of phase 4; widen only by an exact shape with its T17 rows |
| A `Require` form the reader does not know | `changed-modules: ALL`: every catalogue row reopened at each model change | the two exact forms of §3.1, checked by `cc-model-check.sh` before promotion |
| A build product crosses a boundary | a statement proved by a file that is not its source's product | §3.2; the gate builds from sources in an empty copy; `rocqchk` |
| The sandbox cannot run Rocq (compiled-in paths, missing variable) | `sandbox: no`, cap `R-SANDBOX` on every Rocq model | the compile probe; the level-2 step; the real-sandbox test |
| The wide rename of phase 1 breaks something Lean | a regression with no Rocq benefit yet | one pull request with no behaviour change; the canaries for the former names; decision D2 can avoid it |
| Two `coqc` on `PATH` in a workshop | the wrong version compiles the model | only `rocq …` shapes; the identity line; the coordinator's script calls `rocq` |
| Rocq text read as Lean by habit in Gate Φ | a wrong `CHECKED` | the checklist of §5.2; the canary cases in Rocq |
| Overclaiming the shared prover | a report says more than was proved | the last sentence of §5.5 is a rule of the report format |

### 8.2 Decisions for the maintainer

| Id | Decision | Options | Consequence |
|---|---|---|---|
| D1 | Do this at all, and when | now; after the Pouch campaign ends; not | the Rust plan waits for Pouch for the same reason (`cc-on-rust.md:34-37`). Phase 1 alone has value for Rust |
| D2 | The shape of the enforcement skills (§5.1) | A neutral rename (specified); B keep the names; C a sibling pair | A: a wide rename once, one home per rule. B: smallest change, `lean` in the name of what enforces a Rocq model. C: duplicated formats |
| D3 | The build of a Rocq model (§3.1) | file by file with `rocq compile` (specified); `dune` | `dune` gives one build command and one product directory, and runs arbitrary rules, in the sandbox as `lakefile.lean` does today |
| D4 | The optional shapes (§4.2) | keep `rocq dep` and `rocqchk` (specified); drop one or both; also accept `coqc` as a second spelling | each shape is a prompt line, a prefix and T17 rows; without `rocqchk` the auditor has one axiom oracle, not two |
| D5 | The allowed axioms (§3.4) | none, logical axioms as idealizations with an `H3.<n>` decision (specified); a fixed set of four, as Lean has three; none at all, ever | the specified option reuses the decision mechanism and shows each axiom to the human; a fixed set is simpler for the author and weaker for the evaluator |
| D6 | The workshop's SDKs for a Rocq project (§2.3) | both `rocq` and `lean` (specified); `rocq` without `lean` | dropping `lean` makes the workshop definition depend on the option and saves the Lean SDK's install |
| D7 | The model identity rule (§6.3) | a second half of C-C10 (specified); a new rule C-C20; also for Lean | a new id changes the rule count; doing it for Lean changes Lean behaviour, against invariant 7 |
| D8 | The option's name and default (§2.1) | `--model-language`, default `lean` (specified); another name | — |
| D9 | The ANSSI and Inria requirements on Coq | read them and align §3 before phase 2; ignore | they may ask for more than §3.4 and §3.5 do; they are not in the corpus and are not imported |
| D10 | Whether a Rocq result may relax `R-SANDBOX` later | no (specified); yes after the tests of §4.3 | relaxing needs more than a test of the commands known today |

**Decided 2026-12-15** (by the maintainer, for the implementation):

| Id | Decision |
|---|---|
| D1 | now; decided 2026-12-15 |
| D2 | option A, the language-neutral rename (`model-acsl-sl`, `model-acsl-monitoring`, `// model: <name>`, plane `MODEL`, `oracles.model`), as phase 1 with no change of behaviour; decided 2026-12-15 |
| D3 | `rocq compile`, file by file; no `make`, no `dune`; decided 2026-12-15 |
| D4 | `rocq dep` and `rocqchk` kept; `coqc` refused; decided 2026-12-15 |
| D5 | no allowed axiom; a logical axiom only as a recorded idealization with its own decision `H3.<n>`; decided 2026-12-15 |
| D6 | both `rocq` and `lean` in the workshop of a Rocq project (the specified option); decided 2026-12-15 |
| D7 | the model's toolchain identity is the second half of C-C10; decided 2026-12-15 |
| D8 | `--model-language lean\|rocq`, default `lean`; decided 2026-12-15 |
| D9 | not decided: reading the ANSSI and Inria document is a maintainer action (§8.3) |
| D10 | `R-SANDBOX` is never relaxed for Rocq; decided 2026-12-15 |

*Note, 2026-12-15: D9, what the maintainer checks in the ANSSI and Inria
document.* The document (*Requirements on the Use of Coq in the Context of
Common Criteria Evaluations*, v1.1, 2021) was not read; it is not imported
into `cc-specs/`. Each point below names what the implementation does and
the section to change if the document asks for more:

1. **Allowed axioms.** Whether it admits a fixed set (classical logic, the
   extensionality axioms) or requires none; this implementation admits
   none but recorded idealizations, each with an `H3.<n>` decision (D5,
   §3.4, `cc-model-check.sh` `LOGICAL`).
2. **The independent checker.** Whether `coqchk`/`rocqchk` is mandatory,
   on which modules and with which options (`-o`, `-norec`, `-admit`);
   here `rocqchk -silent -o` on every module, the summary read on stderr
   (§3.5).
3. **Forbidden features.** `Admitted`, `admit`, `Unset Guard Checking`,
   `Unset Positivity Checking`, `Unset Universe Checking`,
   `#[bypass_check]`, `-type-in-type`, `-impredicative-set`,
   `native_compute`, `vm_compute`, `Declare ML Module`, plugins, extraction;
   here refused by the authoring rules and by the gate's positive reading of
   the outputs, `vm_compute` allowed (§3.4).
4. **Opaque and transparent proofs.** Whether `Defined` is restricted;
   here a `[thm]` must end with `Qed` (§3.3).
5. **Tool identity and reproducibility.** Which versions must be pinned
   and recorded (Rocq, OCaml, the standard library, the build of the
   checker), and whether a build from clean sources is required; here the
   identity line of C-C10's second half and a build in an empty copy (§3.5,
   §6.3).
6. **Libraries.** Whether third-party libraries are allowed and how they
   are trusted; here the standard library only (§1.2).
7. **The build.** Whether a `Makefile`/`dune` build is expected or
   forbidden; here `rocq compile` file by file (D3).
8. **What the evaluator re-runs and keeps.** The evidence of a re-run
   (logs, outputs of `Print Assumptions`, `.vo` digests); here the log of
   `bin/cc-model-check.sh` under `repro/` and the identity (§6.1, §6.2).
9. **The model's presentation.** Requirements on notations, coercions,
   implicit arguments, the correspondence to the functional specification
   (ADV_SPM.1, ADV_FSP.6); here the reading checklist of `model-rocq.md`
   and Gate Φ with `H5` (§5.2, §5.3).
10. **Statements versus proofs.** Whether the document distinguishes the
   trusted statements (definitions, theorem statements) from the untrusted
   proofs and asks for a review of the former; here the grades of the
   README, the idealizations and the auditor (§3.3).

A point the document requires and this list does not meet is a change of
§3 and of `bin/cc-model-check.sh`, with its own dated note.

### 8.3 Not established

Each item names what settles it.

| Item | Settled by |
|---|---|
| Whether Rocq 9.2 has a vernacular command that runs a process or opens a connection at compile time; what `Load`, `Add LoadPath`, `Declare ML Module`, `Redirect` do inside the sandbox | the two tests of §4.3; reading the 9.2 reference manual |
| The build products `rocq compile` writes on 9.2 | the first capture; a run of the SDK tests |
| Whether `rocq compile` starts with the launcher's empty environment and the recreated `/opt/rocq` link | the compile probe in a workshop |
| `-Q` on 9.2 (the SDK tests use `-R`) | one SDK test case |
| The exact text of `Print Assumptions` for an axiom with a long type, and for a declaration whose checks were bypassed | runs on the SDK; `cc-model-check.sh` accepts only what was seen |
| The output of `rocqchk -o` with several modules, and whether it lists an unused `Admitted` | a run on the SDK |
| Whether `Qed` refuses a proof that used `admit` on 9.2 | a negative case in `sdks/rocq/tests/cases/negative/` |
| Whether `Show.` prints the goal in batch compilation on 9.2 | a run; the first capture |
| The names 9.2 prints for the four logical axioms | a run |
| Rocq's start-up files under `HOME` | a probe, as for the harnesses (`.kb/cc-corpus.md:207-210`) |
| Whether one model source compiles under both Coq 8.20.1 and Rocq 9.2 | only matters for §5.5 |
| What `claude` with `dontAsk` does with `coqc` and `make` | the probe capture |
| The content of the ANSSI and Inria document | reading it (D9). Only its title, version and scope were confirmed |
| That the Rocq toy of §7.3 compiles | phase 2 |
| Any OpenCode model session, in either language | a capture |

*Note, 2026-12-15: the workshop of a generated project.* A project
generated with `--driver cc --model-language rocq --harness claude` was
launched unchanged (the SDKs `frama-c-sdk`, `rocq`, `lean`, the project's
packages) and checked there: `bin/cc-model-check.sh --identity` prints
`Rocq 9.2 (OCaml 4.14.2) rocq-stdlib 9.2.0`; `bin/cc-actor.sh sandbox`
answers `sandbox: yes` for `model-author` and `model-auditor` with
`/var/lib/workshop/sdk/rocq/opam/rocq` in `sandbox-ro:` (and not for the
screener); `bin/cc-model-check.sh` passes on the Rocq twin of the skeleton
laid as the campaign; and a launcher run with a stand-in harness (a
`model-auditor` whose script runs the three allowed `rocq compile` and
`rocqchk` shapes with the real toolchain inside the real sandbox) prints
`Print Assumptions` and the `rocqchk` summary, cannot read
`/project/toy/main.c`, leaves its build products beside the staged source
without a `stage-changed:` line, and is collected `HELD` with
`model-language: rocq` in its log and `model-tool:` in its launch record.
In that workshop `coqc` on `PATH` is the Rocq 9.2 compatibility binary of
the `rocq` SDK (its switch comes first on the login `PATH`); the Coq 8.20.1
of `frama-c-sdk` is not on `PATH` (Why3 finds it through its own
configuration). So "two `coqc`" of §1.4 is two installations, one of them on
`PATH`; refusing `coqc` (D4) still keeps one spelling per command.

*Note, 2026-12-15: what the implementation settled.* Runs on the `rocq`
SDK (Rocq 9.2.0, rocq-stdlib 9.2.0, OCaml 4.14.2) in a workshop with
bubblewrap 0.9.0; each is a dated note above.

| Item | Status |
|---|---|
| A vernacular command that runs a process or opens a connection | corrected by the independent check: `Extraction TestCompile` starts the OCaml compiler, `Declare ML Module` loads an OCaml library (from `OCAMLPATH`, never passed, one ran a process), `psatz` would start `csdp` (not installed); none opened a connection. `Load` reads a file; `Redirect`, `Print Universes` and extraction write one; `Add LoadPath`/`Add ML Path` are gone; the reference manual was not read. Each is confined by the sandbox or refused (§4.3) |
| Build products of `rocq compile` | settled: `X.vo`, `X.glob`, `.X.aux`; a failed compile leaves the last two (§3.2) |
| `rocq compile` in the launcher's empty environment with the recreated `/opt/rocq` link | settled: it works, in and out of the sandbox (§4.1) |
| `-Q` on 9.2 | settled: works (§3.1) |
| `Print Assumptions` for a long type and for a bypassed check | settled (§3.4) |
| `rocqchk -o` with several modules, an unused `Admitted` | settled: full names, the unused lemma listed, the summary on stderr (§3.5) |
| `Qed` after `admit` | settled: refused (§3.4) |
| `Show.` in a batch compile | settled: prints the goal on stdout (§3.4) |
| The names of the four logical axioms on 9.2 | settled (§3.4) |
| Rocq's start-up files under `HOME` | settled with `strace`: four rcfiles and `~/.local/share/coq`; `~/.coqrc` is loaded (§4.1) |
| One model source under both Coq 8.20.1 and Rocq 9.2 | not settled: only §5.5 needs it, and the workshop used had no `frama-c-sdk` |
| What `claude` with `dontAsk` does with `coqc` and `make` | not settled: the probe capture of phase 4, a maintainer action |
| The ANSSI and Inria document | not read: decision D9, a maintainer action |
| That the Rocq toy of §7.3 compiles | settled: it compiles, and `bin/cc-model-check.sh` passes on it (§7.3) |
| Any OpenCode model session | not settled: a capture |

## 9. References

- The driver: [`cc-driver-impl.md`](cc-driver-impl.md); the Rust plan:
  [`cc-on-rust.md`](cc-on-rust.md); the Rocq MCP server:
  [`rocq-mcp.md`](rocq-mcp.md).
- Rules: `.kb/cc-corpus.md`, `.kb/level1-tests.md`.
- The Rocq SDK: `sdks/rocq/sdkcraft.yaml`, `sdks/rocq/tests/README.md`,
  `sdks/rocq/tests/check.sh`; the skill: `templates/common/skills/rocq/`.
- WP and Coq: `templates/c/skills/frama-c/references/coq-escalation.md`,
  `coqwp-trust-root.md`.
- External, not read beyond its cover: ANSSI and Inria, *Requirements on the
  Use of Coq in the Context of Common Criteria Evaluations*, version 1.1,
  2021-12-09.
