# Fresh allocations under WP: one trusted row per allocator, a checked instance per call site

**Status: specification, written 2026-12-26, revised the same day (round
1). Implemented (2026-12-27): C-V13 and the reserve of the kind
`allocator` (the part of C-V12 it needs), the level-1 tests of §6, the
documents of §4. Not implemented: the reproducer of §3.1 and SDK tests 15
to 18, and the upstream draft; the change that adds them opens the
kind (Q7).** §3.1 is a reproducer that a session allowed
to run WP must write first; every statement below about what WP does is
read from the 34.0 source and marked *expected* where WP was not run. The
maintainer must answer the questions of §7.

Read first: [`from-8-opened-triage.md`](from-8-opened-triage.md) (the source
**src**, how facts were checked), [`step3-decisions.md`](step3-decisions.md)
(proposals, the kind `allocator`), and
`templates/c/tools/frama-c-patches/README.md`, *Specs not implemented here*,
first item (the allocation model).


## Summary

- A function that allocates a block and fills it needs the block to be
  disjoint from what its caller already holds. WP 34.0 has no way to say
  it that it can use. Several functions of one campaign stayed open on
  this (src §2).
- The real fix is an allocation model in WP. The patch set's README scopes
  it as seven changes to make together and calls it too large for one
  session. This specification does not design it.
- Until it exists, auto-wp can keep the trust small and checked: **one row
  of `tcb.tsv` per allocator function**, accepted once by a person, and a
  fixed **instance form** at each call site that `bin/cc-lint.sh --overlay`
  checks and whose side condition WP proves. The campaign's option, "a
  stronger clause per call site", made the trusted base grow with the code
  and left each clause to the judgement of the verifier.
- The instance says one thing: the new block is another block than the one
  a named caller pointer points into (`\base_addr(r) != \base_addr(o)`).
  It names no extent and no cast, so it is translated the same way in
  `Typed` and `bytes`, the two models a banked run may use
  (`preprocessed-overlay.md`, the allow-list of a banked run).
- The side condition is weaker than one would like, and the row says so.
  WP proves the caller's pointer valid just before the call. That excludes
  null and a local out of its scope, but **WP 34.0 cannot tell a released
  heap block from a live one**. The row's statement therefore carries, in
  words, the assumption that the caller does not name a pointer to a block
  released before the call. The person accepts that assumption with the
  row.
- The instance is expected not to prove an `assigns` clause for writes
  into the new block (§1.2). If §3.1 confirms it, **no function of the
  shape of §1.1 that has an `assigns` clause reaches `VERIFIED`**: the row
  then helps the loop invariants, the `ensures` and the callers, and the
  open `assigns` goal leaves as a tool limit. So C-V13 ships now, but the
  kind `allocator` is **reserved until the reproducer (test 18) is in the
  SDK**: until then C-V12 accepts no allocator row (Q7, decided).


## 1. The problem

### 1.1 What the campaign met

Functions of the shape below (invented):

```c
struct tab *tab_new(const struct hdr *h, size_t *count)
{
	struct tab *t = alloc_zeroed(sizeof(*t) + h->n * sizeof(t->cell[0]));
	if (!t)
		return NULL;
	for (size_t i = 0; i < h->n; i++)
		t->cell[i] = decode(h, i);      /* writes the new block */
	*count = h->n;                          /* reads and writes caller memory */
	return t;
}
```

To prove the loop invariants that speak of `*h` while `t->cell[i]` is
written, and that `*h` and the other caller objects keep their values, WP
must know that `t`'s block overlaps neither `*h` nor `*count`.

The allocator's contract in the campaign said so in the only form ACSL
leaves: `\forall char *q; \old(\valid_read(q)) ==> \separated(\result, q)`.
src §2 reports that WP could not use it, that a probe which supplied "this
caller object was valid before the call" closed part of the goals, and that
the `\false` twins of the probe stayed unproved. It reports the frame goal
reduced to an equality between the result and a caller pointer that nothing
refutes.

Because the gate that guards a tool-limit claim rejected the claim (see
[`heavy-cap-and-ceiling-gate.md`](heavy-cap-and-ceiling-gate.md)), the goals
could be neither closed nor filed, and the campaign asked its person to
choose between a per-call-site clause, a change to WP, an exception for
Coq, or leaving them open.

### 1.2 What WP 34.0 does (read from the source)

All paths are under `plugins/wp/src/` of the 34.0 tree.

- `\fresh`, `\allocable`, `\freeable` and `\dangling` are not translated:
  `LogicSemantics.ml:881-884` raises "Allocation, initialization and
  danglingness not yet implemented".
- An `allocates` or `frees` clause of a callee makes WP treat the call as
  "assigns everything" with the warning "Unsupported frees/allocates clause"
  (`cfgCalculus.ml:162-169`); as a goal it is skipped (`:179-187`). A
  prototype with neither clause reads `allocates \nothing` in the ACSL and
  Frama-C modes of the kernel (`src/kernel/internals/typing/populate_spec.ml:547-555`).
- The typed memory model has one allocation table chunk (`T_alloc`,
  `MemTyped.ml:112`). It is rewritten when a scope is entered or left
  (`MemTyped.ml:1098-1111`); the only callers of that rewrite are the scope
  rules (`cfgWP.ml:1446-1447`). No rule allocates a base for a callee's
  result.
- At a call, `cc_havoc` (`cfgWP.ml:1282-1284`) havocs the callee's
  `assigns` domain only, and that domain is the value footprint of the
  assigned locations (`MemTyped.ml:177-208`), which never holds `T_alloc`.
  So for a callee with `assigns` and no `allocates`/`frees`, **the table is
  the same before and after the call**, as the README of the patch set
  says. A callee with "assigns everything" havocs every chunk, `T_alloc`
  included (`Sigma.havoc_any`, with `is_framed _ = false`,
  `MemTyped.ml:164`), and with it all caller memory.
- Consequence for a freed block: a `release(p)` stub with `assigns
  \nothing` changes no table, so `\valid(p)` still holds after it; an
  `ensures !\valid(p)` contradicts the caller's `requires \valid(p)` on the
  one table; a `frees p` havocs everything. **No stub of 34.0 makes a heap
  block invalid and keeps the rest of the state.** Only the scope rule
  does that, for locals.
- Sizes are counted in cells under `Typed`, not in bytes:
  `length_of_object` is 1 for every scalar and pointer
  (`MemTyped.ml:240-252`), and `valid`/`separated` multiply a range by that
  length (`MemTyped.ml:1072-1084`, `:1124-1127`). A logic pointer cast goes
  through `M.cast` (`LogicSemantics.ml:474-480`), which in the default
  `Typed` (`Fits`, `Factory.ml:334`) raises "Cast with incompatible
  pointers types" unless `Layout.fits` holds (`MemTyped.ml:891-902`,
  `:925-937`); `size_t` to `char` does not fit, and a `void` object is an
  `int` cell (`ctypes.ml:316-318`). So a byte view `(char *)p + (0 ..
  m-1)` of a non-`char` object is expected to be refused or unprovable
  under `Typed`.
- `\base_addr` is translated by every model: `MemTyped.ml:629` and
  `MemBytes.ml:831-834` both build the address `(base p, 0)`, and the
  `Typed+ref` layer maps it (`MemVar.ml:461-462`). A separation of two
  ranges holds when their bases differ (`MemAddr.ml:405-425`, `r_disjoint`).
