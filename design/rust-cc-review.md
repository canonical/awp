# Review of `design/rust-cc.md` — the `cc` driver on Rust

**Date: 2026-12-30.** Reviewed: `design/rust-cc.md` at commit `c2ed482`
(branch `design/rust-cc`, from `origin/main` at `dd3d4fd`). Independent
review; nothing but this file was written. The choice of Creusot as the
verifier is a decision of the maintainer and is outside the findings; only
the text of the comparison section is reviewed (1S13).

## What was read and verified

Read in the worktree, each against the lines the specification cites:

- `auto-wp.py` (`:40-50`, `:120-157`, `:173-196`, `:259-262`, `:295-310`,
  `:392-400`, `:486-526`, `:556-560`, `:662-672`, `:854-921`, `:948-972`).
- `templates/c/commands/cc.md` (flags, artifacts, phase 0, phase 1 steps 1
  and 5, the `differs` table, phase 3, end states, the hold table).
- `templates/common/tools/bin/cc-lint.sh` (the header and the rule list
  `:1-140`, C-O5 `:955-966`, C-B2 `:1200-1232`, `PROVER_IDENT` and
  `project_language` `:2485-2510`, `tool_identity` `:2701-2718`, C-V9
  `:4553-4575`, C-V18 `:6176-6200`, C-V10/C-V11 `:6480-6535`, the contract
  regexes `:12944-12950`), `cc-actor.sh:231-244`, `ledger:40`,
  `check-delivery:42`.
- `templates/c/tools/bin/cc-baseline-verify.sh` (header, the four parts),
  `cc-pre-push.sh`, `framac-identity.sh` (whole), the list of `bin/`.
- `templates/c/skills/model-acsl-sl/` and `model-acsl-monitoring/`
  (`SKILL.md`, `obligation-kinds.md`, `overlay-ledgers.md:1-140`,
  `phi-canary.py` header), `templates/c/skills/time-loop/references/cc-cycle.md:75-78`.
- `templates/common/skills/cleanroom-sl/references/barrier.md` (`:70-80`,
  `:1389-1412`, `:2083`), `outline-format.md`, `cc7-sl/references/toe-profile.md:44-73`.
- `templates/rust/`: `skills/creusot/SKILL.md`, `creusot-sl/SKILL.md`,
  `creusot-monitoring/SKILL.md` and its 14 `getting-better/` notes,
  `time-loop/SKILL.md` (`:45-86`, `:126-129`, `:288-296`),
  `workshop/autowp.yaml`, `tools/`.
- `sdks/creusot/sdkcraft.yaml` (whole), `hooks/check-health`,
  `sdks/frama-c-sdk/sdkcraft.yaml:95-98`.
- `design/cc-on-rust.md`, `intent-approval-gate.md:224-266`,
  `sudo-rs-test.md:33-52`, `proove-with-rocq.md:974-990`, `tests.md:57-66`,
  `cc-driver-impl.md:1678-1685`; `examples/rmf/sudo-rs/`.
- `tests/test_auto_wp.py` (`:1268`, `:1744`, `:1865`, `:2039-2045`),
  `tests/test_templates.py` (T14 names), `tests/rust/install-test.sh:47-50`,
  `tests/rust/provision.sh:25`, `tests/e2e/run.sh` (the two mutants),
  `renovate.json:36-42`.
- The bench, outside this repository (read only): `resolve.py:716-717`,
  `testing-parameters.json:120-130`, `drivers.md`, `acceptance.md:23`, the
  atlas `acceptance.md:17`.

**Citations that hold.** Every line reference above says what the
specification says it says, with the exceptions listed as findings. In
particular: the refusal and its three tests; `cc.md`, `cc-baseline-verify.sh`,
`cc-pre-push.sh` and `framac-identity.sh` are in the C layer and
`install_push_guard` runs the guard for every `cc` project; `PROVER_IDENT`
has one entry; `creusot-launch` does not exist; the Creusot SDK writes
`build-info.txt` and `provers` and no stamp a gate reads; the two toolchain
pins; the simulated AO is intent-only and `H9.<n>` stays a person's; the
bench refuses `cc-rust` while `sudo-rs` declares `cc`.

