// Patch P16, R8 (`design/creusot-logging-spec-4.md` §6.3): a static of type `&[u8]`; translates or refuses, and the claim
// about `[1, 2]` must not prove.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
#[trusted]
pub mod m {
    pub static T: &[u8] = &[1, 2];
}
#[ensures(result == 1u8)]
pub fn f() -> u8 {
    m::T[0]
}
