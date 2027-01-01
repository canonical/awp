// N4d (impl review 1, m3; recorded): an untrusted constant that refers to a trusted static brings the static's type
// invariant in through the constant-invariant gap (A6 (i)): the constant gets `axiom const_DX_spec: inv … const_DX`
// and `const_DX = static_X`. At the pin the constant's own check is circular, so the false assertion is expected to
// PROVE (the existing assumption, not patch P16's); on the c11fix side build DX's own module must FAIL at its result
// type invariant.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;

pub struct Never(pub u32);
impl Invariant for Never {
    #[logic(open)]
    fn invariant(self) -> bool {
        pearlite! { false }
    }
}

#[trusted]
pub mod m {
    pub static X: super::Never = super::Never(0);
}

pub const DX: &Never = &m::X;

pub fn n4d() -> u32 {
    let x = DX;
    proof_assert!(false);
    x.0
}
