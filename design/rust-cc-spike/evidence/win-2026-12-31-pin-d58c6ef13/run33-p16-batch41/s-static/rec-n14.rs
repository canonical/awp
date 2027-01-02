// Patch P16 N14 (`design/creusot-logging-spec-4.md` §6.2, twin of T12), outcome recorded: a claim about the content of
// a trusted static `UnsafeCell` wrapper. Reading the content needs a raw-pointer dereference, which Creusot refuses
// ("Dereference of a raw pointer is forbidden"), so the claim cannot be stated, let alone proved.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;

#[trusted]
pub mod m {
    pub struct W(pub core::cell::UnsafeCell<u32>);
    unsafe impl Sync for W {}
    pub static SW: W = W(core::cell::UnsafeCell::new(0));
}

#[ensures(result == 0u32)]
pub fn n14() -> u32 {
    unsafe { *m::SW.0.get() }
}
