# Review of `design/rust-cc.md` — round 10

**Date: 2026-12-30.** Reviewed: `design/rust-cc.md` at commit `b91a799`
(3342 lines, revision 10), on the branch `design/rust-cc`. Round 9 is
`git show f77847f:design/rust-cc-review.md` (2 blockers, 3 should-fix, 6
nits); revision 10 answers it and moves the Creusot pin to the release
`v0.15.0`. Not reviewed, as decided: Creusot as the verifier; the package
gate (Q14); Q2 (person-only `unsafe`); Q8 (termination required); Q15 (a
`mod` hatch meeting 5B1); Q16 (upgrade or patch Creusot, sudo-rs
`--dir=src/sudoers` first). Reviewed: whether each round-9 finding is
answered, whether the re-grounding of §5.6 is right at `v0.15.0`, and
new real defects only.

## What was read and verified

- `rust-cc.md`: the whole diff `f77847f..b91a799` (304 insertions, 75
  deletions); in full §4.3 *A module hatch*, stub rule 5, *Termination*
  and *What termination costs*; §4.5 C-V15, C-V18 and the hatch table;
  §5.1 (stamp, trusted list, project pins, the gate); §5.4 A6; §5.5; §5.6;
  §9 Q16, Q17, R2; §10.4; §11.1 S1, S7, S13, X7, X8; the appendix for
  review 9.
- **Creusot at `v0.15.0`** (`fd4d85b2c237ef93147e99f6a0c04acfc89a6a17`,
  2026-11-10) and at the old pin `f15b985`, from a clone of the public
  repository holding both: `git diff --stat f15b985 v0.15.0` outside
  `tests/` and `examples/`; the 51 commits by title; the full diff of
  `cargo-creusot/src/why3find_wrapper.rs`, `creusot-deps.opam`,
  `flake.nix`, `nix/deps/why3find.nix`, `creusot-std/src/lib.rs`,
  `logic/ops.rs`, `std/intrinsics.rs`, `std/mem.rs`,
  `creusot/src/backend/dependency.rs`, `backend/program.rs`,
  `backend/term.rs`, `backend/module_context.rs`,
  `backend/module_context/elaborator.rs`, `contracts_items/intrinsics.rs`,
  `translation/fmir.rs`, `translation/function/statement.rs`,
  `translation/pearlite/from_thir.rs`; at `v0.15.0`
  `ctx.rs:570-590`, `:638-650`, `std/ops.rs:700-744`, `std/iter.rs:117-125`,
  `std/slice.rs:843-854`, `std/rc.rs:1-45`, `logic_alias.rs:1-80`,
  `creusot-setup/src/tools_versions_urls.rs:1-16`,
  `creusot-install/src/main.rs:197-205`, `cargo-creusot/src/main.rs:538-539`,
  `tests/should_succeed/discr_value.rs`, its `.coma` and its proof file,
  `tests/should_succeed/trait_impl.rs:1-30`.
- **Run**: `git diff --quiet f15b985 v0.15.0 -- <path>` for 25 cited
  paths; `git rev-list --count`; `git merge-base --is-ancestor` for
  `cc7011e58`; the §5.1 pattern with `git grep -E` over `creusot-std/src`
  at both commits; `grep -c 'check(terminates)'` in `std/cmp.rs`,
  `std/ops.rs`, `std/iter.rs` at `v0.15.0` and `v0.16.0`.
- **sudo-rs `v0.2.15`** (`e4cfa9c`): `src/sudoers/ast.rs:112-127`.
- **awp** on this branch: `sdks/creusot/sdkcraft.yaml:39-140`.
- No Creusot, no `cargo creusot` and no rustc was run.

**Marks.** *(v0.15.0)*: read or counted in Creusot's source at
`fd4d85b2c`. *(sudo-rs)*: read at `v0.2.15`. *(run)*: executed here.
*(known)*: documented behaviour, from memory. *(assumed)*: my reasoning.

**What the reading confirms of §5.6.**

- *(run)* `v0.15.0` is `fd4d85b2c`, of 2026-11-10, a descendant of
  `f15b985`, 51 commits after it; `v0.16.0` is `bd2a1c607`, 2026-12-02,
  197 after the old pin and 146 after `v0.15.0`. `rust-toolchain` is
  `nightly-2026-08-03` at `f15b985` and `v0.15.0`, `nightly-2026-10-26`
  at `v0.16.0`. `cc7011e58` is in neither release. `std/cmp.rs`,
  `std/ops.rs` and `std/iter.rs` carry no `check(terminates)` at either
  release.
