// Patch P16 refusal R3 (`design/creusot-logging-spec-4.md` §6.3): non-zero exit, no .coma, error recorded.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
unsafe extern "C" {
    static environ: *const *const u8;
}
pub fn f() -> bool {
    unsafe { environ.is_null() }
}
