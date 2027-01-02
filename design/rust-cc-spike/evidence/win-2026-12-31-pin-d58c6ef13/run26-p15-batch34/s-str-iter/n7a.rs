// N7 (F3): `.rev()` on `Chars`: E0277 `DoubleEndedIteratorSpec`.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn f(s: &str) -> Option<char> {
    s.chars().rev().next()
}
