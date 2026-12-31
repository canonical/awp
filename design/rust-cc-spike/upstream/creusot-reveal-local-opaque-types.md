# Draft upstream issue and PR description (not filed; the person files it)

**Title:** Opt-in: see through local `impl Trait` return types (for example `impl Iterator`)

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`, x86-64 Linux.

**This is an opt-in proposal, not a change of the default.** Upstream keeps opacity on purpose:
`tests/should_fail/impl_trait.rs` asserts that a caller cannot use the hidden impl's `ensures`,
and `74e58fa97` moved it to `should_fail`. We ask whether an opt-in (a crate attribute such as
`#![creusot::reveal_local_opaque]`, or a `cargo creusot` flag) would be acceptable, for crates that
are verified whole at one revision.

## Reproducer

```rust
extern crate creusot_std;
use creusot_std::prelude::*;

pub fn halves(v: &Vec<u32>) -> impl Iterator<Item = u32> + '_ {
    v.iter().map(|x| *x / 2)
}

pub fn first_half(v: &Vec<u32>) -> Option<u32> {
    halves(v).next()
}
```

`cargo creusot` stops at `halves(v).next()`:
`the trait bound impl Iterator<Item = u32> + '_: IteratorSpec is not satisfied`. `next` carries
`Self: IteratorSpec` (the extern spec `trait Iterator: IteratorSpec`,
`creusot-std/src/std/iter.rs:120`), checked by `check_additional_predicates`
(`translation/traits.rs:103-125`) in `TypingMode::non_body_analysis`, where another function's
opaque type shows only its declared bounds. The hidden `Map<slice::Iter<u32>, _>` has an
`IteratorSpec`.

## The change (about 330 lines, carried by awp as P7, `0007-reveal-local-opaque-types.patch`)

An opaque type `Alias(Opaque, def)` is **revealed** to its hidden type
`type_of(def).instantiate(args)`, normalised in the using item's environment, if and only if:
1. `def` is local;
2. it is the return type of a function (`OpaqueTyOrigin::FnReturn`) that is neither
   `#[trusted]` (`is_trusted_item`) nor a logic or specification item (a logic definer's revealed
   type can close a cycle through the item being translated, which the elaborator then meets as a
   missing body, an internal error);
3. the revealed type holds no closure or coroutine of a trusted or foreign item, nor one defined
   in a module the using item is not in (the closure's module or a descendant). Otherwise a
   closure inlined in a sibling module names a private field that module cannot name, and the
   printer writes `ERROR_UNBOUND_<field>`, which Why3 cannot parse.

Anything else stays rigid, so the original error remains (fail-closed). The fold
(`translation/reveal.rs`, new) is applied:
- to a clone of each MIR body and its promoteds, before fMIR (a `MutVisitor`, as rustc's own
  post-analysis normalisation); the resolve analysis reads the clone and the original borrow
  facts (looked up by `Location`, `BorrowIndex`, and move paths keyed by projection kind);
- in `translate_ty` and in `Namer::dependency`, so every Why3 type and name, from bodies and from
  specification terms, is the revealed one; a dependency key whose reveal changes it and which
  names a trait item is resolved again at the revealed substitution;
- to the substitutions given to `TraitResolved::resolve_item` in the backend (not in the
  validation passes, which keep the unrevealed types), and to `check_additional_predicates`;
- with a check in the base `raw_dependency` (an internal error) that no key keeps an opaque type
  the fold would reveal.

The typing modes are unchanged. Two type-based helpers that decide on a type's kind and resolve
on the same type (`resolve_user_inv`, `resolve_user_resolve`) stay on the unrevealed resolution,
so an unrevealed opaque type keeps the cautious answer (not trivial).

**Why trusted definers are excluded:** a trusted body was never validated or put in the
termination graph, and `expand_closure` would inline its closures; a foreign definer's closure
would reach `program::to_why`'s `expect_local()`.

## Tests (awp's `checks/s-iter-*.rs`)

- a `while let` loop over another function's `impl Iterator` (`Map`) proves a bound on a counter;
  the same with a bound one lower fails;
- a caller of a local `-> impl Fn(u32) -> u32 { |x| x + 1 }` proves `g(1) == 2`; `g(1) == 3` fails;
- a local `-> impl HasModel` returning `S`, passed to a generic `id<T: HasModel>` whose `ensures`
  calls a logic method on `result`: after the reveal the call is `id::<S>`; the caller's terms at
  the opaque type (`y.m()`, the result invariant of `mk`) are named at `S`, so the caller gets
  `S::m`'s value and `S`'s type invariant; a false claim fails, and a definer that breaks `S`'s
  invariant fails its own result-invariant goal;
- a trusted definer's `impl Iterator` and another crate's keep the original E0277, with no ICE;
- `.rev()` on a revealed `Map` gives E0277 `Map: DoubleEndedIteratorSpec` (no model);
- a revealed `Copy` hidden type moved into a `move` closure, and a revealed `&mut` resolved,
  translate and prove;
- upstream's `ui` suite: every test unchanged but `should_fail/impl_trait.rs`, which proves.

**A limitation met on the way:** a contract cannot be written on a function returning
`impl Trait` (`#[ensures(..)] fn mk() -> impl Tr` is E0562: the macro types `result` with the
return type in a closure parameter, `creusot-std-proc/src/creusot/specs.rs:146-155`). A fix would
type `result` by unification, as for closures (`FnSpecResultKind::Unified`).

**A pre-existing gap met on the way (not caused by this change):** the termination check
(`validate/terminates.rs`) runs on the unrevealed bodies, so `#[check(terminates)] fn c() { mk().go() }`
with `mk() -> impl Go { S }` and `S::go` calling `c` is accepted, with or without this change:
the graph has no edge from `c` to `S::go`. The logic form of the same cycle is refused by the
translation's cycle check once the names are revealed.

**Another pre-existing bug met on the way:** a `#[logic]` function returning `impl Trait`
(`#[logic] fn mk() -> impl Tr { S }`) is translated, at `d58c6ef13` with no patch, as
`constant mk: opaque = ()`, which Why3 rejects as ill-typed (the body has the hidden type, the
declaration the opaque one).
