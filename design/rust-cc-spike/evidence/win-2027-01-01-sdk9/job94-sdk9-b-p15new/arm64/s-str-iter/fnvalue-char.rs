// F7 positive (review 2 eg3.rs): `str::split::<char>` as a value translates with its contract.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
#[requires(f.precondition((a, b)))]
#[ensures(f.postcondition_once((a, b), result))]
pub fn ap2<A, B, R, F: FnOnce(A, B) -> R>(f: F, a: A, b: B) -> R {
    f(a, b)
}
pub fn g4<'a>(s: &'a str) -> Option<&'a str> {
    let mut it = ap2(str::split::<char>, s, ':');
    it.next()
}
