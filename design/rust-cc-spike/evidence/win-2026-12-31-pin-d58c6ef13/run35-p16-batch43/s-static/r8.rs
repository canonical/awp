// Patch P16 refusal R8 (`design/creusot-logging-spec-4.md` §6.3): non-zero exit, no .coma, error recorded.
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
