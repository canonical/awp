# Obligation kinds: from a statement of the model to ACSL

| Kind | Model side | ACSL side |
|---|---|---|
| K1 | a clean functional property | an `axiomatic` mirroring the model's definition and `ensures \result == spec` |
| K2 | a state machine and its invariants | a ghost mirror of the state and step function (macsl); the invariants proved over reachable ghost states. A ghost update the C does not force proves nothing about the C (the ghost-fiat trap) |
| K3 | an abstract field the model assumes | an opaque stub contract, with a frame, on the external primitive that assumes the field; each assumed clause is a named row of `tcb.tsv` |
| K4 | a rejection or non-flow fact | `assigns` and frame clauses |
| K5 | a configuration fact | build-time: only the production configuration is verified; a K5 row is never about a runtime object (*K5* below) |
| K6 | an architectural fact, or a theorem about the model alone (a count, a non-vacuity theorem) | not a WP goal: the row is `OUT-OF-PLANE`, with a document as evidence |

Only a `[thm]` property can be `PROVEN`; a `[def]` is at most `CONFORMS`; an
`[assumed]` field is `ASSUMED`, never proved of the C.

The model side of each kind, in the model's language, is in
`references/model-lean.md` or `references/model-rocq.md`.

## The comment that names the symbol of the model

Every ACSL clause transcribed from the model is preceded, on the line just
before it, by a comment that holds `model: <qualified name>`, in one of
two forms: before an annotation block, a C comment

```c
/* model: <qualified name> */
```

and inside an annotation block (an `axiomatic`, a contract with several
clauses), an ACSL line comment `// model: <qualified name>`. For example
`/* model: Toy.accept_sound */`. The qualified name is the
`theorem` cell of the catalogue row. A clause that mirrors several symbols
has one comment per symbol. The fidelity auditor greps for
`model: <qualified name>` and fails Gate Φ for a transcribed clause without
it, and for a comment whose name does not resolve in the model.

The tag was `lean:` before 2026-12-15. An overlay written with it keeps it:
`phi-canary.py` reads both, and a new clause uses `model:`.

## The contract of a callee

The contract of a callee is read **as the unit sees it**: `frama-c -print`
of the unit, kept beside the recipe log, shows each contract after
preprocessing and merging. Each assumed clause is the transcription of the
call term of that callee's model contract and says nothing more. For an
`opaque` contract: no `ensures` and no `exits`. For `codes`: results only.
For a member whose result is `void` or `unbounded`: nothing about
`\result`.

A clause that cites a `tcb` row states nothing about the result or the
effect of a function of the scope.

A row that rests on a callee of the scope waits for it: it is `PROVEN` or
`CONFORMS` only once the contract row of every outline key its text names
is `CONFORMS`, or `TOOL-LIMIT` and named in its `tcb` cell (rule C-V11 of
`bin/cc-lint.sh --overlay`; `model-acsl-monitoring/references/overlay-ledgers.md`,
*Callees*).

## Inline assembly and builtins

(`design/compiler-level-trust.md`; the rules C-V14 and C-V15 of
`overlay-ledgers.md`, *Trust in the compiler*.)

- **The mode.** Every banked run passes `-no-asm-contracts` and
  `-kernel-warn-key=typing:implicit-function-declaration=error`. By default
  Frama-C writes a contract for every extended `asm` statement that has
  none, and WP proves the function under its `assigns`, which nobody
  reviewed (for a pointer input the range is unbounded and WP aborts:
  "Invalid infinite range"). Under `-no-asm-contracts` an `asm` statement
  with no written contract writes everything: WP assumes nothing, and a
  proof past it fails unless the statement is the one patch 0017 rewrites
  or has a written contract.
