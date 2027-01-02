// m3 (review 1): P8 paths not tested before, all expected to translate and prove but `first_wrong`:
// - `T: DoubleEndedIterator` elaborated (the supertrait search), with `.next_back()` and a caller;
// - rule 3: a specified call inside a closure of an elaborated function;
// - a must-not-prove inside an elaborated function (`first_wrong`'s false `ensures`).
extern crate creusot_std;
use creusot_std::prelude::*;

pub fn back<I: DoubleEndedIterator<Item = u32>>(mut it: I) -> Option<u32> {
    it.next_back()
}

pub fn back_caller(v: Vec<u32>) -> Option<u32> {
    back(v.into_iter())
}

pub fn in_closure<I: Iterator<Item = u32>>(it: I) -> Option<u32> {
    let mut it = it;
    let mut g = || it.next();
    g()
}

pub fn in_closure_caller(v: Vec<u32>) -> Option<u32> {
    in_closure(v.into_iter())
}

#[requires(I::into_iter.precondition((it,)))]
#[ensures(result != None)]
pub fn first_wrong<I: IntoIterator<Item = u32>>(it: I) -> Option<u32> {
    for x in it {
        return Some(x);
    }
    None
}
