# Draft upstream issue (not filed; the person files it): a proposal for discussion

**Title:** Proposal: elaborate `T: Iterator` to `T: IteratorSpec` in local generic functions,
checked at each call

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`, x86-64 Linux.

**This is a proposal for discussion, not a PR.** It is a regression for existing users: a generic
function over `I: Iterator` that calls no specified method translates today for any caller, and
with this change a caller passing an iterator with no `IteratorSpec` is refused.

## The problem

```rust
pub fn first<I: IntoIterator<Item = u32>>(it: I) -> Option<u32> {
    for x in it { return Some(x); }
    None
}
```

stops with `<I as IntoIterator>::IntoIter: IteratorSpec is not satisfied`: the environment holds
`I: IntoIterator`, and every specified method needs the `…Spec` instance. The user cannot add the
bound without changing the program (`IteratorSpec` is a `creusot-std` trait), which a verifier of
unchanged code (awp's case) may not do.

## The change (about 290 lines, carried by awp as P8, `0008-iterator-bound-elaboration.patch`)

1. **Which items:** local free functions and inherent methods, not logic or specification items;
   a trait method or a trait impl keeps today's error. Closures nested in such an item share it.
2. **Which clauses:** the item's own predicates whose bounded type is a type parameter (the
   synthetic parameter of an `impl Trait` argument included): `T: Iterator` gives
   `T: IteratorSpec`, `T: DoubleEndedIterator` gives `T: DoubleEndedIteratorSpec`, `τ: IntoIterator`
   gives `<τ as IntoIterator>::IntoIter: IteratorSpec`. They join the item's `param_env`.
3. **The call-site check:** at each `Call` of such an item, the elaborated predicates, instantiated
   with the call's substitution, are proved in the caller's environment, as
   `check_additional_predicates` does for extern specs.
4. **No other use:** a mention of such an item other than as a call's callee (passed as a value,
   reified to a `fn` pointer, a generic argument) is refused, since the `precondition` and
   `postcondition` of a function item would reach the body with no check.
5. `IteratorSpec` and `DoubleEndedIteratorSpec` get `#[intrinsic]` names in `creusot-std`.

**What is assumed:** each elaborated function is proved for type arguments that have the
elaborated instances; a caller Creusot never translates (trusted or out of scope) is not checked.
That is a stated hypothesis, and the patch can write the list of elaborated functions
(`CREUSOT_AWP_P8_LIST=<file>`).

**A condition of validity:** the check runs only for callers in the crate being verified. A caller
in another crate is translated without the check (the elaboration and the check apply to local
items), so the hypothesis holds only while the verified scope is one crate. Upstream would need
the check for foreign callees (the elaborated predicates exported with the item's metadata), or
the elaboration limited to non-`pub` items.

**What the hypothesis brings:** an abstract `IteratorSpec` instance *and* the trait-level
contracts of `next`, `size_hint`, `next_back` and `len` at `T`; not every iterator has such an
instance (the weakest one satisfying `next` forces `size_hint` to `(0, None)`), so soundness rests
on the call-site check.

## Tests (awp's `checks/s-iter-*.rs`)

- `first` translates and a caller passing a `Vec<u32>` passes the check; `first` proves but for
  `into_iter`'s precondition on a generic `I`, which has no specification; with that precondition
  stated as a `requires` (`first_req`) it proves, and so does the `Vec<u32>` caller;
- `first(s.chars())` is refused at the call (`Chars: IteratorSpec`), not in `first`;
- a trait impl `impl<I: Iterator> Tr for W<I>` calling `next` keeps the E0277;
- `v.into_iter().map(helper::<Vec<u32>>)`, with `helper` elaborated, is refused;
- upstream's `ui` suite is unchanged.
