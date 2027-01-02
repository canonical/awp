// N9's auxiliary crate `s-iter-dep`: a foreign definer of an `impl Iterator`.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;

pub fn evens(v: &[u32]) -> impl Iterator<Item = &u32> {
    v.iter().filter(|x| **x % 2 == 0)
}
