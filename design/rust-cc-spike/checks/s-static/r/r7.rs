// Patch P16, R7 (`design/creusot-logging-spec-4.md` §6.3; recorded): `&raw const` on a trusted static. rustc builds the
// raw pointer from the reference (`&raw const (*const_ref)`), so it translates: patch P16's constant, then an opaque `ptr`.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
#[trusted]
pub mod m {
    pub static N: u32 = 3;
}
pub fn f() -> *const u32 {
    &raw const m::N
}
