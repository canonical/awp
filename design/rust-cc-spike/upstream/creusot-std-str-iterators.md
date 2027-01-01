# Draft upstream PR (not filed): models of `Chars`, `Split<'_, char>` and `RSplitN<'_, char>`

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`. awp carries it as P15,
`patches/0015-creusot-std-str-iterators.patch` (`creusot-str-iterator-spec-3.md`; refreshed after
the implementation review, 2027-01-01).

## What it adds

**`creusot-std`** (one module, `std/str_iter.rs`, under `cfg(creusot)`):
- **Open logic, not trusted:** `split_char(h, c)`, `join_char(ps, c)`, `rsplitn_char(h, c, n)`.
- **Proved lemmas:** `split_join` (the pieces joined give `h`), `split_no_sep` (no piece holds `c`),
  `rsplitn_shape` (`min(n, k + 1)` pieces, joining back to `h`); and three helpers they use,
  `join_cons_head`, `join_cons_empty`, `join_concat`.
- **`View for Chars`** (the chars still to come) and `IteratorSpec for Chars`, in the style of
  `slice::Iter`.
- **`pending()`** on `Split<'a, P>` and `RSplitN<'a, P>` (the views of the pieces still to come), and
  `IteratorSpec` for `Split<'a, char>` and `RSplitN<'a, char>`. Their laws, and `split_join` and
  `rsplitn_shape`, carry `proof_assert!` hints in their bodies (extensional equalities, lengths,
  elements); no contract holds a hint.
- **Extern specs:** `str::chars` (`result@ == self@`), `str::split` and `str::rsplitn`
  (`result.pending() == pat.split_pieces(self@)`, `pat.rsplitn_pieces(self@, n@)`), each
  `#[check(ghost)]`, with an added bound `P: PatternSpec`, a sealed trait implemented for `char`
  only. Upstream may prefer a general pattern model; this is one choice.
- `feature(pattern)` in the `cfg_attr(creusot, feature(…))` list.

**`tests/`:**
- the module's golden `.coma` files (`tests/creusot-std/verif/creusot_std_rlib/std/str_iter/`);
- its 14 proof files (`tests/why3find.proofs/creusot-std.verif.creusot_std_rlib.std.str_iter.*.json`),
  written by `cargo test --test why3 -- --update --no-cache str_iter`, so that the suite's replay
  passes;
- `tests/should_fail/bug/603.stderr`: rustc's help text lists the `IteratorSpec` implementors, now
  "and 31 others" instead of "and 28 others".

## One point to keep

**`completed` must not include `resolve(self)`** (unlike `slice::Iter`'s): `RSplitN` changes its
count on the `None` it returns (`SplitNInternal::next_back` decrements `count` before calling
`SplitInternal::next_back`): `"a".rsplitn(5, '.')` yields `"a"` (count 5 to 4), then `None` with
count 4 to 3. The three `completed` say only that the future is empty before and after.

## Evidence

The proofs of the module, the positive and must-not-prove tests, and an exhaustive differential test
against std (every string of up to 5 chars over 1- to 4-byte chars, eight separators, `n` 0 to 8) are
in awp's spike record (`design/rust-cc-spike.md`, *P15, the `str` iterators*). See also
`creusot-extern-spec-bound-fn-value.md` (an added bound is not checked through `F::call_once`).
