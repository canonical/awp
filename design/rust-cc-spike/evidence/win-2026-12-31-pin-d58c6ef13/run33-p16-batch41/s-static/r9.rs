// Patch P16 refusal R9 (`design/creusot-logging-spec-4.md` §6.3): non-zero exit, no .coma, error recorded.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
#[trusted]
pub mod m {
    fn g() -> u32 {
        3
    }
    pub static F: fn() -> u32 = g;
}
pub fn h() -> u32 {
    (m::F)()
}
