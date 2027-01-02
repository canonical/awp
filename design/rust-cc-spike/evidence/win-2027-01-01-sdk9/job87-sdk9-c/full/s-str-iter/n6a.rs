// N6 (F1): `split` with a closure pattern: E0277 `PatternSpec`.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn f(s: &str) -> Option<&str> {
    s.split(|c: char| c == ':').next()
}
