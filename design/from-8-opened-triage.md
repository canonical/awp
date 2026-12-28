# Triage of the eight open decisions of a `--driver cc` campaign

**Status: triage note, brought up to date on 2026-12-28 (§6).** It sorts
what a long campaign left for its person into what is a change to auto-wp
and what belongs to that campaign only. Each change has a specification of
its own in this directory; this note only points to them, and has no
requirement of its own to implement. Where each specification stands, on
`main` or still to come, is §6.

**The source (src).** A note written at the end of a long `--driver cc`
campaign on a Linux kernel subsystem. It lists eight decisions that step 3
(the WP proof that the C enforces the Rocq model) could not take alone,
each with its choices and a recommendation. The note and the campaign's
records are not in this repository. They are cited here by section number
(src §1 to §8) and in general terms. Nothing about the code under
evaluation is repeated here or in the specifications: the examples are
invented.

**How the facts were checked.**

- auto-wp: by reading the files of this repository at the commit this
  branch starts from. Each claim names its file. Where a generated project
  has a shorter path, the repository path is given once:
  `bin/cc-lint.sh` is `templates/common/tools/bin/cc-lint.sh`,
  `bin/heavy` is `templates/common/tools/bin/heavy`,
  `bin/cc-baseline-verify.sh` is
  `templates/c/tools/bin/cc-baseline-verify.sh`, and `tcb-check.py` is
  `templates/c/skills/model-acsl-monitoring/references/scripts/tcb-check.py`.
- Frama-C and WP: by reading the 34.0 sources, from the release archive whose
  sha256 is pinned in `templates/c/tools/bin/fetch-sources.sh`. Line numbers
  are those of 34.0. Frama-C was not built, and WP and the provers were not
  run. A statement about what WP would do is a prediction, marked
  "expected".
- GCC: compile-and-run checks and one preprocessing check on GCC 15.2.0,
  x86_64. They are quoted where they are used.
- What the campaign met is as src reports it. It was not reproduced here,
  and it is marked "reported".


## 1. The eight decisions

| # | Decision (src) | General or specific | Specification |
|---|---|---|---|
| 1 | assume GCC's `__builtin_add_overflow` | general, **already addressed** | patch 0016 (on `main`). Not specified again |
| 2 | a new allocation is separate from the caller's objects | general | [`wp-allocation-freshness.md`](wp-allocation-freshness.md); [`heavy-cap-and-ceiling-gate.md`](heavy-cap-and-ceiling-gate.md) (the same blocked gate as decision 3) |
| 3 | one bitwise fact that no prover closes | general, in two parts | [`wp-cbits-mask-partition.md`](wp-cbits-mask-partition.md) (the lemmas and the rule for adding one); [`heavy-cap-and-ceiling-gate.md`](heavy-cap-and-ceiling-gate.md) (why Coq could not be tried) |
| 4 | a contract for an inline-assembly statement | general; the instance is removed by a patch, the class remains | [`compiler-level-trust.md`](compiler-level-trust.md) |
| 5 | signed overflow that the build defines as wrapping | general | [`build-dialect.md`](build-dialect.md) |
| 6 | annotations inserted in the preprocessed file | general | [`preprocessed-overlay.md`](preprocessed-overlay.md) |
| 7 | a model state that stands for a function-local `static` | general in its mechanism; the ruling itself is the campaign's | [`gate-phi-object-bindings.md`](gate-phi-object-bindings.md) |
| 8 | who decides which values of a runtime setting the evaluated configuration covers | general in its mechanism; the answer is the campaign's | [`configuration-requirements.md`](configuration-requirements.md) |
| all | how the decisions were put to the person, and how an answer is recorded | general | [`step3-decisions.md`](step3-decisions.md) (for decision 7, only a link that WP does not prove; the rest has a row already, §2) |

### Decision 1: already addressed

