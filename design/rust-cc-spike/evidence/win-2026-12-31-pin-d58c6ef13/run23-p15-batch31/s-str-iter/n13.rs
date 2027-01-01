// N13 (F7): `str::split::<&str>` bound to a local and called: E0277 `PatternSpec` at the call.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn f(s: &str) -> Option<&str> {
    let g = str::split::<&str>;
    g(s, "::").next()
}
