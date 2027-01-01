// M3 (review 1), the logic case: a logic function returning `impl Trait` whose hidden type's
// impl calls back into a logic function through it. With the reveal, `l() = S::m(mk()) = l() + 1`.
// The termination graph is built on unrevealed bodies, so it sees no edge `l -> S::m`. Must fail:
// `boom` (`ensures(false)`) must not prove; either Creusot or Why3 refuses, or the goal fails.
extern crate creusot_std;
use creusot_std::prelude::*;

pub trait HasModel {
    #[logic]
    fn m(self) -> Int;
}

pub struct S;

#[logic]
pub fn mk() -> impl HasModel {
    S
}

#[logic]
pub fn l() -> Int {
    mk().m()
}

impl HasModel for S {
    #[logic(open)]
    fn m(self) -> Int {
        pearlite! { l() + 1 }
    }
}

#[ensures(false)]
pub fn boom() {
    proof_assert!(l() == l() + 1);
}