Stock Frama-C 34.0 gives the three GCC builtins `__builtin_add_overflow`,
`__builtin_sub_overflow` and `__builtin_mul_overflow` no semantics. The
specification of patch 0016 covers all three: it types each call from its
three arguments and gives it GCC's definition as a contract. The
campaign's assumed prototypes then disappear instead of becoming trusted
entries, the one for the multiplication builtin as well as the one this
decision is about. What remains general after 0016 is the rule that made
the campaign ask: a call that Frama-C accepts with no semantics is trust
that no ledger names. That rule is C-V15 in `compiler-level-trust.md`
(§3.3 there; the problem is in §1.2).

### Decision 2: general

A function that allocates a block and fills it needs the block to be
disjoint from what its caller holds. WP 34.0 translates neither `\fresh` nor
`allocates` (`plugins/wp/src/LogicSemantics.ml:881`,
`plugins/wp/src/cfgCalculus.ml:162-187`). The README of the patch set
scopes the real fix, an allocation model in WP, as "not started; too large
for one session" (`templates/c/tools/frama-c-patches/README.md`, *Specs
not implemented here*). The specification does not design it. It adds one
row of the person-only kind `allocator` per allocator function (§3.2), a
fixed instance form at each call site whose side condition WP proves
(§3.3), and rule C-V13 (§3.4), so that the trusted base does not grow with
the number of call sites. The row states in words that the caller names no
block released before the call: WP 34.0 cannot tell such a block from a
live one.

Expected, to be confirmed by the reproducer of §3.1 there: the instance
does not prove an `assigns` clause for writes into the new block. A
function of that shape then leaves that goal as `TOOL-LIMIT`, which C-V13
reads. The kind `allocator` is reserved until SDK test 18 of that
specification is in the SDK: until then C-V12 accepts no `allocator` row,
and no `allocator` proposal is put to a person (Q7 there, decided).

src §2 also reports the blocker of decision 3; that part is
`heavy-cap-and-ceiling-gate.md`.

### Decision 3: general, two changes

- The fact is a mask partition, `(y & m) | (y & ~m) == y`. auto-wp already
  ships bitwise lemmas for WP's `cbits` theory
  (`templates/c/tools/frama-c-patches/wp-cbits-bound-lemmas/`). The
  specification writes down the admission rule for a lemma of the prover
  theories (§2), and adds three lemmas, the partition of an integer by a
  mask and its complement (unbounded, and for 32 and 64 bits), each with a
  Coq proof over `Z` (§3). A row of the README compares the axiom with its
  `Z` proof: `mechanical` when Coq checks the generated statement, or by a
  person otherwise (§2.3). A bit fact over the integers is never a proposal
  of kind `toolchain` (§4.4), so "add an unproved axiom to the toolchain"
  is not a choice a campaign offers its person again.
- The campaign could neither close the goal nor file it as a tool limit,
  because the gate that guards a tool-limit claim requires a Coq attempt
  (`templates/common/skills/sl-internal/scripts/no_ceiling_gate.py`) and,
  as reported, the per-process address-space cap of `bin/heavy` stopped
  Coq from starting, so that attempt could not be made. The attempt is what
  the gate asks for, not a proof: a Coq script through WP is not expected
  to prove the partition on the stock theory
  (`wp-cbits-mask-partition.md` §4.1), and the attempt stays mandatory
  (§4.5 there). A gate that requires what a resource rule forbids is a
  defect of auto-wp. `heavy-cap-and-ceiling-gate.md` gives the person a
  setting for Coq's own cap (`config/heavy.conf`, §2.1), runs Coq jobs
  under it (§2.2), checks through WP that the provers can start
  (`bin/framac-heavy-selfcheck.sh`, §2.3; `bin/heavy` re-executes itself
  under `env -i` with a listed environment, so that a caller's variables
  cannot change the answer, §2.2), and gives the gate a third answer, `BLOCKED`,
  with one line for the person however many goals wait (§2.4, §2.5, rule
  C-V21).

