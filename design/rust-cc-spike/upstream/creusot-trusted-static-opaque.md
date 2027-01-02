# Draft upstream issue and PR (not filed; the person files it)

**Title:** Reading a `static` stops translation ("Unsupported constant value"); a `&[u8; N]` static is an ICE

**Creusot:** `d58c6ef13` (master, 2026-12-18) and `master` `7d781eca0` (2026-12-29), `nightly-2026-12-06`. Both
behaviours happen with no awp patch (`translation/constant.rs`, `value_to_term`, is the same at both commits).

## Reproducers

```rust
extern crate creusot_std;
use creusot_std::prelude::*;

#[trusted]
pub mod m {
    pub static N: u32 = 3;
    pub static B: [u8; 3] = *b"abc";
}

pub fn f() -> u32 { m::N }     // error: Unsupported constant value: Scalar(alloc1) of type &'{erased} u32
pub fn g() -> u8 { m::B[0] }   // ICE: constant.rs:78: expected memory, got Static(DefId(… m::B))
```

- A reference to a `static` is a MIR constant `Const::Val(ConstValue::Scalar(Scalar::Ptr(p)), &T)` whose allocation is
  `GlobalAlloc::Static`. `value_to_term` has no arm for it and crashes with "Unsupported constant value" (fatal).
- A `&[u8; N]` static matches the byte-array arm and `get_bytes` calls `unwrap_memory` on a static allocation: an ICE.
- A real case: sudo-rs's logging macros read `static LOGGER: OnceLock<SudoLogger>` inline in every function that logs
  (`src/log/mod.rs:13`), so every such function stops translation, even with the logger's module `#[trusted]`.

## What we carry (awp patch P16, `patches/0016-trusted-static-opaque.patch`)

A shared reference to a whole **local `#[trusted]`** static translates as one uninterpreted constant of the static's
type (`constant static_<NAME> : t`): no definition, no setter, no contract and **no type-invariant axiom** (the
initialiser of a trusted static is never verified, so an axiom could not be backed by a check). It is P14's rule
("a trusted constant is opaque") applied to statics. Conditions, each else the clean error:
1. the operand type is `&T` (`static mut` and `extern` statics are raw pointers);
2. `DefKind::Static { mutability: Not, nested: false, .. }`; not `is_foreign_item`, not `is_thread_local_static`;
3. `def_id.is_local()`;
4. `is_trusted_item(def_id)`;
5. offset 0 (defensive: no program reaches another offset before MIR optimisation; its own error text) and the type
   equals `tcx.static_ptr_ty(def_id, typing_env)` (normalised, so `<u8 as Tr>::A` and `[u8; LEN]` statics are covered).

Any static pointer that is not taken gives the clean error, never `get_bytes` (the ICE is gone). `item_type` is not
changed, so an untrusted static item is still "unsupported definition kind".

**Why it is sound.** A static is one location for the whole run; a shared reference denotes one logic value for its
lifetime, so two reads of one static are one value, as one `&'static T` copied around already is. For an
interior-mutable type (`OnceLock`, a `Cell` wrapper, an atomic) that value is the object, not its content: every
sound model of such a type keeps the content mutable through `&self` out of the logic value (creusot-std's `PCell` and
atomics keep it in `Perm` tokens). Nothing about a trusted static's value can be proved (the spike's tests N1-N4,
N9-N17, must-not-prove).

**An exception that is rustc's, not Creusot's:** a constant used as a pattern is evaluated by rustc into the MIR
(`switchInt … [2: …]`); a constant that refers to an interior-mutable static cannot be a pattern (rustc refuses it).

## What it costs, and what it does not change

- **An array static's length is unknown.** The length `N` of a `[T; N]` is a conjunct of the array type's invariant
  (`creusot-std/src/std/array.rs:8-12`), and the static gets no invariant axiom, so `B[0]`'s bounds goal fails.
  Stating the length would be assuming one conjunct of the invariant: a separate decision.
- **A raw pointer** `&raw const S` is built by rustc from the reference (`&raw const (*const {alloc: &T})`), so it is
  the static's constant then an opaque pointer; its dereference stays refused.
- **A closure returned as `impl Fn` that reads a static** (sudo-rs's `match_user`) is `[@coma:extspec]`: its body,
  the static read and the unspecified `OnceLock::get` included, is its precondition; the enclosing function proves
  only that it builds the closure, and each verified call carries the obligation.
- **At `d58c6ef13`, an untrusted constant that refers to a trusted static** (`const DX: &Never = &m::X`) gets the
  axiom `const_DX_spec: inv … const_DX`, so the static's invariant comes in through the constant's circular check;
  `7d781eca0`'s fix closes it (the constant's own module then fails).

## Spike evidence

`design/rust-cc-spike/checks/s-static/` and `scripts/s-static.sh` (the tests and their expected outcomes); the
results in `evidence/win-2026-12-31-pin-d58c6ef13/run37-p16-batch45/s-static/summary.txt` (the last run: 69 as
expected, 12 recorded, 1 unexpected line explained as a leftover work directory) and `run32-p16-batch40/` (the
build, the unchanged suites, the sudo-rs run). Spec and reviews:
`design/creusot-logging-spec-4.md`, `-review-1..3.md` in the awp bench repo.

## Related, already fixed upstream (nothing to file)

The circular invariant check of a constant's own module (its result assumed equal to a constant whose invariant is an
axiom) is fixed by `7d781eca0` (#2503). The spike confirms the gap at `d58c6ef13` and the fix on a side build (C11).
