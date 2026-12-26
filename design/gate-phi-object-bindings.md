# Gate Φ: binding a state of the model to a C object that ACSL cannot name

**Status: specification, written 2026-12-26, revised once (see the revision
history). Nothing is implemented.** Of the specifications of this series it
is the least settled: §3.1 asks for a reproducer whose result decides §3.4.
The maintainer must answer the questions of §7.

Read first: [`from-8-opened-triage.md`](from-8-opened-triage.md) (the source
**src**, how facts were checked),
[`preprocessed-overlay.md`](preprocessed-overlay.md),
[`step3-decisions.md`](step3-decisions.md) (`H10.<n>`, person-only kinds),
`templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md`
(*Members and the frame*), `templates/c/skills/framac-sl/SKILL.md` (the
cast and its barriers), `templates/c/skills/model-acsl-sl/SKILL.md`
(Lever 2, Gate Φ) and
`templates/c/skills/model-acsl-sl/references/obligation-kinds.md` (K2, the
ghost-fiat trap).


## Summary

- Some C objects have no name that a contract can use. The commonest is a
  `static` variable declared inside a function, often by a macro (a
  rate-limit state, a "warned once" flag, a cache).
- A function that writes such an object cannot state an honest `assigns`.
  The spec author, who is blind to the C body, cannot even know the object
  exists; it writes the model's state as a ghost variable. Nothing links
  the ghost to the object, so every frame goal of the function is false,
  and a ghost that the C "writes" by an inserted assignment would be the
  ghost-fiat trap.
- A campaign met this and asked its person for a ruling under Gate Φ: may
  the model's state be said to *be* that object (src §7)?
- This specification separates three questions. (1) **The fidelity
  ruling**, which is a person's: does the model's state mean that object?
  It gets a ledger, `bindings.tsv`, that Gate Φ reads and `H5` covers.
  (2) **The link**: does the ghost equal the object? That is a statement
  about the C. It is either a goal WP proves, or trust that a person
  accepts (a `tcb.tsv` row of a person-only kind), or the row stays `OPEN`.
  (3) **The mechanism**, which is Frama-C's: whether and how a contract can
  name the object at all. With Frama-C 34.0 a function contract cannot
  (§1.2), so today every link is unproved. The reproducer of §3.1 comes
  first.


## 1. The problem

### 1.1 The shape

Invented:

```c
#define log_limited(fmt, ...) do {                 \
	static struct ratelimit __rs = RL_INIT;    \
	if (rl_allow(&__rs))                       \
		log_write(fmt, ##__VA_ARGS__);     \
} while (0)

int decode(struct tab *t, const struct hdr *h)
{
	for (unsigned i = 0; i < h->n; i++) {
		if (h->v[i] > LIMIT)
			log_limited("entry %u too large", i);
		t->cell[i] = h->v[i];
	}
	return 0;
}
```

`decode` writes `t->cell[…]`, and, through `rl_allow`, the rate-limit
state. The model may have that state ("the log's rate limiter") as part of
a system, or may not have it at all.

### 1.2 What Frama-C 34.0 does with the object (read from the source)

All paths are relative to the Frama-C 34.0 tree.

- **The lifted name.** A `static` local becomes a global whose name is the
  function's name, `_`, and the declared name: here `decode___rs`
  (`src/kernel/internals/typing/cabs2cil.ml:8794-8811`). If that name is
  taken, `newAlphaName` adds a suffix `_<digits>`
  (`src/kernel/internals/typing/alpha.ml`, `make_suffix`), so a second
  expansion of the macro in `decode` gives a second object with another
  suffix. The name is Frama-C's, not a C identifier of the program, and it
  is ambiguous on its own: `decode___rs` is `decode` and `__rs`, or
  `decode_` and `_rs`.