- *(run)* **Unchanged between the two commits**, as §5.6's table says:
  `creusot-std-proc/src`, `creusot-args`, `creusot-rustc`,
  `validate/traits.rs`, `validate/purity.rs`, `validate/terminates.rs`,
  `translation.rs`, `translation/traits.rs`, `translation/function.rs`,
  `function/terminator.rs`, `translation/specification.rs`, `ctx.rs`,
  `backend.rs`, `backend/ty_inv.rs`, `std/cmp.rs`, `std/ops.rs`,
  `std/iter.rs`, `std/iter/`, `std/slice.rs`, `std/borrow.rs`,
  `std/collections/`, `std/fmt.rs`, `std/boxed.rs`, `std/option.rs`,
  `logic/seq.rs`. So N3/E8, A2, E2-for, E6/E7, the bounded-impl and
  call-site rules, P1's hook (`ctx.rs:572-587`, read), the refusal of a
  local `extern_spec!` (`ctx.rs:640-648`, read), E1m, purity and
  termination stand as read at the old pin, line numbers included.
- *(v0.15.0)* **The two line shifts are right.** `elaborator.rs` gains
  one line before the cited range (`use rustc_abi::Size;`, the two
  changed import lines stay two) and the discriminant term after `:1260`:
  `:218-232` is `:219-233`, same text. `creusot-std/src/lib.rs` gains
  `discriminant_kind,` at `:71`: `:84-650` is `:85-651` (`:85` is `pub mod
  macros {`), `:590-627` is `:591-628`. `why3find_wrapper.rs` changes one
  line for one at `:88`, so `:15-42`, `:40`, `:58-68`, `:118-124` hold.
  `backend/program.rs` changes only after `:941`. No other file the note
  cites with a line number is touched (searched: every citation of a
  touched file).
- *(v0.15.0)* **9B1's cause is removed.** `std/intrinsics.rs:24-26`
  specifies `discriminant_value` as `#[check(ghost)]` with
  `#[logic_alias(discriminant_value_logic(*v))]`; a program call gets the
  postcondition `result = discriminant_value_<T> v` (Creusot's own
  `discr_value.coma`, module `M_use_intrinsic`, proved), and for an enum
  the logic function is a `match` giving each variant its literal
  (`elaborator.rs`, the new `discriminant_value_logic_term`; `discr_value.coma`, `discriminant_value_Foo`),
  generic enums included (`TyKind::Adt(def, args) if def.is_enum()`). So a
  derived `eq` on a fieldless enum has what it needs, and the
  `unreachable()` arm of `Qualified<T>` and `Args` has the distinct
  literals §5.6 relies on; that the provers close it is rightly
  *(assumed until S1(c))*. Creusot's own `trait_impl.rs` still has its
  derived enum commented out, so no upstream test shows it: the spike
  check is needed, and is named.
- *(v0.15.0)* why3find is called with `--summary --no-autodetect
  --no-autoload` (`why3find_wrapper.rs:88`); `Rc` and `Arc` lose `View`
  and gain `DerefLogic` (`55f70572e`, merged as `1457ef3b0`);
  `cell/permcell.rs` is `cell/pcell.rs`; `Cargo.toml` is `0.15.0`, and
  `cargo creusot version` prints `cargo-creusot 0.15.0` (`main.rs:539`).
- *(run)* The §5.1 pattern gives 1008 lines at `f15b985` and 1010 at
  `v0.15.0`; "re-run, not unchanged" is right.
- *(sudo-rs)* **9N4 was my error.** `Tag` has six fields, the sixth
  `pub(super) ignored: Vec<Span>` at `ast.rs:126`. §4.3's table is right
  and the finding is withdrawn.

The inaccuracies found in §5.6 change no rule and are nit 10N1.

## Round-9 findings: are they answered

| Finding | Status in revision 10 |
|---|---|
| 9B1 no `discriminant_value` specification at `f15b985` | **answered**: the pin moves to `v0.15.0`, which has it (verified above); X7 expects 8 open `__refines`, S1(c) and case (1) of `cc-derive/` check the three enum shapes, the enum twin has a way to be written (`#![feature(core_intrinsics)]` in our fixture). The proof itself is S1(c)'s |
| 9B2 E1m lists by syntax | **answered**: lists from the rustdoc JSON and from the expanded source, failing closed on any disagreement, on a parse failure and on a difference with the row; three canaries. The design is right because it is the disagreement that fails, so neither source need be complete alone. What is left is empirical (10N3) and one stale sentence in C-V18 (10N2) |
| 9S1 termination costs, no test of the floor | **answered**: the three kinds with their lines (re-read at `v0.15.0`: `Result`'s `from_residual` has no `check`, `Option`'s is `check(ghost)`, `Iterator::next` has none, `slice::Iter::next` is `check(ghost)`); Q17 widened; X8 at 30%, set before the spike; §10.4's fixture avoids all three; `purity-refused` named. The word is not carried to the places the linter is built from (10N2) |
| 9S2 the patch in the stamp | **answered**: `creusot <base>+awp.<n>`, one `creusot-patch` line per file, the order of the step on the patched tree, the pins test, the one-byte canary. One sentence of §5.1 still describes the old version string (10N1) |
| 9S3 A6 narrower than P2's use | **answered** in A6 and §5.5. The new text and P2's own bullet now describe two different patch files (10N4) |
| 9N1, 9N2, 9N3, 9N5, 9N6 | **fixed** as the appendix says |
| 9N4 | **withdrawn** (my misreading; see above) |