- An `assigns` goal exempts a write to a location that is not valid in the
  state the clause is read from (`LogicSemantics.ml:1105-1110`; for a
  function, its pre-state, `cfgWP.ml:490-506`). With one table, a stub
  that ensures `\valid(\result …)` makes the new block valid in the
  function's pre-state too. **A write into the new block is therefore
  expected to break `assigns *count`** when the clause names only caller
  memory, whatever is said about separation. This is item 13 of the README
  (`wp-assigns-fresh-alloc-exemption`). One path is not excluded by the
  reading: WP 34.0 handles an `assigns` clause whose locations are read at
  `Post` (`cc_effect` sets `e_post` from `NormAtLabels.has_postassigns`,
  `cfgWP.ml:499-501`, `normAtLabels.ml:213-225`), and `\result` is typed in
  a post-state clause (`src/kernel/services/ast_queries/logic_typing.ml:3045-3054`).
  A clause that names the block the function returns
  (`assigns *count, \at(\result->cell[0 .. n-1], Post);` or a close form)
  needs no exemption and no allocation model. Whether the kernel accepts it
  and WP proves it is question 4 of §3.1; until then the limit is
  expected, not established.
- The README lists, for a sound allocation model, seven changes to make
  together: a call rule that havocs the table at the bases named by
  `allocates`, "not allocated before" taken only from an assumed
  `\fresh`, `frees` setting a base to 0, a `dyn` attribute per base, a
  loop rule, a byte-to-cell size rule for `void *` results, and `\fresh`
  as a goal on two tables.

### 1.3 What the source predicts about the quantified clause

For a stub with `assigns \result \from …` and no `allocates`, the tables
before and after the call are one (§1.2). A contract that ensures both
`\valid(\result + …)` and `\forall q; \old(\valid_read(q)) ==>
\separated(\result, q)` is then **expected to be contradictory** at `q ==
\result`: the result is valid before the call and separated from itself.
src reports that the `\false` twins stayed unproved. That does not refute
the prediction: an SMT prover need not instantiate `q` at `\result`. A
stub with `allocates` would give the other reading (two tables, nothing
linking them), at the price of havocking all caller memory. §3.1 decides
which one the campaign met; the rules of §3.4 forbid the clause in either
case.


## 2. Terms

- **Allocator.** A function **outside the scope** (not an outline key of
  `C-V11`) that returns a new block: `malloc`, `kmalloc`, `kvzalloc`, the
  `alloc` of an arena the TOE links but does not evaluate. Not a pool that
  hands out blocks the caller may still reach. An allocator of the scope
  is not covered (§5, Q6).
- **Allocator row.** The row of `tcb.tsv`, kind `allocator`, for one
  allocator (§3.2). Its id is `AL<k>`.
- **Instance.** The fact at one call site that the returned block is
  another block than the one a named caller pointer points into (§3.3).


## 3. The change

### 3.1 First: a reproducer on stock 34.0, and a draft for upstream

Deliverable, before the rest: a file of at most 30 lines with a declared
allocator that carries the quantified clause, and a caller that allocates,
writes the block and must prove that a caller object is unchanged. For each
of `Typed`, `Typed+ref` and `bytes`: the result, the `\false` twin, and
`-wp-print` of the open goal. It answers four questions:

1. Is the quantified clause contradictory with `\valid(\result …)`? Expected
   yes for a stub without `allocates` (§1.3). A prover's failure to find
   the contradiction is not a "no": the twin is also run with the
   quantifier instantiated by hand at `\result`.
2. If not, which hypothesis is missing for the goal to close?
3. Does the instance form of §3.3 close the separation goals?
4. Is the `assigns` goal for a write into the new block unproved, as §1.2
   expects, with a clause that names caller memory only? And does a clause
   that also names the returned block at `Post` (§1.2) close it? Both
   forms are run.

The reproducer goes to `sdks/frama-c-sdk/tests/cases/` as a test that
documents the stock behaviour (test 18), and to a draft
`design/frama-c-upstream/wp-fresh-allocation.md` in the form of the other
drafts. Whether to file is the maintainer's decision, as for every draft.

The rules of §3.4 do not wait for the answer. The quantified clause is
refused at once when the same contract also ensures a `\valid` of a term
that holds `\result` (either view of §3.2): that pair is the one §1.3
expects to be contradictory, and a contradictory stub
proves its callers. Alone, it is warned and then refused (C-V13 part 3).

### 3.2 One allocator row per function, accepted by a person

A proposal of class `trust` (`step3-decisions.md`), object `AL<k>`, kind
`allocator`, reducibility `HARD` (an allocation model in WP removes it).
The `Statement` has this fixed form, and nothing else:

```
<function>(<parameters>) returns either a null pointer or a pointer to a
new block of at least <size expression> bytes, which is another block than
every block that is live when the call is made. [The block is zeroed.]
The call returns: it terminates and does not exit the program.
At each use, the caller shows WP that one named pointer is valid just
before the call; WP 34.0 cannot tell a released heap block from a live
one, so the caller also assumes that this pointer does not point into a
block released before the call.
```

- `<size expression>` is over the parameters, read as mathematical
  integers over the parameter values (ACSL arithmetic). The parameter
  values are those C computed, in their C types: `malloc(n * size)` has one
  parameter, whose value is the product as C computed it; `kcalloc(n,
  size)` has two, and its statement says `n * size` only because it returns
  null when the product overflows.
- The sentence in brackets is present only for a zeroing allocator.
- Nothing about failure being impossible, about alignment, or about the
  content of a block that is not zeroed.
- An allocator with a second result form (the kernel's `ZERO_SIZE_PTR` for
  a zero size) states it: "… or, when `<size expression>` is 0, a non-null
  pointer that must not be dereferenced". The instance (§3.3) is still
  sound for it: that pointer is not in a caller's block either.
- The sentence "The call returns: …" is fixed text; it is what the
  contract's `exits \false;` and `terminates \true;` state.
- The last two sentences are fixed text. They are the residual assumption
  of §1.2: the `check` of an instance excludes null, a local out of its
  scope and any pointer WP cannot show valid, and nothing else.
- `where_used`: the overlay path of the file that holds the allocator's
  contract. The instances are not listed there; the INFO line of §3.5
  counts them.

**The allocator's contract** in the overlay, on its prototype, holds only
the clauses below, written in the order `terminates`, `assigns`, `exits`,
`ensures` (Frama-C 32.1 refuses a `terminates` after an `assigns` or an
`ensures`):

- `terminates \true;` and, below, `exits \false;`, written explicitly
  (required: a stub contract states its `assigns`, `exits` and
  `terminates`, so that Frama-C generates none of them, as C-V15 of
  `compiler-level-trust.md` asks);
- `assigns \result \from <parameters>;` (or `assigns \nothing;`);
- `ensures \result == \null || \valid(\result + (0 .. <cells> - 1));`, in
  the declared return type of the prototype, when the return type is not
  `void *`. `<cells>` is the size expression counted in cells of the
  pointed type, exactly: the row's size expression is written
  `<cells> * sizeof(<pointed type>)`, `sizeof(<pointed type>) * <cells>`
  or `sizeof(<pointed type>)` (one cell), the product at the top of the
  expression, and the clause's count is that `<cells>` (`n * sizeof(struct
  tab)` bytes: `0 .. n - 1`). The size and every bound are read as
  expressions of C, with its precedence: `?:`, then `<<` `>>`, then `+`
  `-`, then `*` `/` `%`, then a unary `-` or `+`, over parentheses,
  `sizeof(T)` (T words and `*`), names and integer constants. Each is
  normalised (the parentheses, the white space, a unary `+` and the suffix
  of a constant dropped, a constant read as its value, `sizeof(T)` as T's
  words without qualifiers and its `*`; nothing reordered, no arithmetic)
  and the trees are compared: `n + 1 * sizeof(struct tab)` is a sum, not a
  product, and counts no cells; `0 .. n << 1 - 1` is `0 .. n << 0`. A size
  or a bound the reader does not take fails (the row, or the clause). A
  size the rule cannot count in cells has no typed validity clause;
- for a `void *` result, either no validity clause, or the `char` view
  `ensures \result == \null || \valid((char *)\result + (0 .. <size
  expression> - 1));` (the choice and its cost are below);
- for a zeroing allocator, the matching `ensures` on the content, in the
  same type (`\forall integer i; 0 <= i < <cells> ==> \result[i] == 0`,
  the same exact count) or the same `char` view (`\forall integer i; 0 <=
  i < <size expression> ==> ((char *)\result)[i] == 0`);
- **no `allocates` and no `frees` clause**: either one turns every call
  into "assigns everything" (§1.2). ACSL then reads `allocates \nothing`,
  which the row contradicts on purpose; the note for `frama-c-internals`
  says so;
- **not the quantified clause**, nor any other freshness clause (§3.4
  part 3).

Each of these clauses cites `AL<k>` and no other row (`// tcb: AL<k>`),
as rule C-V10 asks of a contract on a prototype.

