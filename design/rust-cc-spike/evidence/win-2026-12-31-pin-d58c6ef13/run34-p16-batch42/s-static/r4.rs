// Patch P16 refusal R4 (`design/creusot-logging-spec-4.md` §6.3): non-zero exit, no .coma, error recorded.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
thread_local! {
    static T: std::cell::Cell<u32> = const { std::cell::Cell::new(0) };
}
pub fn f() -> u32 {
    T.with(|c| c.get())
}
