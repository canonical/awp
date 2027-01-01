// T4 in the spec's literal form (`creusot-opaque-iterator-spec-6.md` §9): a contract on a function
// returning `impl Trait`. Expected at the pin, with or without P7: E0562, since the contract is
// a closure whose `result` parameter has the return type (`creusot-std-proc`, `specs.rs`).
extern crate creusot_std;
use creusot_std::prelude::*;

pub trait HasModel {
    #[logic]
    fn m(self) -> Int;
}

pub struct S;

impl HasModel for S {
    #[logic(open)]
    fn m(self) -> Int {
        5
    }
}

#[ensures(result.m() == 5)]
pub fn mk() -> impl HasModel {
    S
}
