// N10 (P8 fail-closed): T1's `first` called with an iterator that has no `IteratorSpec`: refused at
// the call. Since P15 (`creusot-str-iterator-spec-3.md` §5.4 U3) `str::Chars` has one, so the
// iterator is `core::char::ToUppercase` (`Item = char`, no model), taken as a parameter so that no
// unspecified call precedes the check; `first` is unchanged. The old body, `first(s.chars())`, is
// P15's T8 (`s-str-iter-t8a.rs`).
extern crate creusot_std;
use creusot_std::prelude::*;

pub fn first<I: IntoIterator<Item = char>>(it: I) -> Option<char> {
    for x in it {
        return Some(x);
    }
    None
}

pub fn n10(it: core::char::ToUppercase) -> Option<char> {
    first(it)
}