- **The attribute.** The variable gets the attribute `fc_local_static`
  (`cabs2cil.ml:8812`). It is registered with `~print:false`
  (`src/kernel/services/ast_queries/ast_attributes.ml:238-248`): `frama-c
  -print` does not show it. In the print the object is a file-scope
  `static` declaration with the lifted name.
- **Where the name is known.** The variable is entered in the typing
  environment under its *declared* name, as a local entry that goes out of
  scope with its block (`cabs2cil.ml:8821`, `addLocalToEnv ghost n`). It is
  never entered under the lifted name. ACSL names are looked up in that
  environment (`cabs2cil.ml:3496-3513`, `find_var`).
- **When a function contract is typed.** The contract of a definition is
  typed before the body (`cabs2cil.ml:9393-9423`, then "Now do the BODY" at
  `:9427`). At that point the static local does not exist yet.

So, without running anything:

- a function contract cannot name the object, neither by `__rs` nor by
  `decode___rs`, whether it is written in the source or inserted in the
  preprocessed file before the function. The name does not resolve
  (`unbound logic variable`, `src/kernel/services/ast_queries/logic_typing.ml:2754`);
  this is an `annot-error`, whose default status is abort
  (`src/kernel/services/plugin_entry_points/kernel_log.ml:222-223`): the
  run stops at parsing;
- an annotation inside the block that declares the object, after the
  declaration, resolves `__rs` (not `decode___rs`), and only there. In the
  shape of §1.1 that block is the macro's, so such an annotation is always
  an insertion of `preprocessed-overlay.md`;
- no annotation of another function can name the object.

**Not established here:** the exact frame goal WP produces for the hidden
write, and what WP does with a frame written through a ghost pointer. That
needs a run (§3.1).

### 1.3 What auto-wp has today

- The frame files of a system list what the ghost state mirrors as `field
  <struct>.<member>` lines (`overlay-ledgers.md`, the footprint). An object
  that is no struct field has no line. The footprint has `ghost` lines and
  `field` lines with no association between them; the linter only groups
  the lines by their first word
  (`templates/common/tools/bin/cc-lint.sh:4320-4329`), and C-V9(3) fails a
  footprint with no `field` line (`:4326`).
- The spec author "sees prototypes, the catalogue rows and the statements
  of the model" (`model-acsl-sl/SKILL.md`, Lever 1). It cannot name a
  local `static`. It can write a ghost variable for the model's state.
- In the cast, only the annotator sees the C body
  (`framac-sl/SKILL.md:93`); its forbidden move is to weaken a contract or
  an `assigns`. The verifier never sees the body (`:94`, and the barrier
  "Verifier ⊥ body + diff", `:118`).
- K2 makes a ghost honest only when an `ensures` relates it to the real
  state, so that WP checks the mirror (`obligation-kinds.md`, the K2
  fragment). A ghost update the C does not force is the ghost-fiat trap,
  and Gate Φ rejects it. A ghost that stands for an object no contract can
  read has no such `ensures`.
- Gate Φ's human half is decision `H5`, one decision for the whole
  overlay, bound to a commit (`decisions.md`). Its default is not blocking:
  residual `R-PHI`. There is no place to record a single correspondence
  between a model state and a C object.


## 2. Terms

- **Unnameable object.** A `static` local of a function in scope: a C
  object that no ACSL function contract can refer to (§1.2). A file-scope
  `static` of another unit is not covered here (§5).
- **Binding.** The statement that a state of the model, or the ghost
  variable that transcribes it, *is* a given C object.
- **Link.** The statement that the ghost variable of a binding equals the
  object at the entry and at the exit of every function that reads or
  writes either. It is a statement about the C.
- **Unmodelled write.** A write to an object for which the model has no
  state.


## 3. The change

### 3.1 First: a reproducer

Deliverable, before the rest: the function of §1.1 reduced to twenty
lines, on the SDK, with for each attempt the result of `frama-c -print`
and of WP. The SDK builds the patched Frama-C; no patch of the set touches
the typing of static locals (`templates/c/tools/frama-c-patches/`), so the
results are those of 34.0 for this construct.

