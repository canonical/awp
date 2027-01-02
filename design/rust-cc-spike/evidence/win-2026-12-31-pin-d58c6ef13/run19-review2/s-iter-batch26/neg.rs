// Stage 1 (P7) must-not-prove tests of spec §9: N2, N11 and N14, and (review 1, m5) a definer that
// breaks its hidden type's invariant. Expected to fail: exactly `n2`'s ensures, `n11`'s ensures,
// `n14`'s assertion and `mk_bad`'s result type invariant; every other goal proves.
#![allow(unused_variables)]
extern crate creusot_std;
use creusot_std::{invariant::Invariant, prelude::*};

pub fn halves(v: &Vec<u32>) -> impl Iterator<Item = u32> + '_ {
    v.iter().map(|x| *x / 2)
}

// N2: T2 with `result <= 9`
#[ensures(result@ <= 9)]
pub fn n2(v: &Vec<u32>) -> usize {
    let mut it = halves(v);
    let mut n = 0usize;
    #[invariant(n@ <= 10)]
    while let Some(_) = it.next() {
        if n < 10 {
            n += 1
        }
    }
    n
}

pub fn adder() -> impl Fn(u32) -> u32 {
    |x| x + 1
}

// N11: T3's caller claiming `g(1) == 3`
#[ensures(result == 3u32)]
pub fn n11() -> u32 {
    let g = adder();
    g(1)
}

pub trait HasModel {
    #[logic]
    fn m(self) -> Int;
}

pub struct S {
    pub a: u32,
}

impl Invariant for S {
    #[logic(open)]
    fn invariant(self) -> bool {
        pearlite! { self.a@ < 10 }
    }
}

impl HasModel for S {
    #[logic(open)]
    fn m(self) -> Int {
        5
    }
}

pub fn mk() -> impl HasModel {
    S { a: 1 }
}

#[ensures(result.m() == x.m())]
pub fn id<T: HasModel>(x: T) -> T {
    x
}

// N14: T4's caller claims `m() == 6` (T4's form, see `s-iter-pos.rs`)
pub fn n14() {
    let y = id(mk());
    proof_assert!(y.m() == 6);
}

// m5 (review 1): the definer must prove its hidden type's invariant, which its callers assume
pub struct Sb {
    pub a: u32,
}

impl Invariant for Sb {
    #[logic(open)]
    fn invariant(self) -> bool {
        pearlite! { self.a@ < 10 }
    }
}

impl HasModel for Sb {
    #[logic(open)]
    fn m(self) -> Int {
        5
    }
}

pub fn mk_bad() -> impl HasModel {
    Sb { a: 100 }
}