**What is known and what is assumed about Creusot.** No Creusot was run
for this review, and no web source was consulted. Statements about Creusot
below are of three kinds, marked each time: *(repo)* a fact this repository
records about the pinned Creusot (the `creusot` skill, the `getting-better/`
notes, the SDK recipe); *(known)* general knowledge of Creusot's design
(prophecies, Pearlite, VCs for overflow, bounds and panics, a contract-less
external call gets an impossible precondition, partial correctness unless
`#[check(terminates)]`); *(assumed)* a recollection not checked at
`f15b985`, to be settled by the spike.

## Blockers

### 1B1 — The erasure check cannot express the annotations the design itself needs

- **Location.** §4.3, *The faithfulness check*, step 2 (the positive list);
  §4.3 K1, K2 and `model-lean.md` (`x@`).
- **Defect.** The list removes contract attributes, six macro calls "with
  their balanced argument (and the `;` of a statement macro)", `#[logic]`
  items, `impl … Invariant for …` blocks and `use creusot_std::…;`. That
  leaves no way to write, and no rule for stripping:
  1. a snapshot binding, `let original = snapshot!(*array);`: removing the
     macro call leaves `let original = ;`, so the tokens differ and the gate
     fails. This is the standard way to refer to an initial value in a loop
     invariant;
  2. `impl View for T` (the `x@` the design's own `model-lean.md` relies on),
     `impl DeepModel`, `impl Resolve`, and `#[derive(DeepModel)]`: only
     `Invariant` impls are on the list;
  3. the "ghost state mirror" of K2: a `Ghost<T>` or `Snapshot<T>` field or
     parameter changes a struct or a signature, which no rule strips.
- **Evidence.** *(repo)* `templates/rust/skills/creusot/SKILL.md` §4
  (`let original = snapshot!(*array);` then `original@` in the invariant)
  and §9 ("Remembering the input"); the skills use `impl View for` and
  `#[derive(DeepModel)]`; `rust-cc.md` §4.3 K2 asks for "a ghost state
  mirror".
- **Consequence.** As written, PR 4 either rejects the overlay every K1/K2
  proof with a loop needs, or the list is widened during implementation,
  without a specification, in the one gate whose soundness the design rests
  on.
- **Proposed fix.** Specify the strip as a small grammar, not a word list:
  (a) a removable *statement* form `let [mut] IDENT [: Snapshot<…>|Ghost<…>]
  = snapshot!(…)|ghost!(…);` removed whole, and a rule that the stripped
  text has no remaining use of `IDENT` (a use outside an erased region is a
  FAIL); (b) the removable `impl` blocks are those of an explicit list of
  `creusot_std` traits written with their full path (`View`, `DeepModel`,
  `Resolve`, `Invariant`), whose every item is a `#[logic]` function;
  (c) decide ghost fields and ghost parameters: forbidden in version 1 (K2
  is then a type invariant plus `#[logic]` step lemmas, or `TOOL-LIMIT`),
  and say so in §1.2; (d) one canary per form in §10.1, both the accepted
  form and its abuse (a `let` whose right side is real code inside
  `ghost!`, an `impl View` that holds a non-logic item).

### 1B2 — Equal tokens are not the same program: the `use creusot_std::prelude::*` the patch adds changes what the pristine tokens mean

- **Location.** §4.3 overlay table (`patches/` may add `use
  creusot_std::prelude::*;` lines), step 2 (`use creusot_std::…;` is
  stripped), *Three soundness traps*.
- **Defect.** The C gate is sound because an ACSL comment cannot change the
  meaning of the C around it. A Rust `use` can: name resolution of the
  unchanged tokens depends on what is in scope. The check compares tokens,
  so it cannot see it, and the three traps do not list it.
- **Evidence.** *(repo)*
  `creusot-monitoring/getting-better/20260616-1739-prelude-clone-derive-ambiguous.md`:
  the prelude re-exports a `Clone` derive macro, so `#[derive(Clone)]`
  becomes `E0659`; the documented remedies make `Clone` resolve to
  Creusot's derive. `20260616-1957-prelude-vec-macro-ambiguous.md`: the
  prelude re-exports its own `vec!`, a bare `vec![…]` no longer compiles,
  and "the file genuinely cannot be carried to Proved without editing
  executable code" (verdict FAILED). The side-note of
  `20260617-1117-creusot-std-no-str-iterator-extern-specs.md` records the
  same for the `PartialEq` derive.
- **Consequence.** Two cases, both bad. Where the collision is an error,
  every file of a real crate that uses `vec!` or `#[derive(Clone)]` cannot
  be annotated under the rule "nothing else": the design is not feasible on
  ordinary code. Where a glob import shadows a std-prelude name silently
  *(assumed possible for non-macro names; glob imports rank above the std
  prelude)*, or where a named import `use creusot_std::prelude::Clone;` is
  used, the gate passes and Creusot proves a program whose `Clone`,
  `PartialEq` or `vec!` is not the shipped one.
- **Proposed fix.** (a) A patch never adds a glob import; it adds
  `extern crate creusot_std;` or named imports only, and Creusot attributes
  and macros are written with their full path where a name collides.
  (b) The gate computes the set of names each added `use` brings in and
  fails when one of them occurs as an identifier in the stripped (pristine)
  tokens of that file. (c) Derive macros and `vec!` of `creusot_std` are
  never imported; a type whose std derive Creusot cannot translate is
  `TOOL-LIMIT`. (d) Add this as a fourth trap with two canaries (glob,
  named `Clone`). (e) Doc comments are tokens to a macro: the strip keeps
  `///` and `//!` inside macro invocations, or a patch may not add one
  there. (f) The spike (PR 1) measures how many files of `src/sudoers` use
  a colliding name.

### 1B3 — Annotating the real crate in place is asserted, not shown, and the repository's own records point the other way for the first target

- **Location.** Summary ("The overlay is an annotated copy of the real
  crate"), §1.2 (workspace row), §4.3, §8 (first target), Q10, §11 PR 1.
- **Defect.** Three things the design depends on are neither verified nor
  on the spike's list.
  1. **Whole-crate translation.** `cargo creusot` translates the crate, not
     the scope. One item it cannot translate stops every proof of the
     crate. The scope of the first target is a module (`src/sudoers`) of a
     single package of 91 files full of FFI.
  2. **Code of the same package outside `--dir`.** §1.2 answers for other
     workspace members only ("a stub with a contract"). In one package
     there is no stub: the callee's body is in the crate. Giving it a
     contract means a patch outside the scope that adds `#[trusted]` and
     `#[ensures]`, which §4.3 neither allows nor forbids, and whose
     `tcb.tsv` kind is not said (if `unsafe`/`foreign`, it is person-only
     and every such callee holds on an `H10.<n>` the simulated AO cannot
     decide).
  3. **Reach on a string parser.** The first target is a parser of text.
- **Evidence.** *(repo)* `20260616-1858-println-in-main-untranslatable.md`:
  one `println!` "makes `cargo creusot` hard-error for the entire crate",
  upstream's remedy is `#[trusted]` on the function.
  `20260617-1117-creusot-std-no-str-iterator-extern-specs.md`: `str::lines`,
  `str::chars`, `Peekable<Chars>`, `trim`, `split_once`, `starts_with`,
  `to_string` have no specification, "blocks all string-config parsers",
  BLOCKED at translation. `20260617-1241-creusot-std-no-string-invariant-impl.md`:
  any `&mut String` operation leaves unprovable goals.
  `20260616-2230-illegal-recursive-type-needs-trusted.md`: a type recursive
  under `Vec` (an AST) is refused without `#[trusted]`.
  `design/sudo-rs-test.md:36`: one package. `time-loop/SKILL.md:63`,
  `:291-295`: the existing Rust campaigns chose a transcription workspace.
  The design's reason against it ("a transcription cannot be checked
  mechanically") is true and is not evidence that the alternative works.
- **Consequence.** The architecture of §4.3 and the acceptance of §10.5 may
  be unreachable on the chosen target; PRs 2 to 6 would be built before
  that is known, since PR 1 "records the answers" with no exit.
- **Proposed fix.** (a) PR 1 runs `cargo creusot` on pristine sudo-rs
  `v0.2.15` plus the one dependency line, at the SDK's commit, and records:
  does the crate translate; the count and place of translation errors; how
  many functions of `src/sudoers` reach a VC; how many need an `extern_spec!`
  of std. (b) State the rule for same-package code outside the scope: a
  patch may add `#[trusted]` plus a contract there, each one a `tcb.tsv`
  row of a named kind, and whether the kind is loop-writable. (c) Give PR 1
  an exit criterion with a number (for example: the crate translates with
  at most N `#[trusted]` outside the scope, and at least M functions of the
  scope are amenable) and the alternatives when it fails: another first
  target, or the scope as a separate crate. (d) Until then, mark the
  Summary's fifth bullet *(unverified)*.

## Should-fix

### 1S1 — Part 4 of the baseline gate has no Rust reading; a banked proof is not bound to a fresh run

- **Location.** §4.1 item 1 (parts 1 to 3 only), §4.3 `logs/`, §4.5 C-V18.
- **Defect.** `cc-baseline-verify.sh` has four parts
  (`cc-baseline-verify.sh:63-71`): part 4 requires, for each `PROVEN` or
  `CONFORMS` row, a WP report that "counts no cached result for any goal",
  is the report of the log's last record, is bound by sha256, and carries
  the patch-set stamp. The design does not mention part 4. Its Rust record
  is "the digest of the `proof.json`", but a `proof.json` is a replay
  script, not a result *(known)*, and why3find keeps a cache; the Rust
  `time-loop` already asks for `--no-cache` on the final re-check
  (`time-loop/SKILL.md:289`, `:329`).
- **Proposed fix.** Define the Rust part 4: a banked log is written by
  `creusot-overlay.sh prove` only, run with `--no-cache`, and holds the
  argument vector, the identity line, the digests of the patches and of
  `Cargo.lock`, and the per-function result lines; the gate fails a log
  without `--no-cache`, with a stale patch digest, or whose function is
  not listed as proved. Say that there is one `proof.json` per function,
  not per run. A level-1 canary: a log with a cached replay must fail.

### 1S2 — C-V9 and C-V11 are called unchanged; both read C

- **Location.** §4.5, rows "C-V0 to C-V7" and "C-V9, C-V11".
- **Defect.** C-V9 returns nothing for an overlay not named `-acsl`
  (`cc-lint.sh:4557-4558`) and reads `PREFIX-acsl/frame/`. C-V11 "reads the
  overlay's `.c` and `.h` files … and the pristine `.c` and `.h` files"
  with a C lexer and a C definition rule (`cc-lint.sh:6485-6488`,
  `CvFile`). In a Rust project both would pass by reading nothing.
- **Proposed fix.** Give each a Rust reader in §4.5 (what `frame/` is for
  Rust, or that C-V9 is replaced by a named check; how a Rust key such as
  `<a::T as b::Tr>::m` is found in annotation text and how a definition is
  located), and a T17 case where each fails.

### 1S3 — Barrier rule C-B2 is empty for Rust keys

- **Location.** §4.2 ("The outline rules … keep their text"; only C-O5 is
  discussed); Summary ("the barrier … do not read C").
- **Defect.** C-B2 fails the architecture when it names a function of the
  outline: "a key with an underscore as a whole word … or any key followed
  by `(`" (`cc-lint.sh:1215-1232`, `barrier.md:2083`). With keys that are
  rustdoc paths, the whole key never occurs in prose, so an intent text
  that names `parse_command` passes. A barrier tripwire is lost silently.
- **Proposed fix.** In a Rust project C-B2 also matches the last path
  component and `Type::method`; common words (`new`, `from`, `parse`) stay
  WARN. Add the T17 case.

### 1S4 — The escape hatches are incompletely listed and C-V10's Rust reading is not defined

- **Location.** §4.3 *Escape hatches*; §4.5 C-V10.
- **Defect.** "The first word of each clause against a positive list of
  Pearlite forms" has no meaning for attributes. The list of hatches omits:
  `#[logic(opaque)]` and a `#[trusted]` logic function or law with an
  `#[ensures]` (an axiom) *(repo: the `creusot` skill §10, "`#[law]` /
  opaque axioms")*; `#[trusted]` on a `proof_assert!` *(repo, same
  section)*; `#[trusted]` on a type; a `#[requires]` on an outline key,
  which C-V10 reads in C ("a contract on the definition of an outline
  key"); and the `extern_spec!`s of `creusot-std` itself, on which every
  proof using `Vec` or `Option` rests. The kind of an `extern_spec!` on a
  non-FFI Rust function is not said.
- **Proposed fix.** One table in §4.5: each form, whether it is proved or
  assumed, the `tcb.tsv` kind of its row, and whether the kind is
  loop-writable. One row of the trusted base for `creusot-std`'s own
  specifications at the stamped digest. One canary per assumed form
  without a row.

### 1S5 — Termination: a Creusot `PROVEN` is weaker than a WP one, and the trap is recorded in the repository

- **Location.** §3.1 table; §4.3 K1 to K4; §4.5 C-V15.
- **Defect.** Creusot proves partial correctness unless the function
  carries `#[check(terminates)]`; a `#[variant]` without it is ignored
  with a warning *(repo:
  `20260616-1716-variant-ignored-without-check-terminates.md`, the
  `creusot` skill §4)*. The C side asks `terminates` and `exits` of stub
  and compiler contracts (C-V15, `obligation-kinds.md:85`, `:159-175`),
  and WP generates termination goals *(assumed for Frama-C 34 defaults)*.
  The design's mapping table has no row for termination, so status
  `PROVEN` would mean two different things by language.
- **Proposed fix.** Either require `#[check(terminates)]` on the function
  of a `PROVEN` row (a `#[variant]` without it is a FAIL of the overlay
  lint), or record partial correctness as an `idealization` row each such
  row cites, and say it in the ST. Add the row to §3.1.

### 1S6 — The compiler-side erasure test compares the wrong pair and cannot run as written

- **Location.** §4.3, trap *Ghost code that is not erased*; Q8; R1.
- **Defect.** (a) `-Zunpretty=expanded` is refused by a stable toolchain;
  "built with stable `cargo`" cannot give it. (b) The shipped crate is the
  pristine one and has no `creusot-std`; what must agree with it is the
  program Creusot analysed (under `cfg(creusot)`, with ghost code present),
  not the annotated copy in a stock build. The test says nothing about
  that pair. What protects it is Creusot's own separation of ghost and
  program code *(known in principle; unverified at `f15b985`)*, which is a
  trusted property of the tool.
- **Proposed fix.** Drop the test. State the trusted property as a row of
  the trusted base tied to the stamp, and keep the token strip as the
  gate. R1's "a `binding` row per `ghost!`" then goes too: `binding` is
  the kind of Gate Φ links (`overlay-ledgers.md:87`).

### 1S7 — `Cargo.lock`: `--locked` contradicts the added dependency, and the proved dependency graph is not tied to the pinned one

- **Location.** §4.3 (`Cargo.toml`; "the overlay build writes its own,
  outside the tree"), §5.2 ("runs with `--locked` and `--offline`").
- **Defect.** A build with `--locked` fails when the lock does not hold the
  new dependency and its closure. Cargo writes the lock beside the
  workspace manifest, not "outside the tree" *(known)*. The SDK's global
  `[patch]` also rewrites the lock *(repo: `time-loop/SKILL.md:81`,
  `[[patch.unused]]`)*. Nothing checks that the lock of `tree/` resolves
  the crate's own dependencies to the pinned versions and features.
- **Proposed fix.** `creusot-overlay.sh build` seeds `tree/Cargo.lock`
  from the pristine one, lets cargo add entries, and the gate fails unless
  every package of the pristine lock is in the tree's lock with the same
  version and checksum; the digest of the tree's lock goes in each banked
  log. Drop `--locked` or say on which lock.

### 1S8 — `creusot-launch` is placed in two phases and given two overlays

- **Location.** §4.2 (the features "are those `creusot-launch` pins"),
  §4.3 (onboarding of phase 3), R3 ("runs before the function list"),
  §1.3 (the `rmf` overlay stays a transcription workspace), §4.3 ("It
  serves the `rmf` campaigns too"), §11 PR 4.
- **Defect.** (a) If it runs in phase 1, the SDK and the identity are
  needed by `extract`, but the preflight table and the hold table keep
  `tool-identity` as blocking "enforce, and phase E of evaluate"
  (`cc.md:142`, `:569`); a scaffold before the model also makes
  `overlay_dir` non-null with a `null` `tool_identity`
  (`toe-profile.md:71`). (b) Under `rmf` the Rust `time-loop` runs it "if
  installed" (`time-loop/SKILL.md:128`): which scaffold does it make
  there, patches over the crate or the transcription workspace? PR 4
  changes every Rust `rmf` campaign without saying.
- **Proposed fix.** Split it: a build-context step usable in phase 1
  (features, target, fetch, `build.tsv`, no overlay) and the scaffold in
  phase 3. Update the two tables' "needed by" and "phases blocked" cells
  for Rust. Say what the skill does under `rmf` and `fips`, and add the
  level-2 expectation (the `absent_pending` skip of
  `tests/rust/install-test.sh:47-50` ends).

### 1S9 — The pins file cannot equal the stamp on two architectures, and Renovate cannot write it

- **Location.** §5.1 (*In the project*, *The gate*); Q11.
- **Defect.** The stamp lists "one line per prover of `share/provers`",
  which differs on arm64 (no CVC4, `sdkcraft.yaml:95-107`), so its final
  sha256 differs; one `creusot-pins.txt` "with the same lines" cannot match
  both. The file also holds the sha256 of the `creusot-std` tree, which a
  regex manager cannot compute. "Every value is one the build already
  checks (`:116-122`)" is not so for the nightly, rustup and that digest.
  The live confirmation cannot see the commit: the first line of `cargo
  creusot version` is `cargo-creusot 0.15.0-dev` exactly (`:118`).
- **Proposed fix.** One pins section per architecture, generated by the
  SDK build and committed with it (a level-1 test compares it with
  `sdkcraft.yaml`); the identity line names the architecture's digest; say
  that the commit is attested by the stamp only.

### 1S10 — The function list can merge two functions into one key and misses some

- **Location.** §4.2, *The function list*.
- **Defect.** The key `<module::Type as module::Trait>::method` without
  the trait's generic arguments is the same for `impl From<A> for T` and
  `impl From<B> for T`; `sort -u` then makes one line of two functions,
  and C-O3 is satisfied by one entry. rustdoc JSON does not list functions
  nested in a body or closures *(known)*, and lists the methods of derived
  impls *(assumed)*; neither is addressed.
- **Proposed fix.** Keys carry the generic arguments of the trait and of
  the type; the script fails on a duplicate key instead of merging; say
  that nested functions and closures belong to their enclosing key, and
  that derive-generated methods go to `functions-excluded.txt` or are
  kept, with a fixture for each.

### 1S11 — The acceptance can pass with no Creusot proof, and nothing executable without a harness tests the Rust proof route

- **Location.** §10.3, §10.4, §10.5.
- **Defect.** §10.5 item 2 asks that the campaign "reaches at least phase
  4 with the six gates evaluated": with Q10's "accept", a run whose every
  row is `TOOL-LIMIT` satisfies it. The only test in which Creusot proves
  something and refutes a mutant is the level-3 toy campaign, which needs
  a harness credential and "passes once"; C has the credential-free e2e
  with two mutants (`tests/e2e/run.sh:179-191`). §10.1 also says "C output
  unchanged byte for byte", which PR 2 contradicts (`cc.md` gains a
  *Language* section, two scripts gain a branch).
- **Proposed fix.** (a) A tool-level test in `sdks/creusot/tests/cases/`
  (no harness): `creusot-overlay.sh prove` proves the fixture, fails on
  two code mutants, the overlay lint fails on a vacuous contract and on a
  `#[trusted]` without a row, and a cached replay is refused. (b) §10.5
  item 2 requires at least one `PROVEN` or `CONFORMS` row on the real
  crate with its banked log, or states that the first campaign may end
  with none and what is then claimed. (c) Replace "byte for byte" by what
  the test compares.

### 1S12 — The refusal is lifted before the evaluation skills speak Rust

- **Location.** §11, PRs 5 and 6; Summary ("lifted only in PR 5, when
  every gate … has a Rust reading").
- **Defect.** After PR 5 a Rust `cc` project is generated with `cc7-sl`
  and `toe-profile.md` that still tell the agent to paste "the line
  printed by `bin/framac-identity.sh`" and name `PREFIX-acsl`
  (`toe-profile.md:44`, `:49`, `:70-71`); the wording and the level-3 toy
  test come in PR 6. PR 2's "tests unchanged" also overlooks that every
  Rust project gains `cc-baseline-verify.sh` and `cc-pre-push.sh`, and
  that the first calls `cc-insert.sh`, absent from a Rust project
  (`cc-baseline-verify.sh:357`).
- **Proposed fix.** Move the wording of PR 6 before the lift, or lift the
  refusal in PR 6 after the tool-level test of 1S11. In PR 2, list the
  Rust-project tests that change and guard the `cc-insert.sh` call by
  language.

### 1S13 — §3.2 does not state the reason the verifier was chosen

- **Location.** §3.2, the table and *Why Creusot*; Q3, Q4.
- **Scope of this finding.** The choice of Creusot is the maintainer's
  decision and is not questioned here; only the text that justifies it.
- **Defect.** The decided reason is one of method: `cc` step 3 is a
  weakest-precondition method (Frama-C/WP for C), so the Rust verifier
  must generate WP verification conditions natively; Prusti (Viper), Kani
  (bounded model checking) and Aeneas (a translation to Lean) do not, and
  are therefore not candidates; Creusot does, is the richer tool, and
  rests on the Why3 ecosystem as Frama-C/WP does. *Why Creusot* gives
  other reasons instead: it is "the only one awp ships, tests … and has
  campaign experience with", its contracts are attributes, its provers are
  already pinned. The words "weakest precondition" are absent from §3. The
  table rejects Prusti for "an old nightly, little activity" *(itself
  marked unverified)* and Aeneas for a "new trusted base", and the row of
  Kani says "a bound is not a proof" without saying it is not WP. Only the
  Why3 link appears ("the same prover family as WP"). The verdicts "open
  question Q3" and "open question Q4, a later study" also read as if the
  verifier were still open.
- **Proposed fix.** Open *Why Creusot* with the method reason, in that
  order: WP natively, then Why3, then what awp already ships. Add a
  column "WP natively" to the table (Creusot yes; Prusti, Kani, Aeneas
  no) and make their verdict "not a candidate: not a WP method". State
  Verus's case in the same terms, since the decision names three tools and
  the table has four. Reword Q3 and Q4 so that they are about a later
  complement on another plane (`EXEC` for Kani), never about the verifier
  of step 3.

## Nits

- **1N1** — §8: "pure, no FFI; `design/sudo-rs-test.md:45-50`". Those lines
  say the crate "has a lot of FFI that Creusot cannot model" and nothing
  about `src/sudoers` being pure. Mark the claim *(unverified)* and move
  it to the spike's list.
- **1N2** — §4.3 step 2: `predicate`, `open`, `opaque` and `law` are
  listed as bare attributes; the skill at the pinned commit writes
  `#[logic(open)]`, `#[logic(opaque)]`, `#[logic(law)]` *(repo; `#[law]`
  and `#[predicate]` also occur)*. Derive the list from `creusot-std` at
  the stamped commit and test it against that crate's exports, instead of
  writing it by hand.
- **1N3** — §3.2: "it reaches `unsafe`, which Creusot does not". Creusot
  has ghost ownership for raw pointers *(assumed, not checked at
  `f15b985`)*; say "not used in version 1".
- **1N4** — §4.4: add one row for what every safe-Rust proof assumes:
  `unsafe` code outside the scope and in dependencies keeps Rust's
  invariants. "Each one a proved row relies on" does not cover it.
- **1N5** — §4.3 `build.tsv` and the `cfg(creusot)` trap: also record
  `debug_assertions` and the panic strategy of the analysed profile, and
  read `cfg!(creusot)` expressions, not only attributes.
- **1N6** — §5.1 bench line: the gate environment needs `RUSTUP_HOME`,
  `CARGO_HOME` and `CREUSOT_DATA_HOME`, not only the tools on `PATH`
  (`sdkcraft.yaml:65-66`); TS-5 runs the script twice in two environments.
- **1N7** — §4.3 overlay table and §7.2: the C overlay has `scripts/`
  with `phi-canary.py` and `tcb-check.py` (`model-acsl-monitoring/SKILL.md:155`);
  the Rust list names `phi-canary.py` only.
- **1N8** — §4.3 skills: the spec author is blind to the body
  (`model-acsl-sl/SKILL.md`, Lever 1) and C gives it prototypes; say that
  the Rust spec author gets signatures from the rustdoc JSON.
- **1N9** — §2: "names ACSL, Frama-C or WP 314 times": state the command;
  a line count with a similar pattern gives 304.

## Counts

Blockers: 3. Should-fix: 13. Nits: 9.

VERDICT: NEEDS-REVISION
