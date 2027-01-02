// m3 (review 1): rule 5's `ReifyFnPointer` form: an elaborated function cast to a `fn` pointer
// is refused.
extern crate creusot_std;
use creusot_std::prelude::*;

pub fn first<I: IntoIterator<Item = u32>>(it: I) -> Option<u32> {
    for x in it {
        return Some(x);
    }
    None
}

pub fn reify() -> fn(Vec<u32>) -> Option<u32> {
    first::<Vec<u32>>
}