### Decision 4: general; the instance goes, the class remains

Frama-C writes a contract for every extended `asm` statement that has no
statement contract of its own, and WP assumes its `assigns`
(`src/kernel/internals/typing/asm_contracts.ml:175-183`). For a pointer
input the range is unbounded, and WP aborts (`asm_contracts.ml:64-75`,
`plugins/wp/src/MemTyped.ml:1079-1082`). The specification:

- passes `-no-asm-contracts` in every banked run, so that Frama-C
  generates no contract and the only `asm` trust is written text (§3.1);
- makes a written contract `assigns` only, citing a row of the person-only
  kind `compiler` (§3.2), checked by C-V14 and C-V15 (§3.3);
- adds patch **0017** (§3.4). It rewrites an extended `asm` with an empty
  template and a tied operand into an assignment (or into nothing), only
  when the C conversion keeps the bits: two integer types of the same
  integer kind, two pointers, or a pointer and an unsigned integer other
  than `_Bool` of the size of a pointer. Any other pair stays an `asm`.

By §3.4 the campaign's own case is of that form and needs no row once the
patch is in (expected). As for decision 1, the instance is removed by a
patch and the class remains. Whether the patch is wanted, or every `asm`
should be a row, is Q1 there.

### Decision 5: general

Frama-C's own reading of a compilation database keeps only `-I`, `-D`,
`-U`, `-include`, `-std=` and their kin
(`src/kernel/services/ast_queries/json_compilation_database.ml:26-37`), and
auto-wp's onboarding carries the same group. A flag that changes the
meaning of the code (`-fwrapv`, `-fno-strict-overflow`, `-funsigned-char`,
`-fshort-enums`) reaches nothing: WP proves ISO C with the machdep's
defaults, and the code is compiled as something else. The specification:

- derives a dialect record per unit from the recorded compilation (§3.4),
  with a shipped flag table (§3.3); an `unknown` flag blocks the unit under
  the cc driver;
- applies `machine` flags to every unit, with a compile-time probe of the
  generated machine model (§3.5);
- verifies every function in ISO mode first, and allows wrap mode
  (`-no-warn-signed-overflow`) per function (§3.6). Patch **0018** (§3.7),
  which keeps the guard of `INT_MIN / -1` under that option, is a hard
  condition of wrap mode: without it, no wrap mode, and the function stays
  in ISO mode;
- checks the record and the runs with C-V16 and C-V17.

A flag that an option maps exactly adds no trust. Only reliance on a
`defines-unmapped` flag gives a `compiler` row (§3.10;
`step3-decisions.md` §3.2 says the same). Who allows wrap mode is Q1 there;
the proposed answer is the loop, when §3.6 holds.

### Decision 6: general

With Frama-C's default preprocessing (`gcc -C -E -I.`,
`src/kernel/internals/runtime/system_config.mli:75-80`), a comment in a
`#define` is dropped, so ACSL cannot be attached to code that a macro
builds. The campaign inserted annotations in the preprocessed file and
checked the result itself. The specification makes that a second form of
the overlay: an insertion file per unit, applied by one shipped script,
`bin/cc-insert.sh`, which records each run; the gate rebuilds the text and
compares (§3.1 to §3.4, rule C-V18). No row of `tcb.tsv` is added, and no
decision per campaign is proposed (§3.6, Q1).

The `-CC` route was weighed. Checked on GCC 15.2.0: with `-CC`, a block
comment in a macro body reaches every expansion, with the macro's
parameters not substituted inside it. The specification rejects that route
and refuses an annotation added inside a `#define` (§3.3).

The same specification fixes what a banked run may pass: an allow-list of
exact option names and values, `templates/c/tools/bin/cc-run-options.txt`,
which also pins by sha256 each library a run may load (§3.2). In version 1
`-cpp-command` is refused (Q11) and a goal proved by Coq is not banked
(Q10).