1. A function contract in the source with `assigns decode___rs;`.
   Expected (§1.2): the run aborts at parsing, `unbound logic variable
   decode___rs`.
2. The same contract inserted in the preprocessed file before the function.
   Expected: the same abort, for the same reason. Also with `__rs`: the
   same abort.
3. A statement contract (`assigns __rs;`) on the `if` of the macro's
   block, and an assertion after the declaration that names `__rs`, both
   inserted in the preprocessed file. Expected: both resolve; the print
   shows them with `decode___rs`; the statement contract's own goals are
   provable; the function's frame goal still fails, because the function
   contract does not name the object.
4. The function with no mention of the object and `assigns t->cell[0 ..
   h->n - 1];`. Expected: the run is clean and the function's `assigns`
   goal is unproved. Recorded: the goal's name and the location WP prints
   for the hidden write.
5. A global ghost pointer `g_p`, set to `&__rs` inside the block, and
   `assigns t->cell[0 .. h->n - 1], *g_p, g_p;`. A contract is read in the
   pre-state, where `g_p` does not yet hold the address: `*g_p` denotes
   whatever `g_p` pointed to on entry. This frame would be honest only
   under a precondition `g_p == &<the object>`, which no contract can write
   (§1.2). Expected: the frame goal is unproved, or it is proved without
   being about the object. Either result shows that a ghost pointer is no
   mechanism; a green result is the canary case of §3.3.
6. A caller `parse` of `decode`, in the same unit, with an honest `assigns`
   of what it writes, and `decode`'s contract as in attempt 4. Expected:
   `parse`'s frame is proved against `decode`'s contract, which omits the
   object; the omission is `decode`'s, and it moves to every caller as soon
   as `decode`'s contract names the object (§3.4, M2).
7. Two expansions of the macro in `decode`. Expected: the print declares
   two file-scope objects, `decode___rs` and a suffixed one, in source
   order, before the definition of `decode`.

The reproducer goes to `sdks/frama-c-sdk/tests/cases/` (§6, test 6). Its
result selects one of the mechanisms of §3.4.

### 3.2 The binding ledger

`PREFIX-acsl/frame/bindings.tsv`, one row per binding:

```
id	model	ghost	c_object	lifted	unit	via	link	evidence
```

