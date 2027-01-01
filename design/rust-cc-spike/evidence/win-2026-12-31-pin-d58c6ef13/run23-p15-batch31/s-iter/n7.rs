// N7 (P8, route 2): an elaborated function passed as a value (`map(helper::<_>)`) is refused.
extern crate creusot_std;
use creusot_std::prelude::*;

pub fn helper<I: IntoIterator<Item = u32>>(it: I) -> u32 {
    for x in it {
        return x;
    }
    0
}

pub fn n7(v: Vec<Vec<u32>>) -> Option<u32> {
    v.into_iter().map(helper::<Vec<u32>>).next()
}