### Decision 7: general in its mechanism

The question was whether a state of the model may be bound to a C object
that no source-level ACSL can name (a `static` declared inside a function,
for example by a macro). The ruling is the campaign's. The mechanism is
general: a code-blind spec author can never name such an object, Frama-C
gives it a name only after parsing
(`src/kernel/internals/typing/cabs2cil.ml:8794-8811`), and the frame files
of the overlay can list only struct fields
(`templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md`,
*Members and the frame*). The specification separates three questions:

- the fidelity of a binding, a person's ruling under Gate Φ (`H5`), kept
  in a ledger `bindings.tsv` (§3.2);
- the link, that the ghost equals the object: a goal WP proves, or, while
  it is not, a row of the person-only kind `binding` under an accepted
  `H10.<n>` of class `trust` (§3.2, `step3-decisions.md` §3.2); rule C-V20
  (§3.3);
- the mechanism by which a contract names the object, decided by a
  reproducer first (§3.1, Q1). With 34.0 every link is unproved today.

### Decision 8: general in its mechanism

The question is a general one: who may decide which values of a runtime
setting (a module parameter, a sysctl, a boot option) the evaluated
configuration covers. The answer for the campaign's setting is the
campaign's and is not discussed here.

What auto-wp has: obligation kind K5 covers build-time configuration only
(`templates/c/skills/model-acsl-sl/references/obligation-kinds.md`).
Decision `H1` sets the TOE boundary to "everything in scope under the
shipped configuration", and a smaller TOE waits for the person
(`templates/common/skills/cc7-sl/references/decisions.md`). But "shipped
configuration" is not defined for a runtime setting
(`configuration-requirements.md` §1.2). The line between the two is
whether the build fixes the value: a `-D` or a symbol of the build's
configuration is build-time; a module parameter, a sysctl or a boot option
is runtime, even when it is read only once at start.

The risk is general: a restriction of the evaluated configuration can make
a proof pass without the evaluation seeing it, so only a person may make
one. The specification:

- keeps a register of configuration objects (§3.1); every value of a
  runtime object is in scope by default;
- adds rule C-V19 (§3.2), which refuses the restrictions it can read: a
  clause that names a registered runtime object, directly or through
  definitions and macros; a contract that is assumed rather than proved;
  a `-D` of such an object; and `-main`, which never banks (`-lib-entry`
  is the only entry option). What it cannot see is Gate Φ's (§3.5);
- lets a restriction enter only as a row of kind `configuration`: in depth
  format 2 from an `A<n>` line that a person approves with the
  architecture, in format 1 and for a legacy model through a proposal a
  person accepts (§3.3). In depth format 2, when no source states the
  requirement, it does not enter (Q7 there, decided: answer (ii), §4);
- carries an accepted requirement to the Security Target and the guidance
  (§3.4, rule C-C24).


## 2. The pattern across the eight

Three things are common to the decisions and are not about any one of
them. They are the subject of [`step3-decisions.md`](step3-decisions.md).

1. **There is no row for most of them.** `DECISIONS.md` has `H1` to
   `H9.<n>`, `L#` and `O#`
   (`templates/common/skills/cc7-sl/references/decisions.md`,
   `report-format.md`). For decisions 1 to 6, and for a requirement on the
   configuration (decision 8), none fits "a new kind of trust that step 3
   proposes and that only a person may take". The standing rule says the
   loop never takes one (`templates/c/skills/time-loop/references/cc-cycle.md`,
   *The rigor rule*), and stops there. The campaign wrote a file of its own.
   Decision 7 is mostly different: it is an input to Gate Φ, which has its
   row (`H5`); what is missing there is a ledger, not a row. Only a link
   that WP does not prove is new trust, and it takes the route of the
   others. The general point: where a decision already has a row, a side
   note does not ask it again; the person answers in that row.
