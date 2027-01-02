// N15c (F7, review 2 ek.rs): `str::rsplitn::<&str>` passed the same way: refused, no `.coma`.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
#[requires(f.precondition((a, b, c)))]
#[ensures(f.postcondition_once((a, b, c), result))]
pub fn ap3<A, B, C, R, F: FnOnce(A, B, C) -> R>(f: F, a: A, b: B, c: C) -> R {
    f(a, b, c)
}
pub fn k<'a>(s: &'a str) -> Option<&'a str> {
    let _it = ap3(str::rsplitn::<&'static str>, s, 2usize, "::");
    None
}
