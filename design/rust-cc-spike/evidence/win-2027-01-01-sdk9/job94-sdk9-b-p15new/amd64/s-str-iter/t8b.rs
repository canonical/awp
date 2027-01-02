// P15 positive tests (`creusot-str-iterator-spec-3.md` §5.1): L1-L10 (the open logic against std's
// examples), T1-T7, T8b, T9, and N4c (the control of N4, §5.2). Every goal is expected to prove.
#![allow(unused_variables, unused_assignments)]
extern crate creusot_std;
use creusot_std::prelude::*;

// T8b (P8 interplay, review 2 S3): T1b's `first`, with a `Chars` caller
#[requires(I::into_iter.precondition((it,)))]
pub fn first_req<I: IntoIterator<Item = char>>(it: I) -> Option<char> {
    for x in it {
        return Some(x);
    }
    None
}

pub fn t8b(s: &str) -> Option<char> {
    first_req(s.chars())
}