- **WP reads only the `assigns` of a statement contract on an `asm`
  statement.** An `ensures` there is dead text, a `requires` is never
  checked, and a statement contract before anything else is skipped. So a
  contract on an `asm` statement is `assigns <locations> \from
  <locations>;` only, in the default behaviour, directly before the
  statement (a patch line, or an insertion whose anchor holds the whole
  statement when a macro builds it), and cites a row of kind `compiler`
  whose `c` block is the statement (C-V14 checks it) and whose `acsl` block
  is the contract (C-V12 test (f) checks it: the whole citing block is the
  `acsl` block of the accepted sheet).
  A `"memory"` clobber asks the contract to name memory. A value fact is a
  separate `//@ admit …;` right after the statement, under its own row.
- **A function with no body.** Its contract, under a `stub` or `compiler`
  row, has explicit `assigns` (with its `\from`), `exits` and `terminates`
  clauses: otherwise Frama-C generates the missing ones (an
  `annot:missing-spec` warning, which fails C-V15 when the function is
  named in the text of a row) and WP uses them. The contract is a source
  patch on a declaration the sources already hold; the overlay declares no
  function. A builtin that no file of the sources declares has no row.
  A builtin Frama-C declares itself (`bin/cc-builtins.txt`, e.g.
  `__builtin_memcpy`) prints no warning on stock Frama-C; patch 0019
  prints it, and C-V15 fails a builtin of the row's print while the log
  says its clauses were generated, or while no file read declares it
  under a contract citing a `compiler` row. A generic `__sync_*` call is
  printed as its typed instance (`__sync_fetch_and_add_int32_t`): C-V15
  accepts no contract for it (a variadic prototype of the instance would
  be used, but the source calls another name), so the code must call a
  function with a contract, or a Frama-C patch gives it one.
- **Patch 0017.** An extended `asm` with every template empty, no `asm
  goto`, no clobber but `"cc"`, no statement contract, no `volatile` or
  bit-field operand, and either one output `"=r"` tied to one input `"0"`
  (copy) or one output `"+r"` and no input (keep), becomes the assignment
  `<output> = (To)<input>;`, or nothing, with the feedback message `empty
  assembly template: rewritten as an assignment` (or `as no operation`).
  Only for types whose C conversion keeps the bits: two integer types of
  the same kind, two pointers, a pointer and an unsigned integer of the
  size of a pointer (not `_Bool`); the output at most the size of a
  pointer. It needs no row. `launder(p) == p` is still not proved (WP
  gives `addr_of_int (int_of_addr p) = p` only for a statically allocated
  base); the frame is.
- **The rest: reproduce, propose, wait.** For any other `asm` statement or
  builtin a proof needs: reproduce what the proof needs on a minimal file,
  write the proposal of a `compiler` row (the statement form of
  `overlay-ledgers.md`, its source the compiler's or the processor's
  documentation), and leave the row waiting until a person accepts it. The
  loop never writes the row itself.

## A fresh allocation

(`design/wp-allocation-freshness.md`; rule C-V13 of `overlay-ledgers.md`,
*Fresh allocations*.) A function that allocates a block and fills it needs
the block to be disjoint from what its caller holds. WP 34.0 translates no
`\fresh`, `\allocable`, `\freeable` or `\dangling`, and an `allocates` or
`frees` clause on a callee makes every call "assigns everything". So the
trust is one row per allocator and a checked instance at each call site.

**The kind `allocator` is reserved.** Until SDK test 18 (the reproducer of
§3.1 of that specification) is in the SDK, C-V12 accepts no row of kind
`allocator`, whatever a person decides. Until then the functions that need
it stay `OPEN`; the loop writes the proposal (`design/step3-decisions.md`)
and leaves it waiting. What follows is the form the row and its uses take
once the kind is open.

- **The row.** Kind `allocator`, id `AL<k>`, reducibility `HARD`, accepted
  by a current `H10.<n>`, for a function **outside the scope** (not an
  outline key; C-V13 part 1). Its `statement` is exactly, with `<size>`
  over the parameters (ACSL integers over the values C computed):

  ```
  <function>(<p1>, <p2>) returns either a null pointer or a pointer to a
  new block of at least <size> bytes, which is another block than every
  block that is live when the call is made. [The block is zeroed.] The
  call returns: it terminates and does not exit the program. At each use,
  the caller shows WP that one named pointer is valid just before the
  call; WP 34.0 cannot tell a released heap block from a live one, so the
  caller also assumes that this pointer does not point into a block
  released before the call.
  ```

  The bracketed sentence only for a zeroing allocator. An allocator with a
  second result for a zero size writes, right after `bytes`: `, or, when
  <size> is 0, a non-null pointer that must not be dereferenced`. The
  parameters are names, those of the prototype, in its order. Nothing
  about failure being impossible, alignment, or the content of a block
  that is not zeroed. One function per row.
