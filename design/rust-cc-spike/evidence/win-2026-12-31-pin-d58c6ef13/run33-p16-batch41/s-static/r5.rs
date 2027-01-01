// Patch P16 refusal R5 (`design/creusot-logging-spec-4.md` §6.3): non-zero exit, no .coma, error recorded.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
#[trusted]
pub mod m {
    pub static N: u32 = 3;
}
#[logic]
pub fn lf() -> u32 {
    m::N
}
