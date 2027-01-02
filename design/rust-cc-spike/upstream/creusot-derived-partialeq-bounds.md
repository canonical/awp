# Draft upstream issue and PR (not filed): `#[derive(PartialEq)]` on a generic type

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`. awp carries it as P1,
`patches/0001-derived-comparison-bounds.patch` (sha256 `2c993e7822f2…`, 2027-01-02).

## The problem

```rust
#[derive(PartialEq, DeepModel)]
pub enum Q<T> { A(T), B(T) }
```

is refused at the pin: E0277, `T: creusot_std::model::DeepModel` is not satisfied, at the derive.
`creusot-std`'s specification of `PartialEq` asks `Self: DeepModel`; the derived impl's own
environment has only rustc's `T: PartialEq`, so `Q<T>: DeepModel` (which needs `T: DeepModel`) cannot
be shown there, although every call site can show it.

## The change

Derived equality on generic types becomes supported when the type's `DeepModel` is written in the
crate; a generic type deriving `PartialOrd` or `Ord` is still refused with E0277, as today.


For a local impl of `PartialEq` carrying `#[automatically_derived]` (matched by its diagnostic name;
awp's patch also tests `lang_items().eq_trait()`, which is `Eq`'s and inert here, to be dropped), and its methods, Creusot's
environment (not rustc's `param_env`) gains `P: DeepModel` for each type parameter `P`, the
predicates of `PartialEq`'s specification at `Self = Rhs = P`, the bound Creusot's own derive
macro writes; the refinement of the inherited contract is normalised in that environment
(`ctx.rs` `param_env`'s `else` branch and `translation/traits.rs` `logic_refinement_term`). The
bound is discharged at each call (the call asks `Q<X>: DeepModel`, whence `X: DeepModel` through
the model impl's bound). No trusted item.

## Evidence

- With the generator's model made `#[logic(open)]`, the derived `eq` of `Q<T>` proves its inherited
  contract; a caller `f(a, b) = a == b` with `ensures(result == (a.deep_model() == b.deep_model()))`
  proves and with `ensures(result)` fails; a wrong model (`A(x)` and `B(x)` mapped to one value)
  makes the derived `eq` fail. The non-generic twin is unchanged. (awp spike jobs 97-98.)
- Narrow: a hand-written `impl<T: PartialEq> PartialEq for Q<T>` keeps the pin's E0277, and so do
  `bug/2040` and a call on `Q<X>` whose `X` has no `DeepModel` (refused at the call).

## Not included: derived ordering

The same bounds for `PartialOrd` and `Ord` (with their `DeepModelTy` bounds) made the termination
check stop: `internal compiler error: failed to normalize trait ref`, delayed at
`creusot/src/validate/terminates.rs:927` (`BuildFunctionsGraph::function_dep`), on
`#[derive(PartialEq, PartialOrd)] enum Q<T>`. So the change is for `PartialEq` only, and a derived
ordering on a generic type keeps the pin's E0277. The likely cause (not shown) is that the
termination graph normalises in an environment without the added bounds; a fix there would let
ordering join.
