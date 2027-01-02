// C11 (`design/creusot-logging-spec-4.md` §7.1, §9.2): the constant-invariant gap at the pin, by proof. Not a test
// of patch P16. An untrusted constant whose value breaks its type's invariant (`self.0 > 0`, value `Pos(0)`):
// - at the pin (and with P1-P8, P14, P15, P16): the constant's own module (`M_X`, `const_X_def`) PROVES (the
//   circular check: its result is assumed equal to `const_X`, whose invariant is an axiom); `c11_user` PROVES
//   although its assertion is false; `c11_trusted_user` (a trusted constant) PROVES;
// - the twin, on a side build with upstream `7d781eca0`'s three-line change to `expand_constant`: the constant's own
//   module MUST NOT PROVE (failing at `X result type invariant`).
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;

pub struct Pos(pub u32);
impl Invariant for Pos {
    #[logic(open)]
    fn invariant(self) -> bool {
        pearlite! { self.0@ > 0 }
    }
}

pub const X: Pos = Pos(0);

pub fn c11_user() -> u32 {
    let x = X;
    proof_assert!(x.0@ > 0);
    x.0
}

#[trusted]
pub mod m {
    pub const TX: super::Pos = super::Pos(0);
}

pub fn c11_trusted_user() -> u32 {
    let x = m::TX;
    proof_assert!(x.0@ > 0);
    x.0
}
