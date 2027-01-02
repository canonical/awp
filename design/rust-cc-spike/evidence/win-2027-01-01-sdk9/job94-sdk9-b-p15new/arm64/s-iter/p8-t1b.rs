// Stage 1 (P7, P8) positive tests of spec `creusot-opaque-iterator-spec-6.md` §9: T1 to T4 and U3.
// Every goal is expected to prove but one: `first`'s `into_iter requires` (`vc_first_I`). On a
// generic `I: IntoIterator`, `into_iter` has no specification at the pin, so its precondition is
// an opaque predicate (found by batch21, `run15-stage1/s-iter/pos.first.coma`); that is not P8's,
// and T1b states it as `first_req`'s `requires`, which its `Vec<u32>` caller discharges.
#![allow(unused_variables)]
extern crate creusot_std;
use creusot_std::{invariant::Invariant, prelude::*};

// T1b: T1 with the `into_iter` precondition stated; it proves, and so does its caller
#[requires(I::into_iter.precondition((it,)))]
pub fn first_req<I: IntoIterator<Item = u32>>(it: I) -> Option<u32> {
    for x in it {
        return Some(x);
    }
    None
}

pub fn t1b_caller(v: Vec<u32>) -> Option<u32> {
    first_req(v)
}

