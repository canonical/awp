// N15a (F7): `str::split::<&str>` passed to a generic `F: FnOnce` and called there: refused, no `.coma` (the text is recorded, not matched).
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
pub fn ap<'a, F: FnOnce(&'a str, &'static str) -> std::str::Split<'a, &'static str>>(f: F, s: &'a str) -> bool {
    f(s, "::").any(|x| x.is_empty())
}
pub fn h(s: &str) -> bool {
    ap(str::split::<&'static str>, s)
}