## Blockers

None.

## Should-fix

None. I looked for one in three places and found each below the line:
the text that is stale after the two round-10 changes is disambiguated by
a newer, explicit sentence elsewhere (10N2); P2's two descriptions are
both sound (10N4); everything else open is an experiment the spike
already names or can name.

## Nits

### 10N1 — Five inaccuracies in §5.6 and one stale sentence in §5.1; none changes a rule

**Where.** §5.6, *What the move changes* and the table; §5.1 *The gate*
(line 2113); §3's table (line 311).

**Evidence** *(v0.15.0, run)*.

1. *Banked runs* row: "`backend/dependency.rs` loses
   `Dependency::Discriminant`". That variant was added by `7cefc714b` and
   removed by `a27ff56bc`, both inside the range; it exists at neither
   end. The net change of the file is the removal of the
   `Intrinsic::SizeOfLogic` special case in `base_ident` (`8c86c1c13`),
   which renames a symbol inside modules, not a module. The conclusion
   (no module name changes) holds.
2. *`cargo creusot prove`* row: the why3find version is not named by
   `nix/deps/why3find.nix` (it takes `version` as an argument; `flake.nix`
   gives it) and, for the SDK, by neither: `sdkcraft.yaml:99`, `:109`
   run Creusot's `./INSTALL`, which reads `creusot-deps.opam` of the
   checkout (`creusot-install/src/main.rs:197-205`), where why3find goes
   from `git-0f054b93` to `git-89dd8721`. So **the SDK has no why3find
   pin of its own to move**: it follows the checkout. And
   `WHY3FIND_VERSION` is `"1.3.0"` at both commits
   (`tools_versions_urls.rs:11`), so `sdkcraft.yaml:119`'s check, §3's
   "why3find 1.3.0" and the stamp's `why3find <version>` line read the
   same for two different why3find commits.
3. *Trusted list* row: "`std/intrinsics.rs` gains an `extern_spec!` item
   and an `#[intrinsic(…)]` line, both matched". The pattern matches one
   new line there (`:44`); the new item sits in the block whose opener
   `:5` was matched already, and its own lines (`#[check(ghost)]`,
   `#[logic_alias(…)]`) match nothing, as for every item of a block (the
   list is per occurrence). `std/mem.rs` also gains an extern-specified
   `core::mem::discriminant`, with no new matching line.
4. The list of changed files leaves out `creusot-deps.opam`, `flake.nix`,
   `nix/deps/why3find.nix`, `Cargo.toml`, `Cargo.lock`,
   `creusot-std/Cargo.toml`; the first is the one item 2 rests on.
5. §5.1 line 2113 still says "`cargo creusot version` gives
   `cargo-creusot 0.15.0-dev` only (`sdkcraft.yaml:118`)"; at `v0.15.0`
   it prints `cargo-creusot 0.15.0`, as §5.6's last row says.

**Proposed fix.** Correct the five sentences; cite `creusot-deps.opam`
for why3find and write the stamp's line as `why3find 1.3.0
git-89dd8721` (the opam pin of the patched checkout). **Spike check X6**:
the stamp's why3find line and `why3find --help` listing `--no-autodetect`
and `--no-autoload` on the built SDK.

### 10N2 — The two round-10 changes are not carried to the places the linter is built from

**Where.** §4.5 C-V18, last sentence ("An E1m row's lists … are
recomputed from `awp-rust-erase forms` and compared here too"); §4.3 stub
rule 5 ("has one of two reasons", the printed line `(<t>
cannot-translate, <p> cannot-prove)`); §4.5 hatch table, third row ("a
`cannot-prove` stub whose termination is not proved"); the `logs/` row
(line 488).

**Defect.** §4.3 *A module hatch* now says the syntactic `forms` output
"is used only to place the E1m", and §6 gives `forms --expanded`; C-V18
names neither `--expanded` nor the rustdoc JSON. §4.3 *Termination* (b)
adds a third reason word, `purity-refused`, with its log; rule 5, the
linter's count line and the hatch table know two. The newer sentences
are explicit, so a builder can resolve both; a reader of §4.5 alone would
build the syntactic comparison of round 9 or reject the third word. Both
fail closed.

**Proposed fix.** C-V18: "recomputed as §4.3 *A module hatch* says, from
(A) and (B)". Rule 5: "one of three reasons", the evidence of
`purity-refused` (the `translate-probe` log with `check(terminates)`
added, naming the callee), the count line with a third figure, the hatch
table's row and the `logs/` row. No spike check: text.

### 10N3 — Whether source (B) is usable on the first target is not among S7(c)'s checks

**Where.** §4.3 *A module hatch* ("`-Zunpretty=expanded` through `cargo
creusot`", "when (B) does not parse (the E1m is then refused and must be
narrowed)"); §11.1 S7(c), X7.

**Defect.** *(known)* Pretty-printed expansion is not guaranteed to be
Rust that syn parses (`format_args!` nodes, `builtin #` syntax, hygiene
of `$crate` paths), and syn parses a file or fails on it whole: an
unparseable token outside every E1m refuses every E1m, and narrowing one
does not help. The text also leaves open under which `cfg` (B) is
expanded (the rustdoc JSON of §4.2 is a plain build; `cargo creusot` sets
`cfg(creusot)`) and whether `cargo creusot` accepts the pristine package,
which has no `creusot-std` dependency. Each case fails closed; the cost
is that the hatch of Q15 may be unusable on sudo-rs, which X7 would then
show as a frontier over the cap. S7(c) tests the agreement on the
fixture only.

