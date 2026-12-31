# Stage 1 (P7, P8): the written checks of criterion S1.2, at `d58c6ef13`

Read at the pin, before any stage-1 code is written. Source: `git grep` at `d58c6ef13` (the
spike's clone). It is groundwork for the implementation; no patch is built yet.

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

## Not done

The `[rustc]` points of §3.2 (`type_of(opaque_def)` final after `full_analysis`, the folded types
passing Creusot's well-formedness) and the borrow-set argument need the implementation and a build.
No stage-1 code is written yet.
