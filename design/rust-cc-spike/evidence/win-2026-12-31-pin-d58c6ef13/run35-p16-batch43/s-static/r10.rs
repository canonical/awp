// Patch P16 refusal R10 (`design/creusot-logging-spec-4.md` §6.3): non-zero exit, no .coma, error recorded.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
pub fn f() -> u32 {
    r10dep::m::N
}
pub fn g() -> u8 {
    r10dep::m::B[0]
}
