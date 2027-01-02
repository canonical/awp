# Draft upstream issue (not filed; the person files it)

**Title:** Support calls through `fn` pointers ("unsupported function call type")

**Creusot:** `d58c6ef13` (master, 2026-12-18; `7d781eca0` alike), `nightly-2026-12-06`, x86-64
Linux.

## Reproducer

```rust
extern crate creusot_std;

pub fn call(f: fn(u32) -> u32, x: u32) -> u32 {
    f(x)
}
```

`cargo creusot --only coma` stops with `error: unsupported function call type`. sudo-rs meets it in
`<SettingsModifier as Parse>::parse` (`src/sudoers/ast.rs:751-877`, calls at `:793`, `:842`,
`:855`, `:859`): its `defaults::SettingKind` holds `fn` pointers (`checker`) that the parser
calls.

## Analysis

- **Where it is refused:** the call is a `TerminatorKind::Call` whose callee operand has a
  `FnPtr` type, not a `FnDef`. Creusot refuses it in two places:
  `translation/function/terminator.rs:56-59`, and the call resolution in `analysis.rs:750`.
- **What exists already:** a `fn` pointer passed through a generic `F: Fn(..)` is translated:
  the call resolves as `BuiltinFn`, and `precondition_term`/`postcondition_term` have no case
  for it (their `_ => None` arms, `backend/module_context/elaborator.rs:1158`, `:1063`). So its
  `precondition` and `postcondition` are opaque, and the call proves only under a contract that
  states them.
- **A second refusal, the cast:** building a pointer from a known function
  (`T::accept_1st as fn(char) -> bool`, a `PointerCoercion(ReifyFnPointer)`) is refused too:
  "Unsupported pointer cast" (sudo-rs `src/sudoers/basic_parser.rs:252`).
- **The proposal, in three parts:**
  1. **direct calls through a pointer:** synthesise the same call the generic path makes: the
     arguments packed into a tuple, and `Fn::call`/`FnOnce::call_once` on the pointer. This is
     the argument used for `dyn Fn` (awp's P3): an opaque callee whose specification keeps its
     bodiless predicates, so nothing is assumed and no goal is dropped;
  2. **the `ReifyFnPointer` cast:** translate it as an uninterpreted function from the function
     item to a value of the pointer type;
  3. **a linking axiom** for a pointer built from a known function: its `precondition` and
     `postcondition` equal that function's, so a call through it proves under the function's
     own contract.

## Tests it would need

- by value: `requires(f.precondition((x,)))` makes `f(x)` prove, and an over-strong `ensures`
  or `ensures(false)` fails;
- with `&mut`: a contract quantified over the reborrow,
  `requires(forall<b: &mut u32> *b == *x ==> f.precondition((b,)))`, proves, and its
  `ensures(false)` twin fails;
- build-then-call (parts 2 and 3): `let f: fn(u32) -> u32 = g; f(1)` proves under `g`'s own
  contract, and a false claim about the result fails;
- `unsafe fn` and `extern "C" fn` pointers are refused with a clean error;
- the shape of sudo-rs's `SettingKind`: an `enum` whose variants hold `fn` pointers, matched
  and called; and of its `Token` parser, `T::accept` passed as a `fn` pointer to a nested
  helper.
