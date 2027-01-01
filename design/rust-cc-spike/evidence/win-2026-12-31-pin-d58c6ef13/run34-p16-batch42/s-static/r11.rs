// Patch P16 refusal R11 (`design/creusot-logging-spec-4.md` §6.3; review 3, V1): a constant that refers to a static with
// interior mutability cannot be a pattern. Expected: refused by rustc ("constant `EW` cannot be used as pattern").
#![allow(unused_variables, dead_code)]
extern crate creusot_std;

#[creusot_std::macros::trusted]
pub mod m {
    #[derive(PartialEq, Eq)]
    pub struct W(pub core::cell::Cell<u32>);
    unsafe impl Sync for W {}
    pub static SW: W = W(core::cell::Cell::new(1));
    pub const EW: &W = &SW;
}

pub fn p1(r: &m::W) -> bool {
    match r {
        m::EW => true,
        _ => false,
    }
}