**What the validity clause gives for a `void *` result.** The overlay has
one text for every model, so the choice is made once per allocator.

- Under `Typed`, a `void` object is an `int` cell and the
  cast to `char *` does not fit (§1.2): the `char` view is expected to
  fail to translate. At a call the callee's `ensures` are translated
  together, with no catch per clause (`cc_contract_hyp`,
  `cfgWP.ml:1354-1356`), so the whole call rule falls back to "Call
  assigns everything" with a severe warning (`cfgWP.ml:1422-1434`). That
  is sound (a weaker hypothesis), but every caller fact is lost after the
  call: under `Typed` the callers of such an allocator are expected to
  close nothing after the call. A run with that warning may be banked for
  what it proves; it will prove little.
- Under `Typed+cast` the clause is kept and read as `size` cells of
  `char`; a caller that casts the result to a `struct` pointer then needs
  the byte-to-cell size rule that the README names as missing (point 6,
  and items 3 and 8).
- Under `bytes` the clause reads in bytes, and a `struct` view of
  `sizeof` bytes follows from it.

So: with the `char` view, the callers of a `void *` allocator are banked
under `bytes`; without it, the call rule works in every model but the
writes into the new block stay open everywhere. C-V13 part 2 allows both
forms, and the sheet's `Choices` names the one taken. The instance itself
depends on neither (§3.3). A campaign may declare a typed wrapper (`struct
tab *alloc_tab(size_t n)`) only if the pristine C calls it; this
specification adds no wrapper.

**No `acsl` block in the `Statement`.** The `Statement` is prose. The
stub's clauses and the instances vary per allocator and per call site, so
they cannot equal one block, and C-V12 test (f) of `step3-decisions.md` does
not apply; test (a) compares the prose. C-V13 parts 2 and 5 check the
shape of every citing annotation instead.

**What the sheet's `Choices` says.** For the choice "accept": what enters
`tcb.tsv` is the row `AL<k>`. What closes: the separation goals of the
callers (loop invariants and `ensures` over caller objects, the reads of
caller memory after a write into the block). What stays open, unless
§3.1 question 4 found a closing form: the `assigns` goal of each function
that writes into the new block, whose exit is `TOOL-LIMIT` through the
ceiling gate, citing README item 13 and the reproducer of §3.1; such a
function does not reach `VERIFIED`. Under `Typed` with a `char` view: all
caller goals after the call. It can be undone: the row and its instances
are removed together, and the goals return to `OPEN`.

One proposal per allocator, not per call site: ten call sites of one
allocator are one decision for the person.

### 3.3 The instance at a call site

At a call site of the function `f` named in row `AL<k>`, for a caller
pointer `obj` (an expression of pointer-to-object type, not `void *`):

```c
/*@ ghost const struct hdr *o_AL1_1 = h; */
/*@ ghost size_t *o_AL1_2 = count; */
/*@ check live_AL1_1: \valid_read(o_AL1_1); */
/*@ check live_AL1_2: \valid_read(o_AL1_2); */
struct tab *t = alloc_zeroed(sizeof(*t) + h->n * sizeof(t->cell[0]));
/*@ // tcb: AL1
    admit fresh_AL1_1: t != \null ==> \base_addr(t) != \base_addr(o_AL1_1); */
/*@ // tcb: AL1
    admit fresh_AL1_2: t != \null ==> \base_addr(t) != \base_addr(o_AL1_2); */
```

This is the form the reader accepts: one comment per `check` and per
`admit` (Frama-C takes one code annotation per comment: "Only one code
annotation is allowed per comment"), and the `// tcb:` comment inside the
annotation, directly above the clause it covers.

Rules, all checked by C-V13 (§3.4):

1. **The window.** In this order, with nothing else between (no C
   statement, no other annotation, no label):
   - a run of ghost annotations, each declaring exactly one variable
     `o_AL<k>_<i>` initialised with `obj`;
   - a run of `check live_AL<k>_<i>: \valid_read(o_AL<k>_<i>);` clauses,
     one annotation each, one per ghost, in the same order;
   - **the call statement**: `L = f(args);` or a declaration with an
     initialiser `T *L = f(args);`, where the call is the whole right-hand
     side (a cast of it is allowed: `L = (T *)f(args);`);
   - a run of `admit` clauses, one annotation each, one per ghost, in the
     same order, each of the exact shape of rule 4.
   A call inside a larger expression, or written through a macro whose
   expansion the reader does not see as such a statement, cannot carry an
   instance.
2. **`f` is named in the row.** The called name is a `<function>` of the
   row's statement. A call to another name never carries an `AL<k>`
   instance.
3. **One value, taken before the call.** The `check` and the `admit` both
   name the ghost `o_AL<k>_<i>`, never `obj` itself. A ghost local whose
   address is not taken is a logic variable for WP (the default `Var`
   layer, `Factory.ml:354-357`): no call and no assignment of C can change
   it. So whatever `obj` reads, and whatever the call or the assignment of
   its result writes, the two annotations speak of the same pointer. The
   ghost holds a declaration and an assignment only, so C-V10 rule 2 needs
   no row for it. (`Typed+ref` never banks; test 15 runs it as a
   reproducer variant only, §6.)
4. **The `admit` has exactly this shape:** `admit fresh_AL<k>_<i>: L !=
   \null ==> \base_addr(L) != \base_addr(o_AL<k>_<i>);`, with `L` the text
   of the left-hand side of the call statement. No other conclusion: no
   extent, no validity, no content, no fact about another pointer.
5. **`L` reads back the result.** `L` is a variable `x`, or `x->m` with
   `m` a field name, where `x` is declared in the function as a local or a
   formal and its address is not taken (no `&x` in the function's text, a
   `&x` after a cast included). Then neither the
   call nor the assignment of `L` changes where `L` is, and `L` read after
   the statement is the result. A result stored anywhere else (`a[i]->m`,
   `*pp`, `x->m->n`) cannot carry an instance.
6. **The `check` is proved** in the run that banks the function, on
   record (C-V13 part 6). An instance whose `check` is not on record as
   proved is not admitted.
7. **`obj` is not `&x` for a local `x` whose address the C does not take.**
   The ghost would take it and move `x` into memory, which changes the
   proof; such an `x` is a logic variable and needs no instance.

What the `check` excludes, and what it does not. `\valid_read` at the call
holds in WP's one table. It excludes null, a pointer to a local that left
its scope (the scope rule sets its base to 0), and any pointer WP cannot
show valid from the function's hypotheses. It does **not** exclude a
pointer to a heap block released before the call: in 34.0 such a block is
still valid for WP (§1.2). That is why the row's statement carries the
residual assumption in words, and why the person accepts it.

Why `\base_addr` and not `\separated` of two ranges. Two blocks are
separated when their bases differ, whatever their extents (§1.2), and the
inequality of bases is what a new block is. The range form would need the
extent of `obj` and of the result in the model's units (cells under
`Typed`, bytes under `bytes`), and a cast to `char *` that `Typed`
refuses; the base form needs neither, and reads the same in the three
models.

