# Review of `design/rust-cc.md` — round 5

**Date: 2026-12-30.** Reviewed: `design/rust-cc.md` at commit `24d341e`
(2098 lines, revision 5), on the branch `design/rust-cc`. Round 4 is
`git show fa75fc4:design/rust-cc-review.md` (1 blocker, 4 should-fix, 8
nits). The choice of Creusot as the verifier is a maintainer's decision and
is not reviewed.

## What was read and verified

- `rust-cc.md`: the summary, §1, §4.2, §4.3 from *The grammar* to *DONE of
  phase 3*, §4.4, §4.5, §5, §8 to §11 and the review-4 appendix in full;
  §2, §3, §6, §7 and the first three appendices in part. Each round-4
  finding was checked against the text its appendix row points to.
- **Creusot at the pinned commit**, from a clone at
  `f15b98593980ce264a681a275b204891d03e9608`. Read for this round:
  `creusot/src/translation.rs:36-118`, `:120-245`; `backend.rs:57-130`,
  `:174-192`; `backend/traits.rs` (whole); `backend/logic.rs:24-125`;
  `backend/program.rs:58-105`; `backend/ty_inv.rs:318-358`;
  `backend/module_context/elaborator.rs:205-235`;
  `translation/traits.rs:44-170`; `translation/specification.rs:355-445`;
  `translation/function/terminator.rs:85-115`; `validate/traits.rs:52-78`;
  `validate/purity.rs:40-75`; `validate/opacity.rs:15-70`, `:196-215`;
  `callbacks.rs:30-60`; `util.rs:31-48`; `ctx.rs:620-623`;
  `metadata.rs:151-253`; `creusot-rustc/src/main.rs:41-88`;
  `cargo-creusot/src/main.rs:23-300`; `why3find_wrapper.rs` (whole);
  `creusot-args/src/options.rs` (whole); `creusot-std-proc/src/creusot.rs:44-125`;
  `creusot-std/src/std/{clone,cmp,default,convert,iter,ops}.rs` (the trait
  extern specs), `std/num.rs:26-55`, `:222-330`; counts by search under
  `creusot-std/src`.
- In this repository (read-only): `.github/workflows/sdks.yml:1-24`,
  `sdks/creusot/sdkcraft.yaml:43-69`,
  `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md:32`,
  `:400-413`, `:1432-1468`, and the C-V12 row (`:515`).
- No Creusot, no `cargo`, no rustdoc and no syn were run. No sudo-rs source
  was read.

**Marks.** *(pin)*: read in Creusot's source at `f15b985`, with its
`path:line`. *(repo)*: in this repository. *(known)*: documented behaviour
of Rust, cargo or rustdoc, from memory. *(assumed)*: my reasoning, not
executed.

**What the reading confirms** *(pin)*. The package gate's core holds.
Every module the translation prints comes from one loop over
`hir_body_owners` and one over `all_local_trait_impls`
(`translation.rs:72-98`), each filtered by `should_translate`; validation
errors abort before it (`:64-68`). The cases that write no module are the
ones the note lists: a logic item with an empty contract or a trivial
condition (`backend/logic.rs:35-37`, `:109-111`), a refinement with a
false precondition or a true postcondition (`backend/traits.rs:26-28`), a
constant without contract (`program.rs:66-77`), a body-less declaration
(`:62-64`), a trusted item (`translation.rs:36-39`). A dependency that does
not name `creusot_std` is compiled without contracts and marked
`non_creusot_crate` (`creusot-rustc/src/main.rs:69-86`, `metadata.rs:251`),
so its functions get `requires(false)` (`specification.rs:429-436`): A3's
"no other dependency can add to it" is right. A whole-path pattern matches
one file exactly and an empty match fails (`why3find_wrapper.rs:229-236`,
`:270-274`, `:139-144`), so a status-0 record cannot come from an empty
file list. A per-module file starts with its header span as a comment
(`translation.rs:164-183`). In relative mode a span is written relative to
the output directory, which defaults to the directory `creusot-rustc` runs
in (`options.rs:153`, `:161-172`, `backend.rs:104-126`), so a path of the
package reads `src/…` and the run directory's name is not in it. A trusted
`mod` makes every item under it trusted and untranslated
(`backend.rs:174-192`).

