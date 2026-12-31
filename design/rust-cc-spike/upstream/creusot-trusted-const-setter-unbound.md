# Draft upstream issue (not filed; the person files it)

**Title:** Invalid Coma (`ERROR_UNBOUND_f0`) for a `const` of a type defined in a `#[trusted]` module

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`, x86-64 Linux. It happens with no
awp patch.

## Reproducer

```rust
extern crate creusot_std;

#[creusot_std::macros::trusted]
pub mod m {
    pub struct UserId(u32);

    impl UserId {
        pub const ROOT: Self = Self(0);
    }
}

pub fn root() -> m::UserId {
    m::UserId::ROOT
}
```

`cargo creusot` writes `root.coma` with
`let set_ROOT (return) = bb0 [ bb0 = s0 [ s0 = [ &_ret <- { ERROR_UNBOUND_f0 = ... } ] ...`, and
`why3find prove` stops with `Fatal error: ... syntax error`.

Without `#[trusted]` on `m`, Creusot refuses cleanly:
"Cannot make `m::UserId::0` transparent in `m::UserId::ROOT` as it would call a less-visible item".

## Analysis

- The constant is used from `root`'s module, where `UserId` is an opaque type (its field is
  private, and the module is trusted).
- `expand_constant` (`backend/module_context/elaborator.rs:500-560`) builds a constant setter
  `set_ROOT` from the constant's MIR body, which constructs `Self(0)` with the field name.
- In the caller's module that field is unbound, so the printer writes `ERROR_UNBOUND_f0`
  (`why3/src/printer.rs:134`, "TODO Output error message").
- For an untrusted module, the transparency check refuses this earlier; under `#[trusted]` that
  check is skipped.

## A possible fix

Make the constant opaque (`val`, no setter) when it is a trusted item: add
`|| is_trusted_item(ctx.tcx, def_id)` to the `opaque` condition of `expand_constant`. A trusted
constant's value is then not known, as for any trusted item. That is sound, and it gives callers
nothing they could not prove before.

Tests:
- the reproducer translates, its `.coma` parses, and `root` proves with no contract;
- `#[ensures(result == m::UserId::ROOT)]` on `root` still proves (the same constant);
- a claim about the constant's field, through a trusted accessor with no contract, does not
  prove;
- the untrusted case keeps its transparency error.

Also, the printer's `ERROR_UNBOUND_` fallback could become a hard error, so a bad module fails at
translation, not in Why3's parser.