- **The allocator's contract**, on its prototype, holds only these clauses,
  each with its own `// tcb: AL<k>` comment above it and no other citation
  (Frama-C wants `terminates` before `assigns` and `ensures`):

  ```c
  /*@ // tcb: AL1
      terminates \true;
      // tcb: AL1
      assigns \result \from n;
      // tcb: AL1
      exits \false;
      // tcb: AL1
      ensures \result == \null || \valid(\result + (0 .. n - 1)); */
  struct tab *alloc_tab(size_t n);
  ```

  `assigns \result \from <all the parameters>;` (or `assigns \nothing;`),
  `exits \false;` and `terminates \true;` are required, written in the
  order `terminates`, `assigns`, `exits`, `ensures`. The validity `ensures`
  is in the declared return type, its count `<cells>` exactly: the row's
  size is written `<cells> * sizeof(<pointed type>)` (either order, or
  `sizeof(<pointed type>)` for one cell), the product at the top of the
  expression, and `n * sizeof(struct tab)` bytes is `0 .. n - 1`; the size
  and the bounds are read with the precedence of C (`n + 1 *
  sizeof(struct tab)` is a sum and counts no cells; write `(n + 1) *
  sizeof(struct tab)`), and a size or bound outside `?:`, `<<` `>>`, `+`
  `-`, `*` `/` `%`, parentheses, `sizeof(T)`, names and integers fails; for a `void *` result, either none or the
  `char` view `\result == \null || \valid((char *)\result + (0 .. <size> -
  1))`, with the row's `<size>`. For a zeroing allocator the content:
  `\forall integer i; 0 <= i < <size> ==> ((char *)\result)[i] == 0` (or
  in the typed view, `\result[i] == 0` over the same `<cells>`), optionally after `\result == \null
  ||`. No `requires`, no behaviour, **no `allocates` and no `frees`**
  (either turns every call into "assigns everything"), and no freshness
  clause. Under `Typed` the `char` view does not translate and the call
  falls back to "assigns everything": the callers of a `void *` allocator
  with it are banked under `bytes`.
- **Never a freshness `ensures` on a contract that WP does not prove.**
  The quantified clause `\forall char *q; \old(\valid_read(q)) ==>
  \separated(\result, q)`, and any `ensures` that holds `\result` with
  `\separated`, `\fresh`, `\allocable`, `\freeable`, `\dangling`, a
  `\base_addr`, or a `\valid` under `\old`, `\at` or a label, on any
  contract but an outline key's (on its definition, or on a declaration of
  the key in the print that defines it; with no verified print of the run,
  any contract of the source), is refused (C-V13
  part 3, read in the print of the run: a macro, a `__typeof__` or
  `__asm__` declaration and a static definition included): beside a `\valid` of `\result` the pair is expected to be
  contradictory, and a contradictory stub proves its callers.