Why `admit` and not a clause of the stub. A stub's contract has the
allocator's parameters only. It cannot name the caller's objects, except by
the quantifier that WP does not use, or by one variant of the stub per call
site, which is what made the trusted base grow.

What an instance costs. Nothing new is trusted: every instance cites the
one row `AL<k>`. The instances are counted (§3.5).

What an instance does not give. The `assigns` goal of the allocating
function for its writes into the new block (§1.2, README item 13): it is
expected to stay open in every model, `bytes` included, unless §3.1
question 4 finds a clause that closes it; its exit is `TOOL-LIMIT`. And
the validity of the new block for a `void *` allocator under `Typed`
(§3.2): those goals are banked under `bytes`, where they are expected to
close.

### 3.4 The rule: C-V13 of `bin/cc-lint.sh --overlay`

The rule belongs to the gate. It is a rule of `bin/cc-lint.sh --overlay`.
Like C-V10 it runs only with `--model`, which the DONE command of
`overlay-ledgers.md` passes; `--state` does not read it (it reads the
reserve of the kind, C-V12).

**What the rule reads.** A scan of the source text cannot be complete: a
macro can hide a word, a declaration can be written in forms a reader does
not parse, an annotation can sit in ghost code, and Frama-C merges the
contracts of every declaration of a function. So parts 2 to 5 read the
print of each banked run, `<log>.print.c`, which `cc-insert.sh run`
writes beside the recipe log and binds by the `print-sha256` of the
`cc-out:` line of its last record: Frama-C's own printed AST, after the
preprocessing (a macro in an annotation expanded), with the ghost code,
the insertions and every function contract as Frama-C merged them. It is
verified as C-V15 rule 5 verifies it (`Callees.run_outputs`: the log is
one C-V18 accepts, and the digest matches). A recipe log of a `PROVEN` or
`CONFORMS` row with no verified print fails C-V13. The print is read in
the spelling of the source (its Unicode logic symbols mapped to ASCII, the
`;` printed after a code annotation, `assigns X; assigns X \from Y;` read
as one clause, a formal `p` of an `ensures` printed `\old(p)`). The
symbols are the whole table of the printer of Frama-C 32.1: every
`Unicode.pp_*` that `kernel_services/ast_printing/cil_printer.ml` and
`logic_print.ml` call, with the code points of
`libraries/utils/utf8_logic.ml` (`≤` `≥` `≡` `≢` `∧` `∨` `¬` `⇒` `⇔`,
`⊻` U+22BB for `^^`, `∈` U+2208 for `\in`, `∀` `∃`, `𝔹` `ℤ` `ℝ`, `π`
U+03C0 for `\pi`). Another character left in an annotation of a print
fails in an overlay that has an allocator row or a freshness fact (in an
annotation of the source or of the print); in any other overlay the rule
decides nothing and it is not a finding.

The print holds no comment, so a `// tcb:` citation is read in the source
text, with the reader of C-V10 (`Callees`: the overlay's files, the text
the patches of `patches/` leave, the pristine files read, the verified
`<log>.ins.c` and the insertion blocks, never `probes/`), and bound to the
print: the allocator's contract by the allocator's name (every source
contract read on a declaration of it cites `AL<k>` alone, and one at
least does), and an instance by its function and its label (an admit
`fresh_AL<k>_<i>` of a function of the print is cited `AL<k>` alone by
the admit of the same function and label in the source, and an admit of
the source that cites `AL<k>` is an instance of the print of every run
that defines its function). What cannot be bound fails. The same source
text is read for parts 2 to 5 as an early warning (WARN), so that a
mistake is seen before a run; an instance of a function that no banked
run defines is read in the source only (WARN): nothing banked rests on
it.

`tcb-check.py`, the per-TOE template that the Phase-0 audit copies into
`PREFIX-acsl/scripts/`, is not part of any gate and reads only
`<overlay>/src/`. It gets only the kind `allocator` in `KINDS`, as
`step3-decisions.md` §4 already says. No T-rule is added.

C-V13, an allocation is trusted only through an allocator row. Parts:

| Part | Checks | Severity |
|---|---|---|
| 1 | every `<function>` of the statement of a row of kind `allocator` is not an outline key (the outline's `fun` keys minus the excluded names, as C-V11 reads them) | FAIL |
| 2 | the contract of a function named in an `allocator` row, as printed (every contract of every declaration, merged), is on a prototype and holds only the clauses of §3.2, the typed validity and content clauses counting exactly the row's cells, and holds the explicit `assigns`, `exits \false;` and `terminates \true;`; no `allocates`, no `frees`; in the source, each of its clauses cites that row and no other, and a contract on a declaration that names the function but is not read as a prototype of it fails | FAIL |
| 3 | no `ensures` of a contract that is not the contract of an outline key (a prototype, or a definition whose body WP does not prove against a model contract, in any spelling of the declaration; a contract on a declaration of an outline key in the print that defines it is that key's, Frama-C merging the two; in the source text the same skips hold only for the early WARN; with no verified print, every contract of the source is read, a key's definition included, since whether a contract is on a definition is the preprocessor's to decide: a `{` under `#if 0`, a macro that ends the declaration with `;`, a pair above `#ifdef … #else prototype #endif`) holds, together with `\result`, one of `\separated`, `\fresh`, `\allocable`, `\freeable`, `\dangling`, a `\base_addr`, or `\valid`/`\valid_read` under `\old`, under `\at` or with a label other than `Here` and `Post` (the quantified freshness clause in any spelling the rule knows), whatever row it cites | FAIL when the same contract also ensures a clause that holds `\result` and a `\valid` or `\valid_read` read in the post-state (`\valid(\result + …)`, `\valid((char *)\result + …)`, `\let r = \result; \valid(r + …)`, `\at(…, Post)`: the contradictory pair of §1.3), in the print, and in the source text when a recipe log of a banked row has no verified print; otherwise WARN, FAIL with `--callees`, as C-V10 (the migration of `step3-decisions.md` Q6); stage 6 of `better-formal-model-for-cc-6.md` makes it FAIL with C-V10 |
| 4 | an `admit` whose text holds `\separated`, `\fresh`, `\allocable`, `\freeable`, `\dangling` or a `\base_addr` (any comparison of bases: `!=`, `!(… == …)`, `… == … ==> \false`, either side), or an `admit` after a call to a function named in an `allocator` row, in the same function, whose text names that call's `L`, is an instance: it is `admit fresh_AL<k>_<i>: …`, cites the row `AL<k>` of kind `allocator` and passes part 5; an `admit` nested in a ghost annotation (`/@ … @/`) is never an instance | FAIL (in the source text, a freshness admit that cites another row, or none, fails: the citation is read there only; another finding of the source fails when a recipe log of a banked row has no verified print, and is otherwise an early WARN) |
| 5 | an `admit` labelled or cited as an instance is in a window of §3.3 rule 1 (one annotation per `check` and per `admit`) whose call is to a function of that row (rule 2), has the shape of rule 4, names the ghost of its `check` (rule 3), and its `L` has the form of rule 5; the ghost `obj` is not `&x` of a local whose address the C does not take (rule 7); no other annotation of the function names `live_AL<k>` or `fresh_AL<k>` (rule 6: nothing else stands for a `check` in the report) | FAIL |
| 6 | for each catalogue row whose status is `PROVEN` or `CONFORMS`, and each function that a row of `verdicts.tsv` naming it in `SA#` gives and that holds an instance: the WP report of the last record of the row's recipe log (below), bound to it, holds the `check` of every instance of that function as passed; for a `TOOL-LIMIT` row, the same shown by a `PROVEN` or `CONFORMS` row naming the function | FAIL; WARN for a `VERIFIED` row of `verdicts.tsv` with `SA#` `-` whose function holds an instance, and for a function with an instance that no such row names |

**The WP report (part 6).** This specification introduces the rule; its
normative home is `overlay-ledgers.md`, beside `evidence`, and
`build-dialect.md` (C-V16) and `preprocessed-overlay.md` (C-V18) refer to
it. The recipe log is today only an evidence path
(`overlay-ledgers.md`, `evidence`), and WP in batch mode prints a goal line
only for a goal that is not passed (`register.ml:413-423`), so a proved
`check` and a `check` that was never generated look alike in it. Part 6
reads instead the file of `-wp-report-json`, the per-goal report the
banking method already uses (`frama-c-internals/SKILL.md`, *Probing
recipes*). For a recipe log `L`, the report is the file beside it with the
last extension of `L` replaced by `.wp.json` (`logs/T3.log` →
`logs/T3.wp.json`). It is the report of the last record of `L` only:
`cc-insert.sh run` removes it before every run (with or without `-wp`),
the record's `frama-c-run:` line holds `-wp` and `-wp-report-json=` naming
it, and the `cc-out:` line after the record holds its sha256
(`wp-json-sha256=`; `-` when the run wrote none). Part 6 reads a report
only when the log is one C-V18 accepts and those three hold; the gate
(`cc-baseline-verify.sh`, item 4) checks the same binding for every
report of a banked row.

**The report of a catalogue row** is found by the same naming rule applied
to the part before `#` of the row's `evidence` path. For a `PROVEN` or
`CONFORMS` row it is the recipe log, so the report is the one the banked
run wrote, bound as above. For a `TOOL-LIMIT` row the evidence is the bug
report under `PREFIX-acsl/bugs-to-report/` or the ceiling document
(`overlay-ledgers.md`, `evidence`); the coordinator may keep beside it,
under that name (`bugs-to-report/wp-fresh-assigns.md` →
`bugs-to-report/wp-fresh-assigns.wp.json`), the report of the run that
shows the open goal, for the reader. That report is bound to no run
record, so part 6 does not read it: the `check`s of the instances of a
function named by a `TOOL-LIMIT` row are on record only when a `PROVEN`
or `CONFORMS` row that names the same function has a bound report that
shows them passed; otherwise the `TOOL-LIMIT` row fails part 6.

**A function banked in wrap mode.** When the verdict row of function `f`
holds `dialect: wrap`, the run that banks `f` is its wrap run
(`build-dialect.md`), and no goal of the ISO run counts for it. Part 6
then reads, for `f`, the wrap report `<L>.wrap.<f>.wp.json`, with `<L>` the
part before `#` of the row's `evidence` path without its last extension,
and not the ISO report.

Each record of a report holds `goal`, `property`,
`function`, `smoke`, `passed` and `verdict` (`register.ml:290-331`). The
`check` of instance `AL<k>_<i>` in function `g` is passed when:

- the report exists and is not under `PREFIX-acsl/probes/`;
- at least one record has `function` equal to `g`, `smoke` false, and the
  `property` `g_check_live_AL<k>_<i>`, exactly: the spelling of Frama-C
  32.1, measured; SDK test 15 pins the one of 34.0, and the change that
  lifts the reserve of the kind (Q7) sets it in `bin/cc-lint.sh`
  (`AL_PROPERTY`) and in the level-1 fixture;
- every such record (WP may split a goal) has `passed` true.

A missing or unreadable report is a FAIL of part 6, never a pass. Part 6
does not read the `file` and `script` fields, which hold absolute paths
(`register.ml:295-297`, `:313`). Rows of
`verdicts.tsv` have no evidence path; the path is the catalogue row's, and
part 6 keys on the catalogue row for that reason. A function named by
several catalogue rows is checked in each of their reports.

**What an existing campaign sees.** No campaign holds a row of kind
`allocator` today (the reserve of the kind, Q7), so parts 1, 2, 5 and 6
find nothing. Part 4 fails an `admit` with `\separated`, `\fresh` or
`\base_addr` that is not an instance; part 3 fails the contradictory pair
and warns on any other freshness clause already in a stub (FAIL with
`--callees`). A contract on a declaration in the files read, a copy of a library
contract included (`malloc`'s `\fresh(\result, size)`), is read like any
other: one WARN naming the function. The print does not hold the
contracts of Frama-C's own library: without `-print-libc`, Frama-C 32.1
prints `#include "stdlib.h"` in place of the library's prototypes
(measured; the limit below). Those are the clauses that
`step3-decisions.md` Q6 re-kinds, and part 3 is what finds them. A banked
log with a run record needs a verified print: a log written before
`cc-insert.sh run` recorded one fails until its unit is run again. A log
with no run record (banked before `cc-insert.sh run`) is read as C-V18
reads it: WARN, FAIL with `--callees`, and FAIL in an overlay with an
allocator row. Its run has no print, so the source text is its only
reading: there the contradictory pair of part 3 and the freshness admits
of part 4 FAIL, as they would in a print, and part 3 reads every contract,
a pair on the definition of an outline key included (the text cannot
tell what the preprocessor makes a definition), until the unit is run
again.

**The limit that remains.** The rule reads the printed text. A macro, a
ghost annotation and a merged contract are seen as Frama-C elaborated
them; a freshness fact written in a form the rule does not know is still
not found: a disequality `\result != p` or `r != p`, a predicate or logic
function defined elsewhere that holds one, any `axiom` (in an `axiomatic`
block or not) holding `\base_addr`, `\separated` or `\fresh` or about a
logic function of the allocator (part 4 reads `admit` clauses, not
axioms), a fact about a block returned through an out-parameter
(`*out`), and a freshness `ensures` of a contract of Frama-C's library
(the print names the header instead. The reason this limit holds today:
WP 34.0 translates neither `\fresh` nor `allocates`
(`LogicSemantics.ml:928-930` refuses the one, and a callee with
`allocates \result`, as the libc's `malloc` has, makes the call assign
everything, `cfgWP.ml:1383` and `:1421-1434`, §1.2; where the contract has
no `allocates`, as the behaviour `allocate_resolved_name` of `realpath`,
`stdlib.h:1104-1110`, the `\fresh` clause alone is refused), so a library
freshness clause reaches no proof. This rests on a reading of the
source, not on a measurement, until the libc case of SDK test 18 is in
the SDK. The limit ends when WP gains an allocation model that uses
`\fresh`; the change that adds that model closes it. It also decides
what else the libc states that the model would take: `realloc` and
`reallocarray` ensure `\freeable(\result)` (`stdlib.h:664`, `:704`), and
about 30 functions have an `allocates` clause and no `\fresh` (`asprintf`,
`getline`, `scandir`, `mmap`, `setlocale`, …), which the table does not
list. The change closes the limit with the data C-V13
already keeps: the table `AL_LIBC_FRESH` of `bin/cc-lint.sh` (the libc
functions whose contract holds `\fresh`, derived from `share/libc/` of
34.0 with the patch set, file and line of each) and an INFO line for each
call to one of them a print shows (§3.5). `-print-libc` is not used: it
would put the library's contracts in the print that C-V15 rule 5 also
reads, with no repair in the overlay for what they hold, and it buys no
soundness while WP takes no fact from them).
C-V10 still asks such a clause to cite a row; it may cite one of a
loop-writable kind. The review of a stub (step 3 review, Gate Φ) is what
stands behind the rule for those forms.

**The preprocessed overlay.** Where the pristine C does not have the
window of rule 1 (the call inside a larger expression, a macro), the
instance cannot be written in the source overlay. With
[`preprocessed-overlay.md`](preprocessed-overlay.md) it can be inserted in
the preprocessed file. An insertion block holds one annotation and two
blocks may not share an offset (I1, I6 of `preprocessed-overlay.md`), and
a ghost and its `check` are two comments before one statement, so the
window cannot be inserted whole. The maintainer chose this form: the
ghost and the `check` are written in the source overlay (or a patch),
before the statement that holds the call, and one `admit` is inserted
after the call, in a block with `at=after` whose anchor is the whole call
statement, so that the annotation starts right after its `;`
(`preprocessed-overlay.md` §3.1). An inserted instance covers one caller
pointer. An anchor on the next statement is not used: that statement may
be absent (the end of a block) or change, and the window of rule 1 is
tied to the call itself. The print of the run holds the window whole;
the source reading (WARN) takes the function from `<log>.ins.c`, the text
of the function in the preprocessed unit that `cc-insert.sh run` writes
beside the log, where the inserted `admit` keeps its citation. The
report is at the `.wp.json` of that log, as for any unit.

### 3.5 Reporting

- `bin/cc-lint.sh --overlay` prints `INFO C-V13 allocator AL<k>: <n>
  instances in <f> functions`.
- For each call a verified print shows to a function of Frama-C's libc
  whose contract holds `\fresh` (`AL_LIBC_FRESH`, the print including its
  header), `INFO C-V13 <print>:<line>: <function> calls <f>, whose contract
  in Frama-C's libc (<header>:<line>) holds \fresh: …`. No WARN or FAIL
  today (§3.4, the limit); the line is the data of the check an allocation
  model of WP will need.
- The `notes` cell of a verdict row whose function holds instances holds
  `fresh: AL<k> x<n>`. No rule reads it: it is for the reader of the
  ledger, and the INFO line is the count of record. Other specs put other
  tags in the same cell; the tag is a separate word and its place in the
  cell is free.
- When WP gets an allocation model, each `admit` becomes a `check`, the row
  leaves `tcb.tsv`, and the `H10.<n>` row is kept as history.


## 4. Files touched

| File | Change |
|---|---|
| `templates/c/skills/model-acsl-sl/references/obligation-kinds.md` | a section *A fresh allocation*: the row, the allocator's contract, the instance, the residual assumption, what an instance does not give |
| `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md` | C-V13 (its six parts, the WP report beside the recipe log), in the rule index and in *Callees* |
| `templates/common/tools/bin/cc-lint.sh` | C-V13 in `Callees` (parts 1 to 5 on the text C-V10 reads, part 6 on the WP report), the INFO line, the rule index of the header |
| `templates/c/skills/model-acsl-monitoring/references/scripts/tcb-check.py` | none here (`KINDS` is `step3-decisions.md`'s) |
| `templates/c/skills/frama-c-internals/` | a note: what WP 34.0 does with `\fresh`, `allocates`, `frees` and `T_alloc` at a call, the cell counting of `Typed`, the `assigns` exemption, the default `allocates \nothing`, with the source lines of §1.2 |
| `templates/c/tools/frama-c-patches/README.md` | the allocation-model item points here for the interim rule |
| `tests/test_depth.py`, `tests/fixtures/alloc-instance/` | the level-1 tests of §6 |
| `sdks/frama-c-sdk/tests/cases/`, `design/frama-c-upstream/` | the reproducer and the draft of §3.1 |


## 5. Out of scope

- The allocation model in WP (the seven points of the patch set's README).
- `free`, `\freeable`, use after free, double free. An instance says
  nothing about them; the row assumes the caller names no released block.
- The `assigns` goal for writes into a new block (README item 13).
- Pools, slabs with constructors, reference-counted caches: a function that
  may return a block the caller can already reach is not an allocator in
  the sense of §2.
- An allocator of the scope (an outline key). Its body is proved against
  its model contract, and a `tcb` clause may state nothing about the result
  of a function of the scope (`obligation-kinds.md`, *The contract of a
  callee*); C-V13 part 1 refuses the row. Its callers' separation goals
  stay open (Q6).
- Separation between two blocks returned by two calls. It follows from two
  instances when the first result is the `obj` of the second call; no rule
  is added.
- The Rust driver.


## 6. Tests and acceptance criteria

Level 1 (no Frama-C), in `tests/test_depth.py` on fixtures under
`tests/fixtures/alloc-instance/` (an overlay, a model, a catalogue with one
`PROVEN` row, an accepted `H10.1` for `AL1`, and a WP report). The report
is hand-written, in the record format of `register.ml:290-331`, with
relative or placeholder values in `file` and `script`: the fixtures go to
a public repository.

1. The well-formed instance of §3.3 (two ghosts, two `check`, the
   declaration, two `admit`) citing an accepted row, with a report that
   holds both `check` as passed: no C-V13 line but the INFO line, exit 0.
   This test, and every test below whose fixture holds an accepted
   `allocator` row, runs with the reserve of the kind lifted (the
   constant of `bin/cc-lint.sh` that `step3-decisions.md` test 20 names
   set as after SDK test 18). With the reserve in place, the same fixture
   gives the reserve's `FAIL C-V12` (`step3-decisions.md` test 20) and
   nothing else changes. The fixture's allocator contract holds the
   explicit `exits \false;` and `terminates \true;`.
2. The window broken, each a separate fixture: no ghost; no `check`; the
   `check` on another ghost; the `admit` naming `obj` instead of the ghost
   (rule 3); a C statement between the `check` and the call; an `assert`
   between the call and the `admit`; the `admit` before the call; the
   `admit`s in another order than the `check`s: `FAIL C-V13`, exit 1, each.
3. An `admit` with a second conjunct (`&& \valid(t)`), without the null
   guard, with `\separated` instead of the base form, or whose left side is
   not `L`: `FAIL C-V13`.
4. The call inside a larger expression (`if (!(t = alloc_zeroed(n)))`, or
   `use(alloc_zeroed(n))`) with an instance around it: `FAIL C-V13`.
5. The called name is not in the row's statement (the instance cites
   `AL1`, the call is to `alloc_other`): `FAIL C-V13`.
6. `L` of another form (`*pp = alloc_zeroed(n);`, `a[i]->m = …`), and `L`
   a local whose address is taken (`&t` elsewhere in the function): `FAIL
   C-V13`.
7. A ghost initialised with `&x` for a local `x` the C never takes the
   address of: `FAIL C-V13`.
8. An `admit` citing an allocator row with a predicate that is not the base
   form; an `admit t != \null ==> \base_addr(t) != \base_addr(o)` citing a
   row of kind `other`; an `admit t != p` after a call to `alloc_zeroed`,
   citing a row of kind `stub`: `FAIL C-V13` (part 4), each.
9. Part 3: a contract on a prototype whose `ensures` is the quantified
   clause, once with `\old(\valid_read(q))`, once with `\at(\valid_read(q),
   Pre)`, once with `\fresh(\result, n)`, once with `\separated(\result,
   g)` for a global `g`, each citing a `stub` row: `WARN C-V13`, exit 0;
   with `--callees`, `FAIL C-V13`. The same quantified clause in a contract
   that also ensures `\valid(\result + (0 .. n-1))`, and once with
   `\valid((char *)\result + (0 .. n-1))`: `FAIL C-V13` without
   `--callees`, each. The same `ensures` citing the `allocator` row on the
   allocator's prototype: `FAIL C-V13` (part 2).
10. Part 2: the allocator's contract with an `allocates \result;` clause,
    or with a clause that cites a `stub` row, or without `exits \false;`,
    or without `terminates \true;`: `FAIL C-V13`. Allowed (no
    C-V13 line): a `void *` allocator with the `char`-view validity clause
    and the `char`-view zeroed content; the same allocator with no validity
    clause; a typed allocator with `\valid(\result + (0 .. n-1))`.
11. Part 1: an `allocator` row naming a function that is an outline key:
    `FAIL C-V13`.
12. Part 6: the report missing; the report with `passed` false for one of
    two split records of `live_AL1_1`; the report with no record of
    `live_AL1_2`; the report only under `probes/H10.1/`; the record with
    `smoke` true: `FAIL C-V13`, each. A `VERIFIED` verdict row with `SA#`
    `-` whose function holds an instance: `WARN C-V13`. A `TOOL-LIMIT` row
    whose evidence is `bugs-to-report/wp-fresh-assigns.md`, with
    `bugs-to-report/wp-fresh-assigns.wp.json` holding both `check`s passed
    and the `assigns` goal not passed: no C-V13 line. The same row without
    that report: `FAIL C-V13`. A function whose verdict row holds
    `dialect: wrap`, with both `check`s passed in the ISO report and
    `live_AL1_1` not passed in `<L>.wrap.<f>.wp.json`: `FAIL C-V13`; with
    both passed in the wrap report: no C-V13 line.
13. A row of kind `allocator` with no accepted `H10.<n>`: `FAIL C-V12`
    (`step3-decisions.md`).
14. The fixture of test 1 without `--model`: no C-V13 line (the rule needs
    the reader of C-V10, as C-V10 does).

Frama-C SDK tests (`sdks/frama-c-sdk/tests/`, run where WP may run). The
goals are the expectations; any other result fails the test.

15. The function of §1.1 in three variants: (a) a typed allocator stub
    (`struct tab *alloc_tab(size_t n)`, fixed-size `cell` array) under
    `Typed`; (b) the `void *` stub with the `char` view
    under `bytes`; (c) variant (a) whose `assigns` clause also names the
    returned block at `Post` (§1.2). With the two instances (`h`,
    `count`): in (a) and (b) every goal proved except the `assigns` goal
    for the writes into `t`, which is expected unproved; in (c) the result
    of that goal is recorded and answers §3.1 question 4. In every
    variant: the `\false` twin unproved, the smoke run without `Doomed`,
    the report records each `live_AL1_<i>` as passed. Variant (a) is also
    run under `Typed+ref` as a reproducer, **not banked** (a banked run
    uses `Typed` or `bytes` only): the reference analysis visits ghost
    statements too and reads `o = h` as a use of `h` by value
    (`RefUsage.ml:625-626`, `:638-655`), so `h` is expected to stop being a
    by-reference formal; `\base_addr` of a reference would be refused
    (`MemVar.ml:463`). The test records whether `h` is still a reference
    and expects nothing about the goals that depend on it. If a separation goal
    stays open in `Typed` or `bytes`, the form of §3.3 is wrong and this
    specification is revised before anything ships.
16. The negative of the `check`: the same function where `obj` is the address of
    a block-scoped local that has left its scope: the `check` goal is
    unproved. A `frees` stub is **not** a negative (it havocs everything,
    §1.2) and the test's README says so; so is a `release` stub with
    `assigns \nothing`, whose `check` is expected to be proved: the test
    records that as the residual assumption of the row.
17. A false frame: the function writes `*h` and claims `assigns *count`.
    The goal for the write to `*h` stays unproved with the instances
    present.
18. The reproducer of §3.1. It guards a change of behaviour: its
    expectations (the twins, the open goals of the four questions) are
    those of stock 34.0, and a later Frama-C or a patch of the set that
    changes one of them fails it, so that §1.2, §1.3 and this
    specification are read again. It holds a libc case, on 34.0 with the
    patch set: a caller of the libc `malloc` (`#include <stdlib.h>`,
    `p = malloc(sizeof(struct tab));`), then `assert p == \null ||
    \separated(p, h);` for a formal `h` and the `\false` twin after the
    call. Expected: the log holds "Unsupported allocates/frees clause"
    and "Call assigns everything" for the call, the separation `assert`
    and the twin unproved. A WP that uses the libc `\fresh` proves the
    `assert` and fails the case: then the limit of §3.4 on the library's
    contracts ends, and `AL_LIBC_FRESH` is the data of its check. Until
    the case is in the SDK, the statement that the libc `\fresh` reaches
    no proof rests on a reading of WP's source.


## 7. Open questions

- **Q1. One row per allocator, or one for the family?** A kernel has dozens
  of entry points over one allocator. Proposed: one row per function named
  in a call site, so that the row's statement has the function's own size
  expression; a row may list several functions when their statements differ
  only by the name. When the name the code calls is a macro, the row names
  the macro and the function it expands to, and part 2 reads the
  prototype of the latter.
- **Q2. A lexical rule against released blocks?** C-V13 could refuse an
  instance on `obj` after a call, in the same function, to a function of a
  declared `deallocator` list. It is not proposed: a block released by a
  caller before the function was entered escapes it, so the row would
  still carry the assumption, and the list would be one more thing to
  keep. The person may ask for it when accepting a row.
- **Q3. `admit`, or an `assert` under a ghost lemma function?** `admit` is
  the honest word and C-V10 already reads it. Some reports count `admit`
  apart from proved goals; check that the gold reports
  (`bin/framac-gen-report.sh`) show it and do not count it as proved.
  **Answered (2026-12-27, measured on Frama-C 32.1):** an `admit` yields no
  WP goal, so no report counts it as proved; the gold report does not show
  it either (`framac-gen-report.sh` has no word of it). The INFO line of
  §3.5 is the count of record. Whether the gold report should list the
  admits is a separate decision, not taken here.
- **Q4. Should auto-wp start the allocation model?** The interim rule keeps
  the trust at one row per allocator, which may be enough for the cc driver
  for some time. The model is the only thing that removes the row, the
  residual assumption and the open `assigns` goals.
- **Q5. Reducibility.** `HARD` is proposed (a tool change removes it). The
  campaign would have called it `IRREDUCIBLE`. With `HARD`, the row stays
  on the list of reduction targets, which is the intent.
- **Q6. An allocator of the scope.** Its callers cannot use an `AL<k>`
  row (part 1). The honest path is a model contract that states the
  allocation in terms WP can check, which needs the allocation model.
  Until then its callers' separation goals stay open. Is that acceptable,
  or should a later revision let such a function's row be accepted once
  its body is `CONFORMS`?
- **Q7. Ship the row before §3.1 question 4 is answered? Decided by the
  maintainer.** C-V13 ships now: parts 3 and 4 forbid the quantified
  clause and an unguarded `admit`, which is worth having on its own. The
  kind `allocator` is reserved until SDK test 18 (the whole reproducer of
  §3.1, all four answers pinned) is in the SDK: until then C-V12 accepts
  no row of kind `allocator`, so no allocator proposal can be accepted.
  The change that adds test 18 opens the kind and states its result in
  the sheet's `Choices` (§3.2): what closes, and whether the `assigns` goal
  of the allocating functions stays open. Until then those functions stay
  `OPEN`; nothing unsound is added. The matching C-V12 change is in
  `step3-decisions.md`.


## Revision history

- **Round 1 (2026-12-26).** The instance states `\base_addr(L) !=
  \base_addr(o)`, with no extent and no cast, after the cell counting and
  the cast rule of `Typed` were read (§1.2). The row's statement carries
  the residual assumption about released heap blocks, which the source
  shows the `check` cannot exclude; the old test 9 (a `release` stub)
  was replaced by a scope-based negative. The caller pointer is copied into a ghost before the `check`,
  and the result lvalue is restricted, so both annotations name one value.
  T5 to T8 of `tcb-check.py` became C-V13 of `cc-lint.sh --overlay`, with
  six parts, a part that finds freshness clauses under any kind, and a
  part that reads the `-wp-report-json` file beside the recipe log. An
  allocator is a function outside the scope. The allocator's contract has
  no `allocates`/`frees`. The id prefix is `AL<k>`. The `assigns` goal for
  writes into the new block is stated as not solved. Tests renumbered;
  level-1 tests added for each part.
- **Round 2 (2026-12-26).** The `assigns` limit is marked expected; the
  `Post`-read `assigns` path is named and tried in §3.1 question 4 and
  test 15(c); the Summary, §3.2 (`Choices`) and new Q7 say what follows if
  the limit stands. A `void *` allocator may carry the `char`-view
  validity and content clauses (C-V13 part 2, test 10), with what `Typed`
  does with them (the call falls back to "assigns everything"). Part 3
  fails the contradictory pair at once and is otherwise WARN, FAIL with
  `--callees`. Part 6 also reads `TOOL-LIMIT` rows and ignores `file` and
  `script`; the fixture report is hand-written. The `Typed+ref` effect of
  the ghost is stated. The `Statement` has no `acsl` block. The WP report
  rule's home is `overlay-ledgers.md`; an inserted instance is read from
  `<log>.ins.c`.
- **Round 3 (2026-12-26).** The report of a `TOOL-LIMIT` row is named
  after its evidence document and holds the run that shows the open goal;
  part 6 reads only the `check`s there; two level-1 cases added to test
  12. The contradictory-pair trigger of part 3 matches any `\valid` or
  `\valid_read` whose argument holds `\result`, the `char` view included
  (test 9).
- **Round 3, addendum (2026-12-26).** The `admit` block of an inserted
  instance uses `at=after` anchored on the whole call statement.
- **Round 3, addendum 2 (2026-12-26).** `Typed+ref` is no longer reasoned
  about for banked overlays (a banked run uses `Typed` or `bytes`); it
  stays a reproducer variant of test 15, stated as not banked.
- **Round 3, addendum 3 (2026-12-26).** For a function banked in wrap mode
  (`dialect: wrap`), part 6 reads the wrap report `<L>.wrap.<f>.wp.json`;
  test 12 has the case.
- **Round 3, addendum 4 (2026-12-26).** Q7 decided by the maintainer:
  C-V13 ships now; the kind `allocator` is reserved until test 18 is in
  the SDK, and the change that adds it opens the kind. Summary updated.
- **Round 3, addendum 5 (2026-12-26).** The allocator's contract states
  `exits \false;` and `terminates \true;` explicitly (part 2, tests 1 and
  10). Level-1 tests with an accepted `allocator` row run with the reserve
  of the kind lifted; with it in place they give the reserve's `FAIL
  C-V12`.
- **Round 3, addendum 6 (2026-12-26).** The fixed `Statement` says that
  the call returns, matching `exits \false;` and `terminates \true;`.
- **Implementation (2026-12-27).** C-V13 parts 1 to 6, the INFO line, and
  of C-V12 the reserve of the kind and test (a) for an `allocator` row
  (behind the constant `ALLOCATOR_RESERVED` of `bin/cc-lint.sh`). Measured
  on Frama-C 32.1: a code annotation comment holds one code annotation
  ("Only one code annotation is allowed per comment"), so the two `check`s
  and the two `admit`s of the example of §3.3 are one comment each (rule 1
  already allows it; C-V13 reads both forms); `terminates` comes before
  `assigns` and `ensures` in a contract; the report records a check
  `live_AL1_1` of `g` with the property `g_check_live_AL1_1`. Since an
  insertion block holds one annotation and two blocks may not share an
  offset (I1, I6 of `preprocessed-overlay.md`), the inserted form of §3.4
  ("two blocks") cannot be written: an inserted instance keeps its ghost
  and its check in the source and inserts one `admit` (`at=after`), so it
  covers one caller pointer. The zero-size result form is written right
  after `bytes`. A row names one function (Q1 is not decided).
- **Implementation, review round 1 (2026-12-27).** Parts 2 to 5 read the
  verified print of each banked run (`<log>.print.c`, bound by the
  `print-sha256` of its last record, as C-V15 rule 5 reads it), so that a
  macro, a ghost-nested annotation, a declaration in any spelling and a
  merged contract are read as Frama-C elaborated them; a banked log with
  no verified print fails; the `// tcb:` citations are read in the source
  and bound to the print by the allocator's name and by an instance's
  function and label; the source reading stays as an early WARN (§3.4,
  *What the rule reads*). Part 3 reads every contract that is not on the
  definition of an outline key, and the pair through `\let` and
  `\at(…, Post)`. Parts 3 and 4 read any `\base_addr`, not only one beside
  `!=`. Part 2 counts the cells of a typed clause exactly. Part 5: one
  annotation per `check` and per `admit` (§3.3 example and rule 1), `x` of
  rule 5 declared in the function, a `&x` after a cast taken, and rule 6
  (no other annotation names `live_AL` or `fresh_AL`). Part 6: the report
  of the last record of the log, bound by `wp-json-sha256=` on its
  `cc-out:` line (`cc-insert.sh run` removes the report before every run;
  the gate checks the binding), the property matched exactly (the 32.1
  spelling; SDK test 15 pins 34.0's); a `TOOL-LIMIT` row's report is bound
  to no run and is not read, the function's checks being shown by a banked
  row; a function with an instance that no banked row names is a WARN.
  §3.2 lists the clauses in the order Frama-C accepts. §3.4, the
  preprocessed overlay: the maintainer chose the implemented form (ghost
  and check in the source, one inserted `admit` `at=after` the call, one
  caller pointer per inserted instance). Q3 answered. C-V12: an `H10.<n>`
  id that occurs twice fails.
- **Implementation, review round 2 (2026-12-27).** The print's logic
  symbols are the whole table of Frama-C 32.1's printer (its sources
  cited in §3.4), `\in`, `^^` and `\pi` included; a character out of it
  fails only in an overlay with an allocator row or a freshness fact.
  §3.2: the size and the bounds are read with the precedence of C and
  compared as normalised trees; what the reader does not take fails.
  §3.4, *What an existing campaign sees*: a log with no run record is
  WARN, FAIL with `--callees`, FAIL with an allocator row, and the pair of
  part 3 and the admits of part 4 fail in its source text. Part 4: in the
  source a freshness admit citing another row fails. Part 3 names the
  function and does not read a contract on a declaration of an outline key
  that the files read define. The limit names any `axiom`, and the
  contracts of Frama-C's library, which the print does not hold (measured:
  `#include "stdlib.h"` in their place), where the text said part 3 read
  them.
- **Implementation, review round 3 (2026-12-27).** Part 3 does not read a
  contract on a declaration of an outline key only in the file that
  defines the key (the print, or a source file); a declaration in another
  file is read (with no verified print, its pair fails). Constants are
  read as C reads them (`010` is 8) and a text the parser cannot read is
  no expression. The limit on the library's contracts states its reason
  (WP 34.0 translates neither `\fresh` nor `allocates`, read in its
  source), the case of SDK test 18 that measures it, and what ends it; the
  maintainer kept the print without `-print-libc`. `AL_LIBC_FRESH` and an
  INFO line per call to one of its functions (§3.5).
- **Implementation, review round 4 (2026-12-27).** With no verified print,
  part 3 skips only a contract on a definition: the same-file rule holds
  for a print, whose definitions are real, and for the early WARN of the
  source (a definition under `#if 0`, or in the other branch of an
  `#ifdef`, is not one). The reason of the library limit names
  `realpath`'s `\fresh` without `allocates`, and the facts its end must
  weigh (`\freeable(\result)`, `allocates` without `\fresh`).
- **Implementation, review round 5 (2026-12-27).** With no verified print,
  the source pass of part 3 skips nothing: no reading of the text can
  tell a definition from a declaration the preprocessor makes of it. A
  freshness pair on the real definition of an outline key, under a log
  with no run record, then fails until the unit is run again (§3.4, *What
  an existing campaign sees*); WP 34.0 cannot have proved it
  (`LogicSemantics.ml:928-930`).