## Round-4 findings: are they fixed

| Finding | Status in revision 5 |
|---|---|
| 4B1 the closure misses refinement and variant goals | **fixed for the cases it named**: the package gate counts `__refines` and callee modules, and review 4's `Tr`/`S`/`g`/`h` case fails as it must. The same obligation returns where the new exits remove modules from the translation: **5B1**. The gate also has no exit for a function that is wrong: **5B2** |
| 4S1 a dependency with no module | fixed: moot, the module set is read from the fresh translation |
| 4S2 placing spans | **partly**: the gate reads one span per key, which is the right reduction; the rule "header span is the key's span" cannot hold as written (**5S2**) |
| 4S3 A3 narrower than what proofs rest on | fixed in wording; the list the stamp digests is not computable as described (**5S4**) |
| 4S4 two runs, one scratch path | fixed: one run directory per invocation, relative spans, the lock as fallback. 5N2, 5N3 |
| 4N1, 4N2, 4N3, 4N4, 4N5, 4N6, 4N7, 4N8 | fixed as the appendix says (4N3 checked against `sdks.yml:1-8`) |

## Blockers

### 5B1 — A `#[trusted]`, and E1m most of all, assumes more than its `tcb.tsv` row states; four assumptions have no row and the loop can widen each one

**Where.** §4.3 *Out-of-scope code* ("One `stub` row per E1m, whose
`statement` is 'every function under `m` returns, without panic, some
value of its type'"); the E1m row of the grammar; *Banked runs*, *The
rule* ("the package's assumptions are exactly its `tcb.tsv` rows");
*Why it is sound* ("an impl method against the trait in its `__refines`");
§4.5 C-V10, C-V15 and the hatch table.

**Evidence** *(pin)*.

- Refinement modules are written per impl, after `should_translate(impl_id)`
  (`translation.rs:89-98`); `is_trusted_item` is true for an impl under a
  trusted `mod` (`backend.rs:181-190`), so **no `__refines` module is
  written for any impl under an E1m**. Creusot refuses `#[trusted]` put
  directly on an impl of an untrusted trait ("Cannot have trusted
  implementation of untrusted trait", `validate/traits.rs:71-77`), but that
  test is `is_trusted(impl_id)`, not `is_trusted_item`: through a `mod` the
  refinement is dropped with no message.
- At every call, the callee's signature gets the user type invariant of
  its result as a postcondition and of its arguments as preconditions
  (`elaborator.rs:222-231`, `ty_inv.rs:318-358`), trusted callee or not.
- A function under a trusted `mod` is trusted whatever attributes it
  carries; with `check(terminates)` alone it is `TrustedTerminates`
  (`purity.rs:54-55`, which tests `is_trusted_item`).
- A logic item under a trusted `mod` is not translated either
  (`translation.rs:72-78`), so its `ensures` has no goal.

**Defect.** Four ways a `PROVEN` row rests on something no row states and
no gate counts, each reachable by the loop alone:

1. **Refinement under E1m (4B1 again).** Review 4's case with the impl
   moved out of scope: `trait Tr` in scope with `#[P::ensures(result@ <
   5)]` on `Tr::foo`; `impl Tr for S { fn foo(&self) -> u32 { 7 } }` in a
   module `m` outside `--dir`, under E1m; `g<T: Tr>` and `h(s: &S)` in
   scope. Every module the translation writes is proved, `h` is `PROVEN`,
   and `h(&S)` returns 7. The stub row of `m` says its functions return
   "some value of its type". The same holds for an out-of-scope `impl
   PartialEq`, `PartialOrd`, `Ord` or `Iterator` (their trait methods carry
   contracts in `creusot-std`, `std/cmp.rs:13-64`, `std/iter.rs:119-124`)
   when in-scope code uses the type through a generic `std` function whose
   `creusot-std` specification speaks of `deep_model` or `produces`: the
   `DeepModel` is the loop's, and nothing checks the impl agrees with it.
   An in-scope trait implemented by an out-of-scope type is an ordinary
   layout.
2. **Type invariants.** K2 has the loop write `impl Invariant for T` in a
   spec file. Every unverified body that returns or mutates a `T` — any
   function under an E1m, any `#[trusted]` stub, any `extern_spec!` — is
   then assumed to establish it. With `invariant` = `self.uid@ != 0` on a
   type built out of scope, an in-scope `fn is_root(u: &User) -> bool`
   proves `ensures(!result)`. No stub `statement` mentions it (rule 1 of
   the stub discipline asks for `^x` and panics only), and `impl Invariant`
   is not a hatch form. The invariant of a parameter is also a precondition
   of the outline key for outside callers, which the ST lists only for
   `#[P::requires]` (hatch table, the `requires` row).
3. **E1 clauses under an E1m without their own `trusted`.** Nothing says an
   E1 on a function under an E1m must carry `#[P::trusted]`. `#[P::ensures(…)]`
   alone there is assumed by Creusot, and C-V10 reads `ensures` on the
   positive list of what is *proved*; C-V15's "no literal `false`", the
   `^x` rule and the "terminates (assumed)" statement are all keyed on a
   `#[trusted]` on the function. `#[P::check(terminates)]` alone under an
   E1m gives assumed termination with no row saying so.
4. **A spec file under an E1m.** E5 is not confined to the scope, and
   `src/m/__awp_spec.rs` is not "in `--dir`", so the E1m condition accepts
   it. A `#[P::logic] #[P::ensures(…)]` lemma there has no module and no
   `// tcb:` row; it reaches in-scope proofs through the contract of an E1
   stub of `m` that names it.

**Proposed fix.**

- The gate (`awp-rust-erase`) refuses, under an E1m: E5 and any spec file,
  E8, and an E1 on a function that does not carry `#[P::trusted]` on that
  function. So every clause under an E1m is a stub contract under the
  existing rules.
- `awp-rust-erase forms` prints every `impl <Trait> for …` under an E1m.
  For each whose trait has a contract — a package trait with an E1 on a
  trait item, or a trait `share/creusot-std-trusted.tsv` lists as
  extern-specified — the E1m row's `statement` names the impl ("assumed to
  refine `<Trait>`"), or the gate fails. Simpler and stricter: such an impl
  under an E1m fails the gate unless the trait's contract is `true`; the
  spike counts them (S7).
- A type with an `impl Invariant` in a spec file: every `stub`, `unsafe`,
  `foreign` and E1m row whose functions return or take by `&mut` a value
  containing that type says "invariant of `T` (assumed)", checked by the
  linter from the forms list (signatures by syntax), or the invariant is
  refused for a type that out-of-scope code constructs. The ST lists the
  invariant of each parameter type with the key's `requires`.
- Canaries, tool level (§10.3): the `Tr`/`S`/`g`/`h` case with `S`'s impl
  under an E1m; an `Invariant` on a type returned by a function under an
  E1m, with an in-scope consequence that is false; `#[P::ensures(false)]`
  alone on a function under an E1m; a lemma in a spec file under an E1m.
  Each must fail the gate or the linter.

### 5B2 — The package gate has no exit for a function that is wrong, so the note's own acceptance cannot be met and a campaign that finds a defect ends with no `PROVEN` row

**Where.** §4.3 *Banked runs*, *What it costs* (the six exits); part 4 (a);
§4.3 *`differs` rows*; §10.4 ("at least one `PROVEN` row per kind K1, K2,
K4, and both seeded mutants end `VIOLATION` with an `FI-<n>`", in one run,
with "the six gates of §4.7 PASS"); §10.5 item 2.

**Evidence.** *(repo)* Under C a `VIOLATION` blocks only the rows whose
text names its key: "`OPEN` and `VIOLATION` never satisfy the wait"
(`overlay-ledgers.md:1457`); every other row goes on. `TOOL-LIMIT` is "a
true goal the tool cannot prove" (`:32`).

**Defect.** A function whose code breaks its contract, or panics on a
reachable path, has a module that cannot be proved. Of the six exits: (1)
is impossible; (2), (3) and (6) do not apply to an in-scope function a form
reaches; (5) is for lemmas; (4) files it `#[trusted]` with a row
`TOOL-LIMIT`, which is false (the goal is not true), and makes every caller
"proved under" a contract the campaign has just shown to be violated. So
either the package stays open for ever — part 4 (a) then fails every
`PROVEN` row, and the baseline gate with it — or the loop trusts a known
falsehood. §10.4 asks for both `VIOLATION` rows and `PROVEN` rows with the
gates passing: unsatisfiable as written. Finding defects is what a campaign
is for (`CODE-DIFFERS`, the found-issues ledger), so this is the normal
case, not a corner.

**Proposed fix.** A seventh exit, which assumes nothing: a function whose
row is `VIOLATION` (with its `FI-<n>`) carries `#[P::trusted]
#[P::requires(false)]` and no other clause. Nothing about it is assumed: a
module that calls it must prove the call unreachable, or fails. A caller
that does reach it gets the same form and a row that is `OPEN` and names
the `FI-<n>` it waits for, up to the roots; that is C's wait, computed by
the prover instead of by names. The linter accepts the form only on a row
`VIOLATION` or on an `OPEN` row citing a `VIOLATION` row's finding, never
on `PROVEN`, `CONFORMS` or `TOOL-LIMIT`; the ST lists these keys as not
proved. (On a trait impl method the `__refines` goal then fails when the
trait has a precondition weaker than `false`; say that such an impl's
callers through the trait are blocked too, or give the method the trait's
`requires` and no `ensures`.) Add the canary to §10.3 (a mutant so filed:
its callers' rows are not `PROVEN`, an unrelated row is), and state in
§10.4 that the mutants are filed that way.

## Should-fix

### 5S1 — Exit (4), an in-scope `#[trusted]` "the loop cannot prove", has no evidence rule and no bound

**Where.** *What it costs*, exit (4); the hatch table row "`#[trusted]` on
an in-scope `fn` whose goals the loop cannot prove … `stub` … loop-writable:
yes"; §11.1 X7 ("in-scope functions (a contract or an E1 `trusted` can
address them)").

**Evidence** *(repo)*. C's `TOOL-LIMIT` needs "a filed bug with a
reproducer, or a ceiling that passed `no_ceiling_gate.py`"
(`overlay-ledgers.md:32`, `:408-409`). The note gives a "cannot translate"
row its `translate-<key>.log`; for "cannot prove" it names nothing, and
has no ceiling gate for Rust.

**Defect.** Two readings, both bad. If C's rule applies unchanged, a true
goal that is merely hard has no exit and blocks every row. If it does not,
the loop may trust any in-scope function on its own word: one function
proved and the rest trusted meets §10.5, and X7 counts such modules as
addressed. The package gate makes this exit the pressure valve of the
whole design, so its rule must be written.

**Proposed fix.** Say which. Suggested: the row cites a banked module
record of that function **without** its `#[trusted]`, under the row's
contract, with a non-zero status (made by a `prove-probe <key>`, as
`translate-probe`), its `.coma` digest in the `statement`; the stub
contract is the model contract and nothing more (rule 2); the linter
prints `in-scope trusted: <k> of <n> keys` and the evaluation states it;
§10.5 item 2 adds a floor (for example the 25% of X2) on the share of
in-scope keys whose modules are proved, so that a closed package is not a
trusted one.

### 5S2 — The key-to-module rule compares two spans that are never equal for an annotated function

**Where.** *The key-to-module mapping* ("all files whose header span is the
key's span in `functions.spans.tsv`"); §4.2 (`functions.spans.tsv`: "key,
file, first and last line, from rustdoc's `span`"); S12(a) ("header
comment span equals the key's span"); part 4 (b).

**Evidence.** *(pin)* The header is `def_span` of the item
(`backend/program.rs:100`, `backend/traits.rs:34`), a line and column pair
for the head only: `spans.coma` gives `17 4 17 27` for `fn foo(&self) ->
u32`. Its file is relative to the output directory. *(known)* rustdoc's
`span` of a local function runs to the end of its body. *(note)*
`functions.spans.tsv` is written in phase 1 from the pristine `DIR/`; the
header is read from the scratch tree, `DIR/` plus the patches.

**Defect.** Three mismatches: head against whole item; lines against lines
and columns; and, the one that matters, **pristine against patched line
numbers**. An E1 adds lines above the function it annotates, so the header
line of exactly the functions that have a contract differs from the
pristine one, and of every function below them in the file. Read as
written, part 4 (b) fails every annotated key; read loosely ("lies in"),
a shifted head can fall inside another key's pristine range. S12(a) on
pristine sudo-rs (no annotation) cannot see it.

**Proposed fix.** `awp-rust-erase forms` already parses the patched file
and knows which nodes it removed: have it print, per function of the
patched file, the patched line and column of the `fn` head and the
pristine line of the same node; part 4 maps a header span to a key through
that table, by the head's start (line and column, file relative to the
tree root). State what a module with no header span, or two keys with one
head (functions a `macro_rules!` builds), map to (no key). S12(a) is run
on the annotated fixture.

### 5S3 — `open-goal`: who decides it in a bench run, how long an acceptance lasts, and what X7 measures

**Where.** §4.4 (`open-goal`: "a change of the module's digest voids the
acceptance"); C-V12; §10.5 item 2 (the bench run, with the simulated AO);
§11.1 X7.

**Defect.**

- §4.3 says the simulated AO decides no `H9.<n>`; for `H10.<n>` the note
  says "a person" and nothing about the simulated AO. C-V12 asks for
  `DECIDED` by a person *(repo: `overlay-ledgers.md:515`)*. If the
  simulated AO may not (the sound reading), the acceptance run of §10.5
  closes its package only when its scope has no unreachable module, or
  when a person sits in the run; X7 allows 10.
- *(pin)* A module carries the contracts of the items it calls
  (`filter_positive.coma:158-169`). An unreachable module that calls an
  in-scope function changes text each time the loop edits that function's
  contract, and the acceptance is void each time: a person in the loop of
  every cycle.
- X7 is measured "with no contract". Contracts make the class grow: an E1
  on a trait method writes a `__refines` for every impl
  (`translation/traits.rs:58-92`), macro-built and derived ones included;
  a `requires` on an in-scope function opens every unreachable module that
  calls it. *(pin)* A std `derive(PartialEq)` or `derive(PartialOrd)` in
  scope already gives an unprovable `__refines` at the baseline (the
  derived `eq` has no contract, `specification.rs:375-377` gives it none,
  and `std/cmp.rs:14` asks one), which X7 will count; `derive(Clone)` and
  `derive(Default)` give none (`std/clone.rs:13`, `std/default.rs:13`).

**Proposed fix.** State that no agent, simulated AO included, decides an
`open-goal`. Bind an acceptance to the module's path and to the digest of
its text **with the declarations of in-scope callees removed or
normalised**, or say that an `open-goal` module may call no in-scope key
(then its text is stable) and that otherwise the file leaves the scope.
X7 also reports, per unreachable module, whether it calls an in-scope key,
and the count of impls a trait contract would add; §10.5 names the number
of `open-goal` rows the sudo-rs run is expected to need and who decides
them before the run.

### 5S4 — `share/creusot-std-trusted.tsv` cannot be produced as described: most of what it must list is inside macros

**Where.** §5.1 ("`awp-rust-erase trusted-set` … one line per item … path,
line, item path and kind"); §5.4 A3 ("the ST and ALC cite a list, not a
description"); *How a Creusot upgrade is re-checked* ("each added trusted
item read").

**Evidence** *(pin)*. `awp-rust-erase` is a `syn::parse_file` tool, and
"syn does not parse the inside of a macro invocation" (§4.3). In
`creusot-std/src` all 97 `extern_spec!` blocks are macro invocations, and
33 `macro_rules!` in 14 files build trusted items per type:
`std/num.rs:26-55` (`mach_int!`: a `#[trusted]` `into_ghost` per integer
type), `:303-330` (`spec_unsigned!`: `#[logic(opaque)] #[trusted]`
functions with `ensures`), `:222-250` (`spec_type!`: `extern_spec!` inside
a `macro_rules!`). Items mapped to the prelude by `#[builtin(…)]`
(`num.rs:31`) assume the mapping and are no listed kind.

**Defect.** The syntax tree shows none of these as items, and one macro
body stands for a dozen item paths. The soundness of the pin is not at
stake (the stamp also digests the `creusot-std` source tree), but the list
is what A3 cites and what a bump diffs: a trusted item added inside a
macro body or an `extern_spec!` would not appear in the diff the reading
is told to read.

**Proposed fix.** Define `trusted-set` at token level: it walks macro
bodies and `extern_spec!` inputs too (the latter with the grammar
`creusot-std-proc` parses), lists each occurrence by file and line with
the enclosing macro, not by item path, and adds the kind `builtin`. Add a
completeness check in the SDK step: the count of lines per kind equals the
count of `trusted`, `opaque`, `law`, `builtin` attribute tokens and
`extern_spec` invocations in the token streams of the tree; X6 checks it
against the 325 and 97 of §5.1.

## Nits

- **5N1** — *What it costs*: "the translation also builds only the target
  the scope belongs to … so another target's modules never count". For
  `--bin <name>` cargo also compiles the package's `lib`, with
  `CARGO_PRIMARY_PACKAGE` set *(known)*, so its modules are written
  (`options.rs:147`) and counted. Sound; say it, and that the `lib`'s
  modules then need E1m.
- **5N2** — `/tmp/awp-creusot.<uid>/` is in a world-writable directory:
  create it mode 0700 and fail when it exists with another owner or is a
  link; remove a run directory on a signal, and say who removes a stale
  one. S12(d) should compare two run directories of **different depth**
  too, or the note should fix the depth: a span into `creusot-std` is a
  `../`-relative path from the tree (`backend.rs:117-125`).
- **5N3** — Each `prove` and each part 4 starts with no `target/`, so it
  recompiles `creusot-std` and every dependency before translating. The
  bench runs the baseline gate on a cadence. Have S12 measure the time of
  one part 4 on sudo-rs and state the cadence it allows.
- **5N4** — The frontier prints `.coma` paths. Print with each its header
  span and its impl comment (`translation.rs:164-170`), so the loop finds
  the item; a module with no span is then visibly one "no form reaches".
- **5N5** — The hatch table has two rows for an in-scope `#[trusted]`
  `stub` (cannot translate; cannot prove) that differ only by their
  evidence. Give each a distinct word in the row's `statement` so C-V15 can
  tell which evidence to ask for.
- **5N6** — *Why it is sound*: "a cycle of modules is partial correctness's
  usual induction *(known in principle)*". True for program functions; for
  logic functions it rests on Creusot's termination check of recursive
  logic items, a validation error and not a module. One sentence.
- **5N7** — The summary (line 85) still says an out-of-scope module "is
  `#[trusted]` at its `mod` declaration" as a fact about every such
  module; §4.3 makes it the loop's choice per module. Align.

## Counts

Round 5: **2 blockers, 4 should-fix, 7 nits.** Of round 4's 13 findings,
11 are fixed (4S1, 4S4, 4N1 to 4N8 wholly; 4B1 for the cases it named);
4S2's remainder is 5S2, 4S3's is 5S4, and 4B1's obligation returns through
E1m as 5B1.

VERDICT: NEEDS-REVISION