**Proposed fix.** Say that (B) is the expansion of the pristine package
under the same `cfg` as (A), and that a parse failure is reported with
its position. **Spike check S7(c)**, on sudo-rs `v0.2.15` and not only
the fixture: (B) parses for the whole crate; (A) and (B) agree under each
E1m X1b proposes; where rustdoc places an impl written in a function
body and an item of a `#[doc(hidden)]` module.

### 10N4 — P2 is described as two opaque functions in its bullet and as one function and a definition in the soundness paragraph

**Where.** §5.5 *P2* ("`deep_model` a `#[logic(opaque)]` function", for
each type); §5.5 *Why it cannot affect soundness* ("P2 defines
`OsString`'s model as the model of `self.as_os_str()`"); §5.4 A6.

**Evidence** *(v0.15.0)*. `creusot-std/src` names neither `OsStr` nor
`as_os_str` (searched), so a logic body cannot call `as_os_str`: the
second description needs a further logic function, opaque again.

**Defect.** Two patch files fit the note. Both are sound: with two opaque
functions the cross-type `PartialEq` and `Borrow` specifications assume
that the two agree, which the platform's bytes satisfy; A6 already states
the assumption as one embedding. What differs is the line count of
`creusot-std-trusted.tsv` and what a proof can derive.

**Proposed fix.** Keep the bullet (two opaque functions) and reword the
paragraph: "A6 assumes that one embedding serves both; the specifications
P2 activates state it, the patch does not define it". **Spike check
S1(c)**, case (2) of `cc-derive/`: a struct with an `OsString` field
compared with an `&OsStr` translates.

### 10N5 — S1(c) and case (1) do not name the derived `partial_cmp` and `hash` of an enum

**Where.** §5.5 case (1) (`#[derive(PartialEq, PartialOrd)] enum Q<T>`);
§11.1 S1(c); X7.

**Evidence** *(known; v0.15.0 for the specification)*. On an enum with
two or more variants the derived `partial_cmp`, `cmp` and `hash` also
call `discriminant_value`, and then call `partial_cmp`, `cmp` or `hash`
**on the discriminant** (an `isize` by default), a trait call that
inherits `creusot-std`'s specification and its bounds. That differs from
`eq`, which compares the two discriminants with the primitive operator.

**Defect.** The three enum shapes of S1(c) are stated for the derived
modules in general; the fall-through arm on the discriminant is the part
9B1's move does not obviously cover, and X7's count of 8 assumes these
modules prove where the scope derives them.

**Proposed fix.** **Spike check S1(c)**: for each of the three shapes,
the modules of the derived `partial_cmp` and, where `src/sudoers`
derives them in scope, `cmp` and `hash`, by name; S8 counts any that
stays open before X7 is judged.

## What only the spike can settle

S1(c) (that the derived enum modules prove at `v0.15.0`, the
`unreachable()` arm included; 10N4; 10N5), S7(c) (10N3, and rustdoc's
placement), X6 (the why3find line, 10N1; the version string of a patched
tree), S13 with X8 (the share), S12 (the span mapping at the new pin),
case (4) of `cc-derive/` (the termination graph under P1), and X7's
counts. Nothing above needs a decision before the spike.

## Counts

Round 10: **0 blockers, 0 should-fix, 5 nits.** Of round 9's 11
findings, 10 are answered (9B1, 9B2, 9S1, 9S2, 9S3, 9N1, 9N2, 9N3, 9N5,
9N6) and 1 is withdrawn as the reviewer's error (9N4). The re-grounding
of §5.6 at `v0.15.0` is verified against Creusot's public source for
every rule it lists; its inaccuracies are 10N1.

VERDICT: ONLY-NITS
