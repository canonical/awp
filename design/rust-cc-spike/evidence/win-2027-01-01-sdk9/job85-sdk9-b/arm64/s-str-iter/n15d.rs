// N15d (F7, review 2 eg.rs): `str::split::<P>` in a function generic over `P: Pattern`: refused, no `.coma`.
#![feature(pattern)]
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
use std::str::pattern::Pattern;
#[requires(f.precondition((a, b)))]
#[ensures(f.postcondition_once((a, b), result))]
pub fn ap2<A, B, R, F: FnOnce(A, B) -> R>(f: F, a: A, b: B) -> R {
    f(a, b)
}
pub fn g<'a, P: Pattern>(s: &'a str, p: P) -> std::str::Split<'a, P> {
    ap2(str::split::<P>, s, p)
}
pub fn g2<'a>(s: &'a str) -> std::str::Split<'a, &'static str> {
    g(s, "::")
}
