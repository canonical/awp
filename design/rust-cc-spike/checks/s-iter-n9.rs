// N9 (P7, foreign definer): another crate's `impl Iterator` is not revealed: `.map(..)` gives the
// original error, not an ICE.
extern crate creusot_std;
use creusot_std::prelude::*;

pub fn n9(v: &[u32]) -> Option<u32> {
    s_iter_n9_dep::evens(v).map(|x| *x).next()
}
