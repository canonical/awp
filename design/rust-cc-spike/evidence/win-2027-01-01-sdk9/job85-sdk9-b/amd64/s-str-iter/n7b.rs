// N7 (F3): `.rev()` on `Split<char>`: E0277 `DoubleEndedIteratorSpec`.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn f(s: &str) -> Option<&str> {
    s.split(':').rev().next()
}
