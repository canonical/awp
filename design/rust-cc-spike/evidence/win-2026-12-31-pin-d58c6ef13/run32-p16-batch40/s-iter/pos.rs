// Stage 1 (P7, P8) positive tests of spec `creusot-opaque-iterator-spec-6.md` §9: T1 to T4 and U3.
// Every goal is expected to prove but one: `first`'s `into_iter requires` (`vc_first_I`). On a
// generic `I: IntoIterator`, `into_iter` has no specification at the pin, so its precondition is
// an opaque predicate (found by batch21, `run15-stage1/s-iter/pos.first.coma`); that is not P8's,
// and T1b states it as `first_req`'s `requires`, which its `Vec<u32>` caller discharges.
#![allow(unused_variables)]
extern crate creusot_std;
use creusot_std::{invariant::Invariant, prelude::*};

// T1 (P8): `first` of §1.4 proves (no panic); a caller passing a `Vec<u32>` passes P8's check
pub fn first<I: IntoIterator<Item = u32>>(it: I) -> Option<u32> {
    for x in it {
        return Some(x);
    }
    None
}

pub fn t1_caller(v: Vec<u32>) -> Option<u32> {
    first(v)
}

// T1b: T1 with the `into_iter` precondition stated; it proves, and so does its caller
#[requires(I::into_iter.precondition((it,)))]
pub fn first_req<I: IntoIterator<Item = u32>>(it: I) -> Option<u32> {
    for x in it {
        return Some(x);
    }
    None
}

pub fn t1b_caller(v: Vec<u32>) -> Option<u32> {
    first_req(v)
}

// T2 (P7): a `while let` loop over another function's `impl Iterator`
pub fn halves(v: &Vec<u32>) -> impl Iterator<Item = u32> + '_ {
    v.iter().map(|x| *x / 2)
}

#[ensures(result@ <= 10)]
pub fn t2(v: &Vec<u32>) -> usize {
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

// T3 (P7, the blast radius): a caller of a local `-> impl Fn`
pub fn adder() -> impl Fn(u32) -> u32 {
    |x| x + 1
}

#[ensures(result == 2u32)]
pub fn t3() -> u32 {
    let g = adder();
    g(1)
}

// T4 (P7, criterion S1.4): a contract with a logic call on `result`, instantiated at the opaque
// type, and the hidden type's invariant, both usable in the caller. The spec's literal form,
// `#[ensures(result.m() == 5)] fn mk() -> impl HasModel`, is E0562 at the pin (a contract on a
// function returning `impl Trait` cannot be written: `s-iter-t4-literal.rs`), so the contract is
// the generic `id`'s, instantiated at `mk`'s opaque type.
pub trait HasModel {
    #[logic]
    fn m(self) -> Int;
    #[logic]
    fn k(self) -> Int;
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
    #[logic(open)]
    fn k(self) -> Int {
        pearlite! { self.a@ }
    }
}

pub fn mk() -> impl HasModel {
    S { a: 1 }
}

#[ensures(result.m() == x.m() && result.k() == x.k())]
pub fn id<T: HasModel>(x: T) -> T {
    x
}

pub fn t4() {
    let y = id(mk());
    proof_assert!(y.m() == 5); // `id`'s ensures at the opaque type, and `S::m`
    proof_assert!(y.k() < 10); // `S`'s invariant only
}

// U3: a revealed `Copy` hidden type moved by `move`, and the resolve analysis on a revealed type
pub fn three() -> impl Copy {
    3u32
}

#[ensures(result == 0u32)]
pub fn u3_copy() -> u32 {
    let a = three();
    let c = move || a;
    let _b = a;
    let _d = c();
    0
}

pub fn reborrow(x: &mut u32) -> impl Sized + '_ {
    x
}

pub fn u3_resolve(x: &mut u32) {
    let r = reborrow(x);
    let _s = r;
}
