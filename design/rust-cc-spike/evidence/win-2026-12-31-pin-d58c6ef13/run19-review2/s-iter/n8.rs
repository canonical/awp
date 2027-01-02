// N8 (P7, trusted definer): a trusted function's `impl Iterator` is not revealed: `.next()` in the
// caller gives the original E0277, not a crash.
extern crate creusot_std;
use creusot_std::prelude::*;

#[trusted]
pub fn tr(v: &Vec<u32>) -> impl Iterator<Item = u32> + '_ {
    v.iter().map(|x| *x)
}

pub fn n8(v: &Vec<u32>) -> Option<u32> {
    tr(v).next()
}
