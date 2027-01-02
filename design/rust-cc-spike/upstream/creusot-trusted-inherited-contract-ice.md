# Draft upstream issue (not filed; the person files it)

**Title:** ICE "Failed to normalize inherited contract" for a derived `PartialEq` inside a
`#[trusted]` module

**Creusot:** `d58c6ef13` (master, 2026-12-18; the code is the same at `7d781eca0`),
`nightly-2026-12-06`, x86-64 Linux.

## Reproducer

```rust
extern crate creusot_std;

#[creusot_std::macros::trusted]
pub mod hatched {
    #[derive(PartialEq)]
    pub struct S(pub u32);
}
```

`cargo creusot --only coma` ends with:

```
note: those delayed bugs will now be shown as internal compiler errors
error: internal compiler error: Failed to normalize inherited contract
 --> src/lib.rs:5:14
  |
5 |     #[derive(PartialEq)]
  |              ^^^^^^^^^
note: delayed at creusot/src/translation/specification.rs:521:18
```

The same happens with a generic type (`pub struct P<T>(pub T);`) and with `mod m;` in place of
the inline module. Giving `S` a `DeepModel` (beside it, under `#[cfg(creusot)]`) removes it.

## Analysis

- Since "Inherit trait method specs" (`cc7011e58`), `contract_of`
  (`translation/specification.rs:497-523`) gives the derived `eq`, which has no contract, the
  contract of `creusot-std`'s `PartialEq::eq`, which mentions `self.deep_model()`.
- With no `DeepModel` for `S`, `try_normalize` fails, and the code records a delayed bug,
  expecting that "an error will eventually be raised by `validate_traits`".
- Under `#[trusted]`, `validate_impls` skips the additional-predicate check
  (`validate/traits.rs:171`, `if !is_trusted_item(..)`), so no error follows and the delayed bug
  ends the session as an ICE.
- An untrusted `S` gets its E0277 (`S: DeepModel`) from `validate_impls` as expected.

## A possible fix

For an item under `#[trusted]` (`backend::is_trusted_item`), drop an `ensures`-only inherited
contract when it does not normalise, without the delayed bug. Its body is not verified, and an
empty contract gives callers nothing. An inherited contract with a `requires`, and every
untrusted item, keep the delayed bug (dropping a `requires` would let callers skip it). Not
covered: `#[trusted]` on an `impl` block, which `is_trusted_item` does not see
(`backend.rs:174-192`). This is the patch we
carry as awp's P4 (`0004-trusted-inherited-contract.patch`, made at `d58c6ef13`; it needs a rebase for master, where the code around it uses `Unnormalized::new`), with a positive test (the
reproducer, generic and not) and a negative test (an untrusted `S` still errors).