2. **The answer path was the conversation.** The note asked for a reply
   such as "2: a, 5: b", which the agent would then copy into its state
   file. Every `H#` decision of the driver is a row that only a person
   writes, and rule C-C17 refuses a `By` cell an agent signs with.
3. **The summary was written by hand.** What each decision blocks was
   counted by the agent. The catalogue and the verdict ledger already hold
   that information.

`step3-decisions.md` answers the three with one row family, `H10.<n>`, of
two classes in version 1, `trust` and `configuration` (a class for a way
of building the overlay is its Q7, not in version 1); one sheet per row
under `PREFIX-acsl/decisions/` (§3.3); `bin/cc-lint.sh --proposals`, which
computes what each proposal blocks (§3.4); and rule C-V12.

More points come from the same source and are folded into the
specifications instead of getting one each:

- **A probe is not a verdict.** A diagnostic run that adds the proposed
  clause, with a `\false` twin that stays unproved, is good evidence and is
  never banked (`step3-decisions.md` §3.5).
- **Nothing is banked before the decision.** src counted goals proved
  through a clause or a mechanism not yet accepted, to be withdrawn on
  refusal. While a row is not decided, nothing is taken
  (`step3-decisions.md` §3.1).
- **A refused request is not asked again in a narrower form.** src put a
  refused exception to the memory cap again, for fewer goals.
  `step3-decisions.md` §3.1 treats a narrower form of a rejected request
  as the same request, and `heavy-cap-and-ceiling-gate.md` §2.4 reduces a
  blocked lever to one line, however many goals wait for it.
- **A gap is not an equal choice.** Where a branch shrinks the trusted base,
  the standing rule "the reducing branch is pre-authorised" (`cc-cycle.md`)
  says the loop does not present "accept the gap" beside it as an equal
  choice. src recommended the trust-adding choice in some sections. The
  sheet has the sections *What would remove the need* and *Recommendation
  (advisory)* for that reason (`step3-decisions.md` §3.3).
- **`tcb.tsv` has no kind for what only a person may accept.** Its kinds
  are `idealization`, `stub`, `frame`, `concurrency` and `other`
  (`bin/cc-lint.sh`, `tcb-check.py`). `step3-decisions.md` §3.2 adds five
  person-only kinds: `compiler`, `allocator`, `toolchain`, `binding` and
  `configuration`. `toolchain` is reserved in version 1: no banked run can
  load an overlay file of its own, so the kind has no object (Q8 there).


## 3. What is campaign-specific

- The choice in each decision: which option the person takes.
- Decision 7's ruling and decision 8's answer, as said above.
- The goal counts, the cycle numbers and the function names of src.
- The value of the memory cap that the campaign's person chose. The
  general points, that a gate required what the cap forbade and that a
  refused exception is not asked again, are in
  `heavy-cap-and-ceiling-gate.md` and `step3-decisions.md`.


## 4. Decided by the maintainer

- Coq is refused in banked runs in version 1 (`preprocessed-overlay.md`
  Q10).
- `-cpp-command` is refused in version 1 (`preprocessed-overlay.md` Q11).
- No WP cache in banked runs (`preprocessed-overlay.md` Q9).
- The kind `toolchain` is reserved (`step3-decisions.md` Q8), and so is
  `allocator` until SDK test 18 is in the SDK (decision 2).
- No person-supplied `A<n>` line: in depth format 2 a configuration
  requirement enters only from a source (`configuration-requirements.md`
  Q7).
- A stub carries explicit `assigns`, `exits` and `terminates`; a generated
  clause fails C-V15 (`compiler-level-trust.md` Q6).


## 5. Order, numbers and shared parts

- `step3-decisions.md` comes first: the others use its row family
  `H10.<n>` and its kinds of `tcb.tsv` (`gate-phi-object-bindings.md` for
  the kind `binding` only; `preprocessed-overlay.md`,
  `heavy-cap-and-ceiling-gate.md` and `wp-cbits-mask-partition.md` add no
  kind, and the last uses no `H10.<n>`).
