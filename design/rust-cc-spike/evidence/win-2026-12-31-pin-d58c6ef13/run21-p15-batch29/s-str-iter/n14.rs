// N14 (F7): the same, then the unspecified `any`: E0277 `PatternSpec` at the call.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn f(s: &str) -> bool {
    let g = str::split::<&str>;
    g(s, "::").any(|x| x.is_empty())
}
