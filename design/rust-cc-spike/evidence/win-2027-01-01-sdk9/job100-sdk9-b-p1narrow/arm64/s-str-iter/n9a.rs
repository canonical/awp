// N9 (F4): `split_whitespace().next()`: E0277 `IteratorSpec`, as today.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn f(s: &str) -> Option<&str> {
    s.split_whitespace().next()
}
