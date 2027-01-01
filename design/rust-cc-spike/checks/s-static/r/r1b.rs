// Patch P16 refusal R1 (`design/creusot-logging-spec-4.md` §6.3): non-zero exit, no .coma, error recorded.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
pub static N: u32 = 3;
pub fn f() -> u32 {
    3
}
