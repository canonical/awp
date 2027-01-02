// N7 (F3): `.rev()` on `RSplitN<char>`: refused (std has no `DoubleEndedIterator` for `RSplitN`, so rustc refuses it first).
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn f(s: &str) -> Option<&str> {
    s.rsplitn(2, '.').rev().next()
}