| Column | Content |
|---|---|
| `id` | `B<n>`, unique |
| `model` | the qualified name of the state in the model (a field of a system's state), or `-` for an unmodelled write |
| `ghost` | the ghost variable that transcribes it in the spec, or `-` |
| `c_object` | `<function>:<name>`, or `<function>:<name>:<k>` when the function declares more than one `static` local of that name; `<k>` is the rank, from 1, of the declaration in the function's source |
| `lifted` | the name in the print of the unit (`decode___rs`). Unique in its unit: the key of the row there |
| `unit` | the unit, relative to `DIR/` |
| `via` | the macro that declares the object, or `-` |
| `link` | `-` when `ghost` is `-`, and only then (an unmodelled write has no ghost, so no link). Otherwise `open`, `tcb <id>` (a row of `tcb.tsv` of kind `binding`), or `proved <log>[,<log>…]` (the recipe logs, relative to `DIR/`, one per unit concerned, whose goals relate the ghost to the object at entry and exit) |
| `evidence` | the print of the unit, `<log>.print.c` beside its recipe log, written by the banked run (`cc-insert.sh run`, `preprocessed-overlay.md`); the recipe-log convention is in `overlay-ledgers.md` |

**Who writes it, and how the fact reaches the contract.**

- The annotator, the one actor who sees the body, finds the object (the
  frame goal of attempt 4 names it). It writes the columns about the C:
  `c_object`, `lifted`, `unit`, `via`, `evidence`, with `model` and
  `ghost` set to `-` and `link` to `-`. It does not touch the contract.
- It raises a gap document to the coordinator: "`<function>` writes
  `B<n>`, which its `assigns` does not name". The coordinator passes the
  row, and only the row, to the spec author.
- The spec author fills `model` and `ghost`: which state of the model, if
  any, the object is. When it fills `ghost`, it sets `link` to `open`. It is the spec author who widens the `assigns`, when
  a mechanism of §3.4 makes that possible. The annotator never does: that
  would be its forbidden move.

This passes one fact about the body through the barrier: that a function
writes an object of a given type, declared by a given macro. It is
acceptable because the fact is about the frame, which the contract must
state anyway; it says nothing of the behaviour the spec author transcribes
from the model; the same fact already reaches the coordinator in the gate
output (the failing frame goal names the object); and the ledger row is
exactly what crossed, so the crossing is on the record. The coordinator
refuses a gap document that carries more than the row.

**What WP checks and what it does not.** A binding has three parts, and
each is checked by someone:

| Part | Checked by |
|---|---|
| the object exists, with that name, in that unit | the linter, on the print (C-V20) |
| the link: the ghost equals the object | WP when `link` is `proved`; a person, through `H10.<n>`, when it is `tcb <id>`; nobody when it is `open`, and then no row that relies on it is `PROVEN` or `CONFORMS` |
| the model's state means that object | the fidelity auditor, then a person (`H5`) |

A ghost assignment inside the block that copies the object after each
write is forced by the write, in the sense of K2, but it is not a link: it
says nothing of the ghost and the object at the function's entry. A link
is `proved` only when WP proves, for every function that reads or writes
the ghost or the object, that they are equal at entry and at exit. With
Frama-C 34.0 nothing at the level of a function contract can name the
object (§1.2), so today every link is `open` or `tcb`.

A `tcb` row of kind `binding` says: "the ghost `<ghost>` equals
`<lifted>` of `<unit>` at the entry and the exit of every function of the
scope, and no function writes the object except `<function>` and the
functions that receive its address". It is person-only: it exists only
under an accepted `H10.<n>` of class `trust` (`step3-decisions.md`,
C-V12). The kind is added there.

**An accepted `binding` row closes nothing on its own.** Under M3, that is
with Frama-C 34.0 today, the function's own `assigns` goal stays unproved
(§3.1, attempt 4): its verdict is not `VERIFIED`, and C-V4 keeps the
catalogue row from `PROVEN` whatever the link is. So the loop puts an
`H10.<n>` for a `binding` row to its person only when the frame goals of
the functions in the sheet's `Blocks` can be proved under a chosen
mechanism of §3.4; before that the proposal could move nothing.

### 3.3 The rules

**Rule C-V20 (`bin/cc-lint.sh --overlay`, FAIL with `--frame`, WARN
otherwise, as C-V9).** It reads `PREFIX-acsl/frame/bindings.tsv`; with no
such file and no footprint line that names a binding, it prints nothing.

1. **The object.** For each row: the `evidence` file exists (otherwise one
   line, "the print of `<unit>` is missing", and the rest of the row is not
   checked); `lifted` matches `^<function>_<name>(_[0-9]+)?$` for the
   `<function>` and `<name>` of `c_object`; the print declares a
   file-scope variable of that name; and, when `c_object` has a rank `<k>`
   (or the print has more than one declaration that matches the pattern),
   `lifted` is the `<k>`-th such declaration in the order of the print
   (rank 1 when no rank is given). The source of the unit does not declare
   `lifted` itself (a name the C declares is a real global, not a lifted
   one). The attribute `fc_local_static` is not checked: the print does
   not show it (§1.2). `lifted` is unique in its unit.
2. **The ghost.** A `ghost` line of a footprint may end with `bound
   B<n>`: `ghost <ghost variable> bound B<n>`. Every such `B<n>` is a row of
   the ledger whose `ghost` cell is that variable; every row whose `ghost`
   is not `-` is named by exactly one such line. A ghost line without
   `bound` is read as today. The linter cannot tell a ghost that mirrors a
   `field` from a ghost that mirrors nothing: the footprint does not
   associate them. That stays the auditor's check (Gate Φ, *Members and the
   frame*, "the footprint lists every ghost and every mirrored field"),
   and the canary has a case for it (§4).
