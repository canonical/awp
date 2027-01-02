# Draft upstream issue and PR description (not filed; the person files it)

**Title:** "Unsupported constant expression" for a `&str` pattern (`matches!(s, "ALL")`)

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`, x86-64 Linux.

## Reproducer

```rust
extern crate creusot_std;

pub fn is_all(s: &str) -> bool {
    matches!(s, "ALL")
}
```

`cargo creusot --only coma` stops with `error: Unsupported constant expression: "ALL"`
(`creusot/src/backend/term.rs:639`). `s == "ALL"` translates.

## Analysis

A string pattern reaches `valtree_to_term` (`translation/constant.rs:237-270` at `d58c6ef13`; `:231` on master) as a branch
valtree of type `&str`. That function handles leaves, tuples and ADTs, and returns `None` for
the rest, so the caller reports the constant as unsupported. A string literal used as an
expression goes through `value_to_term` (`:59-65`) instead, which builds `Literal::String`.

## Proposed change

Add one arm to `valtree_to_term`: for `(ValTreeKind::Branch(_), Ref(_, inner, _))` with
`inner.is_str()`, take the bytes with `ty::Value::try_to_raw_bytes`, check them with
`str::from_utf8`, and build the same `Literal::String`. Anything else still returns `None`;
that remainder is not reachable from a pattern (a byte-string pattern is refused earlier, by the
`span_bug` on slice patterns in `backend/projections.rs:249`, a separate issue). The arm also
covers evaluated `&str` const items (`constant.rs:191-193`).

Tests:
- `matches!(s, "ALL")` translates, and its `.coma` uses the same string constant as
  `s == "ALL"`;
- `ensures(result)` on it fails;
- a multi-arm `match` with an or-pattern (`match s { "A" => 1, "B" | "C" | "D" => 2, _ => 0 }`,
  the shape of sudo-rs's `src/sudoers/ast.rs:703-706`) translates, and a false claim on it fails;

We carry this as awp's P5 (`0005-str-valtree-constant.patch`).
