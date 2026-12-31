# Draft upstream issue and PR description (not filed; the person files it)

**Title:** "match on char is currently unsupported"

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`, x86-64 Linux.

## Reproducer

```rust
extern crate creusot_std;

pub fn is_nl(c: char) -> bool {
    matches!(c, '\n')
}
```

`cargo creusot --only coma` stops with `error: match on char is currently unsupported`.
`c == '\n'` translates.

## Analysis

`make_switch` (`translation/function/terminator.rs:228-273`; `:286` on master) handles `Adt`,
`Bool`, `Uint` and `Int` discriminants, and refuses everything else. A `char` switch's targets
are its scalar values, as for an unsigned integer. The lowering of `Branches::Uint`
(`backend/program.rs:1024-1051`; `:1171` on master) builds typed integer literals. For a `char`
it must build the term a `char` literal expression gets, `Char.of_int <value>`
(`backend/term.rs:561-562`).

## Proposed change

- In `make_switch`, send `TyKind::Char` to `Branches::Uint`.
- In the `Branches::Uint` lowering, build `Char.of_int <value>` for each branch constant when
  the discriminant is a `char`.

About 20 lines. We carry this as awp's P6 (`0006-char-switch.patch`). The `program.rs` hunk
needs a rebase for master.

Tests:
- `matches!(c, '\n')` with `ensures(result == (c == '\n'))` proves, and so does a three-char
  or-pattern with its disjunction;
- `match c { 'a' => 1, _ => 0 }` with `ensures(c != 'a' ==> result == 0u8)` proves;
- a nested `Some('\n') / Some(_) / _` match translates;
- false claims fail;
- the `.coma` holds the same `Char.of_int 10` as `c == '\n'`, and non-ASCII chars (`'é'`,
  `'😀'`) behave the same;
- a range pattern `'a'..='z'` is unchanged.