- **The instance** at a call site, for each caller pointer `obj` the proof
  needs to keep apart from the new block, in this window and nothing
  between (no statement, no other annotation, no label, no directive):

  ```c
  /*@ ghost const struct hdr *o_AL1_1 = h; */
  /*@ ghost size_t *o_AL1_2 = count; */
  /*@ check live_AL1_1: \valid_read(o_AL1_1); */
  /*@ check live_AL1_2: \valid_read(o_AL1_2); */
  struct tab *t = alloc_tab(n);
  /*@ // tcb: AL1
      admit fresh_AL1_1: t != \null ==> \base_addr(t) != \base_addr(o_AL1_1); */
  /*@ // tcb: AL1
      admit fresh_AL1_2: t != \null ==> \base_addr(t) != \base_addr(o_AL1_2); */
  ```

  One code annotation per comment: Frama-C refuses two (`Only one code
  annotation is allowed per comment`, measured on 32.1), so the checks and
  the admits are one comment each, and C-V13 refuses several in one. The
  ghost copies `obj` before the call, so the check and the
  admit speak of one value whatever the call writes. `obj` is a pointer to
  an object (not `void *`), without a call, an assignment or a comma, and
  not `&x` of a local whose address the C does not take. The call is the
  whole right-hand side (`L = f(args);`, `T *L = f(args);`, or with a cast
  `L = (T *)f(args);`), never inside a larger expression or through a
  macro. `L` is `x` or `x->m`, `x` declared in the function as a local or
  a formal, whose address the function does not take (a `&x` after a cast
  counts). The admit is exactly `L != \null ==> \base_addr(L) !=
  \base_addr(o_AL<k>_<i>)`: no extent, no cast, so it reads the same under
  `Typed` and `bytes`. Labels are unique in the function. The check is
  proved in the banked run: its record (property
  `<function>_check_<label>`) in the WP report of the log's last record,
  bound by the `wp-json-sha256` of its `cc-out:` line, is `passed` (C-V13
  part 6). No other annotation of the function names `live_AL` or
  `fresh_AL`; an admit nested in a ghost annotation is never an instance,
  and any other admit that holds `\base_addr` or `\separated` is refused. The `notes` cell of the verdict row says
  `fresh: AL<k> x<n>`.
