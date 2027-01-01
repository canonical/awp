// Patch P16 refusal R10, the byte-array half (impl review 1, m6; F8 for a foreign static) (`design/creusot-logging-spec-4.md` §6.3): non-zero exit, no .coma, error recorded.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
pub fn g() -> u8 {
    r10dep::m::B[0]
}
