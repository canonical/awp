// N10 (P8 fail-closed): T1's `first` called with an iterator that has no `IteratorSpec`
// (`str::Chars`, as in sudo-rs's `tokens.rs`): refused at the call.
extern crate creusot_std;
use creusot_std::prelude::*;

pub fn first<I: IntoIterator<Item = char>>(it: I) -> Option<char> {
    for x in it {
        return Some(x);
    }
    None
}

pub fn n10(s: &str) -> Option<char> {
    first(s.chars())
}