3. **C-V9(3).** A footprint with no `field` line passes C-V9(3) when it has
   at least one `bound` ghost line: the system is about the C through the
   ledger. Its frame row then carries the cap of rule 4.
4. **The rows that rely on a binding.** A catalogue row whose text names a
   `ghost` of the ledger, or the declared `<name>` of a `c_object` whose
   function is one of the row's functions, *relies on* that binding. It is
   `PROVEN` or `CONFORMS` only when, for each binding it relies on whose
   `ghost` is not `-`:
    - the binding's `link` is `tcb <id>` and the row's `tcb` cell names
      `<id>` (C-V12 checks the row of `tcb.tsv`), or `proved` with every
      log present; a `link` of `open` keeps the row `OPEN`;
    - its `phi` is `ACCEPTED`, not only `CHECKED`, under a `DECIDED` `H5`
      that is not stale. An `ACCEPTED` cell under a stale `H5` counts as
      not accepted here (today a stale `H5` only warns: rule C-C17).
   Until then the row stays `OPEN` with its proofs banked in
   `verdicts.tsv`.

   A binding whose `ghost` is `-` (an unmodelled write, §3.5) puts neither
   condition on the row: there is no link, and no meaning of a model state
   to judge. Such a row needs only what it needs today; the ledger row
   records the write, and the auditor checks that the model indeed has no
   state for it. The `link` cell of such a binding is `-`; C-V20 fails any
   other value there, and a `-` on a binding whose `ghost` is not `-`.

   **`proved` is refused for now.** With Frama-C 34.0 no link can be
   proved (§1.2), so until a mechanism of §3.4 is specified C-V20 fails a
   `link` cell of `proved` (one line per row). The specification of the
   mechanism removes that line and says which goals each log must hold.

**This makes `H5` blocking for these rows.** A row that must wait for a
person keeps the catalogue `OPEN`, so C-V5 fails and DONE waits for `H5`.
That is new: `H5` has a non-blocking default today (residual `R-PHI`).
Rows that rely on no binding are unchanged.

**Gate Φ.** The fidelity auditor is given the ledger with the model's
statement of each bound state and the macro's definition. It checks, per
row:

- the model's state and the object have the same lifetime and the same
  writers (one object per expansion for a `static` local; the model must
  not treat as one state what the C has per call site);
- the `link` cell is honest: a `proved` log holds goals that relate the
  ghost to the object at entry and exit of each function concerned, and
  is not a frame written through a ghost pointer read in the pre-state
  (§3.1, attempt 5); a `tcb` row says exactly the statement of §3.2;
- every ghost of the footprint without `bound` mirrors a `field` line.

A binding it cannot support is a finding, and the rows that rely on it
stay `OPEN`. The auditor reads the C facts of the ledger, not the body.

**Decision `H5`** covers the ledger. Its outcome `accepted <commit>` is
stale when, for some catalogue row with `phi` `ACCEPTED` that relies on a
binding, the ledger differs from that commit: `git diff --quiet <commit> --
PREFIX-acsl/frame/bindings.tsv` fails, or the commit does not hold the file
(`git cat-file -e <commit>:<path>` fails, the untracked case). This test
does not depend on `patches/`: the early return of `h5_stale` when the
overlay has no `patches/` directory (`cc-lint.sh:1837-1860`) does not
apply to it. Staleness is of `H5` as a whole, as it is for a patch: the
warning and the cap apply to every row. C-V20 fails only the rows that rely
on a binding. No new decision row is added.

### 3.4 The mechanism, by the reproducer's result

