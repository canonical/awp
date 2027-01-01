// N4c, N4's control (`design/creusot-logging-spec-4.md` §6.2): a trusted *constant* of a type whose
// invariant is `false` gets the axiom `const_X_spec` (Creusot's, at the pin; spec §9.2), so the false
// `proof_assert!` proves. Expected: proves.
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
    pub const X: super::Never = super::Never(0);
}

pub fn n4c() -> u32 {
    let x = m::X;
    proof_assert!(false);
    x.0
}
