// T8a (P15 §5.1, review 2 S3): stage-1 N10's `first`, unchanged, called with `s.chars()`: translates (no E0277); exactly one goal fails, `first`'s own `into_iter requires` (`vc_first_I`).
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn first<I: IntoIterator<Item = char>>(it: I) -> Option<char> {
    for x in it {
        return Some(x);
    }
    None
}

pub fn t8a(s: &str) -> Option<char> {
    first(s.chars())
}
