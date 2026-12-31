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
- **The proposal:** synthesise, for a direct call through a `fn` pointer, the same call that
  the generic path makes: the arguments packed into a tuple, and a call to
  `FnOnce::call_once` (or `Fn::call`, since a `fn` pointer is `Fn`) on the pointer. This is
  the argument we used for `dyn Fn` (awp's P3): an opaque callee whose specification keeps
  its bodiless predicates, so nothing is assumed and no goal is dropped.

## Tests it would need

- by value: `requires(f.precondition((x,)))` makes `f(x)` prove, and an over-strong `ensures`
  or `ensures(false)` fails;
- with `&mut`: a contract quantified over the reborrow,
  `requires(forall<b: &mut u32> *b == *x ==> f.precondition((b,)))`, proves, and its
  `ensures(false)` twin fails;
- build-then-call: `let f: fn(u32) -> u32 = g; f(1)` fails without a contract (the
  pointer's predicates stay opaque even when built from a known `fn`);
- `unsafe fn` and `extern "C" fn` pointers are refused with a clean error;
- the shape of sudo-rs's `SettingKind`: an `enum` whose variants hold `fn` pointers, matched
  and called.
