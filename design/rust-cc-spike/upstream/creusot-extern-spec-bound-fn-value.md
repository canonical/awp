# Draft upstream observation (not filed): an extern spec's added bounds are not checked when the function is reached as a value

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`, x86-64 Linux and aarch64 macOS;
seen with awp's carried patches P1 to P8, P14 and P15 (`creusot-str-iterator-spec-3.md` §4 F7).

**An observation, not a soundness bug at the pin.** No extern spec of `creusot-std` at the pin
was found where it lets a false fact through (review 2 of the str-iterator spec enumerated every
extern spec with a bound on a specification trait). It is a latent hazard for later extern specs.

## The fact

An extern spec may add bounds to the function it specifies (`rev` adds
`Self: DoubleEndedIteratorSpec`; awp's P15 adds `P: PatternSpec` to `str::split`). They are
checked by `check_additional_predicates`, which has two callers: a `Call` terminator whose callee
is the function itself (`translation/function/terminator.rs:78`) and the impl check
(`validate/traits.rs:172`). When the function is passed as a value to a generic `F: FnOnce(..)`
and called there as `F::call_once`, neither runs, and the function's contract becomes the
closure's `precondition` and `postcondition`.

```rust
#[requires(f.precondition((a, b)))]
#[ensures(f.postcondition_once((a, b), result))]
pub fn ap2<A, B, R, F: FnOnce(A, B) -> R>(f: F, a: A, b: B) -> R { f(a, b) }

pub fn g<'a>(s: &'a str) -> std::str::Split<'a, &'static str> {
    ap2(str::split::<&'static str>, s, "::")   // the bound `&str: PatternSpec` is never checked
}
```

## What happens today

- **The contract names an item of the bound's trait** (`next`, `collect`, `Vec::extend`,
  `from_iter`, `PartialEq::eq`; P15's `split_pieces`): translation is refused by the term normaliser,
  `could not resolve trait instance for …` (`translation/pearlite/normalize.rs:78`).
- **The contract does not name it** (`skip`, `take`, `rev`, `fuse`, `chain`, `zip`, `cloned`,
  `copied`: `result.iter() == self`, `result.n() == n`): it translates. That is no false fact
  today: those contracts define opaque accessors of the adapter, true for any inner iterator, and
  the adapter then has no `IteratorSpec`, so a specified call on it is E0277.
- A local binding `let g = str::split::<&str>; g(s, "::")` is a call terminator on `split`: the
  bound is checked (E0277).

## The hazard, and a suggestion

A later extern spec that uses an added bound as a *gate* on a trusted claim, with a contract that
does not name the bound's items, would be reachable without the bound through `F::call_once`.
Two possible fixes: check the added predicates wherever a function item of an extern-specified
function is instantiated (as awp's P8 rule 5 refuses non-call uses of its own elaborated items), or
document that an added bound must be named by the contract it gates.

## Reproducers

awp's spike tests `checks/s-str-iter-n15a.rs` to `n15d.rs` (refused, no `.coma`), `n13.rs` and
`n14.rs` (the local binding, E0277), and `s-str-iter-fnvalue-char.rs` (`split::<char>` as a value,
translates).
