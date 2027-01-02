// N15b (F7, review 2 ej.rs): the same, with a caller whose contract uses the precondition only: refused, no `.coma`.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
#[requires(f.precondition((a, b)))]
pub fn ap2<A, B, R, F: FnOnce(A, B) -> R>(f: F, a: A, b: B) -> R {
    f(a, b)
}
pub fn j<'a>(s: &'a str) -> std::str::Split<'a, &'static str> {
    ap2(str::split::<&'static str>, s, "::")
}