- **An inserted instance.** When the pristine C has no such window (the
  call in a macro), the admit is an insertion block with `at=after` whose
  anchor is the whole call statement of the expansion; C-V13 reads the
  window in the print of the run, the inserted admit's citation in
  `<log>.ins.c`. An insertion block holds one annotation and two
  blocks never share an offset, so the ghost and the check stay in the
  source (before the macro's statement), and an inserted instance covers
  one caller pointer.
- **The residual assumption.** The check excludes null, a local out of its
  scope and any pointer WP cannot show valid; it does not exclude a heap
  block released before the call (WP 34.0 keeps it valid). The row's
  statement says so and the person accepts it with the row.
- **What an instance does not give.** The `assigns` goal of the allocating
  function for its writes into the new block (WP exempts only locations
  not valid in the pre-state, and with one allocation table the new block
  is valid there): it is expected to stay open, its exit `TOOL-LIMIT`
  through the ceiling gate, so such a function does not reach `VERIFIED`
  unless SDK test 15 finds a clause that closes it. Nor the validity of a
  `void *` allocator's block under `Typed`.

## Worked fragments

The names are those of an imaginary toy TOE. Each fragment shows the shape
only; the unit's own contract carries its real hypotheses. The model's
statements are written in Lean here (`references/model-lean.md`).

### K1 — a clean functional property

Lean: `def Toy.crcSpec (bs : List UInt8) : UInt32` and
`theorem Toy.crc_empty : crcSpec [] = 0`. ACSL mirrors the definition in an
`axiomatic` and proves the C returns it:

```c
/*@ axiomatic ToyCrc {
  @   // model: Toy.crcSpec
  @   logic integer crc_spec{L}(uint8_t *p, integer n) reads p[0 .. n-1];
  @ }
  @*/

/* model: Toy.crcSpec */
/*@ requires \valid_read(p + (0 .. n-1));
  @ assigns \nothing;
  @ ensures \result == crc_spec(p, n);
  @*/
uint32_t crc32(const uint8_t *p, size_t n);
```

### K2 — a state machine and its invariants

Lean: `structure Toy.Session` with a `step` function and
`theorem Toy.no_second_open : reachable s → s.opened ≤ 1`. ACSL keeps a ghost
mirror of the state and steps it **where the C changes the real state**:

```c
//@ ghost int g_opened = 0;

/* model: Toy.no_second_open */
/*@ requires \valid(t);
  @ requires g_opened == t->is_open && 0 <= g_opened <= 1;
  @ assigns t->is_open, g_opened;
  @ ensures g_opened == t->is_open && 0 <= g_opened <= 1;
  @ ensures \old(t->is_open) != 0 ==> \result == -1;
  @*/
int toy_open(struct toy *t) {
    if (t->is_open)
        return -1;
    t->is_open = 1;
    //@ ghost g_opened = t->is_open;   // forced by the assignment above
    return 0;
}
```

The contract comes before the function, and its clauses hold on every path:
on the early return nothing changed, and the precondition already relates
the ghost field to the real one. The invariant of the Lean theorem is carried
as a precondition and a postcondition of every function that steps the
state. Tie the ghost step to the real state: the ghost assignment comes right
after the real state change and copies or derives it from the real fields,
and an `ensures` relates the ghost field to the real one, so WP checks that
the mirror follows the C. A ghost update the C does not force
(`//@ ghost g_opened = 0;` at a point where nothing real changed, or a ghost
value chosen freely) proves nothing about the C: that is the ghost-fiat trap,
and Gate Φ rejects it.

**A model of the depth format** (`PROPERTIES.tsv`, the prelude
`Cleanroom`) gives the state machine as a `System` value and its invariant
as an `invariant` row: the ghost mirror is that system's state, and each
member of the system (`establishes`, `refines`, `writes`) gets a row of its
own whose ACSL transcribes the meaning of its form, as the prelude states it
for step 3: `InitCall` (afterwards the ghost state satisfies `init`),
`RefinesCall` (the ghost state moves by steps whose actions satisfy the
contract's action set), `WritesCall` (the function writes the state and
preserves every invariant); a `functional` contract transcribes
`FunctionalCall` (the result equals the specification of the input) and a
`codes` contract `CodesCall` (the integer result is one of the list). The
link and frame predicates, the frame row and its files are in
`model-acsl-monitoring/references/overlay-ledgers.md`, *Members and the
frame*. A theorem named in `PROPERTIES.tsv` is never K6.

**A model of depth format 2** (the prelude also defines `relates` and
`performs`; `cleanroom-sl/references/model-authoring.md`, *Depth format 2*)
has two more call terms, transcribed like the five: a `relates` contract
transcribes `RelatesCall` (for an input that satisfies `pre`, the result
satisfies `post input output`), and a `performs` contract, a member,
transcribes `PerformsCall`: **the ghost run always** (the ghost state moves
by steps whose actions satisfy its action set, as for `RefinesCall`), **and
the relation under `pre`** (when the input and the state before satisfy
`pre`, the state after and the result satisfy the relation). The relation
of a `performs` is proved under the link and the invariants of its system:
its witnesses hold from reachable states, and the call term asks it from
every state that satisfies `pre`, which the C reaches only through the
link. The ACSL logic function that maps the C parameters and result to the
`input` and the result of a `relates` or a `performs` is part of the
transcription, and Gate Φ reads it. `Implies`, `Differs`, `Assumes` and
`Moves` theorems are out of plane (K6): they relate two definitions of the
model, never the C.

### K3 — an abstract field the model assumes

Lean: `opaque Toy.crcOracle`, an idealization `I1` of `IDEALIZATIONS.md`. The
external primitive gets an opaque stub contract with a frame; each assumed
clause is a row of `tcb.tsv` (here `S1`), and the catalogue row is `ASSUMED`
with `tcb` `S1`:

```c
/*@ // model: Toy.crcOracle
  @ requires \valid_read(key + (0 .. 15));
  @ // tcb: S1
  @ assigns \result \from key[0 .. 15];
  @ // tcb: S1
  @ ensures \result == crc_oracle(key);
  @*/
uint32_t hw_crc(const uint8_t *key);
```

The `// tcb: S1` comment directly above a clause is what `tcb-check.py`,
`phi-canary.py` and rule C-V10 read; a contract on a prototype cites its
row so (C-V10: a contract that is not on the definition of an outline key
cites a row).

### K4 — a rejection or non-flow fact

Lean: `theorem Toy.reject_long : bs.length > 64 → accept bs w = false`. ACSL
states the rejection and the absence of any write:

```c
/* model: Toy.reject_long */
/*@ behavior too_long:
  @   assumes len > 64;
  @   assigns \nothing;
  @   ensures \result == -1;
  @*/
int toy_parse(const uint8_t *buf, size_t len, uint32_t want);
```

### K5 — a configuration fact

Lean: `theorem Toy.max_frame : maxFrame = 64`. Only the production
configuration is verified: the overlay's `verify.sh` records the exact
`-cpp-extra-args` (the `-D`, `-I` and force-includes of the shipped build)
under which the proof runs, and the configuration is named in the catalogue
row's evidence. One configuration is verified; another build is another
campaign. The configuration of a proof is the `-cpp-extra-args` and the
dialect of its unit (`design/build-dialect.md` §3.12): the dialect is the
unit's rows of `PREFIX-acsl/dialect.tsv`, which the `-machdep` path (named
by its digest), `-enums`, `-std` and the overflow mode of the call record
carry, and which rule C-V16 compares; the catalogue row's `evidence` names
the log, as before.