None is chosen here. Each must say how the object enters the `link` and
`frame` predicates of `frame/<system>.h`, what a `link` function of
another unit proves about it, and how the callers are handled. Until one is
chosen, a footprint has no line for the object itself; the `bound` ghost
line and the ledger are all there is, and every link is `open` or `tcb`.

- **M1. A contract can name the object** (attempt 3, 5 or 6 of §3.1 gives
  a provable, honest frame and a provable link). By §1.2 this is not
  expected with 34.0. If it holds, the overlay uses that form. It is a
  function contract, so it is a source patch, as every contract is; an
  insertion of `preprocessed-overlay.md` holds statement annotations only.
  An annotation inside a macro's block (§1.2) is the one part that can be
  an insertion.
- **M2. A small Frama-C patch lets a function contract name the function's
  own `static` locals**, by their declared name, in `assigns`, `\from`,
  `requires` and `ensures` (the frontend types such a clause once the body
  is known). This closes the function itself. It moves the problem to each
  caller: the caller's frame goal now includes the callee's object, which
  the caller cannot name, and so on up to the entry points. M2 must
  therefore also say one of:
    - **M2a, name it upward.** The same patch lets a contract of a later
      function of the unit name the object by its lifted name. Every
      caller in the unit names it, up to the entry points; a caller in
      another unit cannot (the object has internal linkage) and uses the
      exported prototype's contract without it, which is sound only if the
      object does not escape.
    - **M2b, hide it at the call.** WP leaves a callee's `static` locals
      out of the caller's frame goal when they do not escape. This is a
      change to WP and needs the same condition.

  "Does not escape" means: the object's address is passed only to
  functions that do not store it, directly or through their callees. It is
  checked by the linter and the auditor together: each function that
  receives the address is `VERIFIED` (the linter reads `verdicts.tsv`) and
  its contract shows that it stores the address nowhere (the auditor). The
  exact criterion is **provisional** and is made exact with M2: "its
  `assigns` names no location of pointer type and it returns no pointer"
  is not enough, since an address can be stored in an integer-typed
  location, in a struct with a pointer member, or by a callee of the
  receiving function. A function that fails the criterion makes M2
  unavailable for that object. M2 is a frontend change with no new axiom (M2b also touches WP);
  it follows the patch set's rules and gets an upstream draft.
- **M3. Neither.** The function's frame goals stay open, the obstacle is
  named, and the function is reported with the count of goals that depend
  on it. The binding row is kept: it says what the open goals are about.
  Its `link` is `open` or `tcb`.

### 3.5 An unmodelled write

When the model has no state for the object (`model` is `-`), there is
nothing to bind, and three exits exist today; this specification only
names them so that the loop does not invent a fourth:

- the write matters to a property: a gap document to `cleanroom-sl` (the
  model is missing a state); the model-change transaction decides;
- the write is of a configuration that can be excluded: a configuration
  requirement, by a person (`configuration-requirements.md`);
- neither: the function's frame is stated as it is, with the object in it
  (mechanism M1 or M2), and the ledger row with `model` `-` records that
  the C writes a state the model does not have. The ETR lists such rows:
  they are the code's side effects outside the model. Under M3 the frame
  goals stay open.

A ghost variable is never introduced for an unmodelled write.


## 4. Files touched

