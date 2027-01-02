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

## The fix (carried by awp as P14, `0014-trusted-const-opaque.patch`, the person's decision of 2026-12-31)

Make the constant opaque (`val`, no setter) when it is a trusted item: in `expand_constant`, the
`opaque` condition gains `|| is_trusted_item(ctx.tcx, def_id)`, on the item after trait resolution.
A trusted constant's value is then not known, as for any trusted item. That is sound, and it gives
callers nothing they could not prove before: it only stops revealing what `#[trusted]` hides.

```diff
         let opaque = is_self
             || pre_sig.contract.has_user_contract()
             || pre_sig.contract.const_param()
-            || matches!(trait_resol, TraitResolved::UnknownFound);
+            || matches!(trait_resol, TraitResolved::UnknownFound)
+            || crate::backend::is_trusted_item(ctx.tcx, def_id);
```

Tests (awp's `checks/s-const-p14.rs`, `scripts/s-const.sh`):
- the reproducer translates, its `.coma` has no `ERROR_UNBOUND`, Why3 parses it, and `root`
  proves with no contract;
- a claim about a trusted constant's value (`ensures(result == 0u32)` on `m::ZERO_U32`, and on the
  public field of a trusted `const ZERO: Pub = Pub(0)`) does not prove: the value is opaque;
- a non-trusted constant keeps its setter (`bug/2053.rs`'s `W`) or its logical definition
  (`const ONE: u32 = 1`), and a claim on it proves;
- the untrusted reproducer keeps its transparency error;
- upstream's `ui` suite is unchanged.

All as stated on the pin (awp spike, `run15-stage1/s-const/`); without the fix the same crate
gives `ERROR_UNBOUND` and a Why3 syntax error. In sudo-rs the fix lets Why3 parse every module.

Also, the printer's `ERROR_UNBOUND_` fallback (`why3/src/printer.rs:134`) could become a hard
error, so a bad module fails at translation, not in Why3's parser.
