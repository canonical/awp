# Draft upstream issue (not filed; the person files it)

**Title:** ICE "Unsupported projection ConstantIndex" for a byte-string pattern

**Creusot:** `d58c6ef13` (master, 2026-12-18), `nightly-2026-12-06`, x86-64 Linux; with or
without awp's P5 (`0005-str-valtree-constant.patch`).

## Reproducer

```rust
extern crate creusot_std;

pub fn is_all_bytes(b: &[u8]) -> bool {
    matches!(b, b"ALL")
}
```

`cargo creusot --only coma` panics:

```
error: internal compiler error: Unsupported projection ConstantIndex { offset: 0, min_length: 3, from_end: false }
thread 'rustc' panicked at creusot/src/backend/projections.rs:249:36
```

## Analysis

A byte-string pattern against a slice is lowered by rustc to a length test and
`ConstantIndex` projections, one per byte. `backend/projections.rs` has no case for
`ConstantIndex` and reaches a `span_bug`. A clean "unsupported" error would be enough. Support
(a `Seq` index with a length guard) would let such patterns translate.
