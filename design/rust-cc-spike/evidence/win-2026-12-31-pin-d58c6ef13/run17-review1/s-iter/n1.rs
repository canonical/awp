// N1 (P9 dropped): `.rev()` on a revealed `Map`: the original E0277 (no
// `DoubleEndedIteratorSpec` for `Map`), the shape of sites 1 and 2.
extern crate creusot_std;
use creusot_std::prelude::*;

pub fn halves(v: &Vec<u32>) -> impl DoubleEndedIterator<Item = u32> + '_ {
    v.iter().map(|x| *x / 2)
}

pub fn n1(v: &Vec<u32>) -> Option<u32> {
    halves(v).rev().next()
}