| File | Change |
|---|---|
| `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md` | `bindings.tsv`; the `bound` form of a `ghost` line; C-V9(3) with a `bound` ghost; C-V20; the Gate Φ paragraph; the DONE paragraph (a row that relies on a binding waits for `H5`, so DONE does) |
| `templates/c/skills/framac-sl/SKILL.md` | the annotator writes the C columns of a ledger row and raises the gap document; the one fact that crosses the barrier |
| `templates/c/skills/model-acsl-sl/SKILL.md`, `references/obligation-kinds.md` | K2: a state that is an unnameable object; a copy in the block is not a link; who writes which columns |
| `templates/common/skills/cc7-sl/references/decisions.md` | `H5` is stale when the ledger changes; `H5` blocks the rows that rely on a binding |
| `templates/common/tools/bin/cc-lint.sh` | C-V20; C-V9(3); the staleness of `H5` from the ledger, outside the `patches/` test |
| `templates/c/skills/model-acsl-monitoring/references/scripts/phi-canary.py` | two case classes: a `proved` link whose log proves a frame through a ghost pointer read in the pre-state (green under WP, not a link); a ghost without `bound` that mirrors no `field` |
| `sdks/frama-c-sdk/tests/cases/`, `sdks/frama-c-sdk/tests/run.sh`, its `README.md` | the reproducer of §3.1; the check kind `parse_aborts` (§6) |
| `templates/c/tools/frama-c-patches/`, `design/frama-c-upstream/` | only if M2 is chosen |

`step3-decisions.md` gains the kind `binding` (§3.2); see that file.


## 5. Out of scope

