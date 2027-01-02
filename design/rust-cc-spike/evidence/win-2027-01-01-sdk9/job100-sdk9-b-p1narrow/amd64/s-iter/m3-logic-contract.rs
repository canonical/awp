// Review 2, n3: the logic cycle of `s-iter-m3-logic.rs`, with `l` opaque from outside and a
// contract (`#[logic(opaque)]`, `ensures(result == mk().m())`): the cycle now runs through `l`'s
// contract. Must fail: refused by Creusot, or `boom` (`ensures(false)`) does not prove.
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

#[logic(opaque)]
#[ensures(result == mk().m())]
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