```c
/* model: Toy.max_frame */
/*@ lemma toy_max_frame: TOY_MAX_FRAME == 64; */   // verify.sh: -cpp-extra-args="-DTOY_MAX_FRAME=64"
```

The annotation is preprocessed with the C (`-pp-annot`, the default), so the
lemma is stated, at file scope, about the value of the shipped build, and WP
proves it under the recorded flags.

**Build-time and runtime** (`design/configuration-requirements.md` §3.6).
The fragment above is **build-time**: the compilation fixes the value (a
`-D`, a symbol of the build's configuration, an enumerator, a `const`
object with an initialiser), one configuration is verified and recorded.
**Runtime**: a module parameter, a sysctl, a boot option, a field of a
configuration file, even one the code reads only once at start. Every value
of a runtime object is in scope unless a row of `tcb.tsv` of kind
`configuration` restricts it, and **a K5 row is never about a runtime
object**. A property of the model that fixes a runtime value is K3 when the
model grades it `[assumed]` (`ASSUMED`, its `tcb` cell naming the
configuration row), and takes the route of *Configuration requirements* of
`model-acsl-monitoring/references/overlay-ledgers.md` when it is `[thm]`.
The status table and C-V2 are unchanged. The register of configuration
objects, `PREFIX-acsl/configuration.tsv`, says which is which.

Invented, the runtime case:

```c
int allow_reopen;               /* runtime switch, default 0 */

/*@ // model: Toy.open_once
  @ requires \valid(t);
  @ assigns t->is_open;
  @ behavior strict:
  @   assumes allow_reopen == 0;
  @   ensures \old(t->is_open) != 0 ==> \result == -1;
  @ behavior lax:
  @   assumes allow_reopen != 0;
  @ complete behaviors;
  @*/
int toy_open(struct toy *t)
{
	if (t->is_open && !allow_reopen)
		return -1;
	t->is_open = 1;
	return 0;
}
```

The contract is on the definition of the outline key, so the run proves
it (on a prototype it would be an assumed contract, every clause of which
restricts). The honest form states the cases (`assumes`, `complete behaviors`); rule
C-V19 prints `INFO C-V19 … behaviours on allow_reopen`, and Gate Φ checks
that the behaviour that carries the property cites a configuration row, or
that every behaviour carries it. Never `requires allow_reopen == 0;` without
a row: it proves the property for a configuration nobody chose (C-V19 fails
it, and the `-main` or `-D` that would fix the value too).

### K6 — an architectural fact

Lean: `theorem Toy.single_entry : ...` about the structure of the system (for
example, one entry point receives every frame). It is not a WP goal: the row is
`OUT-OF-PLANE`, and its `evidence` is a document of the overlay that argues it
from the code (the call graph, the exported symbols), named in the catalogue.
No ACSL clause is written for it.
