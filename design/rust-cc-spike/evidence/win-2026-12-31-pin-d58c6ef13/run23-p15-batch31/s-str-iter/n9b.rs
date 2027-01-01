// N9 (F4): `char_indices().next()`: E0277 `IteratorSpec`, as today.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn f(s: &str) -> Option<(usize, char)> {
    s.char_indices().next()
}