- `preprocessed-overlay.md` defines what the others read of a banked run:
  the `frama-c-run:` record (its Q6) and the allow-list
  `cc-run-options.txt`. `compiler-level-trust.md`, `build-dialect.md`,
  `wp-cbits-mask-partition.md` (§4.4) and `configuration-requirements.md`
  (`-main`) rely on them.
- `compiler-level-trust.md` (an `asm` statement that a macro builds) and
  `gate-phi-object-bindings.md` (a lifted `static`) need
  `preprocessed-overlay.md` where the statement or the object comes from a
  macro.
- `gate-phi-object-bindings.md` §3.5 names a configuration requirement as
  one of the exits for an unmodelled write, so that exit needs
  `configuration-requirements.md`. Their Gate Φ checks read the same
  print, `<log>.print.c` of the banked run.
- `build-dialect.md` §3.12 and `configuration-requirements.md` §3.6 both
  edit the K5 paragraph of `obligation-kinds.md`. They are compatible; the
  sentence that a K5 row is never about a runtime object must survive both.
- `wp-cbits-mask-partition.md` and `heavy-cap-and-ceiling-gate.md` are two
  answers to one blocked goal. The lemmas help alone. The Coq attempt that
  the ceiling gate requires needs Coq to start, so it needs
  `heavy-cap-and-ceiling-gate.md`. A goal that only Coq proves is not
  banked in version 1 (`preprocessed-overlay.md` Q10).
- `wp-cbits-mask-partition.md` §4.2 reads the WP report of a banked run
  that `wp-allocation-freshness.md` defines.
- **Patch numbers.** When this note was written, `main` had patches up to
  0015, and 0016 was the patch of decision 1. This series adds **0017**,
  the `asm` that copies a value (`compiler-level-trust.md` §3.4), and
  **0018**, the division guard that does not depend on
  `-warn-signed-overflow` (`build-dialect.md` §3.7). They touch different
  files. If another patch lands first, they take the next free numbers in
  that order. As implemented: 0016 and 0017 are on `main`; 0018 is still
  reserved for `build-dialect.md`
  (`templates/c/tools/frama-c-patches/README.md`); 0019, the
  `annot:missing-spec` warning for a body-less builtin, was added by
  `compiler-level-trust.md` (§3.6; rule 5 of §3.3 uses it).
- **Rule ids.** C-V12 (`step3-decisions.md`), C-V13
  (`wp-allocation-freshness.md`), C-V14 and C-V15
  (`compiler-level-trust.md`), C-V16 and C-V17 (`build-dialect.md`), C-V18
  (`preprocessed-overlay.md`), C-V19 and C-C24
  (`configuration-requirements.md`), C-V20 (`gate-phi-object-bindings.md`),
  C-V21 (`heavy-cap-and-ceiling-gate.md`). C-C23 is taken by another
  specification. C-C17 is extended, not renumbered.


## 6. Where each decision stands (2026-12-28)

Checked against `main` at the merge of #110. The implementation of
`step3-decisions.md` is on the branch `impl/step3-decisions`, not yet
merged; `build-dialect.md` is still to come, and `heavy-cap-and-ceiling-gate.md`
and `gate-phi-object-bindings.md` are not in this series. A pull request number is that of the implementation, not of the
specification (the nine specifications and this note reached `main` in
#102). Patch 0016 is cited by number only, as decided (revision history,
*Maintainer decisions*).