- The ruling for any real function.
- Objects reached through pointers that the model abstracts (that is the
  frame rule's `link` predicate, unchanged).
- A file-scope `static` of another unit, written through a helper. It can
  be named in its own unit; the problem is the caller's frame in another
  unit, which is the caller problem of M2 and gets its own specification
  once M2 is settled.
- Thread-local and per-CPU storage.
- A general ACSL extension for scoped names.
- The Lean or Rocq side: the model's statement does not change.


## 6. Tests and acceptance criteria

Each can fail.

Level 1, on fixtures:

1. A footprint with `ghost g bound B1` and no row `B1`: C-V20. A ledger
   row with `ghost` `g` and no `bound` line naming it: C-V20. Both present:
   none.
2. A ledger row whose `lifted` name is not declared in the print: C-V20.
   One whose `lifted` does not match `<function>_<name>(_[0-9]+)?`: C-V20.
   Two expansions with ranks swapped against the order of the print:
   C-V20. A row whose `evidence` file is missing: one C-V20 line, the
   print is missing.
3. A `PROVEN` row whose text names a bound ghost: with `link` `open`:
   C-V20; with `link` `tcb T1` and `T1` not in the row's `tcb` cell:
   C-V20; with `link` `proved` and its log present: C-V20 (refused for
   now); with `phi` `CHECKED`: C-V20; with `ACCEPTED` under a `DECIDED`
   `H5` and `link` `tcb T1` named in the row's `tcb` cell: none. After one byte of `bindings.tsv` changes
   (and, separately, with the ledger untracked at the commit), on an
   overlay with no `patches/` directory: `H5` is reported stale and the
   row fails C-V20 again. A row that relies on no binding, under the same
   stale `H5`: the C-C17 warning only. A `PROVEN` row whose only binding
   has `model`, `ghost` and `link` `-` (an unmodelled write), with `phi`
   `CHECKED` and no `tcb` id for it: none. The same ledger row with `link`
   `open`: C-V20; a row with a ghost and `link` `-`: C-V20.
4. A footprint with no `field` line and one `bound` ghost: C-V9(3) passes.
   With no `field` line and no `bound` ghost: C-V9(3) fails as today.
5. `phi-canary.py`: the two seeded cases of §4 are flagged; a clean
   control is not.
6. An overlay with no `bindings.tsv` and no `bound` line: no new line (an
   existing campaign is not broken).

Frama-C SDK (`sdks/frama-c-sdk/tests/run.sh`):

7. The reproducer of §3.1. Attempts 1 and 2 use a new check kind,
   `parse_aborts <check> <message regex> <frama-c arguments>`: it passes
   only if frama-c exits non-zero and prints a line matching the regex
   (here `unbound logic variable (decode___rs|__rs)`); a clean run is a
   FAIL. Attempts 3 to 6 use the existing kinds (`all_proved` for the
   statement contract of 3 and the caller of 6, `unproved` with the goal
   name for 4 and 5; a green 5 is recorded as the canary case, not as a
   pass). For `-print` (attempts 3 and 7) the check greps the print: a
   file-scope declaration of `decode___rs`, the assertion written with
   `decode___rs`, and for 7 two declarations in source order. This test is
   the deliverable that unblocks §3.4.
8. Under the chosen mechanism: the function of §1.1 with an honest frame
   and a proved link is proved; its caller in the same unit with an honest
   `assigns` is proved; a variant that also writes an unrelated global
   fails its frame goal; a caller that omits the object (M2a) fails its
   frame goal; the `\false` twin is unproved.


## 7. Open questions

- **Q1. Which mechanism?** After §3.1. If M2: is a frontend patch for
  naming a function's own `static` locals acceptable, M2a or M2b, and
  should the name be the declared one or Frama-C's lifted one?
- **Q2. One ruling, or `H5` as a whole?** src asked for a ruling on one
  binding, ahead of `H5`. Proposed: `H5` covers the ledger. The link can be
  ruled alone, ahead of `H5`, through an `H10.<n>` of class `trust` for its
  `binding` row. The fidelity of one binding has no early ruling here; the
  alternative is a row family of its own (`H5.<n>`, one per binding).
- **Q3. Must `phi` be `ACCEPTED`?** Requiring a person for every row that
  relies on a binding is strict, and it makes `H5` blocking for those rows
  (§3.3); `CHECKED` plus the canary case may be enough. Proposed:
  `ACCEPTED`, because the meaning of a binding is the one thing the
  mechanical half cannot read.
- **Q4. Per call site.** A macro that declares a `static` gives one object
  per expansion. A model with one "rate-limit state" bound to several
  objects is an idealization. Should the linter refuse a `model` cell that
  appears in two rows, or should that be an `H3.<n>` idealization?
- **Q5. Unmodelled writes in the ETR.** Where are they listed, and do they
  touch a verdict (for instance the completeness of the functional
  specification)?


## Revision history

- **Round 1 (2026-12-26).** The annotator, not the verifier, writes the C
  columns of a ledger row; the fact reaches the spec author through a gap
  document, and the crossing of the barrier is stated. The link of a ghost
  to its object is a column of its own (`open`, `tcb` of a new person-only
  kind `binding`, `proved`); a copy in the block is not a link; Gate Φ and
  the canary say the same. §1.2 states what the source settles (a function
  contract cannot name the object; the run aborts). C-V20 is exact: the
  pattern of a lifted name, the rank of an expansion, the print as
  `<log>.print.c`, the `bound` form of a `ghost` line, C-V9(3) with a bound
  ghost. The footprint's `object` line waits for a mechanism. M2 handles
  the callers (M2a, M2b) and says who checks that the object does not
  escape. The early `method` ruling is dropped. `H5` staleness from the
  ledger is exact and independent of `patches/`; `H5` becomes blocking for
  the rows that rely on a binding. The file-scope static of another unit
  moves to §5. The reproducer gains a caller and two expansions, expected
  results, and the `parse_aborts` check kind. §1.4 (what the campaign met)
  is removed: it said more of the campaign than the general shape.
- **Round 2 (2026-12-26).** An unmodelled write (`ghost` `-`) has `link`
  `-`, and a row that relies only on such a binding needs neither a link
  nor `phi` `ACCEPTED`; test 3 has the case. An accepted `binding` row
  closes nothing while the function's frame goal is unproved, so the loop
  does not propose it before a mechanism. C-V20 refuses `link` `proved`
  until a mechanism is specified; `proved` takes one log per unit. The
  escape criterion of M2 is marked provisional, with its known gaps.
- **Round 3 (2026-12-26).** The annotator writes `link` `-` with `ghost`
  `-`; the spec author sets `link` to `open` when it fills `ghost`.
- **Round 4 (2026-12-26).** M1 is a function contract, so a patch, not an
  insertion. The print `<log>.print.c` is written by the banked run
  (`cc-insert.sh run`), as the other specs of the series now say.
