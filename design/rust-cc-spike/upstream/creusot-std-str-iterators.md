# Draft upstream PR (not filed): models of `Chars`, `Split<'_, char>` and `RSplitN<'_, char>`

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`. awp carries it as P15,
`patches/0015-creusot-std-str-iterators.patch` (`creusot-str-iterator-spec-3.md`).

## What it adds to `creusot-std` (one module, `std/str_iter.rs`, under `cfg(creusot)`)

- **Open logic, not trusted:** `split_char(h, c)`, `join_char(ps, c)`, `rsplitn_char(h, c, n)`, with
  the proved lemmas `split_join`, `split_no_sep` and `rsplitn_shape`.
- **`View for Chars`** (the chars still to come) and `IteratorSpec for Chars`, in the style of
  `slice::Iter`.
- **`pending()`** on `Split<'a, P>` and `RSplitN<'a, P>` (the views of the pieces still to come), and
  `IteratorSpec` for `Split<'a, char>` and `RSplitN<'a, char>`.
- **Extern specs:** `str::chars` (`result@ == self@`), `str::split` and `str::rsplitn`
  (`result.pending() == pat.split_pieces(self@)`, `pat.rsplitn_pieces(self@, n@)`), each
  `#[check(ghost)]`, with an added bound `P: PatternSpec`, a sealed trait implemented for `char`
  only. Upstream may prefer a general pattern model; this is one choice.
- `feature(pattern)` in the `cfg_attr(creusot, feature(…))` list.

## One point to keep

**`completed` must not include `resolve(self)`** (unlike `slice::Iter`'s): `RSplitN` changes its
count on the `None` it returns (`SplitNInternal::next_back` decrements `count` before calling
`SplitInternal::next_back`): `"a".rsplitn(5, '.')` yields `"a"` (count 5 to 4), then `None` with
count 4 to 3. The three `completed` say only that the future is empty before and after.

## Evidence

The proofs of the module, the positive and must-not-prove tests, and an exhaustive differential test
against std (every string of up to 5 chars over 1- to 4-byte chars, eight separators, `n` 0 to 8) are
in awp's spike record (`design/rust-cc-spike.md`, *P15*). See also
`creusot-extern-spec-bound-fn-value.md` (the added bound is not checked through `F::call_once`).
