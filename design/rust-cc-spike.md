# The rust-cc spike (PR 1): results

Date: 2026-12-31. This is the results note of the spike of
`design/rust-cc.md` §11.1: each check's answer, the counts, and the
verdict on X1 to X8. The prototype, the fixture, the patches and the raw
evidence are in `design/rust-cc-spike/`.

**State (2026-12-31): S1–S4, S6, S7, S9–S11 have run on the new pin (S1,
S3, S7, S8 partial; S5, S12, S13 not run); X4, X5 met, X1a open, X1b
not met as measured before E9 (re-run below), five not judged.** The
round-1 review is `design/rust-cc-spike-review.md` (VERDICT: FIX); this
revision answers its findings 1 to 23.
The spike runs on `win` in a sl-awp-test Q63 spike slot. The person
decided seven points on 2026-12-31 (*The person's decisions*): the pin
moves to Creusot `d58c6ef13`, P2 carries a trusted `ensures` on
`as_os_str`, `#[check(ghost)]` is admitted on `deref`/`deref_mut`
(E9), P3 makes `dyn Fn` and `dyn FnOnce` opaque, and P4 removes the E1m crash. PR 2 does not start.

## The person's decisions of 2026-12-31

1. **The ICE: a newer Creusot pin, not the backport "P3-cfg".** The pin moves to the first
   upstream commit that fixes the ICE: **`d58c6ef13`** (2026-12-18, on
   `master`; no release holds it). The backport P3-cfg (`options/p3-cfg-param-attrs.patch`)
   is not adopted; its evidence run at the old pin is kept
   (`evidence/win-2026-12-31/batch2/p3-try/`).
2. **`OsString`: a trusted `ensures` on `as_os_str` in P2.** P2 gains an
   `extern_spec!` on `OsString::as_os_str` with `#[check(terminates)]` and
   `#[ensures(result.deep_model() == self.deep_model())]`: the model of
   `s.as_os_str()` is the model of `s`, so a comparison across the two types
   sees one embedding. It is listed in A6 (Linux only, as the rest of A6),
   and the SDK test covers it (*proposed edits*, below; the spike's own case
   is in `checks/s1c-os.rs`).
3. **The `deref` purity errors (review finding 18): option (a).** Upstream
   specifies `Deref::deref` and `DerefMut::deref_mut` as `#[check(ghost)]
   #[requires(false)]` on purpose (`creusot-std/src/std/ops.rs:221-231`,
   also at `fd4d85b2c`), and `validate_impls` tests an impl method's
   purity whatever `#[trusted]` says, so no version-1 form removed the
   error and X1b failed by its own text. The person admits
   `#[check(ghost)]` as a version-1 form, **E9**, only on the
   `deref`/`deref_mut` methods of `Deref`/`DerefMut` impls (`rust-cc.md`
   §4.3 table, the hatch table, X1b). Its cost: a body not pure enough for
   ghost code fails. `awp-rust-erase deref-ghost` places it.
4. **The `Box<dyn Fn>` blocker of run (3): option (c), a Creusot
   enhancement; then `dyn FnOnce` too.** **P3**
   (`patches/0003-dyn-fn-opaque.patch`, sha256
   `e5b02af1d0357308a5a14b374960940d1884bd3061b911e1c37f64f975e90a27`, two
   hunks): `core::ops::function::Fn` and `FnOnce` in Creusot's
   `DYN_COMPATIBLE` list, and an `Unknown` resolution for every `dyn` type.
   A call keeps `Fn::call`'s / `FnOnce::call_once`'s specification with a
   bodiless precondition and postcondition (the `_ => None` arms of
   `precondition_term`/`postcondition_term`), so it proves only under a
   contract that states them. `dyn Fn` gets upstream's seven trusted laws,
   satisfiable (A6). `FnMut` stays out. No upstream commit admits these
   types (`master` `7d781eca0`). The version with `Fn` only, reviewed by
   Fable on `454d1e6`, had sha256 `7454d816175b878b285a2964989c3ad812233492cc0eeb4c614d22bc59015596`.
5. **The E1m crash ("Failed to normalize inherited contract"): option
   (b').** **P4** (`patches/0004-trusted-inherited-contract.patch`,
   sha256 `39b6bbb564bb47f5e859714526dd917c5c2f4e45ef7543fb3242dfdba6f62578`,
   one hunk; `d9406c07…` before review 3): for an item under `#[trusted]`
   only, an `ensures`-only inherited contract that does not normalise is
   dropped without the delayed bug; every other item, and every inherited
   contract with a `requires`, keeps it. It assumes nothing beyond the E1/E1m rows. Generated
   models for out-of-scope derived types (option (a)) stay a fallback;
   `awp-rust-erase deep-model-derived` is kept for it, unused. The upstream
   issue is drafted in `upstream/creusot-trusted-inherited-contract-ice.md`.
6. **`SudoString`: option (b).** Its model is `inner`'s without the last
   character (`self.inner@.subsequence(0, self.inner@.len() - 1)`, the
   `str` that `Deref` gives, `src/common/string.rs:90-96`), written in
   `common/string/__awp_spec.rs`, `#[logic(open(super))]`: its body names
   the private `inner`, so it is open only in `common::string`. The person
   approves the E1m row for its comparisons: the inherited contracts of
   `PartialEq<str>`, `PartialEq<&str>` (`:112-124`, true under the model by
   their bodies) and the derived `PartialEq` (`:15`, true under the
   invariant "every `inner` ends with exactly one NUL", which `new`,
   `:21-28`, and `default`, `:45-50`, keep). Tests (`checks/s-sudostring.rs`):
   `include_ok` proves with the model, `include_wrong` fails, and with a
   model that keeps the NUL `include_ok` fails too; from outside the
   module, `is_inc` and `both_x` prove and `is_inc_claim` fails. The
   test's derived `eq` is left untrusted, and `vc_eq_SudoString` fails
   (2 of 3 goals): its inherited contract needs the NUL invariant, which
   Creusot does not know; in sudo-rs, under the E1m, it is the row's third
   assumed contract, with each impl's provided `ne`.
7. **`"ALL"`: option (a), P5** (`patches/0005-str-valtree-constant.patch`,
   sha256 `71f23017073fdec83736aa1e249171aab666a741604d8cb574a0f171c0f16a17`; `e70ec87b…` before its comment was reworded):
   one arm in `valtree_to_term` builds the `Literal::String` of a `&str`
   valtree. Tests (`checks/s-str.rs`): `matches!(s, "ALL")` and a
   multi-arm `match` with an or-pattern (`ast.rs:703-706`'s shape)
   translate, each `.coma` holds the one string constant as `s == "ALL"`
   does, and false claims on them fail. A byte-string pattern is refused
   earlier, by upstream's `span_bug` on slice patterns
   (`backend/projections.rs:249`), with or without P5; P5's `None`
   remainder is not reachable from a pattern. The upstream drafts are
   `upstream/creusot-str-pattern-constant.md` and
   `upstream/creusot-byte-string-pattern-ice.md`.
8. **The `fn`-pointer call: (a) now, (b) upstream.** E1 `trusted` on
   `<defaults::SettingsModifier as Parse>::parse` (`src/sudoers/ast.rs:751-877`,
   the one function that holds the calls through `checker` at `:793`,
   `:842`, `:855`, `:859`): its row is `TOOL-LIMIT`, "a call through a `fn`
   pointer; Creusot has no translation (`translation/function/terminator.rs:56-59`,
   `analysis.rs:750`); upstream issue drafted"
   (`upstream/creusot-fn-pointer-call.md`). It is the fourth in-scope E1.
   (The prototype key builder renders the key as `<Box<dyn FnOnce> as
   …Parse>::parse`, losing the alias's arguments; the key of record is
   rustdoc's.)
9. **E9's cost: per-impl `deref` contracts.** `#[check(ghost)]` plus a
   contract, replacing the inherited `requires(false)`: in scope,
   `Hostname` (`tokens.rs:76-80`) gets `#[ensures(*result == self.0)]`,
   proved from the body as ghost code; the seven under an E1m get
   `#[ensures(true)]`, which assumes nothing beyond the E1m row. A stronger
   contract goes only where an in-scope proof needs it, per impl, listed
   and approved by the person first; none is added. Tests
   (`checks/s-deref.rs`, `run12-fnptr-deref/s-deref/`): the in-scope
   `deref` proves; a caller gets `*result == h.0` (`name_of` proves, the
   false `name_claim` fails); a caller of an E1m `deref` proves with an
   unconstrained result (`through_hatch`), and a claim about that result
   fails (`through_hatch_claim`).
10. **The `ReifyFnPointer` stop: E1 `trusted` on `<T as Parse>::parse`**
   (`src/sudoers/basic_parser.rs:223`; the nested `accept_escaped` falls
   under it through `is_trusted_item`). Its row is a `TOOL-LIMIT`:
   "`ReifyFnPointer` cast of `T::accept_1st`/`T::accept` and direct calls
   through those pointers (`:232`, `:235`, `:252-253`); Creusot has no
   translation; upstream draft `upstream/creusot-fn-pointer-call.md`
   (calls, reify cast, linking axiom)". **Its cost:** the function's own
   proof, its token loop's panic-freedom and the `MAX_LEN` check, for all
   15 `Token` impls; callers lose nothing they have today. It is the fifth
   in-scope E1.
11. **`match` on `char`: P6, a carried patch** (`patches/0006-char-switch.patch`,
   sha256 `0a19d1faae0e25ed4a625b7dad97eef87ca473500ca5df5b8f7f84d3ce54ab23`,
   two hunks; P-numbers name carried patches only, so the `fn`-pointer
   proposal has none): a `char` discriminant switches as an unsigned one,
   each branch constant `Char.of_int <value>`, the term of a `char`
   literal. It assumes nothing. Tests (`run14-p6/s-char/`): every positive
   case proves, every false claim fails, `is_nl.coma` holds the same
   `Char.of_int 10` as `eq_nl.coma`, `'é'` and `'😀'` behave the same, and
   the range pattern gives the same result with and without P6. The
   `terminator.rs` hunk applies at `master`; the `program.rs` hunk needs a
   rebase there. Upstream draft: `upstream/creusot-char-switch.md`.
12. **Sites 1 and 2 (`<Entry as Display>::fmt`, `<Verbose as Display>::fmt`): P9 dropped, E1.**
   They get E1 `trusted`, `TOOL-LIMIT` rows "`cannot-translate`: `.rev()` on the revealed
   `Map<slice::Iter<usize>, _>`; no `DoubleEndedIteratorSpec for Map` (E0277)"
   (`scripts/run3-e1-stage1.txt`). **The reasoning** (spec `creusot-opaque-iterator-spec-6.md`
   §5.1): they would translate with a `Map` back model (draft 3's P9) and their `rev` call still
   would not prove, since the precondition of the closure `|&i| &self.1[i]` (`mod.rs:484`) is
   inferred from its body (the bounds check), and no contract on `VecOrd::iter` can name the hidden
   `Map`'s closure: rustc type-checks a contract against the opaque type (and, as stage 1 found, a
   contract cannot be written at all on a function returning `impl Trait`, E0562). So a patch was
   not worth building for them. Lost: two X2 reach keys. Gained: no change to
   `DoubleEndedIteratorSpec`, no new trusted model.
13. **Stage 1 of the opaque-iterator enhancement: P7 and P8** (the person, 2026-12-31: "yes, start
   phase 2 with stage 1"; spec `creusot-opaque-iterator-spec-6.md` §§3-4, §10.1).
   **P7** (`patches/0007-reveal-local-opaque-types.patch`) reveals local opaque types of untrusted
   definers; **P8** (`patches/0008-iterator-bound-elaboration.patch`) elaborates `T: Iterator`,
   `T: DoubleEndedIterator` and `τ: IntoIterator` in local free functions and inherent methods,
   checked at each call, with non-call uses refused. No new trusted model; A6 has P7's decided
   behaviour and P8's stated hypothesis. The written checks: `rust-cc-spike/stage1-s1.2.md`;
   the results: *Stage 1 (P7, P8) and P14*, below.
14. **Trusted constants: P14, a carried patch** (the person, 2026-12-31: "yes, carry the
   trusted-constant fix as a patch"; `patches/0014-trusted-const-opaque.patch`, numbered after the
   spec's P7 to P13). A constant under `#[trusted]` is opaque, with no setter, so the setter that
   wrote `ERROR_UNBOUND_f0` (the diagnostic run's `root_runas.coma`) is gone. Rule-9 tool work
   that adds no trusted item: it only stops revealing what `#[trusted]` hides.
15. **The `str` iterators: P15, a carried patch** (the person, 2026-12-31: direction (a) EXTEND,
   and "follow the recommendations for Q1–Q7, start phase 2", `creusot-str-iterator-spec-3.md`
   §8 in the bench repo). `patches/0015-creusot-std-str-iterators.patch`: models of `Chars`,
   `Split<'_, char>` and `RSplitN<'_, char>` and the specs of `str::chars`, `split` and `rsplitn`, in
   `creusot-std` only. The results: *P15, the `str` iterators*, below.

## The ICE of S1 run (1): its trigger, and the person's choice

**Confirmed** (`scripts/s1-repro.sh`, `evidence/win-2026-12-31/repro/`):
the trigger is an attribute on a function **parameter** that is left after
`#[cfg]`/`#[cfg_attr]` expansion. One crate per variant, on the installed
Creusot (v0.15.0 + P1 + P2; the same variants on the new pin give no ICE):

| Variant | Source | Result |
|---|---|---|
| A | `pub fn f(#[cfg(unix)] x: u32)` | the ICE (`get_normal_item`, from `gather_params_open_inv`) |
| B | the same fn, no attribute | no ICE; translates (the prove step then wants `why3find.json`) |
| C | `#[cfg_attr(unix, allow(unused_mut))] mut x` | the ICE |
| D | A's fn in an inline `mod` under `#[creusot_std::macros::trusted]` (an E1m) | the ICE |
| E | upstream's regression test `bug/cfg_param.rs` (of the fix below) | the ICE |
| G | sudo-rs + the Cargo.toml line, the two `#[cfg]`s of `src/system/audit.rs:382-383` removed | no ICE; next error: "The `creusot_std` crate is not loaded" |
| G2 | G + one `extern crate creusot_std;` at the end of `src/lib.rs` | no ICE; 70 translation errors: 55 E0277 (`DeepModel`), 8 `deref` not `check(ghost)`, 4 mutual recursion, 2 E0271, 1 transparency (`…/repro/G2.log`) |

- **Where it is in sudo-rs:** the only attributed parameters of the
  package are `#[cfg(not(test))] forbidden_user` and `#[cfg(test)]
  forbidden_user` of `traversed_secure_open`, `src/system/audit.rs:382-383`
  (a grep for an attribute before `name:` over `src/`, 2 hits). The
  earlier note named the function `forbidden_user`; it is
  `traversed_secure_open`.
- **`--dir=src/sudoers` alone does not avoid it.** The visitor
  (`creusot::ctx::gather_params_open_inv`, in `translation::before_analysis`)
  walks the whole crate's AST after expansion, before any scope exists;
  `--dir` is awp's notion, not Creusot's. D shows that an E1m on the
  enclosing module does not hide it either. No erasable form can remove a
  pristine attribute. So with the pin as it is, **no** scope of sudo-rs
  translates.
- **Upstream fixed it:** `d58c6ef13` (2026-12-18, "Fix a panic on `#[cfg]`
  attributes on function parameters"): `is_open_inv_param` skips every
  attribute that is not `AttrKind::Normal`, with the regression test of E.
  It is on `master` only: **no release has it** (`v0.16.0` of 2026-12-02 has
  the same code as the pin).
- **A finding beside it (G):** v0.15.0 refuses a crate that does not use
  `creusot_std` ("The `creusot_std` crate is not loaded"). So "the pristine
  package plus the one `Cargo.toml` line" (S1 run (1)) cannot translate as
  written: one source line is needed in the crate root, as in S1(b). Which
  line, and how the faithfulness grammar admits it, is S2's question
  (below) and a revision of §4.3.

**Why B, G and G2 end `ice=no` with `rc=1`:** B translates cleanly and
only `cargo creusot`'s prove step fails, because the crate has no
`why3find.json` (`cargo creusot init`'s file; the S-scripts now copy it);
G stops at "The `creusot_std` crate is not loaded"; G2 stops at its 70
translation errors. None of the three is the ICE.

The two options (the backport, then called P3 and now P3-cfg; a newer pin) were set out for the person on
2026-12-31; the decision is above. P3-cfg is `options/p3-cfg-param-attrs.patch`,
with its evidence run at the old pin (`batch2/p3-try/`: it removed the
ICE, and run (1) then gave G2's 70 errors).

## The pin moves to `d58c6ef13`

**Why this commit.** `d58c6ef13` ("Fix a panic on `#[cfg]` attributes on
function parameters") is the only commit from `fd4d85b2c` on that changes
`is_open_inv_param`, and its parent `8d926278f` still calls
`get_normal_item` on every attribute that is not a doc comment
(`attributes.rs:249-253` at the parent). So it is the earliest commit with
the fix. **The proof by the reproducer** (`scripts/pin-proof.sh`, on the
same nightly, variant A of `s1-repro.sh`): reproducer A, built against each commit with
`nightly-2026-12-06`: **the parent `8d926278f` crashes** (the same
`get_normal_item` ICE, from `gather_params_open_inv`); **`d58c6ef13`
translates it** (`evidence/win-2026-12-31-pin-d58c6ef13/run2/pin-proof/`).
At `d58c6ef13`, variants A, C, D and E all translate with no ICE (`…/repro/`).

**Age (the two-week rule).** `d58c6ef13`'s commit date is
2026-12-18T13:06:46Z (author date 2026-12-17T20:01Z); it reached `master`
by the merge `63c9df9ca` (#2451) at 2026-12-18T14:18Z. On 2026-12-31 it is
13 days old. **No commit two weeks old fixes the crash**: `d58c6ef13` is
the earliest fix, so the rule's fallback ("the latest commit two weeks old
that still fixes it") has no candidate. The pin stays `d58c6ef13`, and it
meets the rule from **2027-01-01T13:06Z**; nothing built on it ships
before then. Its nightly `nightly-2026-12-06` is 25 days old and meets the
rule.

**What moves:**
- **The pin:** `fd4d85b2c` (v0.15.0) → `d58c6ef13`
  (`d58c6ef13673db600733aa44a0baf1eb4af5b9e9`), 216 commits, an untagged
  `master` commit. The SDK's version string is that of the workspace at
  `d58c6ef13` (`versions.txt` of the new build).
- **The nightly:** `nightly-2026-08-03` → **`nightly-2026-12-06`**
  (`rust-toolchain` at `d58c6ef13`; the parent has the same).
- **P1 rebased** (`patches/0001-derived-comparison-bounds.patch`, sha256
  `d17b403e…`, narrowed to `PartialEq` on 2027-01-02 as `2c993e78…`, *P1 narrowed*, below; the old one is `patches/at-fd4d85b2c/`):
  - `param_env`'s `else` branch is the same text at the new pin; the
    `extern_spec` branch around it now also takes `inherited_extern_spec`
    (`cc7011e58`) and builds its clauses with `util::caller_bounds` and
    `normalize_param_env_or_error(…, clauses.collect(), …)`. P1 follows
    that form;
  - **one hunk is new:** S1(c)'s c2 at the old pin met a rustc ICE ("Failed
    to normalize `<Q<T> as DeepModel>::DeepModelTy`") in
    `translation::traits::logic_refinement_term`, which builds its own
    `TypingEnv::non_body_analysis` and so never saw P1's bounds. P1 now uses
    Creusot's `param_env` there for the items P1 covers, and only for them
    (`derived_comparison_predicates` is `pub(crate)` for that);
  - `inherited_extern_spec` does not reach a local derived impl: it returns
    `None` unless the impl is in a crate Creusot does not verify
    (`specification.rs:388-394` at `d58c6ef13`). So P1 is still needed;
  - **a third change, found on `win`:** on `nightly-2026-12-06`
    `PartialEq` is no longer `lang_items().eq_trait()`, so the first
    rebase (`patches/awp.3/`, `run1/`) never fired: `Q<T>` kept its `T: DeepModel` E0277
    (`run1/s1c/c1.log`) and a debug build showed P1 returning at
    the trait test (`run1/p1-debug/`). P1 now matches the three
    traits by diagnostic item (`PartialEq`, `PartialOrd`, `Ord`), and by
    lang item as before (the second rebase, `run2/`);
  - it applies at `d58c6ef13` (`git apply --check`), not at `master`
    `7d781eca0` (`traits.rs` changed again); it compiles there (`setup.log`
    of `run2`).
- **P2 rebased** (`patches/0002-…`, sha256 `1125e85f…`): the same models,
  plus the `as_os_str` specification of decision 2. It applies at
  `d58c6ef13` and at `7d781eca0`.

### §5.6 rule by rule, re-read at `d58c6ef13`

*Read in `git diff fd4d85b2c d58c6ef13` and in the files at the new pin;
not run unless a check is named.* Every cited file changed.

| Rule | Grounded in | At `d58c6ef13` |
|---|---|---|
| N3, E8 and *What the macros insert* (2B1); A2 | `creusot-std-proc/src/creusot/invariant.rs`, `specs.rs`, `creusot.rs` | **changed.** `invariant.rs` (`desugar_for`, `:249-277`): the `for` expansion now binds the iterator by `match IntoIterator::into_iter(iter) { mut it => … }` instead of `let mut it = …;`, and the `None => break` arm comes first; it still calls `snapshot!` bare, so E8 stays. `specs.rs`: `requires`/`ensures` mark the parameters `#[allow(unused)]` on a copy of the signature (`mark_unused`, `f16194def`). `creusot.rs`: new `erase!`, `#[unspecified]`, and `#[opaque]` refused on anything but a type. The closed list of insertions is re-measured by S5(a), the golden file; **open until S5** |
| E2-for, the iterable rule (3S3) | `invariant.rs` and rustc's temporaries | **changed**: the `match` keeps the iterable's temporaries for the whole loop, as a real `for` does; the rule's text is re-read against S5(a); **open until S5** |
| E6, E7 withdrawn; the features `cargo creusot` passes | `creusot-args/src/lib.rs:4-17` | **unchanged** (S2, S4 re-run) |
| The `creusot-std` trusted list and the §5.1 pattern (6S3, 7N1) | `creusot-std/src` | **re-run**: `lib.rs` loses its `macros` module to `macros.rs` (`38e273548`); `std/cmp.rs` (derives of `Eq`/`Ord`/`PartialOrd`, `Ordering` helpers), `std/iter.rs` (+172), `std/slice.rs`, `std/intrinsics.rs` change; P2's new lines included |
| The macro paths (`creusot-std/src/lib.rs:84-650`, `:590-627`) | `creusot-std/src/lib.rs` | **moved** to `creusot-std/src/macros.rs` (634 lines): `requires` `:15`, `ensures` `:55`, `snapshot` `:85`, `check` `:207`, `invariant` `:236`, `logic` `:313`, `proof_assert` `:379`, `trusted` `:421`, `variant` `:464`, `pearlite` `:482`, `extern_spec` `:487`, `maintains` `:496`, `bitwise_proof` `:504`, `erasure` `:556`; the paths `::creusot_std::macros::…` are unchanged |
| The impl-of-a-bounded-trait rule (6S1) and the call-site rule (7B1) | `validate/traits.rs:52-178`, `translation.rs:60-100`, `translation/traits.rs:96-117`, `function/terminator.rs:77-84`, `std/cmp.rs` | **changed**: `traits.rs` and `terminator.rs` by the toolchain moves and `cc7011e58`; `validate/traits.rs` +2; `std/cmp.rs`'s `PartialEq`/`PartialOrd` specifications still carry the `DeepModel` bounds (`:21-37`). Re-measured by S1 and S1(c) on the new SDK |
| P1's hook; the refusal of a local `extern_spec!` | `ctx.rs:572-587`, `:640-648` | `param_env` is **`ctx.rs:570-585`**; the refusal is **`:640-646`** (the message at `:644`), its content unchanged. P1 rebased as above |
| The module hatch E1m; `#[trusted]` items | `backend.rs:174-192`, `translation.rs:30-55` | `is_trusted_item` unchanged at `backend.rs:174`; `translation.rs:38` now also skips an item marked `#[unspecified]` (`cc7011e58`). S7(c) re-run |
| Purity and termination (Q8, 9S1) | `specification.rs:350-440`, `validate/purity.rs`, `validate/terminates.rs`, `std/cmp.rs`, `std/ops.rs`, `std/iter.rs`, `std/slice.rs` | **changed**: `specification.rs` +147/−29 (inherited specs); `purity.rs`: a closure in a spec is prophetic when it returns `()` (`322fe9c43`), purity errors are now fatal at once; `terminates.rs` reworked by the toolchain moves; `std/ops.rs` unchanged. S7 and S13 re-measure |
| Type invariants (5B1, rule 6) | `backend/ty_inv.rs:318-350`, `module_context/elaborator.rs:219-233` | **unchanged in substance, same lines**: both changed by `8519bfd01` only, one-for-one type renames (`GenericArgsRef` → `GenericArgs`, `subst` → `*subst`), so the cited ranges hold |
| Banked runs: one module per item, the span mapping (4S2, 5S2) | `translation.rs:120-215`, `backend.rs:58-87`, `backend/program.rs:50-105`, `creusot-args/src/options.rs` | `options.rs` unchanged; the others by the toolchain move (±2, ±4 lines). S12 measures the mapping on the new SDK; **open until S12** |
| `cargo creusot prove`, `--no-cache`, `--summary` | `cargo-creusot/src/why3find_wrapper.rs` | one refactor (`05fad25bd`, `PathBuf` → `Path`), flags unchanged; `nix/deps/why3find.nix` bumped (`06b41bb01`): the SDK's why3find is the one `./INSTALL` takes at the new pin (`versions.txt`) |
| Contracts the loop may write (`Rc`, `Arc`) | `std/rc.rs`, `std/sync/arc.rs` | one bound each (`Allocator + Clone`), no specification change |
| Derived `__refines` are `open-goal` (7B1, X7) | "the pin has no inherited trait specification" | **changed premise**: `inherited_extern_spec` (`cc7011e58`) serves crates Creusot does not verify, but `inherited_spec` (`translation/specification.rs:428-455`, `:497-523`) gives every local impl method without a contract the trait's contract; S1(c) shows no separate `__refines` module and the derived and written comparisons failing their inherited goal (*Results on the new pin*); to revise after the `#[logic(open)]` and twin runs |
| Version string, stamp, `sdkcraft.yaml` | the SDK | an untagged pin: the stamp names `creusot d58c6ef13+awp.<n>`; PR 4 changes `sdkcraft.yaml` |

So the move changes more than §5.6's v0.15.0 move did: the `for`
expansion, the macro file, inherited specifications and purity. None of
these is a reason to stop; each is measured by the S-check named, on the
new SDK, before X1 to X8 are judged.

## Where the spike runs

The run is on `win`, in the spike slot `awp-spike-rust-cc-pr1`: the user
`r261231-spike-rust-cc-pr1` of the shared distro `awp-runs`, an x86-64
WSL2 Ubuntu 26.04 with 12 CPUs. sl-awp-test Q63 (its spec §5.9, hosts.md
B.15) made it:
- **The key:** the slot's one key runs `awp-spike`, which runs only the
  scripts of a tree whose MANIFEST digest it checks. It installs nothing
  else.
- **Packages:** they come from the slot's fixed list (`spike-packages`,
  as root), so `setup.sh` no longer calls `sudo`.
- **Jobs:** `nice 19`, `ionice idle`, 3 build jobs, so the `openssl fips`
  run on the same distro keeps its CPU.
- **The record:** each run's MANIFEST digest is recorded, and the raw
  output is in `design/rust-cc-spike/evidence/win-2026-12-31/`.
  `MANIFEST-of-the-last-run` is the tree of the last S1 run, digest
  `5438430890ef…`.

**The script changes the first runs needed**, all in this folder:
- `setup.sh` checks the packages instead of installing them. A rerun
  starts from the pins (`reset --hard`, `clean`).
- **Five packages were missing.** opam's system dependencies of Creusot's
  `why3-ide` were not in the first list: `autoconf libcairo2-dev
  libexpat1-dev libgtk-3-dev libgtksourceview-3.0-dev`. Without them the
  first `./INSTALL` stopped at the opam switch.
- **A new `versions.sh`.** `cargo creusot --version` is refused by
  v0.15.0 (`unexpected argument '--version'`); the version record is now
  `versions.sh`, best effort per line.
- **`s1.sh`:**
  - it keeps every `rustc-ice-*.txt` a run leaves, with `RUST_BACKTRACE=1`;
  - it makes the fixture copy writable (the installed tree is read-only);
  - it adds one `extern crate creusot_std;` line to the fixture (S1 below).

## Results at the old pin `fd4d85b2c` (win, 2026-12-31, first session)

- **Creusot with P1 and P2 builds** (`evidence/win-2026-12-31/setup.log`,
  `versions.txt`).
  - **Pins:** the HEAD is `fd4d85b2c237…`, with the patched files
    `creusot/src/ctx.rs` (P1), `creusot-std/src/std.rs` and the new
    `creusot-std/src/std/ffi.rs` (P2).
  - **Toolchain:** `nightly-2026-08-03`, rustc `1.99.0-nightly
    (11177f223 2026-08-02)`, Why3 `1.8.2+git`, why3find `1.3.0+dev`.
  - **Provers:** Alt-Ergo 2.6.4, Z3 5.3.2, CVC4 1.8 and CVC5 1.4.1, as
    `./INSTALL` installs them.
  - **sudo-rs:** at `e4cfa9cf…`.
  - **What this shows:** P1 and P2 compile. Whether they are *right* is
    S1(b)/(c) and S2 to S7, still to do.
- **S1 run (1): pristine sudo-rs plus the `creusot-std` line. A Creusot
  ICE**, the same on 4 runs (`evidence/win-2026-12-31/s1/1-pristine.log`,
  `1-pristine.rustc-ice-*.txt`).
  - **Where:** `rustc_ast/src/attr/mod.rs:65`, "entered unreachable
    code", in `Attribute::get_normal_item`. It is called from
    `creusot::contracts_items::attributes::is_open_inv_param`, reached
    from `creusot::ctx::gather_params_open_inv` in
    `translation::before_analysis`, which runs before any translation.
  - **Not P1's.** P1 changes `ctx.rs`'s param-env code, not this visitor.
  - **Upstream at the pin:** `is_open_inv_param` skips doc comments and
    calls `get_normal_item` on every other attribute of a parameter.
  - **The likely trigger:** sudo-rs's only attributed parameters, two
    `#[cfg(…)]` attributes on `forbidden_user` in
    `src/system/audit.rs:382-383`. Those lines are **outside**
    `src/sudoers`. **Not yet confirmed**: S1 run (2) with
    `--dir=src/sudoers` and a one-file reproducer will tell.
  - **For the design:** Creusot does not get past the expansion of the
    whole sudo-rs package at the pin. That bears on §5.6 (the pin) and
    on X1: either a carried patch (P3-cfg: skip attributes that are not
    `Normal`), or a newer pin.
- **S1(b) on the fixture: 16 errors, as §4.3 predicts**
  (`evidence/win-2026-12-31/s1/fixture.log`).
  - **One source line is needed.** v0.15.0 refuses a crate that does not
    use `creusot_std` ("The `creusot_std` crate is not loaded"), so the
    Cargo.toml line alone is not enough.
  - **The prelude glob does not work.** `use creusot_std::prelude::*`
    makes every std derive ambiguous (E0659 on `Clone`, `PartialEq`,
    …), because the prelude exports derives of the same names. So the
    line is `extern crate creusot_std;`. §4 should say which line the
    generator adds.
  - **The 16 errors:**
    - 15 are E0277 (`<T>: creusot_std::model::DeepModel` is not
      satisfied) on every derived and written comparison of the fixture's
      types: `Span`, `Version`, `Name`, `Q<T>`, `WithOs`, `Level`,
      `Tagged`, `Flag`, `Maybe`, `Proj<T>`;
    - 1 is E0271 (`<str as DeepModel>::DeepModelTy == <Name as
      DeepModel>::DeepModelTy`).
  - **What they mean:** these are the errors the generated `DeepModel`s
    of §4.3 exist to remove. Runs (2) and (3), and S1(c), wait for those
    (`awp-rust-erase deep-model`).

## What was done locally (Mac, no Creusot build)

- **The pin.**
  - `v0.15.0` resolves to `fd4d85b2c237ef93147e99f6a0c04acfc89a6a17`
    (2026-11-10), as §5.6 says.
  - Its `rust-toolchain` is `nightly-2026-08-03`, as §5.6 says.
- **P1** (`patches/0001-derived-comparison-bounds.patch`, sha256
  `f29e0c75…`):
  - It is drafted on `creusot/src/ctx.rs` at the pin. `param_env`
    gains a branch that adds the predicates for a local impl carrying
    `#[automatically_derived]` of `PartialEq`, `PartialOrd` or `Ord`
    (lang items `eq`, `partial_ord`, diagnostic item `Ord`), or for a
    method of one.
  - The predicates are the `additional_predicates` of each trait
    method's extern spec, instantiated with every type parameter at
    `P`.
  - `git apply --check` passes at `fd4d85b2c`.
  - **It has not been compiled.** It calls rustc APIs at
    `nightly-2026-08-03` (`is_automatically_derived`,
    `GenericArgs::for_item`, `mk_param_from_def`, `generics_of(…).own_params`)
    whose exact names are checked only by the build, on the spike host.
  - §5.6 cites the hook at `ctx.rs:572-587`. At the pin `param_env`
    starts at line 572, so the citation holds.
- **P2** (`patches/0002-creusot-std-osstring-deep-model.patch`, sha256
  `5e3d7155…`):
  - It adds `creusot-std/src/std/ffi.rs`, with `DeepModel` for
    `OsStr` and `OsString`. Each has `DeepModelTy = Seq<u8>` and an
    opaque `deep_model`, under `feature = "std"`.
  - `git apply --check` passes, together with P1.
  - **One point is left open:** §5.5 says P2 defines `OsString`'s
    model as the model of `self.as_os_str()`. A logic function cannot
    call `as_os_str`, so the draft makes the two models independent
    and opaque. As drafted, P2 does not state that the cross-type
    `PartialEq<OsStr> for OsString` uses one embedding. Either a
    trusted `ensures` on `as_os_str` is added to P2 and listed in A6,
    or §5.5 is revised. This goes to the reviewer of the patch record.
- **sudo-rs.**
  - `v0.2.15` resolves to `e4cfa9cf7b71e287dd5046633c0f5276072d147d`.
  - Its edition is `2024` and its `rust-version` is `1.85`, as §11.1
    S1 expects.
  - The two derive spans of §11.1 S1 are where the note says:
    `ast.rs:13` (`#[derive(Clone, PartialEq)]` on `enum Qualified<T>`)
    and `tokens.rs:174` (`#[derive(PartialEq)]` on `enum Args`, whose
    variants hold `Box<[OsString]>`). Both are `#[repr(u32)]` with
    explicit discriminants, which S1(c)'s twins must also cover.
- **S8 pre-count** (grep, not the record; `evidence/s8-grep-v0.2.15.txt`):
  - `src/sudoers` has 9 source files outside `test/`, with 3,774 lines.
  - There are 183 lines that start a `fn`, which includes trait
    declarations and in-file test modules.
  - `unsafe` and `extern` appear 0 times.
  - There are 19 `vec!` and 22 `for` loops. `mod.rs` has 13 of the
    loops and `entry.rs` 6.
  - **N1** finds no match over `src/` (no `__awp`, `__creusot`,
    `creusot_std`, `snapshot` or `cfg(creusot)`).
  - The S8 figures of record come from rustdoc JSON and
    `awp-rust-erase` on the spike host.
- **The fixture crate** (`design/rust-cc-spike/fixture/`):
  - It has the S1(b)/(c) shapes:
    - a derived `PartialEq` struct;
    - a written `PartialOrd`;
    - a written `PartialEq<str>`;
    - a local `impl Iterator`;
    - `enum Q<T>`;
    - a struct with an `OsString` field;
    - derived `PartialEq`/`PartialOrd` struct and enum over package
      types;
    - a fieldless enum;
    - an enum with one fieldless variant;
    - a projection field (`T::A`).
  - It also has three small functions for the E1 to E5 forms.
  - `cargo check` passes on stable Rust.
  - The agreement twins and `#![feature(core_intrinsics)]` are added on
    the pinned nightly, not in this file.

## Results on the new pin `d58c6ef13` + P1 + P2 (win, 2026-12-31)

Raw output: `evidence/win-2026-12-31-pin-d58c6ef13/run2/` (the build with P1's second rebase), then
`evidence/win-2026-12-31-pin-d58c6ef13/run3-review1/` (the runs the round-1 review asked for, and run (3)
with E9 and the E1s). `evidence/win-2026-12-31-pin-d58c6ef13/run1/` is the first rebase, whose P1 never
fired (`patches/awp.3/`, `run1/NOTE.txt`). Tool versions: `run2/versions.txt`
(rustc `1.102.0-nightly (522d96a57 2026-12-05)`, Why3 `1.8.2+git`,
why3find `1.3.0+dev`). The stamp form is `d58c6ef13+awp.5` (`<n>` = five
patch files, `rust-cc.md` §5.1; `+awp.2` for `run2`, `+awp.3` for the first P3 runs).

- **S1 run (1), pristine tree** (`run3-review1/s1-run1/`): with the
  `Cargo.toml` line alone, "The `creusot_std` crate is not loaded" (1
  error); with one `extern crate creusot_std;` added, **70 errors**: 55
  E0277 (`DeepModel`), 8 `deref`/`deref_mut` purity, 4 mutual recursion,
  2 E0271, 1 transparency (`UserId::ROOT`), no ICE. Run (2), the bare pin,
  is not run; the by-kind list, the lint attributes and the
  `libpam0g-dev` variants are not recorded yet.
- **S1 run (3)** (`scripts/s1-run3.sh`: `--dir=src/sudoers`, the generated
  `DeepModel`s in four spec files, E1m on the ten out-of-scope top-level
  modules):
  - **before E9** (`run2/s1-run3/`): **9 errors**, every `DeepModel` E0277
    gone, `Qualified<T>` and `Args` included: **8 purity errors** (7
    `deref`, 1 `deref_mut`), **1 in scope** (`src/sudoers/tokens.rs:79`)
    and **7 under an E1m** (`common/path.rs:81`, `common/resolve.rs:54`,
    `:95`, `common/string.rs:93`, `pam/securemem.rs:57`, `:67`,
    `system/mod.rs:200`), which the E1m does not remove; and 1 mutual
    recursion, `analyze`'s nested `include` ↔ `process`
    (`src/sudoers/mod.rs:809`);
  - **with E9 on the eight methods and E1 `trusted` on `analyze`**
    (`run3-review1/s1-run3-e9/`): **validation passes (0 errors)**, and
    translation stops at its first error, `unsupported function call type`
    (`src/sudoers/ast.rs:274`, a constructor called through a variable, in
    `<UserSpecifier as Parse>::parse`);
  - with E1 `trusted` on that key too (`s1-run3-e1-1/`): `Unsupported
    pointer cast … ClosureFnPointer` in `<MetaOrTag as Parse>::parse`
    (`ast.rs:342`); with that one trusted as well (`s1-run3-e1-2/`):
    `forbidden dyn type: dyn for<'a> Fn(&'a mut Tag)`, with no span: the
    in-scope type `Modifier = Box<dyn Fn(&mut Tag)>` (`ast.rs:335`), held
    by `CommandSpec` (`ast.rs:136`) and `MetaOrTag` (`:332`);
  - **with P3** (decision 4): first build (`run4-p3-first/`): the first
    drop of a `Box<dyn Fn>` hit `unreachable!` in
    `backend/resolve.rs:187`, so P3 gained its second hunk (a `dyn` value's
    resolution is `Unknown`). That panic also printed the delayed bugs:
    **the E1m ICE appears on sudo-rs, 46 times** ("Failed to normalize
    inherited contract"), every one in an out-of-scope module under an E1m
    (`system/interface.rs` 12, `system/time.rs` 6, `log/mod.rs` 4, …);
  - with P3's two hunks (`run5-p3/`): translation passes `Modifier` and
    stops at the next `dyn` type, **`SettingsModifier = Box<dyn
    FnOnce(&mut Settings)>`** (`src/defaults/mod.rs:2`, out of scope, used
    in scope by `Directive::Defaults(Vec<defaults::SettingsModifier>,
    ConfigScope)`, `ast.rs:156`), which the `Fn`-only P3 did not admit;
  - **with P3 (`Fn` and `FnOnce`) and P4** (`run7-p3-p4/s1-run3/`):
    translation passes both `dyn` types, and **the 46 "Failed to normalize
    inherited contract" sites are gone** with no other new error. The next
    blocker is a reachable package type compared in scope
    (`SudoString == "include"`, `ast.rs:626`). A generated model for it
    (`inner.deep_model()`) let translation reach `Unsupported constant
    expression: "ALL"` (`src/sudoers/ast.rs:649`), but **it was unsound and
    is removed** (review 3, finding 1): `inner` always ends with a NUL
    (`common/string.rs:19-27`) that `Deref` strips (`:90-96`), and the
    written `PartialEq<str>`/`PartialEq<&str>` (`:112-124`), under the E1m
    on `common`, would inherit `result == (self.deep_model() ==
    rhs.deep_model())` unchecked, false for every real value. Without it
    (`run8-review3/s1-run3/`) run (3) stops at `ast.rs:626` (E0277, E0271).
- **S1(b)/(c)** (`run2/s1c/`): with the generated models, c1 has only the
  two designed refusals (`Proj<T>`: the generator refuses its projection
  field, 9N1; `Countdown`: `IteratorSpec`, bounded-impl). c2 (both left
  out) **translates, `Q<T>` included**. Its proofs: at this pin
  `inherited_spec` (`translation/specification.rs:428-455`, `:497-523`)
  gives every local impl method without a contract the trait's contract,
  so there is no separate `__refines` module and the methods' own modules
  carry `creusot-std`'s goal. They fail, the derived ones (`vc_eq_Q_T` 10
  of 13 goals, `vc_eq_Span` 1/3, …) and the written ones too
  (`vc_eq_Version`, `vc_partial_cmp_Version`, `vc_eq_Name`). That the
  generated `deep_model` lacks `open` is the likely cause, a hypothesis
  until the `#[logic(open)]` run. The agreement twins are not written yet.
- **P1's `traits.rs` hunk is needed at the new pin**
  (`run3-review1/p1-nohunk/`): without it, c2 stops at "failed to
  normalize term: … `<Q<T> as DeepModel>::DeepModelTy`".
- **P2's `as_os_str`** (`run2/s-os/`): `view` proves, `view_wrong` does not.
- **P3's tests** (`run7-p3-p4/s-dyn/`, `scripts/s-dyn.sh`, for `Fn` and
  `FnOnce`): the positive crates exit 0 (store, move, drop); the loop of
  `src/sudoers/mod.rs:142-143` translates; with `&mut u32`, the contract
  must quantify over the reborrow: `apply_ok_q`, `requires(forall<b: &mut
  u32> *b == *x ==> m.precondition((b,)))`, proves, and its
  `ensures(false)` twin fails; `apply`, `apply_post`, `apply_false`,
  `build_then_call` and the unquantified `apply_ok` fail
  (`run8-review3/s-dyn/`); by value
  (`checks/s-dyn-val.rs`), `*_ok` proves and `*_post` and `*_false` fail; a
  second `call_once` is rustc's E0382. `neg-apply.coma` shows the bodiless
  `precondition_dyn_Fn`.
- **P4's tests** (`run8-review3/s7-p4/`): a generic and a non-generic
  derived `PartialEq` with no `DeepModel` under an E1m translate with no
  ICE; the same outside `#[trusted]` still errors (2 errors); from scope,
  a hatched `Q<T>` with its model compared by `f` proves with no
  contract, and `ensures(result)`/`ensures(false)` fail; a hatched type
  with no model compared from scope is E0277.
- **S2**: holds. A crate whose only use of `creusot-std` is a full-path
  `::creusot_std::macros::ensures` loads it, with or without `extern crate`;
  both prove. E6 stays withdrawn.
- **S3: partial.** Resolution and proofs hold: the full paths are those
  of `creusot-std/src/macros.rs` (`run3-review1/s3/paths.txt`), and E1, E2
  on `while`/`loop`/`for` (with E8), E3 and E4 written that way prove, 7
  modules of 7. Not answered: the accepted argument forms, the bare-ident
  goal comparison, and whether two full-path invariants are grouped.
- **S4**: holds. `x@` with no `use` proves. E7 stays withdrawn.
- **S6**: unguarded `+`, indexing, `unwrap`, `panic!` and `/` each leave a
  failed goal; **three of the five** have a guarded twin (`+`, indexing,
  `/`), which proves; a closure is reasoned about inside its caller: the
  safe one proves and `closure_overflow` (`y + 1` in the closure) fails, as
  it must (`run3-review1/s6/`).
- **S7: partial.** A `check(terminates)` caller of a `#[trusted]` without
  `check(terminates)` is refused. **A derived `PartialEq` under an E1m is a
  Creusot ICE**, generic or not (`run2/s7/`, and the non-generic
  `run3-review1/s7-e1m/nongeneric`): "Failed to normalize inherited
  contract", a delayed bug at `translation/specification.rs:521`, raised
  only when nothing else failed, so a run with other errors masks it. **A
  generated `DeepModel` beside the type removes it** (`s7-e1m/with-model`
  translates). The escapes and their costs: models for every out-of-scope
  derived type, a carried patch, or an upstream fix (a new pin, and the
  two-week clock again). (a) to (c) of S7 are not answered yet.
- **S8: partial.** All 208 `.rs` files of sudo-rs parse with syn 2.0.119
  (`run3-review1/s8/parse.txt`, `scripts/s8-parse.sh`); N1 finds nothing;
  the grep pre-count above. The counts of record need run (3) to
  translate.
- **S9**: a `no_std` crate translates and proves.
- **S10**: `format_version` **61** on `nightly-2026-12-06` (61 on the old
  nightly too); derived methods **are** listed (159, written to
  `functions-excluded.txt`); **732 keys, 148 in `src/sudoers`, no
  duplicate** (`scripts/rustdoc-keys.pl`, a prototype of §4.2's key).
- **S11**: the lock gains 25 entries and changes only `sudo-rs`'s own
  (its new dependency); `glob` and `libc` are unchanged. No pristine
  package loses a feature; `cargo tree -e features` shows one more `libc`
  node, with no feature (a host-side copy for the new proc macros).
- **Not run:** S5, S12, S13.

## The checks

| Check | State (new pin) |
|---|---|
| S1 | **partial**: (1) on the pristine tree needs one source line, then 70 errors; (2) not run; (3) validation clean with E9 and one E1, translation blocked at a `dyn Fn` type (`ast.rs:335`) after two more E1s; (b)/(c) translate, their methods fail the inherited contract |
| S2 | holds |
| S3 | partial: resolution and proofs hold |
| S4 | holds |
| S5 | not run |
| S6 | run (above) |
| S7 | partial: the refusal holds; a derived comparison under an E1m is an ICE unless its model is generated |
| S8 | partial (syn: 208 files, N1) |
| S9 | holds |
| S10 | holds (format 61, derived listed, keys unique) |
| S11 | holds |
| S12 | not run |
| S13 | not run (needs run (3) to translate) |

## The exit criteria

| Criterion | Verdict | Why |
|---|---|---|
| X1a | **open** | at least five in-scope keys of 148 need an E1 `trusted` so far: `sudo_rs::sudoers::analyze` (its nested `include`/`process` form a call cycle no variant lifts, `validate/terminates.rs:153-181`), `<UserSpecifier as Parse>::parse`, `<MetaOrTag as Parse>::parse`, `<defaults::SettingsModifier as Parse>::parse` (calls through `fn` pointers, decision 8) and `<T as Parse>::parse` for `T: Token` (a `ReifyFnPointer` cast, decision 10); with P6, translation then stops at `DoubleEndedIteratorSpec` not satisfied for an `impl DoubleEndedIterator` argument (`entry/verbose.rs:38`). A lower bound: translation aborts at its first error |
| X1b | **open** | E9 removes the eight purity errors, P3 the two `dyn` types, P4 the 46 E1m inherited-contract crashes; not judged until run (3) translates |
| X2 | not judged | needs run (3) to translate |
| X3 | not judged | S2, S4 hold, S3 partial; S5 and the canaries not run |
| X4 | **met** | S11 |
| X5 | **met** | S10 (with the prototype key builder) |
| X6 | not judged | |
| X7 | not judged | needs run (3) to translate; its premise changed at this pin (inherited contracts) |
| X8 | not judged | needs S13 |

PR 2 does not start until every criterion is judged as §11.1 says.

## The cost of E9, and the per-impl contracts (decision 9)

A local `deref`/`deref_mut` with E9 and **no** contract inherits
upstream's `#[requires(false)]` through `inherited_spec`
(`translation/specification.rs:428-463`, `:500-523`), so every in-scope
call through it would be the goal `false`. Decision 9 gives each of the
eight impls its own contract, so none inherits it: `Hostname`'s
structural `ensures(*result == self.0)` in scope (proved), `ensures(true)`
for the seven under an E1m. The in-scope call sites through `deref`
(`ast.rs:664`, `&name`, among them) then get a usable result from
`Hostname` and an unconstrained one from the others. Their count is taken
from the translation once run (3) writes its modules.

## S8: the opaque-iterator class (static count, 2026-12-31)

The in-scope functions of `src/sudoers` (tests left out) that call a
method of an `impl Iterator`/`impl IntoIterator`/`impl DoubleEndedIterator`
argument, or of an opaque `impl Iterator` return, and so need an iterator
specification Creusot lacks (`rust-cc.md` S8, 7N5). Read, not run: the
class is decided from the source, and the first one met by run (3)
confirms the error (`DoubleEndedIteratorSpec`, `entry/verbose.rs:38`).

| # | Function (key) | Where | The method on the opaque iterator |
|---|---|---|---|
| 1 | `<Entry as Display>::fmt` | `entry.rs:95` | `.rev()` on `VecOrd::iter()` (`mod.rs:483`, `impl DoubleEndedIterator`) |
| 2 | `<Verbose as Display>::fmt` | `entry/verbose.rs:38` | the same (the error run (3) meets) |
| 3 | `write_spec` | `entry.rs:233` | `alias_list.find(..)` (`:277`) and its `Clone` on the `impl Iterator` parameter (`:235`) |
| 4 | `get_aliases` | `mod.rs:693` | the `for` over `table.iter()` (`:701`, `VecOrd::iter`) |
| 5 | `Sudoers::matching_entries` | `mod.rs:290` | `.flat_map(..)` on `matching_user_specs`'s opaque return (`:296`) |
| 6 | `peeking_take_while` | `mod.rs:362` | `next_if` on `Peekable<impl Iterator>` |
| 7 | `group_cmd_specs_per_runas` | `mod.rs:369` | `.peekable()` on the `impl Iterator` parameter |
| 8 | `Sudoers::check_list_permission` | `mod.rs:190` | a method on `matching_user_specs(..)`'s return (`:217`) |
| 9 | `Sudoers::check_validate_permission` | `mod.rs:234` | the same (`:245`) |
| 10 | `check_permission` | `mod.rs:494` | `.flatten()` on `matching_user_specs(..)` (`:507`) |
| — | `analyze` (`:725`) and its nested `process` (`:863`, `get_ignored_tags(..).map` at `:873`) | | already under E1 (decision of round 1) |

**Checked and not counted** (each only returns an opaque iterator, or
passes one on without calling a method of it): `matching_user_specs`
(`:271`; it calls `get_aliases` and wraps `distribute_tags`; its own
`.flatten()` at `:282` needs a reading of its receiver, so it is
*uncertain*), `VecOrd::iter` (`:483`), `distribute_tags` (`:533`),
`get_ignored_tags` (`:1004`), `specify_host_user_runas` (`:103`) and
`specify_command` (`:149`), which call `get_aliases` but no method of an
opaque iterator.

**The count:** 10 certain, 1 uncertain; 2 more already under E1.
**The matching path** (`mod.rs:271-371`): `matching_user_specs`,
`matching_entries`, `peeking_take_while`, `group_cmd_specs_per_runas`:
**3 of its 4 functions are certain in this class** (the fourth
uncertain), and its three callers (`check_list_permission`,
`check_validate_permission`, `check_permission`) are too.
**Projected X1a:** the 5 E1s so far plus the 10, **at least 15 of 148
keys (10.1%)**, above X1a's 10% (14.8 keys). So the matching path is
mostly in this class; per the person's instruction the work stops here,
and the narrower scope (§11.1, 7B1) goes to the person.

## Diagnostic run (not a decision)

The person's request of 2026-12-31: E1 `trusted` on the 12 functions of the
opaque-iterator class (`design/creusot-opaque-iterator-spec-3.md` §1.3; the
S8 count above plus `find_item`), then on each further stop, to see what
the rest of `src/sudoers` needs. **These E1s are diagnostic only**: they are
in `scripts/run3-e1-diagnostic.txt`, not in `run3-e1.txt` (the 5 decided),
and change neither `rust-cc.md` nor X1a. P1–P6, the build of batch20
(`+awp.6`). Evidence: `evidence/win-2026-12-31-pin-d58c6ef13/run-diag/`
(`rounds.txt`, one folder per round).

**The further stops, rounds 1 to 9**, each removed by a diagnostic E1 on its
function:

| Round | Function (pristine) | Construct | Error | Class |
|---|---|---|---|---|
| 1 | `<Hostname as Token>::construct` (`tokens.rs:85`) | `(&mut chunks).take(4)` on `str::RSplitN` (`:89`) | E0277 `IteratorSpec` | a std iterator with no `IteratorSpec` |
| 2 | `<Meta<T> as Token>::construct` (`tokens.rs:118`) | `cooked.chars().skip(1).all(..)` (`:126`) | E0277 `IteratorSpec` on `Chars` | the same |
| 3 | `<Command as Token>::construct` (`tokens.rs:190`) | `match_type(args.into_boxed_slice())` (`:232`), a call through a `fn` value | unsupported function call type | `fn` pointer |
| 4 | `<Unquoted<T> as Token>::construct` (`tokens.rs:472`) | `for ch in text.chars()` (`:474`) | E0277 `IteratorSpec` on `Chars` | std iterator |
| 5 | `Sudoers::check` (`mod.rs:164`) | `request.user == am_user` on a generic `User` (`:175`) | E0277 `User: DeepModel` | a comparison of a type with no `DeepModel` (7N5) |
| 6 | `select_editor` (`mod.rs:313`) | `for editor in blessed_editors.split(':')` (`:350`) | E0277 `IteratorSpec` on `Split` | std iterator |
| 7 | `match_user` (`mod.rs:631`) | `auth_warn!(..)` (`:639`) | Unsupported constant value: `&OnceLock<SudoLogger>` (the macro reads the static `LOGGER`, `src/log/mod.rs:13`) | a logging macro (a static reference) |
| 8 | `match_group` (`mod.rs:652`) | `group.as_gid() == GroupId::new(*num)` (`:654`) | E0277 `GroupId: DeepModel` | 7N5 |
| 9 | `match_group_alias` (`mod.rs:659`) | `auth_warn!(..)` (`:665`) | the same constant | logging macro |

By class: a std `str` iterator with no `IteratorSpec` (4), a comparison of a
type with no `DeepModel` (2), the logging macros' static `LOGGER` (2; every
in-scope function that logs meets it), a call through a `fn` value (1).

**Round 10: translation completes.** 202 `.coma` modules are written
(`run-diag/round10/coma-files.txt`). **Why3 gives no goal count:**
`why3find prove` stops at a syntax error in a generated module,
`verif/sudo_rs_rlib/sudoers/entry/root_runas.coma`, line 75, characters
50-51 (`run-diag/round10-prove/run3.log`): Creusot wrote a file Why3 cannot
parse. Nothing was fixed, as the request says; which modules prove, fail
or time out is not known yet.

**What it says:**
- **E1 count:** 5 decided + 21 diagnostic = **26 of 148 keys (17.6%)** for
  the whole of `src/sudoers` to translate at this pin with P1–P6. X1a's 10%
  allows 14.
- **X1a:** far above 10% without more tool support. The classes above are
  the work: an iterator model for the std `str` iterators and for the
  opaque `impl Iterator` (the spec draft), models for the compared types
  (`User`, `GroupId`), a translation of the static `LOGGER` (or an E1m on
  the logging macros' expansion), and the `fn`-pointer proposal.
- **X2:** not measurable yet: the proof step does not run (the `.coma`
  syntax error). With 26 of 148 keys trusted, at most 122 can reach VC
  generation, so X2's "at least 20 and 25%" is not excluded by the count,
  but no proof has run.

## The `.coma` syntax error (the person's request of 2026-12-31)

**Fixed by P14** (decision 14): with P14 the whole scope translates and Why3 parses every module,
`root_runas.coma` included (*Stage 1 (P7, P8) and P14*, below). The analysis below is kept.

Evidence: `run-diag/coma-error/`.
- **The bad text:** `root_runas.coma:75`, `let set_ROOT (return) = … { ERROR_UNBOUND_f0 =
  ([%#sinterface'0] (0: UInt32.t)) }`: the constant setter of `UserId::ROOT = Self(0)`
  (`src/system/interface.rs:14`, `:43`), built inside the module of a function that uses
  `UserId::ROOT`. There `UserId` is an opaque type (its field is private, and `system` is under
  an E1m), so the field name `f0` is unbound, and the printer writes `ERROR_UNBOUND_f0`
  (`why3/src/printer.rs:134`, "TODO Output error message").
- **The Creusot code:** `expand_constant` (`backend/module_context/elaborator.rs:500-560`) builds
  the setter from the constant's MIR body. For an untrusted module the transparency check refuses
  it earlier ("Cannot make `m::UserId::0` transparent …", the G2 error at `interface.rs:43`);
  under `#[trusted]` that check is skipped.
- **Not ours.** No awp patch touches constants or the printer. The reproducer
  (`checks/s-const-opaque-e1m.rs`) gives the same `ERROR_UNBOUND_f0` and Why3 syntax error on a
  plain `d58c6ef13` build with no awp patch (`repro-e1m-plain`). Without the `#[trusted]` it is
  refused cleanly (`repro`, `repro-plain`). P5 and P6 are not involved (no string or `char`).
- **The fix, proposed, not applied:** make a trusted constant opaque (`val`, no setter): add
  `|| is_trusted_item(ctx.tcx, def_id)` to `expand_constant`'s `opaque` condition. This is sound,
  since a trusted item's value is not known. It is upstream-worthy; draft at
  `upstream/creusot-trusted-const-setter-unbound.md`.
- **Past it, diagnostic only:** with that one module moved aside (it is the only `.coma` with
  `ERROR_UNBOUND`), the proof step of the diagnostic translation runs: **201 modules, 134
  proved, 67 with at least one unproved goal, 0 time-outs reported**
  (`coma-error/diag-prove.log`). The 67 by file: `tokens.rs` 24, `ast.rs` 15, `mod.rs` 8,
  `basic_parser.rs` 7, `entry/verbose.rs` 4, `entry.rs` 4, `char_stream.rs` 3, `policy.rs` 2.
  These are goals with no contracts written (overflow, panics, preconditions of std calls):
  the campaign's starting point, not a verdict.

## Stage 1 (P7, P8) and P14 (win, 2026-12-31)

Spec `creusot-opaque-iterator-spec-6.md` §10.1; decisions 13 and 14 above. **Patch set** (each
run's `summary.txt` records it, C3): P1-P6 as before, **P7** `0007-reveal-local-opaque-types.patch`
(sha256 `044b9509b8712b18eb3abe0a064fdff7d654580bd1a6117fa5113970f62fdec8`), **P8**
`0008-iterator-bound-elaboration.patch` (`80876c18fe20bc2a68f3692921b57944228bc73d9fce5b747002b07ef739818f`),
**P14** `0014-trusted-const-opaque.patch` (`31a9f6de2016aacdce3f6bbdcb549065adf896d47a05c6b8c2bf22e16492f160`).
They apply in that order, one at a time, at `d58c6ef13` (P8 builds on lines of P1 and P7, so
`setup.sh` now applies each file alone; a single `git apply` of all of them fails). P7 alone
builds (`cargo check` on the Mac). Evidence: `run15-stage1/` (batch21, job 52) and
`run16-stage1-u1/` (batch22, job 53). `run15-stage1/versions.txt` still says `+awp.6` and lists P1
to P6 in its text line (`versions.sh`'s fixed label, corrected after that run); its sha256 list is
complete (review 1, m9). The written checks of S1.2: `rust-cc-spike/stage1-s1.2.md`.

### The tests (spec §9; `checks/s-iter-*.rs`, `scripts/s-iter.sh`, `run15-stage1/s-iter/`)

| Test | What | Result |
|---|---|---|
| T1 | `first<I: IntoIterator<Item = u32>>` and a `Vec<u32>` caller | translates, and the caller passes P8's check; **6 of 7 goals of `first` prove**: `into_iter requires` fails. On a generic `I`, `IntoIterator::into_iter` has no specification at the pin, so its precondition is an opaque predicate (`pos.first.coma`, `precondition_into_iter`); that is the pin's, not P8's. The spec's "T1 proves (no panic)" was **[inferred]** and is corrected here |
| T1b | T1 with `#[requires(I::into_iter.precondition((it,)))]` (added), and a `Vec<u32>` caller | proves, the caller too (batch22, `run16-stage1-u1/s-iter/`: `pos` fails exactly `vc_first_I`) |
| T2 | `while let` over `halves`'s `impl Iterator` (`Map<slice::Iter<u32>, _>`), `ensures(result@ <= 10)` | proves |
| T3 | a caller of a local `-> impl Fn(u32) -> u32 { \|x\| x + 1 }`, `g(1) == 2` | proves |
| T4 | **not writable as the spec states it:** `#[ensures(result.m() == 5)] fn mk() -> impl HasModel` is E0562 at the pin, with or without P7 (`s-iter-t4-literal.rs`): `creusot-std-proc` types `result` with the return type in a closure parameter (`specs.rs:146-155`). **The form tested instead:** the generic `id<T: HasModel>` with `ensures(result.m() == x.m() && result.k() == x.k())`, applied to `mk()`; the caller proves `y.m() == 5` (`S::m`) and `y.k() < 10` (`S`'s invariant only). **What it shows** (review 1, m5): after the body reveal the call is `id::<S>`, so `id`'s `ensures` is instantiated at `S`, not at the opaque type; the naming-time path at the opaque type is shown by `y.m()` (a `proof_assert!` term rustc types at the opaque type, named `m_S`) and by `mk`'s result invariant (a signature term at the opaque type, named `inv_S`, `pos.t4.coma`) | proves |
| U3 | a revealed `Copy` type moved into a `move` closure; a revealed `&mut u32` resolved | translate and prove |
| N1 | `.rev()` on `halves` declared `impl DoubleEndedIterator` | E0277 `Map<slice::Iter<'_, u32>, {closure}>: DoubleEndedIteratorSpec`, the revealed type (sites 1 and 2) |
| N2 | T2 with `<= 9` | fails (`vc_n2`) |
| N6 | `impl<I: Iterator<Item = u32>> Tr for W<I>` calling `next`, through `U: Tr` | E0277 `I: IteratorSpec` at `self.0.next()` (trait impls are not elaborated) |
| N7 | `v.into_iter().map(helper::<Vec<u32>>)`, `helper` elaborated | refused: "`helper` has elaborated iterator bounds (awp P8): it may only be called directly, not used as a value" |
| N8 | a trusted `-> impl Iterator`, then `.next()` | E0277 on the opaque type, no ICE |
| N9 | `evens` in a dependency crate, then `.map(..)` | E0277 `IteratorSpec` on the opaque type, no ICE |
| N10 | `first(s.chars())` | refused at the call: E0277 `Chars<'_>: IteratorSpec` at `first(s.chars())`, not inside `first`. The spec's second shape (a user iterator with no `IteratorSpec`) cannot be built: a plain impl is refused by Creusot's impl check (`should_fail/bug/603`), and a `#[trusted]` one by "Cannot have trusted implementation of untrusted trait" |
| N11 | T3's caller claiming `g(1) == 3` | fails (`vc_n11`) |
| N14 | T4's form claiming `m() == 6` | fails (`vc_n14`) |
| P8's list | `CREUSOT_AWP_P8_LIST` | `first` is listed (`pos.p8-list.txt`) |

**S1.4** (one typing mode): T4's form and N14 show terms at the opaque type (`y.m()`, `mk`'s
result invariant) named at the hidden type, a callee contract with a logic call on `result`
(at `id::<S>`), the hidden type's invariant usable in the caller, and a false claim failing. The spec's literal T4 cannot be written at the pin (E0562 above).

**Two defects found by these tests and fixed in P7** (`stage1-s1.2.md`): an `Item` key whose
reveal changes it is resolved again (else the elaborator met a trait item with a known instance
and no term: a panic at `elaborator.rs:1533`), and the two type-based helpers `resolve_user_inv`
and `resolve_user_resolve` keep the unrevealed resolution (else `is_tyinv_trivial` hit
`unreachable!()` at `ty_inv.rs:51`).

### P14 (`checks/s-const-p14.rs`, `scripts/s-const.sh`, `run15-stage1/s-const/`)

| Case | Result with P14 | Without P14 (the P1-P6 side build) |
|---|---|---|
| positive: `root` (`m::UserId::ROOT` under `#[trusted]`, private field) | translates, no `ERROR_UNBOUND`, Why3 parses, proves; no `set_ROOT` | `ERROR_UNBOUND` in the `.coma`, Why3 `syntax error` |
| positive: the reproducer `s-const-opaque-e1m.rs` alone | rc 0: no `ERROR_UNBOUND`, no syntax error, nothing fails | (the earlier `coma-error/` run) |
| negative: `ensures(result == 0u32)` on `m::ZERO_U32` and on `m::Pub::ZERO.0` | both fail (`vc_zero_field`, `vc_zero_u32`): the values are opaque (`constant const_ZERO_U32 : UInt32.t`, no definition) | not reached: the syntax error stops Why3 |
| unchanged: `W` (`bug/2053.rs`), a non-trusted constant with a setter; `ONE`, a logical definition | `set_W` emitted; both prove | — |
| the untrusted reproducer `s-const-opaque.rs` | keeps its transparency error | — |

### U2 (unchanged checks)

`s-dyn`, `s-char`, `s-str` (with `s-sudostring`), `s-deref` and `s7-p4`: each `summary.txt` in
`run15-stage1/` is identical to its last recorded run (`run11-review4/`, `run14-p6/`,
`run12-fnptr-deref/`).

### S1 run (3) with the stage-1 E1 list (`run15-stage1/s1-run3-stage1/`)

The E1s: the five decided rows (`run3-e1.txt`) and the eight stage-1 rows (`run3-e1-stage1.txt`,
functions 1, 2, 5, 7, 8, 9, 10, 12, the hatch-table rows of spec §10.1), 13 in all; not
`run3-e1-diagnostic.txt`. (Superseded by the C1 probe of review 1: seven rows, 12 in all, *Review 1 of
stage 1* below; the stop is the same.) **The next stop:** `<Hostname as Token>::construct`
(`src/sudoers/tokens.rs:85`): `(&mut chunks).take(4)` (`:91`), E0277
`std::str::RSplitN<'_, char>: IteratorSpec`, round 1 of the diagnostic run (E-a, the `str`
iterators). Translation stops there, before functions 3, 4, 6 and 11 are reached. P8's list of
elaborated functions (route 3) is `p8-list.txt`: 15 rows, 13 sudo-rs functions, of which three
are untrusted and in scope (`write_spec`, `peeking_take_while`, `find_item`) and ten under E1 or an
E1m, and two `creusot-std` extern-spec stub bodies (`extern_spec_core_iter_Iterator_collect_body`,
`…_size_hint_body`, untrusted; harmless, their stubs already carry `Self_: IteratorSpec`) (review 1,
m2; `pos.p8-list.txt` of batch21-22 has every row twice, since batch22 appended to batch21's file;
`s-iter.sh` now removes it first).

### U1 (`scripts/u1.sh`, `run16-stage1-u1/u1/`, batch23; batch22's copy stopped on `set -e`, kept as `u1-batch22-aborted/`)

Upstream's `ui` harness (`tests/should_succeed`, `tests/should_fail` and `tests/creusot-std`,
translated against the golden `.coma`/`.stderr`, debug `creusot-rustc`, so P7's assertion is live):
- **P1-P6** (the side build `creusot-p1p6`): 3 failures of 561, `bug/2254.rs`,
  `unsupported/char_pattern.rs` and `lang/const.rs`, the P5 and P6 changes already recorded;
- **stage 1 + P14**: 4 failures of 561: the same three, **identical** test by test
  (`scripts/uicmp.py`), and `should_fail/impl_trait.rs`, the decided change (spec §3.4): its
  `.coma` now has the hidden `()` and `a_unit` with its `ensures(result)`;
- `creusot-std`'s translation is unchanged ("Translating creusot-std... ok" against its golden
  files).
- **The proof side:** a test whose `.coma` is unchanged has an unchanged proof, so only
  `impl_trait.rs` is proved, in its own crate with each build: **with P1-P6 `vc_main` fails; with
  stage 1 + P14 it proves.**
The same comparison on the Mac (`aarch64-apple-darwin`) gave the same result, before the run on
`win`.

### S1 run (3), DIAGNOSTIC variant (`run16-stage1-u1/run-stage1-diag/`; not a decision, not in X1a or the hatch table)

The stage-1 lists plus `run3-e1-k9.txt` (the diagnostic run's 9 later rounds, without its 12
class rows), and the full `cargo creusot`, so that translation can reach functions 3, 4, 6 and 11
(S1.5) and the proof step (C4).
- **Translation completes:** 206 `.coma` modules, no error. So **no second stop** appears in
  functions 3, 4, 6 and 11, nor anywhere else: with stage 1, `k` stays 9.
- **No `ERROR_UNBOUND`, no Why3 syntax error:** `root_runas.coma` is written and parsed (P14).
  So the module is not set aside, and **the proof step runs for the first time on the whole
  scope**: Why3 reports **72 unproved files** of 206 (`run3.log`).
- **C4, functions 3, 4, 6 and 11:** each reaches VC generation untrusted, and each **fails**;
  why3find prints the first failing location of each goal, in the annotated copy (mapped to the
  pristine lines by the inserted E1/E9 lines):

| # | Function | Goals | First failing location | Reason **[inferred]** |
|---|---|---|---|---|
| 3 | `write_spec` | 61 of 64 | `entry.rs:233-239` (pristine `:232-238`, the header) | the unspecified `find` (spec §10.1) |
| 4 | `get_aliases` | fails (count not printed) | `mod.rs:704-706` (pristine `:693-695`, the header) | the calls of `find_item`, whose loop has no invariant on what it produced |
| 6 | `peeking_take_while` | fails (count not printed) | `mod.rs:367-370` (pristine `:361-364`) | the unspecified `from_fn` and `next_if` |
| 11 | `find_item` | 27 of 30 | `mod.rs:572-580` (pristine `:564-572`, the header) | `into_iter requires` on the generic `Iter`, as T1 shows, and the loop with no invariant |

  This is what spec §10.1 expected: none of the four proves.

### Review 1 of stage 1 (`design/creusot-opaque-iterator-impl-review-1.md` in the bench repo): the fixes

Evidence: `run17-review1/` (batch24, job 55: the first probe and the new tests) and
`run18-review1-fixes/` (batch25, job 56: everything again on the final patches). **The patch set
of run18** (`summary.txt`): P7 `2a9294477586449d4341df31c380eaab9dd80538a55972efc8d24d4437188d6f`,
P8 `e4118afadbcc1ac2566e867818be72650e80e1b18843b870808608a3375b0a94` (its code is unchanged; a
hunk's context moved with P7's), P14 `f686f0d051cb9785c1062afff6f1a5b867b04315d62844abff9fbf5293b0ebae`
(the same one-line change; its `index` line moved). P7 changed twice:
- **m4:** the guard in the base `raw_dependency` is an internal error in every build, not a
  `debug_assert!`;
- **m7, a narrowing of rule 3 beyond the spec's text (fail-closed, for the person to accept):** a
  closure in a hidden type is admitted only if the using item is in the closure's module or a
  descendant of it. With the definer in `a` and the caller in a sibling `b`, run17 showed `b`
  inlining the closure, which reads `a::P`'s private field, and Creusot writing
  `self.current.c0.ERROR_UNBOUND_k`, a `.coma` Why3 cannot parse (`run17-review1/s-iter/twomod.log`).
  With the rule, `b` keeps the original E0277 (`twomod`), and a caller in `a::c` is revealed and
  proves (`twomod-sub`).

**C1, the probe (M1).** One S1 run (3) per row of the spec's eight (`scripts/run3-e1-stage1-spec.txt`),
with that row removed: P1-P8 and P14, the decided E1s, the other seven rows and the k9 rows,
translation only (`scripts/probe.sh`, `s1-run3.sh probe <n>`); each run's errors are the row's
`probe/translate-<key>.log`. The same eight results in run17 and run18. Locations are the
annotated copy's; **[read]** marks a column read in the source at `e4cfa9cf`.

| Row | Function (spec §1.3 #) | What the run shows | Call | Definers that must be untrusted **[read]** | The row |
|---|---|---|---|---|---|
| 1 | `<Entry as Display>::fmt` (1) | E0277 `Map<slice::Iter<usize>, {closure@mod.rs:491}>: DoubleEndedIteratorSpec` (`entry.rs:95`) | `.rev()` on `cmd_alias.iter()` | `VecOrd::iter` (untrusted: revealed) | kept, as stated |
| 2 | `<Verbose as Display>::fmt` (2) | the same (`entry/verbose.rs:38`) | the same | `VecOrd::iter` | kept, as stated |
| 3 | `matching_entries` (5) | E0277 `impl Iterator<Item = (Option<&RunAs>, (Tag, &_))>: IteratorSpec` at the call of `group_cmd_specs_per_runas` (`mod.rs:300`): P8's call-site check | `group_cmd_specs_per_runas(cmd_specs, ..)` in the `flat_map` closure | `matching_user_specs` (12), `distribute_tags` | kept, as stated |
| 4 | `group_cmd_specs_per_runas` (7) | **no error: the scope translates as far as Creusot asks for bodies**; the `from_fn` closure, where the predicted stop is, is never translated (review 2, N1) | — | `peeking_take_while` (6, untrusted) | **deleted**: no E1 needed at stage 1 |
| 5 | `check_list_permission` (8) | E0277 `User: DeepModel` at `request.inspected_user != invoking_user` (`mod.rs:198`) | a comparison on the generic `User` (class E-b2) | — for this stop; `matching_user_specs` (12), `distribute_tags` for the `Flatten` after it [inferred] | **restated**: its first stop is E-b2's |
| 6 | `check_validate_permission` (9) | E0277 `Flatten<impl Iterator<Item = impl Iterator<Item = _>>>: IteratorSpec` (`mod.rs:246`) | a specified call on `matching_user_specs(..).flatten()` | `matching_user_specs` (12), `distribute_tags` | kept, as stated |
| 7 | `check_permission` (10) | the same (`mod.rs:516`) | the same | the same | kept, as stated |
| 8 | `matching_user_specs` (12) | E0277 `Flatten<FilterMap<slice::Iter<_>, {closure}>>: IteratorSpec` (`mod.rs:279`) | `.filter_map` after `.flatten()` | — (a concrete type) | kept, as stated |

The functions of the class that are untrusted at stage 1 have no stop (the diagnostic variant
translates the whole scope): 3 `write_spec` (definers: none, its iterator is a parameter), 4
`get_aliases` (`VecOrd::iter`), 6 `peeking_take_while` (none), 7 `group_cmd_specs_per_runas`
(`peeking_take_while`, whose `from_fn` P7 reveals), 11 `find_item` (none). **Their callers and
P8's hypothesis (M2)** are in `rust-cc.md` A6: the check never runs for `write_spec` and for
function 7, and their type arguments have no instance; it runs for `peeking_take_while` (at
function 7) and for most calls of `find_item`, and is unmet at `mod.rs:525`.

**The stage-1 E1 rows in force** are therefore seven (`scripts/run3-e1-stage1.txt`). **X1a after
stage 1, reported, not a pass:** this class only, 5 + 7 = **12 of 148 (8.1%)**; with `k = 9`
(the diagnostic variant still meets no second stop; a lower bound, review 2, N1), **21 of 148 (14.2%), above the limit of 14**.
X2's reach gains up to five functions (3, 4, 6, 7, 11); 6 and 7 with one goal each, an unspecified call's `false` precondition (review 2, N1).

**S1 run (3) with the corrected rows** (`run18-review1-fixes/s1-run3-stage1/`): the same next stop,
`<Hostname as Token>::construct`, `RSplitN: IteratorSpec` (`tokens.rs:91`). **The diagnostic
variant** (`run-stage1-diag/`): 207 modules, no error, no `ERROR_UNBOUND`, no syntax error; 73
unproved files. C4: functions 3, 4, 6, 7 and 11 reach VC generation untrusted and **fail**
(function 7's first failing location: `mod.rs:374-377`, its header).

**The tests the review asked for** (`run18-review1-fixes/s-iter/`, `s-const/`; all as stated):

| Finding | Test | Result |
|---|---|---|
| M3, logic | `s-iter-m3-logic.rs`: `#[logic] fn mk() -> impl HasModel { S }`, `l() = mk().m()`, `S::m = l() + 1`, `boom` with `ensures(false)` | **refused**: "encountered a cycle during translation: l, `<S as HasModel>::m`" (Creusot's own dependency-cycle check sees the revealed names); no guard on logic definers is needed |
| M3, programs | `s-iter-m3-terminates.rs`: `c -> mk().go() = S::go -> c`, all `check(terminates)` | **accepted** with stage 1 and with the P1-P6 side build alike: the pre-existing gap, recorded in `rust-cc.md` §5.5 and the P7 draft |
| m3 | `s-iter-m3b.rs`: `back<I: DoubleEndedIterator>` with `next_back` and a `Vec` caller; `next` inside a closure of an elaborated function, with a caller; `first_wrong` (a false `ensures` in an elaborated function) | the first two prove; exactly `vc_first_wrong_I` fails |
| m3 | `s-iter-reify.rs`: `first::<Vec<u32>>` returned as a `fn` pointer | refused by rule 5 |
| m5 | `s-iter-neg.rs`'s `mk_bad() -> impl HasModel { Sb { a: 100 } }` | its result invariant fails (`vc_mk_bad`): the obligation callers' assumption rests on |
| m7 | `s-iter-twomod.rs`, `s-iter-twomod-sub.rs` | above |
| m8 | `s-const-p14.rs`'s `#[trusted] const ITEM` and `<X as K>::C` of a `#[trusted] impl` of a `#[trusted]` trait | `ITEM` is opaque (`vc_item` fails); `C` stays visible and `kc` proves: Creusot's `is_trusted_item` does not look through an `impl`, whose methods are translated and verified too, so P14 is consistent with it |
| m9 | `scripts/u1-p14.sh`, P1-P6 + P14 alone (run17) | the `ui` suite identical to P1-P6's, test by test; P14's crate gives the same results as with stage 1 |

### Review 2 of stage 1 (`design/creusot-opaque-iterator-impl-review-2.md` in the bench repo): the fixes

Evidence: `run19-review2/` (batch26, job 58: everything again; batch27, job 59: the stage-1 tests
with the logic tests' expectation corrected) (`run19-review2/s-iter/` is batch27's: every expectation met; batch26's,
with the two logic tests reported as UNEXPECTED before the expectation was corrected, is
`s-iter-batch26/`), and `run18-review1-fixes/coma-n1/` (job 57: batch25's
`.coma` files). **The patch set of run19:** P7
`cb9eb3125f43a8de89945bd7ff4e12d1c48a3854f7da79a270ee61cdf51fdaed` (no logic definer, below), P8
`e4118afadbcc1ac2566e867818be72650e80e1b18843b870808608a3375b0a94` and P14
`f686f0d051cb9785c1062afff6f1a5b867b04315d62844abff9fbf5293b0ebae`, unchanged.

**N1: function 7's `from_fn` closure is never translated** (the review's first reading, confirmed
by the files):
- `group_cmd_specs_per_runas.coma` (`coma-n1/`): the body calls `cmnd_specs.peekable()`
  normally (`s1`), then meets `std::iter::from_fn`, unspecified, whose `requires` is `false`, so
  Creusot cuts the body there (`s2 = {false} any`, `is_requires_false` in
  `function/terminator.rs`; corrected by review 3, p1: review 2's record said the cut was at
  `peekable`). The closure passed to `from_fn` is the abstract
  type `t_FromFn_closure1`, with no body. The two closures the file does hold, at `mod.rs:385`
  of the annotated copy, are `origin` and its inner `map`, defined outside `from_fn`.
- `peeking_take_while.coma`: `bb0 = {false} any` at `from_fn` (unspecified); its closure,
  with `next_if`, is not translated either.
- So nothing in those closures was checked: not the `peek` (hence no unspecified-function
  warning at `mod.rs:390`), not P8's check at the call of `peeking_take_while` (`mod.rs:385`), not
  `check_additional_predicates` at the `.map` on `FromFn`. There is no fail-open: the checks did
  not run, and each function's single goal is the unspecified call's `false` precondition.
- **The records corrected:** A6 (`peeking_take_while`: the check never runs, so for three of the
  four functions); the probe table's row 4 (below); X2's reach; the `k = 9` claim; and the
  on-demand closure limit, in A6.
- **`find_item`'s calls inside closures** (`mod.rs:126-132`) **are translated:** the two closures
  of `specify_host_user_runas` are called by its body, and its `.coma` holds them with the
  `find_item_*` calls (lines 1047, 1188, 1202).

**The limits, stated where the claims are:**
- **Row 4 of the probe** ("no error"): the scope translates **as far as Creusot asks for bodies**;
  function 7's predicted stop (`.map` on `FromFn`, inside the `from_fn` closure) is still there,
  unseen, because the closure is not translated. The row stays deleted (a `cannot-translate` row
  needs an error), and function 7 is a function that translates and cannot prove.
- **X2's reach:** functions 6 and 7 reach VC generation with one goal each, the `false`
  precondition of the unspecified `from_fn`; 3, 4 and 11 with their bodies.
- **"No second stop, `k` stays 9":** a stop inside a closure passed only to an unspecified
  function cannot appear, so `k = 9` is a lower bound for such closures.
- **For the person, on stage 2:** stage 2 (P12, `FromFn`) was to remove function 7's row, which
  no longer exists, so **stage 2 removes no E1 row and X1a stays 12 (21 with `k = 9`)**. A `from_fn`
  specification would make that closure translated for the first time, which may surface new
  stops there (`peek` is unspecified).

**The minors:**

| Finding | Fix | Evidence |
|---|---|---|
| n1, two reveal sites with no scope | recorded in `stage1-s1.2.md`: `resolve_wf_relation` and the `IndexLogic` resolution pass `None`, so a hidden type with a closure resolves to no instance there; the cautious side (`UnknownFound`, never a wrong instance) | — |
| n2, the cross-crate condition | A6 states it as a condition of validity ("while the verified scope is one crate"); the P8 upstream draft too | `rust-cc.md` A6; `upstream/creusot-iterator-bound-elaboration.md` |
| n3, the logic cycle with a contract | the test found **an internal error with P7** (`module_context.rs:596`, "not found [Item(l)]": the cycle runs through the item being translated) where P1-P6 translates. **Fixed in P7: no logic or specification definer is admitted** (`is_pearlite`, the guard review 1 proposed), fail-closed. Both logic tests now give the same `.coma` with stage 1, with P1-P6 and with the bare pin `d58c6ef13`, up to line wrapping (review 3, p3: `s-iter.sh` checks it, `run20-review3/s-iter/`); that output is ill-typed at the bare pin already (`constant mk: opaque = ()`, a logic function returning `impl Trait`): Why3 rejects the file and nothing proves, `boom` included. The internal error before the guard: `mac-2026-12-31-review2-n3/ui-n3-p7-before-guard.log` (review 3, p2) | `s-iter-m3-logic-contract.rs`; `run19-review2/s-iter/` |
| n4, the caller in an ancestor of the closure's module | test: the original E0277 at `it.next()` | `s-iter-ancestor.rs` |
| n5, the termination gap in A6 | A6 has the line: a `check(terminates)` or `check(ghost)` claim does not cover a call through another function's opaque type | `rust-cc.md` A6 |

**run19, otherwise unchanged:** s-const, U1 (only `impl_trait.rs`), the probe (the same eight
results), S1 run (3) with the seven rows (the same stop, `RSplitN` at `tokens.rs:91`), and the
diagnostic variant (no error, no `ERROR_UNBOUND`, no syntax error, 73 unproved files).

## P15, the `str` iterators (win, 2026-12-31 to 2027-01-01)

Spec `creusot-str-iterator-spec-3.md` (bench repo; final after two Fable reviews), rule 10 phase 2.
**Since 2027-01-01 (creusot-sdk-plan.md §7 step 1 (d); the person's answer to Q-B):** P15 is
**`c47abed90c84ba58c76191775cf2cbf9071c9b7606223b23135dcb7b9b98fd14`**: hints only and regenerated
proofs, so that it replays with Alt-Ergo, Z3 and CVC5 alone (*The first SDK's tree*, below). What
follows is the record of the phase-2 file.

**Patch set** (each run's `summary.txt` records it): P1-P8 and P14 as at stage 1, and **P15**
`0015-creusot-std-str-iterators.patch`, sha256
**`dc2ac4ab4790bd7194023cd98909083f84feabf4321c70b8fb0a0f61bc3e2acb`** from batch39 to 2027-01-01 (implementation
review 1: it adds the module's 14 proof files in `tests/why3find.proofs/` and the new
`tests/should_fail/bug/603.stderr` golden, m1 and n1; no source file changed). Before: `e57861cae0e6…`
(batch30 to batch38, the same sources), and batch29's first revision `2da7f3c90b27…`, whose laws lacked
their proof hints. It applies after P14, one file
at a time as before. `versions.sh` now says `+awp.10`.

**The jobs** (evidence `win-2026-12-31-pin-d58c6ef13/run21-…` to `run29-…`, one folder per job):

| Job | Batch | Evidence | What |
|---|---|---|---|
| 63 | 29 | `run21-p15-batch29/` | everything, on the first P15 revision |
| 64 | 30 | `run22-p15-batch30/` | the final P15 (proof hints in the laws and `rsplitn_shape`); P15's tests |
| 65 | 31 | `run23-p15-batch31/` | everything on `e57861ca…`: **s-iter, s-const, U1, U2, S1 run (3) and its diagnostic variant come from this run**. Its own P15 tests were not all as expected (`pos`: `vc_l3 vc_l9 vc_t5`; the replay of the proof step): the P15 test results come from runs 29 and 31 |
| 66-70 | 32-36 | `run24-…` to `run28-…` | P15's tests only (the patch unchanged): the literal tests' hints, iterated |
| 71 | 37 | `run29-p15-batch37/` | P15's tests: every expectation met (on `e57861ca…`) |
| 72-74 | 38, 38b | `run30-p15-batch38/` | implementation review 1: the proof step in both modes (the replay fails, no proof file carried yet; the proving mode writes the 14 files), each negative test's `(k-1/k)`; 38b only removes why3find's cache of the `neg` crate from the evidence, whose file names `spike-fetch` refuses |
| 75 | 39 | `run31-p15-batch39/` | **the final P15 (`dc2ac4ab…`)**: P15's tests with the proof step replayed and proved, the replay of upstream's whole why3 suite, each failing sub-goal named; U1 |

### The patch, as built

As spec-3 §2, with **one addition, proof hints only** (implementation review 1, n4, lists them):
`proof_assert!`s (extensional equalities, lengths, elements) in the bodies of `produces_refl` and
`produces_trans` of the two `pending` impls, of `rsplitn_shape` and (one) of `split_join`, and in
the three helper lemmas `join_cons_head`, `join_cons_empty` and `join_concat` (proved, in the module,
each with its own `requires` and `ensures`), which `split_join` and `rsplitn_shape` call. No hint is
in a contract. No contract,
definition, bound or trusted item differs from spec-3; nothing is weakened. The module's golden
`.coma` files are in the patch (`tests/creusot-std/verif/creusot_std_rlib/std/str_iter/`).

### The criteria (spec-3 §6.1)

| # | Result | Evidence |
|---|---|---|
| C1 | **met**: P15 applies after P14 at `d58c6ef13`; Creusot and `creusot-std` build on `win`; `creusot-std` builds without `cfg(creusot)` on stable (`rustc 1.101.0`) and on `nightly-2026-12-06 --features nightly` | `run23…/setup.log`, `run29…/s-str-iter/build-*.log` |
| C2 | **met by equivalence** (implementation review 1, m3): the comparison was made on the Mac's copy of the pinned toolchain's sources, not on `win`'s `rust-src`. The two toolchains are the same commit, `522d96a5707c154b15960db186c03b84a52b4efb` (`rustc -vV` on the Mac; the `/rustc/522d96a5…` paths in `win`'s logs), the rendered sources are the files verbatim and the quoted code has no `cfg`. The comparison, range by range (`Chars` `iter.rs:35-110`, `:122-130`; the macro's `next` `:507-514`, `:543-553`; `SplitInternal` `:642-655`, `:657-677`, `:699-738`; `SplitNInternal::next_back` `:964-981`; `CharSearcher` `pattern.rs:613-629`, `:481-524`, `:548-598`; `chars`, `split`, `splitn`, `rsplitn` `mod.rs:1099-1101`, `:1690-1698`, `:1936-1938`, `:1985-1990`): no difference (review 1's table, §3 m3). X1 and X2 ran the compiled std on `win` | spec-3 §3; `design/creusot-str-iterator-impl-review-1.md` m3 (bench repo); `run29…/s-str-iter/x1.out`, `x2.out` |
| C3 | **met**: the module's 14 `.coma` files prove (upstream's why3 harness, `cargo test --test why3 -- --update --no-cache str_iter`, the default strategy at 1 s a goal): `split_char`'s `ensures`, the six lemmas and the six laws. No session, no `#[trusted]`. **Corrected (implementation review 1, m1):** the proving mode does write a proof file per `.coma`, in `tests/why3find.proofs/` (upstream keeps 4 408 there, its iterator models' among them); `s-str-iter.sh` had looked in the old per-directory layout, and `setup.sh`'s `git clean` removed the files between jobs, which is why batch31's replay proved nothing. **Since batch39 P15 carries the 14 files:** the replay passes (`why3-str_iter-replay rc=0`), the proving mode rewrites them identically (`written-vs-carried diff-lines=0`), and **the replay of upstream's whole why3 suite passes** (`why3-all replay rc=0`) | `run31-p15-batch39/s-str-iter/why3-str_iter-replay.log`, `why3-str_iter.log`, `why3-all.log`, `why3find.proofs/` |
| C4 | **met**: every test of §5 as stated (below), with the adaptations listed; **each must-not-prove test's failing sub-goal is named** (m2, below) | `run29…/s-str-iter/summary.txt`, `run31…/s-str-iter/summary.txt`, `neg-subgoals.txt` |
| C5 | **met**: S1 run (3) with the stage-1 rows now stops at `<Command as Token>::construct`, `unsupported function call type` at `match_type(args.into_boxed_slice())` (`tokens.rs:234` of the annotated copy, pristine `:232`): round 3 of the diagnostic run (E-d), as spec-3 predicted | `run23…/s1-run3-p15/run3.log` |
| C6 | **met**: the diagnostic variant (stage-1 rows plus `run3-e1-k5.txt`) **translates completely**: no error, no `ERROR_UNBOUND`, no syntax error. No second stop in the four functions, so `k = 5` (a lower bound for closures passed only to unspecified functions, as before). Why3 reports 77 unproved files (73 before: the four functions, now translated, fail) | `run23…/run-p15-diag/` |
| C7 | the four reach VC generation untrusted and **fail**, as expected: `<Hostname as Token>::construct` 5 of 6 goals, `<Meta<T> as Token>::construct` 1 of 2, `<Unquoted<T> as Token>::construct` fails (count not printed), `select_editor` 16 of 17; each calls an unspecified function (`all`, `any`, `trim_end`, `String::new`, `push`, `std::env::var`) | `run23…/run-p15-diag/run3.log` |
| C8 | **met**: `rust-cc.md` §5.5 (P15), §5.6a (P15's re-check and the **standing check** on added bounds through `F::call_once`), A6 (items A to G, and the two existing assumptions newly reached); this section; `README.md`; `run3-e1-k5.txt` (the k9 rows without P15's four; `run3-e1-k9.txt` is kept unedited for the earlier runs, a divergence from spec-3 C8's "deleted" that keeps those runs reproducible) | — |
| C9 | **passed**: implementation review 1, VERDICT ONLY-MINOR (0 blocking, 0 major, 3 minor, 5 nits); its findings are applied (*Implementation review 1*, below) | `design/creusot-str-iterator-impl-review-1.md` (bench repo) |
| C10 | **met**: `upstream/creusot-std-str-iterators.md` and the observation `upstream/creusot-extern-spec-bound-fn-value.md` (not filed) | — |

### The tests (spec-3 §5; `checks/s-str-iter-*.rs`, `scripts/s-str-iter.sh`, `run29-p15-batch37/s-str-iter/`)

| Test | Expected | Actual |
|---|---|---|
| L1-L10 | prove | prove |
| `split_join`, `split_no_sep`, `rsplitn_shape` | prove | prove (in `creusot-std`, C3) |
| T1, T2, T3, T4 (both), T5 (both), T6, T7, T8b, T9 | prove | prove |
| T8a | translates (no E0277); one goal fails, `first`'s `into_iter requires` | as expected (`vc_first_I`, 6 of 7) |
| N4c (the control) | proves | proves |
| N1, N2, N3, N4, N5, N11, N12, N16, N17, N18, N19 | must not prove | each fails **exactly one sub-goal of its function**, checked by the script (`(k-1/k)`, implementation review 1, m2), and **that sub-goal is the false claim**: why3find's proof tree of the function (`compute_specified`, `split_vc`) has `null` at one child, and Why3 with the same two transformations writes that child as a task whose goal is labelled `n1 ensures`, `n11 ensures`, `n16 ensures`, `n17 ensures`, `n18 ensures`, `n19 ensures`, `n2 ensures`, `n3 ensures` (the false `ensures`), or `assertion` for N4, N5 and N12, whose one `proof_assert!` is the false claim (`run31…/s-str-iter/neg-subgoals.txt`, `neg-goals/<fn>.failing-task.why`). Every hint of a negative test is textually one of its positive twin's, which prove; N1 now has T4's hints up to its first `next` (n5) |
| N4 on a scratch `creusot-std` whose three `completed` have `resolve(self)` | proves there | proves (`n4-resolve.log`): N4's failure comes from `completed` |
| N6 (a closure, `"::"`) | E0277 `PatternSpec` | as expected |
| N7 on `Chars`, `Split<char>` | E0277 `DoubleEndedIteratorSpec` | as expected |
| N7 on `RSplitN<char>` | refused | refused **by rustc**: std gives `RSplitN` no `DoubleEndedIterator` (E0277 `DoubleEndedIterator`), so spec-3's "E0277 `DoubleEndedIteratorSpec`" cannot arise for it |
| N8 | refused on `Sealed` | as expected |
| N9 (`split_whitespace`, `char_indices`, `bytes`) | E0277 `IteratorSpec` | as expected |
| N13, N14 | E0277 `PatternSpec` at `g(s, "::")` | as expected |
| N15a-d | non-zero exit, no `.coma` | as expected; texts: `could not resolve trait instance for …split_pieces[&str]` (a, b), `…rsplitn_pieces[&str]` (c), `…split_pieces[P]` (d) |
| F7's positive (`split::<char>` as a value) | translates | translates |
| X1 (the patch's Pearlite transcribed again, `checks/s-str-iter-x/model.rs`; review 1 (n5) finds it close in wording to review 1's transcription, which is natural for a line-by-line rendering of the same Pearlite; its mutation test, `m = min(n, k)`, gives `bad=318318`, so X1 detects a wrong model) | no difference | 37 449 strings, 8 separators, `n` 0-8, `size_hint` before every `next`, fused, the lemmas executed: **0 differences** |
| X2 | no difference; the §3.4 state change | 20 000 strings up to 200 chars, `nth`/`skip` at 0-201: 0 differences; `count: 4`, then `count: 3` after the `None` |
| the reviewers' programs (`review1-x1.rs`, `review1-x2.rs`, `review2-x1b.rs`, verbatim) | no difference | 0, 0, 0 |
| stage-1 N10 with `ToUppercase` (U3) | E0277 `ToUppercase: IteratorSpec` at `first(it)` | as expected (`run23…/s-iter/`) |
| U1 | unchanged but for the new goldens | on `e57861ca…` (run 23): 5 failures of 561 with P15, 3 with P1-P6: `impl_trait.rs` (stage 1's decided change) and `should_fail/bug/603.rs`, whose `.stderr` help text says "and 31 others" instead of "and 28 others" (rustc lists the `IteratorSpec` implementors, three more with P15; a diagnostic's text, not a behaviour). **Since batch39 P15 carries the new `603.stderr`** (n1): 4 failures of 561, exactly stage 1's (`run31…/u1/summary.txt`); `creusot-std`'s translation matches its goldens |
| U2 (`s-dyn`, `s-char`, `s-str`, `s-deref`, `s7-p4`, `s-const`) | unchanged | each `summary.txt` identical to `run15-stage1/` |
| the rest of stage 1's tests (`s-iter`) | as recorded | as recorded |

**How the tests differ from spec-3's text (none weakens a check):**
- **Hints in the literal tests.** The strings are given as literals (`seq![...]`), whose tails,
  subsequences and reversals need extensional equality. The proof tests carry generated
  `proof_assert!` chains, one step each; two test-local helper lemmas (`split_step`, `rev_get`, proved
  in the test crate); and T5's and N11's chains sit in two proved lemmas each (`t5_split`,
  `t5_rsplitn`, `n11_…`). Every hint is a goal that is proved; no test's claim changed. The
  must-not-prove twins carry the same hints, so that only the false claim fails.
- **10 s a goal in the proof crates** (`why3find.json`'s `time`, 1.0 to 10.0, for `pos`, `neg` and the
  diagnostic crate). With 1 s the largest contexts timed out (batch35's diagnostic crate: every hint
  after the first `join_char` one failed, whatever its content).
- **A diagnostic crate** (`s-str-iter-diag.rs`, reported, not judged): T5's hint chains, one lemma per
  hint; in batch37 all prove.
- N7 on `RSplitN` (above).

### Implementation review 1 (`design/creusot-str-iterator-impl-review-1.md` in the bench repo): the fixes

| Finding | Fix | Evidence |
|---|---|---|
| m1, "no proof file is written"; the patch lacks the 14 proof files | the proving step runs `--update --no-cache`; the 14 files (`tests/why3find.proofs/*str_iter*`) are in P15 (new sha256 `dc2ac4ab…`); the script replays, then proves, and compares the written files with the carried ones (0 lines); upstream's whole why3 suite replays; `README.md`, `batch29.sh`'s header, the script's header and C3 corrected | `run30…` (the files written), `run31…/s-str-iter/` |
| m2, the failing sub-goal not named | the script requires `(k-1/k)` for each of the 11 functions; each failing sub-goal is named from why3find's proof tree and Why3's task files (the N row above) | `run31…/s-str-iter/summary.txt`, `neg-subgoals.txt`, `neg-goals/` |
| m3, C2 not done as written | C2 reworded "met by equivalence", with the commit hash and the review's range-by-range comparison | the C2 row |
| n1, the `603.stderr` golden | carried in P15; U1 is stage 1's again (4 of 561) | `run31…/u1/` |
| n2, the upstream draft | refreshed (helper lemmas, hints, proof files, `603.stderr`); not filed | `upstream/creusot-std-str-iterators.md` |
| n3, the job-65 row | says which results come from run 23 and that its own P15 tests were not all as expected | the job table |
| n4, "hints in the laws and `rsplitn_shape` only" | the list completed (`split_join`, the three helpers) | *The patch, as built* |
| n5, N1 vs T4; `model.rs` | N1 has T4's hints up to its first `next`, and still fails only its `ensures`; `model.rs` answered in the X1 row | the N and X1 rows |

`s-iter`, `s-const`, U2, S1 run (3) and its diagnostic variant were not rerun on `dc2ac4ab…`: it
differs from `e57861ca…` only in files under `tests/` (the 14 proof files and one golden), which
none of them reads.

### X1a, X2 and the next stop

- **X1a, the hatch table:** unchanged at **12 of 148 (8.1%)** (the five decided rows and the seven
  stage-1 rows; P15 frees diagnostic rows only).
- **With the further stops:** `k` goes from 9 to **5** (C6: no second stop), so **17 of 148
  (11.5%)**, reported, above the limit of 14. The four keys freed: `tokens.rs 85`, `118`, `472` and
  `mod.rs 311`. The five left: E-d (`tokens.rs 190`, which also needs `SplitWhitespace`, spec-3
  §1.4), E-b2 (`mod.rs 164`), E-c (`mod.rs 630`, `659`) and E-b1 (`mod.rs 652`).
- **X2:** the reach gains four functions (C7); none proves.
- **The next stop** (C5): `<Command as Token>::construct`, the call through a `fn` value
  (`tokens.rs:232`), E-d.

## Patch P16, a trusted static is an opaque constant (win, 2027-01-01)

Spec `creusot-logging-spec-4.md` (bench repo; final after three Fable reviews), with the person's
answers of 2027-01-01 (`creusot-logging-spec-answers.md`: Q1, Q2, Q4, Q6 as recommended, with the
conditions K1 to K6; Q3 as recommended, and Q3(c) "yes, a found issue": FI-1 of
`rust-cc-spike/sudo-rs-found-issues.md`; Q5 not in this phase). Rule 10 phase 2; enhancement E-c.
**Patch set** (each run's `summary.txt` records it): P1-P8, P14, P15 as before, and **patch P16**
`0016-trusted-static-opaque.patch`, sha256
**`88dab43217862e91c0252eac90d48015d27ea95e48869ee5fa8ad7f160cc6cf2`**, five files of `creusot/`,
nothing under `creusot-std/` (K3). `setup.sh` applies it after P15.

**The jobs** (evidence `win-2026-12-31-pin-d58c6ef13/run32-…` to `run35-…`):

| Job | Batch | Evidence | What |
|---|---|---|---|
| 76 | 40 | `run32-p16-batch40/` | everything: the build, U1, U2, U3, S1 run (3) in the modes `p15`, `p16`, `p16-diag`; `s-static.sh` stopped after `neg` (a goal that fails as a whole has no `(k/n)` count, which the script's arithmetic did not handle) |
| 78 | 41 | `run33-p16-batch41/` | `s-static.sh` again, complete; its sub-goal naming did not read nested proof trees, closure or constant module names (three mechanical misses) |
| 79 | 42 | `run34-p16-batch42/` | `s-static.sh`, the naming fixed; one grep of the closure-specification check missed the span attribute |
| 80 | 43 | `run35-p16-batch43/` | `s-static.sh`, complete (58 as expected, 0 unexpected, 11 recorded) |
| 86 | 44 | `run36-p16-batch44/` | implementation review 1's minors: `s-static.sh` with T5c, N4d and its twin, K5b, the split R10, the N6/N6e assertions and controls, X1 on sudo-rs's code; S1 run (3) `p16`, `p16-diag` with the K2 and K3 checks in every mode. Two mechanical misses: the sub-goal count read the failing leaves, not the failing sub-goals (`call_nonunix`'s one failing precondition splits into the two logging branches), and sudo-rs forbids a bare `println!` in its tests |
| 88 | 45 | `run37-p16-batch45/` | `s-static.sh`: **69 as expected, 12 recorded, 1 unexpected, explained** (the last run; the evidence that the check's substance holds is job 86's `k5b-only-n4d as-expected`, `run36…/s-static/summary.txt`, on the same patch and test): `k5b-only-n4d` saw `[n4d n4d-fix]`, because the work tree still held batch44's `n4d-fix` crate (made later in the script, the same source on the `c11fix` build, whose user module keeps `axiom const_DX_spec`); the files are `n4d/…/DX.coma`, `n4d/…/n4d.coma` and that leftover. The script now starts from an empty work tree (`rm -rf "$WORK/s-static"`, added after job 88, never run yet: **confirmed at the next `win` job that runs `s-static.sh`**, which is expected to give 70 as expected, 0 unexpected, 12 recorded, with K5 over about 60 files; implementation review 2, m1). No rerun was queued for it |

(Jobs 77, 81-85 and 87 were another session's `sdk9-*.sh` on the same slot; they installed their own
trees. Each P16 job reinstalled this tree first.) No patch file changed between the jobs; only `s-static.sh`'s parsing
and the judgments of §*The tests* below (the closure finding, the array length) changed, each stated.

### The criteria (spec-4 §7.1)

| # | Result | Evidence |
|---|---|---|
| C1 | **met**: patch P16 applies after P15 at `d58c6ef13`; Creusot builds on `win`; the patch touches `creusot/src/{translation/constant.rs, translation/specification.rs, backend/module_context/elaborator.rs, backend/dependency.rs, naming.rs}` only (K3) | `run32…/setup.log`, the patch |
| C2 | **met**: the MIR form (`const {allocN: &T}`, `GlobalAlloc::Static`), `static_ptr_ty` (`rustc_middle/src/ty/util.rs:755-769`), `trivial_const` (`trivial_const.rs:46-113`) and `inner_mir_for_ctfe` read at the pinned `rustc-src` (the Mac's copy of `nightly-2026-12-06`, the same commit `522d96a5…`); the Creusot lines re-checked in patch P16's tree (`rust-cc.md` §5.6a); the census of interior-mutable models over `creusot-std`, P2, P15 and the spec files: none content-based | `rust-cc.md` §5.6a |
| C3 | **met**, with recorded divergences from the spec's expected outcomes, each stricter (below) | `run37…/s-static/summary.txt` (the last run; `run35…` before review 1's tests, `run36…` for K5b's pass) |
| C4 | **met**: `p15` and `p16` stop at the same place (both on the patch P16 build with the same lists, so they are one run twice: the check C4 asked for, not separate evidence, implementation review 1 n3), `<Command as Token>::construct`, `unsupported function call type` at `match_type(args.into_boxed_slice())` (`tokens.rs:234` of the annotated copy, pristine `:232`: E-d); `p16-diag` (stage-1 rows + `run3-e1-k3.txt`) **translates completely**: no error, no `ERROR_UNBOUND`, no syntax error, 213 `.coma` files (211 with P15: `match_user.coma` and `match_group_alias.coma` added). **K2:** `statics-read.txt` is `constant static_LOGGER` alone; since batch44 the list keeps suffixes, is written in every mode that translates, and checks that each name is one static of the crate (`k2 statics-read ok`, implementation review 1 m5); a mode that stops before writing `verif/` (`p16`, at E-d) wrote nothing and said nothing, and now writes `k2 k3 k5 k5b n/a`, and K3 gets an `as-expected` line (implementation review 2, n5; scripts changed after job 88, confirmed at the next run). **K3:** the lint "calling unspecified function `get`" three times, at the annotated lines 645, 646 and 672, that is the pristine `mod.rs:639`, `:640` and `:665`; batch40's `get-lint.txt` was empty (`grep -A2` too short, m4), batch44's has the three lines (`k3 get-lint-sites=3 lints=3`). **K5:** `axiom static_` 0; **K5b** (m3: a module where a constant's invariant is an axiom and a static is read) 0 modules. **Q5's list:** `const-invariants=0` | `run32…/s1-run3-p15/`, `s1-run3-p16/`, `run-p16-diag/` (`summary.txt`, `statics-read.txt`, `const-invariants.txt`, `match_user.coma`, `match_group_alias.coma`) |
| C5 | **a divergence from the spec's expected outcome, not a weakened check** (below, *How the results differ*). In implementation review 1's wording (m2), **confirmed by the person 2027-01-01**: **translated; each function's own module proves only that it builds a closure; the closure's body is its precondition, false on the logging branches; no verified call discharges it (`find_item` fails), and the two functions are in no proved share**. In detail: the modules `match_user` and `match_group_alias` prove, because each only builds a closure; the closure's body is Creusot's extracted specification of the closure (`[@coma:extspec]`), so the unspecified `get`'s `{false}` is in the closure's **precondition** on its logging branch, and the goal falls on every verified call of the closure. Why3 reports 77 unproved files, as with P15 | `run-p16-diag/run3.log`, the two `.coma` files; `s-static` T1/N6 |
| C6 | **met**: U1 4 failures of 561, exactly batch39's (`ui-diff` lines identical; `creusot-std translation-unchanged`); U2 (`s-dyn`, `s-char`, `s-str`, `s-deref`, `s7-p4`, `s-const`) `summary.txt` identical to `run15-stage1/`; U3 `s-iter` identical to `run23…`, `s-str-iter` 39 as expected, 0 unexpected, the 14 proof files replayed and rewritten identically | `run32…/u1/`, `s-*/` |
| C7 | **met**: `master` `7d781eca0` has no static support (`value_to_term` has the same arms); the constant's own invariant check is fixed there (#2503, 2026-12-29), after the pin | spec-4 §9.2 |
| C8 | **met**: `rust-cc.md` §5.5 (patch P16), §5.6a (the re-check, the standing check met trivially, the new standing check on interior-mutable models, the constant-invariant gap), A6 (items A, B, C and the two existing assumptions), the escape-hatch table (two rows), the module hatch rule (item 3's fixed note; the fixed note of the E1m row on `log`, with FI-1 and the statics read), P14's entry; this section; `README.md`; `run3-e1-k3.txt`; `sudo-rs-found-issues.md` (FI-1, `found-issues-lint.sh` PASS) | — |
| C9 | **passed**: implementation review 1 (`design/creusot-logging-impl-review-1.md` in the bench repo), ONLY-MINOR (0 blocking, 0 major, 6 minor, 6 nits), its findings applied (jobs 86, 88); implementation review 2 (`-impl-review-2.md`), PASS (0 blocking, 0 major, 3 minor, 6 nits), its findings applied as records only (no `win` job) | — |
| C10 | **met**: `upstream/creusot-trusted-static-opaque.md` (with the byte-array ICE), `upstream/sudo-rs-syslog-writer-panic.md` (FI-1); none for the constant check, fixed upstream; none filed | — |
| C11 | **met**: at the pin (this build) `consts.rs` proves entirely: the constant `X = Pos(0)`'s own module (`const_X_def`) proves although `Pos(0)` breaks `self.0 > 0` (the circular check), `c11_user`'s false assertion proves, and so does `c11_trusted_user`'s; upstream's `const_type_invariant.rs` proves too; the same with the P1-P6 side build (no P14). **The twin**, a side build of P1-P8, P14, P15, P16 with upstream's three lines (`options/c11-upstream-7d781eca0-const-invariant.patch`, sha256 `5178f5e5…`, evidence only): `const_X_def` **fails**, its one failing sub-goal `X result type invariant`, and upstream's test fails as its golden says | `run37…/s-static/` (`consts*`, `c11-upstream*`, `n4d-fix*`) |

### The tests (spec-4 §6 with K4; `checks/s-static/`, `scripts/s-static.sh`)

| Test | Expected | Actual |
|---|---|---|
| T2, T3, T4 (and `&m::S.b`), T6, T7 (ghost, terminates), T9 (item-level, K1: the tool's rule only), T10, T11, T14 `<u8 as Tr>::A`, N5c | prove | prove |
| T5 (`&[u8; 3]` static, today an ICE), T14 `[u8; LEN]` | translate, prove | **translate (the ICE is gone); one sub-goal fails, `bounds check slice get`**: the length `N` of a `[T; N]` is a conjunct of the array type's invariant (`creusot-std/src/std/array.rs:8-12`), and patch P16 gives a static no invariant axiom, so its length is unknown: Q4's stated cost (spec-4 §4.4), which the spec's T5/T14 expectation contradicted (implementation review 1, m1; draft text said Creusot's array type lacks the length, which is wrong). The index test `0 < 3` proves. A stricter outcome, recorded |
| T5c (control, m1): a P14-opaque trusted **constant** array, indexed | proves | proves (`vc_t5c`); the constant's `axiom const_CB_spec: inv_array_u8_3 const_CB` is in review 1's Mac probe (`a1.coma:101`), not yet in the `win` evidence (implementation review 2, n1: the script now keeps `t5c.coma`) |
| N4d (m3, recorded): an untrusted `const DX: &Never = &m::X`, then a false assertion | at the pin proves through the constant-invariant gap; on the `c11fix` build DX's own module fails | **as recorded**: at the pin it proves; on the `c11fix` build `const_DX_def` fails one sub-goal, `DX result type invariant`. The link to the static (`axiom const_DX_spec: inv … const_DX`, and the setter `[ &_2 <- static_X ] … -{const_DX = _const}-`, review 1's Mac probe `q1.coma`) is **shown indirectly on `win` until the next run** (implementation review 2, m3): the proof file has `vc_set_DX`, K5b finds `constant static_` with the axiom in `n4d.coma` and `DX.coma` (job 86: in `n4d` only; job 88 adds the leftover), and the false assertion proves. `s-static.sh`'s grep (`[^\n]*` stopped at the letter `n`) now matches whole lines and keeps `n4d`'s `.coma` files in the evidence |
| N1, N2, N9, N10, N11, N12 (two statics), N13 (two statics of one name: `static_N` and `static_N'0`), N17 (`PROJ`) | must not prove, one sub-goal, the `ensures` | as expected, each `<fn> ensures` |
| N3, N17 (`BL`) | must not prove, the `ensures` | fail **two** sub-goals: `bounds check slice get` (the array length, above) and `<fn> ensures` |
| N4 (no invariant axiom) | must not prove, at the assertion | as expected (`assertion`) |
| N4b (K4) | must not prove, at `g`'s result type invariant | as expected (`n4b result type invariant`) |
| N4c (control: a trusted **constant** of the same type) | proves (the axiom `const_X_spec`) | proves; one `axiom const_X_spec` |
| N5 | must not prove: the two `get` `self` invariants and the assertion | as expected, exactly those three |
| N5a | must not prove, only the assertion | as expected |
| T1 (the sudo-rs shape in `impl Fn` closures) | translates; each closure fails at `get` | translates, the `get` lint 3 times, no `ERROR_UNBOUND`; **the closures have no module of their own**: `match_user` and `match_group_alias` prove, and each closure is `[@coma:extspec]` (its body as its specification), its logging branch a `{false}` in its precondition |
| N6 (caller `use_it`, `Spec::Group`) | the closure fails at `get`; the caller recorded | **the caller fails**, one sub-goal, `call_closure0 requires` (the closure's precondition, false on the logging branch), count and label asserted since batch44 (m6) |
| N6's controls (m6): `call_user` (match_user's closure on `Spec::User`), `call_nonunix` (on `Spec::NonunixGroup`) | the first proves, the second fails at the call | as expected: `call_user` proves; `call_nonunix` fails one sub-goal, `call_closure0 requires`, with two failing leaves of five under it, read as the two logging arms (`Ident::Name`, `Ident::ID`): the leaves have no label in the evidence (implementation review 2, n2) |
| N6e (a test-local `get` spec) | fails at `get`'s `self` invariant; caller recorded | the caller fails, one sub-goal, `call_closure0 requires` (asserted, m6) (the precondition now holds `get`'s `self` invariant of `static_LOGGER`, which has no axiom); `get` specified (no lint) |
| N6f (evidence for Q2 and Q4, through an accessor whose result invariant is assumed) | recorded (expected proves) | **proves**: with a `get` spec and an invariant assumption the literal-message branch would pass on `log`'s contract `true` |
| N7 (`dyn Fn` static), N15 (atomic) | must not prove | as expected; N7's failing sub-goals `call requires` and `n7 ensures`; N15 fails as a whole, at the unspecified `load`'s `{false}` (n6) |
| T12, T13 | recorded | translate; each fails as a whole (T12: `UnsafeCell::get` has no usable contract here; T13: `load` unspecified) |
| N14 | recorded | refused: "Dereference of a raw pointer is forbidden" |
| N16 (a constant pattern, field and whole struct) | recorded, expected proves | both prove (the value is in the MIR: F6's exception) |
| R1a, R1b (untrusted static, read, unused), R2 (`static mut`), R3 (`extern`), R4 (`thread_local!`), R5 (logic), R9 (`fn` static), R11 (interior-mutable constant as a pattern) | refused, no `.coma` | as expected; R11 refused by rustc ("constant m::EW cannot be used as pattern") |
| R7 (`&raw const m::N`) | refused | **translates**: rustc builds the raw pointer from the reference (`_1 = const {alloc1: &u32}; _0 = &raw const (*_1)`), so it is patch P16's constant, then an opaque `ptr`, whose dereference Creusot refuses. Recorded; nothing about the value is provable |
| R8 (a static of type `&[u8]`) | translates or refuses; no claim proves | translates; the claim fails |
| R10 (a trusted static of another crate), now two files (m6) | the clean error, no ICE | as expected: `r10` "Unsupported constant value … `&u32`", `r10b` (the byte array, F8 for a foreign static) "… `&[u8; 3_usize]`" |
| K5 | `axiom static_` 0 | 0 in every run: 60 `.coma` files in job 80, 65 in job 86, 67 in job 88 (the leftover of m1's row above) |
| X1 (FI-1) | 936 and 1890 panic, NUL panics, six lengths log | as expected, on `win` (the reproducer); and since batch45 as a unit test appended to a scratch copy of sudo-rs, on its own code (spec-4 §6.4, n5): `Syslog.log` of `match_user`'s message panics for 936 and 1890 bytes and for a NUL, and logs for 0, 100, 935, 937, 1891 and 2000 (`run37…/s-static/x1-sudo.out`) |
| C11 and its twin | above | above |

**How the results differ from the spec's expected outcomes (none weakens a check):**
- **The closures (T1, N6, C5).** Spec-4 expected "the closure's module fails at `get`". A closure
  returned as `impl Fn` has no module: Creusot extracts its body as its specification, so the
  `{false}` of the unspecified `get` is in the closure's precondition, false on the logging
  branch. The goal is not dropped: it falls on every verified call with a non-unix group (N6's
  caller fails at `call_closure0 requires`). In sudo-rs the closures are passed to `find_item` and
  `get_aliases`, generic over `Predicate: Fn`, or called from E1 rows, so no in-scope goal
  discharges that precondition and no false fact is proved. The two functions' own modules prove,
  which is "the function builds a closure", not "logging is safe". The closure's **whole body** is
  its precondition, not only the logging branch: in `match_user` also `as_cstr`'s invariant,
  `in_group_by_name`'s `requires`, `GroupId::new` and `match_identifier`; in `match_group_alias` the
  unknown precondition of `match_group`'s opaque closure. In S1 run (3) the obligation lands on
  `find_item`'s generic call, which fails (27/30), on `get_aliases`, which fails, and on
  `specify_host_user_runas`, which fails (82/84); the other callers (`mod.rs 261`, `494`) are under
  stage-1 E1 rows. Mechanically the run has 136 proved files against 134, both modules among them:
  **a gate that read a proved module as a verified function would count them**, which is why they
  are in no proved share. E-b1 meets the same shape in `match_group`. **The wording, confirmed by the
  person 2027-01-01:** translated; each function's own module proves only that it builds a closure; the closure's body is its precondition, false on the logging branches; no verified call discharges it (`find_item` fails), and the two functions are in no proved share.
- **The array length (T5, T14, N3, N17).** The static has no invariant axiom (Q4), and the
  length of a `[T; N]` is a conjunct of its invariant, so the indexing's bounds goal fails. It is
  Q4's stated cost and a stricter outcome; a P14 constant array has the axiom and proves (T5c).
  Stating the length for a static would be assuming one conjunct of the invariant, so it belongs
  with Q4 (implementation review 1, m1).
- **The purity (n1).** Spec-4's hunk 3 gave the static's signature the purity `Ghost`; the patch
  gives `Impure`, the default: with `Ghost` Creusot validated the static's initialiser as ghost code
  (`OnceLock::new` in a ghost context, the Mac's first build). A read is a constant term, not a
  call, so claim C holds (T7 proves).
- **One proved goal fewer in `specify_host_user_runas`** (n2: 82/84 with patch P16, 83/85 with
  P15): a `type invariant` check on `match_user`'s result. While `match_user` was trusted its
  `impl Fn` type was opaque, with an uninterpreted invariant, checked at the use (and provable from
  the trusted result's assumed invariant): `{[@expl:type invariant] inv_opaque _18}`. Now P7 reveals
  the closure type, whose invariant is structural (`inv_ref_User` of the captured user), and the
  check is not generated. The label counts of the module differ only there
  (`run19-review2/coma-n1/…specify_host_user_runas.coma` against `run36…/run-p16-diag/
  specify_host_user_runas.coma`: 37 against 36 `type invariant`, the `opaque` names now `closure0`).
  **Limits** (implementation review 2, n3): the baseline is run 19's file (P1-P8, P14, the same
  83/85), since the P15 run's `.coma` was not kept; the mechanism is read from the two files, not
  tested.
- **An interplay at the pin (m3).** An untrusted constant that refers to a trusted static brings
  the static's invariant in through the constant-invariant gap (N4d); it is A6 (i), fixed upstream;
  K5b finds no such module in S1 run (3).
- **R7.** Expected refused; it translates as a raw pointer made from the opaque reference.

### X1a, X2 and the next stop

- **X1a, the hatch table:** unchanged at **12 of 148 (8.1%)** (patch P16 frees diagnostic rows only).
- **With the further stops:** `k` goes from 5 to **3** (C4: no second stop), so **15 of 148
  (10.1%) trusted**, one above the limit of 14. The keys freed: `src/sudoers/mod.rs 630`
  (`match_user`) and `659` (`match_group_alias`). Translated; each function's own module proves only that it builds a closure; the closure's body is its precondition, false on the logging branches; no verified call discharges it (`find_item` fails), and the two functions are in no proved share (C5).
- **X2:** the reach gains two functions; Why3 reports 77 unproved files, as with P15.
- **The next stop** (C4): `<Command as Token>::construct`, the call through a `fn` value
  (`tokens.rs:232`), E-d, unchanged. **The next enhancement** (the person's route): E-b1, a
  `DeepModel` for `GroupId` (`mod.rs 652`), which gives 14 of 148.

## The first SDK's tree: nine files, no P8, and patch P15 for the shipped provers (win, 2027-01-01)

`creusot-sdk-plan.md` (bench repo; draft 7, final) §7 steps 1 and 2, with the person's answers of
2027-01-01: Q-A (i), **nine files**: P1-P7, P14 and patch P15, `…-awp.9`, P8 held until its three
conditions exist; Q-B **"Rework P15's hints"**. The nine apply in name order at the pin
(`setup-sdk9.sh`, `applied.txt` in every job).

**How the jobs ran.** The slot runs one job at a time and patch P16's jobs ran between these, some
reusing the Creusot installed by the job before. So every sdk9 job has its own HOME, CARGO_HOME,
opam root and Creusot data dir under `$WORK/sdk9` (`scripts/sdk9-env.sh`; only RUSTUP_HOME is
shared) and writes to `$OUT/sdk9-<tag>/`; the tree installed was the shared working copy with the
sdk9 files on top, so P16's scripts stayed as they were. **The prover sets** (`scripts/sdk9-provers.sh`,
as the SDK will make them, plan §3.2): the prover list of the data dir's `why3find.json` (the file
every spike crate copies) and of the tree's root `why3find.json` (the file upstream's why3 harness
links) cut to the set, the other binaries moved out of the data dir's `bin/`; restored after each
use and checked byte-equal (the root file also to git). `regen` and `arm64`: Alt-Ergo, Z3, CVC5;
`amd64`: the same and CVC4. Colibri2 is absent from every set.

| Job | Script | Evidence (`evidence/win-2027-01-01-sdk9/`) | What, and the result |
|---|---|---|---|
| 77 | `sdk9-a.sh` | `job77-sdk9-a/` | the nine-file tree built; P15's 14 proof files regenerated with the `regen` set: **all 14 proved, no Colibri2 or CVC4 step, a change under `tests/` only**; but the replay right after failed `rsplitn_shape` (35/36) under both sets |
| 81-84 | `sdk9-a2.sh` … `sdk9-a5.sh` | `job81-…` to `job84-…` | the diagnosis: from a fresh cache (every why3find cache removed) the **carried** files replay 5/5 and the regenerated ones **0/5** in every case (both sets, default jobs and `-j 1`, job 83). The failing steps are the two the carried files gave to Colibri2 (`join_concat`, child 5) and CVC4 (`rsplitn_shape`, child 19): Alt-Ergo proves them in update mode (0.12-0.55 s) above the replay's scaled limits (0.16-0.33 s, `--log-prover-results`, job 82). `fast` raised to 1.0 does not help; three fresh regenerations at `-j 1` replay 2 of 6 and flake elsewhere (job 84). Reported; the person answered Q-B: rework the hints |
| 85 | `sdk9-b.sh` (carried P15) | `job85-sdk9-b/` | step 2 and step 1 (c) on the nine-file tree (below), with the carried P15, whose replay fails without Colibri2 |
| 87 | `sdk9-c.sh` | `job87-sdk9-c/` | cc-derive again (job 85's run had two script faults, below) and the control: `sdk9-s-str-iter.sh` under the **full** install |
| 89-93 | `sdk9-d.sh sdk9/str_iter-v1.rs` … `-v5.rs` | `job89-…-v1/` to `job93-…-v5/` | the hint rework, one variant a job: the labels of every sub-goal of the fragile lemmas (`labels-*/`), the variant checked **hints only**, creusot-std's goldens blessed, the 14 proof files regenerated with the `regen` set, then **five fresh replays per case** (amd64, arm64; default jobs, `-j 1`): v1 19/20, v2 17/20, v3 20/20, v4 20/20 (but an `unused_parens` warning in creusot-std's translation, which `ui` counts as a failure), **v5 20/20, `creusot-std... ok`** |
| 94 | `sdk9-b.sh sdk9/0015-…c47abed90c84.patch` | `job94-sdk9-b-p15new/` | step 1 (c) again with the new P15 |

### The new patch P15 (`c47abed90c84…`)

- **What changed against `dc2ac4ab…`** (the patch files compared hunk by hunk): `creusot-std/src/std/str_iter.rs`;
  the goldens of the five lemmas given hints (`join_concat`, `join_cons_head`, `rsplitn_shape`, and
  the `produces_trans` of `Split<char>` and `RSplitN<char>`), re-blessed by upstream's
  `cargo test --test ui -- --bless creusot-std`; the 14 proof files, regenerated. The other 12
  files (`lib.rs`, `std.rs`, the nine other goldens, `603.stderr`) are byte-equal. 32 files,
  +1668 −1. It applies after P14 at the pin with the other eight files.
- **Hints only.** The job removes every `proof_assert!`, every call of `Seq::concat_assoc` (a lemma
  creusot-std proves; the carried file already names it in `Chars`' `produces_trans`) and every
  comment from the variant and from the carried `str_iter.rs`, and requires the two to be equal
  ("hints-only yes" in jobs 89-93). No contract, definition, bound or trusted item changed; no
  `if` or `let` was added (`join_cons_head`'s case split is written as implications inside
  `proof_assert!`s).
- **The hints:** `join_concat`, one unfolding of `join_char` on each side, `snoc` as a
  concatenation, three `Seq::concat_assoc` calls and a four-step equality chain;
  `rsplitn_shape`, the pieces' lengths and elements before each extensional equality;
  `join_cons_head` (proved by Z3 in one 0.93 s step in v3), one unfolding per side and `cons`
  moved past `snoc` and `concat`; the two `produces_trans`, lengths and elements before the
  extensional equality.
- **The proofs:** 132 steps (Alt-Ergo 130, Z3 1, CVC5 1), none null, none by Colibri2 or CVC4,
  **the slowest 0.139 s** (`job93-…/new/proofs/`); the carried file's slowest were near or above
  the replay limits. The proving mode rewrites them identically on both sets (job 94,
  `written-vs-carried diff-lines=0`).
- **How the file was made:** on the pin with P1-P7 and P14 committed (a scratch commit), P15 applied,
  then `str_iter.rs`, the `str_iter` goldens and the 14 proof files replaced by job 93's
  (`job93-…/new/`), `git add -A`, `git diff --cached --abbrev=9`. The same commands on the carried
  files give `dc2ac4ab…` byte for byte.

### The results on the nine-file tree (jobs 85, 87, 94)

| Check | amd64 set | arm64 set | Against the ten-file records |
|---|---|---|---|
| **pristine `ui`** (step 2; `sdk9-u1.sh`, a worktree at `d58c6ef13`, no patch) | **All tests passed** (561: 89 + 319 + 152 test files, and creusot-std), rc 0 | — (translation only) | the run the plan found missing (CS14) |
| `ui` on the nine-file tree | 4 of 561: `bug/2254.rs`, `impl_trait.rs`, `unsupported/char_pattern.rs`, `lang/const.rs`; creusot-std translates unchanged | — | **each byte-equal to the ten-file tree's** (`uicmp.py` against `run31…/u1/ui-stage1.log`: `same` ×4), and three of them to the P1-P6 build's (`ui-p1p6.log`: `same`), so the attribution stands: **P2** (2254, "and 49 others"), **P6** (char_pattern), **P5** (const), **P7** (impl_trait, absent from P1-P6). None is P8's. `603.rs` passes (P15 carries its golden); `unsound_dyn.rs` still fails as upstream's test wants (P3) |
| `impl_trait.rs` proved | the nine-file build: no failing goal; the pristine build: `vc_main` fails | — | as U1's stage-1 record (P7 reveals; without it the goal fails) |
| patch P15 replay (`sdk9-replay.sh`) | `c47abed…`: proved, first attempt, **from a warm cache** (m4, below; the fresh-cache evidence is jobs 93 and 95) | the same | the carried file fails under both sets (job 85) |
| s-dyn, s7-p4, s-str, s-char, s-const, s-deref | as recorded | as recorded | `summary.txt` identical to `run15-stage1/` |
| s-os; cc-derive (5) | `view` proves, exactly `vc_view_wrong` fails | the same | as `run2/s-os/` |
| cc-derive (3b) | the hand-written `impl PartialEq for Q<T>` refused, E0277 `T: DeepModel` at `eq` | the same | **the same first error as the bare pin's build** (P1 is narrow) |
| cc-derive (3c) | `a == b` on `Q<Ipv4Addr>` refused **at the call**, E0277 `Ipv4Addr: DeepModel`; the bare pin refuses the derive itself | the same | new |
| cc-derive (1), (2) (s1c) | c1 and c2 as recorded: 15 goals fail, 13 of them the derived and written comparisons (`vc_eq_*`, `vc_partial_cmp_*`) and `vc_sum_to`, `vc_count_zeros` (m9 of the tree review) | the same | as `run3-review1/s1c/`; P1's positive test is still "to revise" (round-1 finding 16, step 3) |
| s-iter (`sdk9-s-iter.sh`) | every P7 test as recorded; the P8 tests (T1, T1b in `p8-t1`, `p8-t1b`; n7, n10, m3b, reify) refused, E0277 `…IteratorSpec` (`DoubleEndedIteratorSpec` for m3b) at the bound; n6 as recorded; no P8 list written | the same | the P8 tests' expectation on this tree is the bare pin's refusal; `pos` (T2-T4, U3) now proves completely, T1's `vc_first_I` having moved with T1 |
| s-str-iter (`sdk9-s-str-iter.sh`) | as recorded but: `pos` fails `vc_t5_split`; `neg` has one more failing function, `vc_n11_split`; `diag` fails its T5 hints; t8a and t8b refused, E0277 at the bound | the same, and `pos` also fails `vc_l3` and `vc_l9` | **every must-not-prove function still fails exactly its named false claim** (`neg-subgoals.txt`). The differences are **the provers'**: under the full install, on the same tree, `pos`, `neg` and `diag` are as recorded (job 87). `t5_split` and `n11_split` are the test crates' own helper lemmas (T5's and N11's hint chains, 10 s a goal); L3 and L9 are literal tests. **Open on those sets** (plan Q-B, *for a spike check*); no lemma of P15 is among them |
| S1 run (3), stage-1 E1 list | stops at `<Command as Token>::construct`, `unsupported function call type`, `tokens.rs:234`: **E-d**, as the ten-file tree (C5) | — | the plan expected the stop at the first of the four P8-elaborated functions: it is E-d, reached first; whether those four translate without P8 is not reached (translation stops at the first error) |
| S1 run (3), diagnostic variant | the same stop (the k5 rows do not remove E-d) | the same | — |

**What the prover sets are, and are not** (the v5 review's minor 1; the tree review's m11): every
check above ran on `win`, x86-64; the "arm64 set" is the arm64 SDK's **prover list**
(Alt-Ergo, Z3, CVC5) on the amd64 host's binaries. No result here is from arm64 binaries; the
first replay inside the arm64 SDK is still owed (plan §7 step 5).

**Three record faults of job 94, stated** (the tree review's m6, m8):
- **The `UNEXPECTED` lines of job 94's `s-str-iter/summary.txt`** (`pos`, `neg`, both sets) are
  the open items of this table's s-str-iter row, not new failures: `pos` fails `vc_t5_split` (and
  `vc_l3`, `vc_l9` on the arm64 set), `neg` adds `vc_n11_split`; job 87 shows them as recorded
  under the full install. A comparison with these summaries must take those names as the expected
  open set, by name; any other change of `pos` or `neg` is a failure. `cc-str-iter` does not take
  T5, L3 or L9 as a positive case until their hints are reworked.
- **The `patch-set:` line** of job 94's `s-str-iter/summary.txt` (both sets) and of
  `amd64/s1-run3-p15/summary.txt` lists the content of `patches/` then (`0008`, `0016`, and
  `0015=dc2ac4ab4790`), not the nine files applied: `applied.txt` is the record (`0015`
  `c47abed90c84…`). `sdk9-s-str-iter.sh` now takes the line from `applied.txt`; `s1-run3.sh` (shared
  with patch P16's jobs) is unchanged, and its line is to be read against `applied.txt`.
- **The replay cited as "proved, first attempt"** (job 94, the patch P15 replay row) was a
  **warm-cache** replay: `sdk9-replay.sh` did not remove `tests/.why3find`, and `setup-sdk9.sh`'s
  `git clean -fdq` keeps it. The fresh-cache evidence is job 93's 20 of 20 on a tree whose P15
  files are byte-equal to the patch file's (job 93 applied `dc2ac4ab…` and put v5's
  `str_iter.rs`, goldens and proof files on top, `job93…/applied.txt`; the patch file was built from
  exactly those files, *How the file was made*), and job 95's fresh replays of the patch file itself
  (*After the tree review*, below).

**Two script faults of job 85, fixed in job 87 and recorded:** `cc-derive.sh` used `v` as its loop
variable, which `lib.sh`'s `run` overwrites, so the bare-pin crates were misnamed; and 3c did not
compile (`PartialEq` ambiguous with the prelude's glob import), and its "as-expected" was a false
pass. 3c now uses `std::net::Ipv4Addr` (`PartialEq`, no `DeepModel` in creusot-std): a local type
with a derived `PartialEq` is refused at its own derive first (job 87).

**For step 3 (the Fable review of the tree):** P1-P6, P7 standing alone (above: every P7 test is as
recorded, with its P8-leaning tests refused at the bound), P1's positive test, and the delta of
patch P15 (`dc2ac4ab…` to `c47abed…`: the hints and the regenerated proof files), which the person's
short review of the reworked P15 reads first.

## After the tree review: P1 at level B, fresh replays (win, 2027-01-02)

`creusot-sdk-tree-review-1.md` (bench repo): **PASS**, 11 minors; `creusot-p15-v5-review-1.md`:
**PASS**, 5 minors. This section answers m1, m4, m5 and m7 with runs; the record-only minors are
answered in place (m2, m3, m10 in `rust-cc.md` A6; m6, m8, m9, m11 and the v5 review's minors 1-3
in *The first SDK's tree*, above). Jobs on the sdk9 install, P1-P7, P14 and patch P15
`c47abed90c84…` applied **as the file** (job 95's setup; jobs 97 and 98 reuse it).

| Job | Script | Evidence | What |
|---|---|---|---|
| 95 | `sdk9-e.sh` | `job95-sdk9-e/` | patch P15's replay **five times from a fresh cache per set** (m4); `cc-derive-1.sh`'s first version, whose case (1) crate stopped at an ICE (below) and whose "proves" lines were false passes (it read an empty failure list as proved; fixed: a goal proves only if the crate translated, its `.coma` exists and it is not failed) |
| 96 | `sdk9-f.sh` | (overwritten by job 97) | the ICE located on the installed build; its P1-P6 runs failed on a script slip (`lib.sh`'s `run` sets a global `f`), rerun in 97 |
| 97 | `sdk9-f.sh` | `job97-sdk9-f/` | each variant of `checks/cc-derive-1v/` with the installed build, the P1-P6 build and the bare pin's build |
| 98 | `sdk9-g.sh` | `job98-sdk9-g/` | `cc-derive-1.sh` with the rewritten case (1), both sets |

**m4, the replay of the patch file from a fresh cache:** `sdk9-replay.sh` now removes every why3find
cache under `tests/` before each attempt (`attempt 1 caches-left=0` in each summary). **Five of five
on the amd64 set and five of five on the arm64 set, each on the first attempt** (`job95…/<set>/r<i>/`).
With job 93's 20 of 20 on a byte-equal tree, that is the replay's evidence; job 94's replay was
warm-cache (above).

**m1, P1 at level B** (the review's §4; `checks/cc-derive-1.rs`, `-wrong.rs`, `-ord.rs`; job 98, both
sets alike):

| Level | Claim | Result |
|---|---|---|
| B1 | a derived module proves its inherited contract under P1's hypothesis | **yes for `PartialEq`**: `vc_eq_Q_T` proves (the generic `Q<T>`, the generator's model made `#[logic(open)]`), as do `vc_eq_Qn` and `vc_partial_cmp_Qn` of the non-generic twin. Job 97: also with the generator's plain `#[logic]` model written in the crate (`eq-plain`), and the P1-P6 build gives the same; the bare pin refuses the generic derive (E0277 `T: DeepModel`) |
| B2 | with a wrong model the same goal fails | **yes**: with `A(x)` and `B(x)` mapped to one value, `vc_eq_Q_T` fails (`d1-wrong`) |
| B3 | a caller gets the contract | **yes**: `f(a, b) = a == b` with `ensures(result == (a.deep_model() == b.deep_model()))` on `Q<u32>` proves; with `ensures(result)` it fails (`vc_f_true`) |
| — | a derived `PartialOrd` on the generic `Q<T>` | **not supported: an ICE.** "failed to normalize trait ref", delayed at `creusot/src/validate/terminates.rs:927`, with P1 on the nine-file build and on the P1-P6 build alike (job 97, `ord`, `ord-q`, `cc-derive-1`); the bare pin refuses the derive (E0277). Fail-closed: translation stops, nothing proves. The likely cause (not shown: the backtrace's frames are in `job97…/ice/`) is that P1's added `DeepModel` bounds do not reach the environment the termination check normalises in. Recorded (`cc-derive-1-ord.rs`), not fixed; a positive case of `PartialOrd` is the non-generic `Qn`'s |

So **`cc-derive` case (1)** is rewritten from these results (`rust-cc.md` §5.5): the claim "its derived
modules prove" holds for a derived `PartialEq` with the model in the crate, not for a generic
`PartialOrd`. The fixture's `s1c` c2 (the generated models plain `#[logic]`, in a `cfg(creusot)` spec
module) still fails its 13 comparison goals, `vc_eq_Q_T` among them, while `eq-plain` proves: the
difference is in the fixture and **is not explained** yet (not the model's `open`, by `eq-plain`).
Job 98 mapped the module of `fn_` wrongly (Creusot names it `fn`, goal `vc_fn`), so its line
`d1-vc_fn-proves UNEXPECTED: coma=no` is the script's: `fn.coma` is written
(`job98…/amd64/cc-derive-1/d1.verif-files.txt`) and `vc_fn` is in neither set's failure list;
the mapping is fixed.

**m5, `s7-p4`'s caller:** its `f` has no contract, so it proves whether the hatched derived `eq`'s
inherited contract was kept or dropped. `checks/s7-p4-caller-model.rs` adds `f_model`, with that
contract as its `ensures`, and its negation `f_model_neg`: they fail exactly `vc_f_false`,
`vc_f_model_neg`, `vc_f_true` on both sets, so `f_model` proves and the kept contract is seen
(`caller-model as-expected`). `s7-p4.sh` itself is unchanged (its summary stays comparable with
`run15-stage1/`).

**m7, `s1c`'s summary:** `cc-derive-1.sh` records c1's and c2's failing goals (c2: the 15 of
*The first SDK's tree*; c1: none, it stops before proof) and asserts that c2 writes
`impl_PartialEq_for_Q_T/eq.coma` (`s1c-c2-P1-fires as-expected`, both sets): if P1 stops firing,
that line fails. `s1c.sh` itself is unchanged.

## P1 narrowed to `PartialEq` (win, 2027-01-02)

The person's decision of 2027-01-02, **"Narrow P1 to PartialEq"** (`creusot-sdk-plan-answers.md`,
bench repo; `creusot-sdk-plan.md` §7 step 3a). **Derived equality on generic types is supported when
its model is written in the crate** (the fixture's `cfg(creusot)` spec-module layout is still open:
`s1c` c2); **a generic type deriving `PartialOrd` or `Ord` stops the crate with E0277, as at the pin.**
Why: equality is the case shown proved end to end at level B (jobs 97-98), with no trusted item;
with the same bounds ordering made Creusot stop with an ICE ("failed to normalize trait ref",
`validate/terminates.rs:927`), so it is left as the pin's clean refusal; the ICE's crate is kept as
evidence (`checks/cc-derive-1-ord.rs`); ordering may join later with its own fix and review.

**The patch:** `0001-derived-comparison-bounds.patch`, sha256
**`2c993e7822f2771f9139c5a1a71e7175eaed1e16967dfd6ff637d8744f21f6bc`** (was `d17b403ea7e4…`);
2 files, +71 −2. Against `d17b403ea7e4…`: the trait test matches `PartialEq` only, by its diagnostic
name or `lang_items().eq_trait()` (`PartialOrd`, `Ord` and the `partial_ord` lang item dropped; that
second disjunct is `Eq`'s lang item, not `PartialEq`'s, and inert at the pin: *rust-cc.md* §5.5, the
review's m1; it is dropped at P1's next change), the doc
comment says so, and a preamble before the first `diff --git` (which `git apply` ignores) states the
scope and the reason. Everything else is byte-equal; `traits.rs`'s hunk is unchanged. The nine files
apply in name order with it, and so does the eleven-file series of patch P16's jobs (P8 included).
Built as P15 was: the pin in the scratch clone, the edit, `git diff --cached --abbrev=9` (the same
commands give `d17b403ea7e4…` byte for byte on the old text).

**The reruns on the new nine-file tree** (both sets, fresh caches; `SDK9_P1` points `setup-sdk9.sh` at
`sdk9/0001-…2c993e7822f2.patch`, so the shared tree's `patches/0001` stayed as it was for patch P16's
jobs until the push):

| Job | Script | Evidence | What |
|---|---|---|---|
| 99 | `sdk9-h.sh` | `job99-sdk9-h-p1narrow/` | the checks P1 touches: P15's fresh replay, cc-derive (3b, 3c, 5), cc-derive-1 (case (1) at level B, the generic `PartialOrd` crate, the bare-pin controls, m5, m7), s7-p4; U1 and S1 run (3) once |
| 100 | `sdk9-b.sh … sdk9/0001-…2c993e7822f2.patch` | `job100-sdk9-b-p1narrow/` | **every record of step 1 (c) and step 2 again** (plan §7 step 3a), with cc-derive-1 (and the generic `Ord` crate) in the per-set list |

**The result:** every `summary.txt` of job 100 equals job 94's, both sets (the P15 replay, s-dyn,
s7-p4, s-str, s-char, s-const, s-deref, s-os, cc-derive, s1c, s-iter, s-str-iter, S1 run (3) and its
diagnostic variant, U1), the `patch-set:` line aside (now `0001=2c993e7822f2`). The four `ui`
differences are byte-equal to job 94's, the pristine run still passes, S1 run (3) still stops at E-d
(`tokens.rs:234`): sudo-rs's scope reaches no generic derived ordering before it. `s-str-iter` keeps
its named open set (`t5_split`, `n11_split`; `l3`, `l9` on the arm64 set). **`cc-derive-1`** (both
sets, jobs 99 and 100): case (1) at level B unchanged (`vc_eq_Q_T`, `vc_eq_Qn`, `vc_partial_cmp_Qn`,
`vc_f`, `vc_fn` prove; `vc_f_true` fails; the wrong model fails `vc_eq_Q_T`); **the generic
`PartialOrd` crate and the generic `Ord` crate (`cc-derive-1-ordtotal.rs`, new) are each refused with
E0277 `T: DeepModel` and no ICE**, each at its `PartialOrd` derive (`:10:21`, `:8:25`; the `Ord` crate in job 100 only); the bare
pin refuses each at `PartialEq` (`:10:10`, `:8:10`); the bare pin also refuses case (1)'s two crates
(E0277): P1 is what lets them translate. s7-p4 (clamp, caller, nomodel) and m5's `caller-model` as
before.

**The step 3a review** (`creusot-p1-narrowed-review-1.md`, bench repo): **PASS**, four minors, answered:
- **m1:** the file's second disjunct, `lang_items().eq_trait()`, is **`Eq`'s** lang item, not
  `PartialEq`'s (the patch's comment says otherwise). Inert at the pin: no item of `Eq` has a
  specification asking a bound (job 100's `Ord` crate errs first at `PartialOrd`; job 101's
  `#[derive(PartialEq, Eq)]` crate translates). Recorded in `rust-cc.md` §5.5; the bump reading
  re-checks it; dropped at P1's next change (no new file now).
- **m2:** `s1-run3.sh`'s `patch-set:` line now comes from `applied.txt` when the job names it
  (`SDK9_APPLIED`); jobs 99 and 100's S1 run (3) summaries name the folder's content then
  (`0001=d17b403ea7e4`, `0008`, `0016`, `0015=dc2ac4ab4790`): read them against `applied.txt`.
- **m3:** B2 had no asserted line (the loop read goal names from `d1.log`, which names failing goals
  only). `cc-derive-1.sh` now asserts `vc_eq_Q_T` in `d1-wrong`'s failures: `B2-wrong-model-fails-vc_eq_Q_T
  as-expected`, both sets (job 101).
- **m4:** `checks/cc-derive-1-eq.rs`, a generic `#[derive(PartialEq, Eq)]` type: translates with
  exactly `vc_f_true` failing, as case (1); the bare pin refuses it at `PartialEq` (E0277, `:8:10`);
  both sets (job 101, `sdk9-i.sh`, `job101-sdk9-i/`, on job 100's install).

## Next

00. **The first SDK's tree (nine files, no P8) is built and tested, and patch P15 is
   `c47abed90c84…`** (*The first SDK's tree*, above; `creusot-sdk-plan.md` §7 steps 1 and 2): the
   pristine `ui` run passes (0 of 561), the nine-file tree's four differences are attributed, and the
   reworked P15 replays from a fresh cache with Alt-Ergo, Z3 and CVC5 alone. Next: the person's short
   Fable review of the reworked P15, then the plan's step 3, the Fable review of the tree.
0. **Stage 1 (P7, P8) and P14 are built and tested**, and the findings of reviews 1 and 2 are
   fixed (*Review 1 of stage 1*, *Review 2 of stage 1*, above); the next Fable review round
   follows (C6). **For the person:** rule 3's module condition (review 1, m7) and the refusal of
   logic definers (review 2, n3) narrow P7 beyond the spec's text, fail-closed; and stage 2 (P12)
   removes no E1 row (review 2, N1).
   **Accepted by the person (2026-12-31):** both refusals stand as P7's rule (rule 3's module
   condition; no reveal for logic definers).
0c. **Patch P16 (a trusted static is an opaque constant, E-c) is built and tested**
   (*Patch P16*, above): C1 to C11 met; C9, the Fable implementation review 1, ONLY-MINOR, its minors applied (jobs 86, 88).
   X1a with `k = 3` is 15 of 148; the next stop is still E-d (`tokens.rs:232`); the next enhancement
   is E-b1 (14 of 148). For the person: the closure finding (C5) and FI-1.
0b. **P15 (the `str` iterators) is built and tested** (*P15, the `str` iterators*, above): every
   criterion met; C9, the Fable implementation review, passed with only minors, now applied. With P15 the next stop is
   `<Command as Token>::construct` (`tokens.rs:232`, a call through a `fn` value, E-d), and X1a with
   `k = 5` is 17 of 148. Items 1 and 2 below are the state before P15.
1. **The next stop of S1 run (3) with the stage-1 E1 list (before P15):** `<Hostname as Token>::construct`
   (`src/sudoers/tokens.rs:85`), `(&mut chunks).take(4)` on `std::str::RSplitN` (`:91`), E0277
   `IteratorSpec`: the `str`-iterator class (E-a of spec §11.2), first of the `k = 9` further
   stops, for the person (spec §11.3: extend the enhancement, narrow the scope, or change crate).
2. **X1a after stage 1, reported, not a pass** (after the C1 probe, review 1): this class only,
   5 + 7 = 12 of 148 (8.1%); with the `k = 9` the diagnostic variant confirms (no second stop, a lower bound: a closure passed
   only to an unspecified function is not translated, review 2),
   **21 of 148 (14.2%), above the limit of 14**.
3. **`next_if`'s `self.line += 1` and `self.col += 1`**: now that the proof step runs, they are
   among the 73 unproved files to read (a campaign result, not a tool gap).