| # | Specification | State |
|---|---|---|
| 1 | patch 0016 | **on `main`**. The general rule it left, C-V15, is on `main` with `compiler-level-trust.md` (#107) |
| 2 | `wp-allocation-freshness.md` | **on `main`** (#109): C-V13, the kind `allocator`, still reserved (`ALLOCATOR_RESERVED`), the `wp-json-sha256=` digest of the run record. The SDK tests that lift the reserve are still to come |
| 2, 3 | `heavy-cap-and-ceiling-gate.md` | **to come**, not in this series of implementations: `config/heavy.conf`, `bin/framac-heavy-selfcheck.sh`, `BLOCKED`, C-V21 |
| 3 | `wp-cbits-mask-partition.md` | **on `main`** (#108): the three partition axioms with their proofs over `Z`, the admission rule and its gate. Before the lemmas ship, every SDK build stops until a person adds a login to `SIGNERS` and signs the `PENDING-PERSON` cells, and the WP checks on 34.0 (the reproducer, the no-regression comparison) are still to be run |
| 4 | `compiler-level-trust.md` | **on `main`** (#107): `-no-asm-contracts`, the kind `compiler`, C-V14, C-V15, patches 0017 and 0019. C-V12 test (f) comes with `step3-decisions.md` (branch `impl/step3-decisions`). The SDK tests still have to run on a rebuilt SDK image |
| 5 | `build-dialect.md` | **to come**: the dialect record, the flag table, wrap mode, patch 0018, C-V16, C-V17 |
| 6 | `preprocessed-overlay.md` | **on `main`** (#103): `bin/cc-insert.sh`, the `frama-c-run:` record, `cc-run-options.txt`, C-V18 |
| 7 | `gate-phi-object-bindings.md` | **to come**, not in this series of implementations: `bindings.tsv`, C-V20. The word `binding` of `tcb.tsv` and its acceptance by C-V12 come with `step3-decisions.md` |
| 8 | `configuration-requirements.md` | **on `main`** (#110): the register `configuration.tsv`, C-V19, C-C24, the kind `configuration` and the part of C-V12 that it needs |
| all | `step3-decisions.md` | **implemented, not merged** (branch `impl/step3-decisions`): the rows `H10.<n>` and C-C17 for every class, the sheets under `PREFIX-acsl/decisions/`, `bin/cc-lint.sh --proposals`, the rest of C-V12 (test (a) for class `trust`, tests (b) to (f)), the kinds `toolchain` (reserved, `TOOLCHAIN_RESERVED`) and `binding`, `--delta` §3.9. Q1 to Q4, Q6 and Q7 stay open |

Rule ids, as above: C-V13, C-V14, C-V15, C-V18, C-V19 and C-C24 are on
`main`; C-V12 is in part on `main` (#109: the acceptance check of an
`allocator` row, unused while the kind is reserved; #110: class
`configuration`), the rest implemented on the branch `impl/step3-decisions`
with `--proposals`; C-V16, C-V17, C-V20 and C-V21 are to come. Of the five
person-only kinds, `compiler`, `allocator` (still reserved) and
`configuration` are on `main`; `toolchain` (reserved) and `binding` are on
that branch, `binding` without its finding rule C-V20.


## Revision history

- Round 1. Confidentiality: the target system and the campaign dates are
  no longer named; decision 8 is described only as a general question and
  mechanism, with no statement about what the campaign's proofs gave; the
  header no longer says the eight "cap or block" step 3. Decision 1: the
  three builtins, and the rule is C-V15 (§3.2), not §3.3. Decision 2 also
  maps to `heavy-cap-and-ceiling-gate.md`. Decision 4: the instance is
  removed by patch 0017, the class remains; the generated contract is for
  a statement with no contract of its own. Decision 5: the machdep's
  defaults, wrap mode per function, and the trust position. Decision 6:
  the sentence is qualified to the default preprocessing, and the `-CC`
  route is described as weighed. Decision 7 has a row (`H5`). Decision 8
  uses the wording of `H1` and says which side a boot or load-time setting
  falls on. §2: point 1 restricted, point 2 says `H#`, four general points
  added. §4: three dependencies added, patch numbers assigned. Repository
  paths given once; what the campaign met is marked as reported.
- Round 2. Decision 6: the gate accepts a block in a `#define` only when it
  is added on an existing line. Decision 5: the section of
  `build-dialect.md` that holds the rule is §3.6, and the position is
  settled only once that file's Q1 and `step3-decisions.md` §3.2 are. After
  the revision of `gate-phi-object-bindings.md`: decision 7 says that an
  unproved link is a `tcb.tsv` row of kind `binding` under an accepted
  `H10.<n>`; the table row "all", §2 point 1 and §4 no longer exclude that
  specification from `H10.<n>`. The reference to the patch-0016
  specification was kept for the person to decide; the maintainer then
  chose the number only (see below).
- Round 2, second change. Decision 3: the specification adds three lemmas,
  proved over `Z`; the cap stopped the Coq attempt that the gate requires,
  which is not expected to prove the partition through WP.
- Round 3, after the nine specifications were final. The map follows them
  as they stand: decision 1 cites C-V15 in §3.3; decision 2 names the
  `allocator` row, C-V13, the expected `TOOL-LIMIT` exit and Q7; decision 3
  names the `mechanical` comparison, the mandatory Coq attempt and the
  parts of `heavy-cap-and-ceiling-gate.md` (`config/heavy.conf`, the
  selfcheck and its `env -i` re-execution, `BLOCKED`, C-V21); decision 4
  names `-no-asm-contracts` and patch 0017 (§3.4) with its accepted pairs;
  decision 5 names patch 0018 (§3.7) as a hard condition of wrap mode and
  the `defines-unmapped` rule; decision 6 says the `-CC` route is rejected
  and an annotation in a `#define` refused, and names the allow-list, the
  refused `-cpp-command` and Coq not banked in version 1; decision 7 names
  the three questions and C-V20; decision 8 names C-V19 and `-main`. §2
  says what `step3-decisions.md` adds (two classes in version 1, the sheet
  path, five person-only kinds). §4 lists the shared parts, the patch
  numbers with their sections and the rule ids.
- Round 3, review. §4: `wp-cbits-mask-partition.md` is among the
  specifications that add no kind. Decision 3: the `env -i` re-execution is
  cited in `heavy-cap-and-ceiling-gate.md` §2.2. Two extra blank lines
  removed before §1.
- Consistency round. §2: `toolchain` is reserved in version 1. §4: the
  Gate Φ checks read `<log>.print.c` of the banked run.
- Maintainer decisions. Patch 0016 is cited by number only, with no file
  name and no pull request number. The kind `allocator` is reserved until
  SDK test 18 of `wp-allocation-freshness.md` is in the SDK. A new §4
  lists what the maintainer decided; the old §4 is §5.
- Consistency round 3. Decision 8: Q7 of `configuration-requirements.md` is
  given as decided (answer (ii)), not as a question.
- Implementation status. The note has no requirement of its own: each
  decision is carried by its specification. The status line no longer says
  that nothing is implemented; decision 1 and §5 say that patch 0016 is on
  `main` and that 0019 was taken by `compiler-level-trust.md`; a new §6
  says, for each decision, what is on `main`, what is in an open pull
  request and what is to come.
- Implementation status, review 1. Patch 0016 is again cited by number
  only, as the maintainer decided; #102 added nine specifications and this
  note; 0019 is specified in `compiler-level-trust.md` §3.6; §6 says that
  #107 waits for a rebuilt SDK image and #108 for a person's `SIGNERS`
  entry, the `PENDING-PERSON` signatures and the WP checks on 34.0.
- Implementation status, review 2. #109 is merged: §6 gives
  `wp-allocation-freshness.md`, C-V13, part of C-V12 and the kind
  `allocator` (still reserved) as on `main`, checked at the merge of #109.
- Implementation status, review 3. #110 is merged: §6 gives
  `configuration-requirements.md`, C-V19, C-C24, the `configuration` part
  of C-V12 and the kind `configuration` as on `main`, checked at the merge
  of #110; no implementation of the series is in an open pull request.
