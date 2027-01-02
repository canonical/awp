# Stage 1 (P7, P8): the written checks of criterion S1.2, at `d58c6ef13`

Read at the pin, before any stage-1 code is written. Source: `git grep` at `d58c6ef13` (the
spike's clone). It is groundwork for the implementation; the implementation follows in the last section.

## `raw_dependency(`: the three calls of spec §3.2 step 3, confirmed

| Place | What |
|---|---|
| `backend/module_context.rs:209` | the trait method's declaration |
| `backend/module_context.rs:212` | the call in `Namer::dependency`, which erases regions first (`:211-213`): **P7's reveal goes here** |
| `backend/module_context.rs:356` | the base implementation (`ModuleContext`), which creates the name: **P7's debug assertion goes here** |
| `backend/module_context.rs:469`, `:471` | the forwarding implementation, which records the key in `dep_graph` first, then forwards |
| `backend/module_context/elaborator.rs:85`, `:87` | the elaborator's forward |

So there are exactly three call sites, `:212`, `:471` and `elaborator.rs:87`, as spec §3.2 says.

## The readers of `ctx.param_env` (spec §4.2), listed

| Place | Reads | Sees P8's clauses |
|---|---|---|
| `ctx.rs:588` `typing_env` → `typing_env_with` | `self.param_env(def_id)` | yes |
| `validate/traits.rs:175` | `ctx.param_env(impl_item)`, `check_additional_predicates` | yes (a trait impl is not elaborated, rule 1, so no change) |
| `translation/function/terminator.rs:78-85` | the caller's environment for `check_additional_predicates` (through `typing_env`) | yes |
| `validate/terminates.rs:359` | `caller_bounds(ctx.param_env(fun_id))` | yes |
| `validate/terminates.rs:464`, `:474`, `:476` | the impl's, the item's and the spec node's | yes |
| `validate/terminates.rs:937` | `tcx.param_env(source.impl_def_id)` (rustc's, not Creusot's) | no |
| `analysis.rs:295` | `tcx.param_env(def_id)` (rustc's, the resolve analysis) | no |

`specification.rs`'s normalisation and `resolution.rs` reach the environment through `typing_env`.

## Places that match on a type's kind before naming it (review 3 H3)

The opaque case (`TyKind::Alias(Opaque, _)`), and what each gives today:

| Place | Opaque case | Cautious? |
|---|---|---|
| `backend/ty_inv.rs:79` `is_tyinv_trivial` | `Param`/`Alias`/`Never` → `false` (not trivial) | yes: no invariant dropped |
| `backend/ty_inv.rs:257` | `Alias`/`Param` → `None` | yes |
| `backend/resolve.rs:70` `is_resolve_trivial` | `Alias` → `false` | yes |
| `backend/resolve.rs:185` `structural_resolve` | `Alias`/`Param` (and `Dynamic`, P3) → `Unknown` | yes: an opaque predicate |
| `backend/ty.rs:155` `translate_ty` | `Alias(Opaque \| Projection)` → a named type constructor | **P7 folds before this** |
| `backend/module_context/elaborator.rs:602-616` `expand_type` | `Alias(Opaque \| Projection)` → `TyDecl::Opaque` | **P7 folds before this** |
| `backend/dependency.rs:40-43` | `Alias(Opaque \| Projection)` as a dependency | **P7 folds in `Namer::dependency`** |
| `naming.rs:286` | the opaque type's name | naming only |
| `validate/recursive_types.rs:191` | `Opaque` → treated as opaque | yes |
| `translation/external.rs:85` | an `Alias` on the right of an extern-spec equality | unrelated to P7 (extern specs) |

## After the implementation (P7 `0007`, P8 `0008`, at `d58c6ef13` + P1-P6)

Read in the patched tree (the spike's clone, `git grep` at the P1-P8+P14 tree) and checked by
the builds: the Mac (`aarch64-apple-darwin`, `nightly-2026-12-06`, `cargo check` and the upstream
`ui` harness with a debug `creusot-rustc`) and `win` (batch21/batch22).

### The `[rustc]` points of spec §3.2

| Point | Result |
|---|---|
| `type_of(opaque_def)` is available and final after `full_analysis`, with no query cycle | **confirmed**: P7 calls it from translation (`after_analysis`, `translation.rs:55`, after `validate`), on every upstream test and on the stage-1 tests; no cycle, no ICE. It is the opaque type's hidden type in the opaque's own generics; `.instantiate(tcx, args)` then `try_normalize_erasing_regions` in the using item's environment gives the revealed type (`reveal.rs`, `Revealer::fold_ty`) |
| the folded types pass Creusot's own well-formedness | **confirmed** on the 561 upstream tests and `creusot-std` (translation unchanged but `impl_trait.rs`), and on `s-iter-pos.rs`, `s-iter-neg.rs` |
| the three typing modes stay as they are | **confirmed**: P7 changes no `TypingMode`; it folds types (`reveal.rs`) and leaves every environment of the table of spec §3.2 as it was |
| the form of rustc's post-analysis normalisation (a `MutVisitor` over the body and its promoteds) | **confirmed**: `BodyRevealer` overrides `visit_ty` (local declarations, the return type, casts, `Rvalue` types), `visit_args` (aggregate `Adt`/`Closure` arguments, `rustc_middle/src/mir/visit.rs:779-794`), `visit_const_operand` (the `func` operand of a `Call` included) and `process_projection_elem` (`Field(idx, ty)`). A promoted is folded when it is translated (`function.rs`, `with_context`, every `BodyId`), and so is a foreign constant's `mir_for_ctfe` |

### The borrow-set argument of spec §3.2 step 2

**Confirmed, with the place where it rests.** fMIR and the resolve analysis read the folded clone;
the borrow facts (`BorrowckBody::borrow_set`, `borrows_out_of_scope_at_location`) are the original
body's (`analysis.rs`, `Analysis::new` takes the facts and the MIR apart). They meet in two ways:
- by `Location` and `BorrowIndex` (`analysis/borrows.rs:61-69`, `analysis/resolve.rs:97`,
  `:179-195`): the fold changes no location and no index;
- through a borrowed place (`borrow_set[i].borrowed_place()`, `analysis/borrows.rs:93`), looked up
  in the move data built on the folded body. `MovePathLookup::find` keys each projection by
  `MoveSubPath::of(elem.kind())` (`rustc_mir_dataflow/src/move_paths/mod.rs:357-366`), and
  `kind()` drops the projection's type, so a `Field(idx, opaque)` of the original place finds the
  path of the folded `Field(idx, hidden)`.
A type left unfolded inside such a place is revealed when it is named (`translate_ty`,
`Namer::dependency`).

### `raw_dependency(`, after P7

`git grep -n "raw_dependency("` in the patched tree: the declaration (`module_context.rs:209`), the
call in `Namer::dependency` (`:215`), the base implementation (`:359`, which now starts with P7's
check that the key holds no opaque type P7 would reveal, `reveal::has_admitted_opaque`: a
`debug_assert!` at first, an internal error in every build since review 1, m4),
the forwarding implementation (`:477`, `:479`) and the elaborator's (`elaborator.rs:85`, `:87`).
**So the three calls are still `:215`, `:479` and `elaborator.rs:87`**, the line numbers moved by
P7's own lines. The check did not fire on the 561 upstream tests (debug build), `creusot-std`,
the stage-1 tests or the whole sudo-rs scope (release build, run18).

### Places that decide on a type's kind before naming it: what the implementation found

The table above is unchanged by P7: each opaque case is the cautious one, and P7 folds before
`translate_ty`, `expand_type` and `dependency.rs:40-43`. **One more pair was found by a test, and
is now part of the rule:** `resolve_user_inv` (`ty_inv.rs:293-303`) and `resolve_user_resolve`
(`resolve.rs:286-296`) resolve the `Invariant`/`Resolve` impl of the type their callers then
match on (`is_tyinv_trivial`, `ty_inv.rs:29-60`; `is_resolve_trivial`, `resolve.rs:70`). A first
draft of P7 routed them through the revealed resolution: `is_tyinv_trivial` on the *unrevealed*
opaque result of a callee's signature (`sig_add_type_invariant_spec`, `ty_inv.rs:330-346`) then
got the hidden type's `&mut T` impl, matched the `Alias` kind, and hit `unreachable!()`
(`ty_inv.rs:51`, an ICE on `s-iter-pos.rs`'s `reborrow`). **Fixed by leaving both helpers on the
plain `resolve_item`:** a helper that decides and resolves on one type must see the same type in
both, so where the type is revealed (a revealed dependency key) both agree, and where it is not
(a signature term) both see the opaque type and give the cautious answer (`false`: not trivial;
the type invariant is kept and named, then revealed at naming).

**And one more route of step 4** (the same test run, `elaborator.rs:1533` `logic_term(..).unwrap()`
on `None`): a pearlite term resolved at the opaque type keeps the *trait* item
(`<opaque as HasModel>::m`, no instance known); P7 then revealed its key's substitution, and the
elaborator, which resolves again (`elaborator.rs:343`), found the hidden type's instance for a key
that still named the trait method. **Fixed in `Namer::dependency`** (`reveal::reveal_dependency`):
when the reveal changes an `Item` key and resolution at the revealed substitution gives an
instance, the key is that instance; a key the reveal leaves unchanged is untouched. This is step 4
applied where every name is made, so a term and a body name the same instance (S1.4, T4).

**A third place, left on the unrevealed type** (review 1, m6): the term normaliser,
`translation/pearlite/normalize.rs:65-97`. It resolves each `Call` of a specification term with
`TraitResolved::resolve_item` (`:72`), then applies a logic alias (`subst_alias`) or a builtin
rewrite (`optimize_builtin`) to the resolved item. At an opaque type the resolution finds no
instance, so the term keeps the trait item and gets neither rewrite; the instance is found later,
at naming (`reveal_dependency`). **It is the cautious side:** the named item is the hidden type's
impl function itself, whose definition the term then uses, the same function the alias or the
builtin would have stood for, unexpanded; a builtin is still named as one by the base
`raw_dependency` (`get_builtin`, `module_context.rs:359-368`). Nothing is assumed that the
rewrite would not have given, and the validation passes, which also normalise terms, keep seeing
the unrevealed types.

**Two reveal sites with no using item** (review 2, n1). Rule 3's module condition needs the
using item (`scope`). Every site passes it (the namer's `source_id`, the body's `DefId`, the impl
item) but two, which pass `None`: `Why3Generator::resolve_wf_relation` (`backend.rs`, the
`WellFounded` instance of a variant's type) and the `IndexLogic` resolution of an index
projection (`backend/projections.rs`). With `None` no closure is admitted, so there a hidden type
that holds a closure stays opaque and resolves to no instance, while the namer, which has the
scope, may reveal it. **That is the cautious side:** the resolution gives `UnknownFound` (an
abstract trait item), never a wrong instance. Neither site can meet such a type in practice: a
variant's type is an integer or a type with a `WellFounded` impl, and an index projection's
base is a slice, an array or a type with `IndexLogic`.

### The readers of `ctx.param_env` (spec §4.2), after P8

`git grep -n "\.param_env("` in the patched tree; the table above holds, with:
- `translation/traits.rs:151` (`logic_refinement_term`, P1's refinement environment): reads
  `ctx.param_env(impl_item)` for a derived comparison only; a trait impl item is never elaborated
  (rule 1), so it sees no P8 clause;
- `check_elaborated_predicates` (P8's rule 4, `function/terminator.rs`) reads the caller's
  `typing_env().param_env`, which holds the caller's own elaborated clauses: so an elaborated
  caller may pass its own `T` to an elaborated callee, and is itself checked at its own callers.

P8's clauses join P1's in the `else` branch of `param_env` (`ctx.rs:581-594`): an elaborated item
is a free function or an inherent method, and P1's are trait-impl items, so no item gets both.
