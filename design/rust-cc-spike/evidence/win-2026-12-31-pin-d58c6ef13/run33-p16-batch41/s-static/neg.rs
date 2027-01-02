// Patch P16 (`design/creusot-logging-spec-4.md` §6.2, with K4's N4b), the must-not-prove tests:
// each function fails exactly the sub-goals named in `scripts/s-static.sh`.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;

pub trait Tr {
    type A;
}
impl Tr for u8 {
    type A = u32;
}
pub const LEN: usize = 3;

pub struct Never(pub u32);
impl Invariant for Never {
    #[logic(open)]
    fn invariant(self) -> bool {
        pearlite! { false }
    }
}

#[trusted]
pub mod m {
    pub static N: u32 = 3;
    pub static M: u32 = 3;
    pub struct P {
        pub a: u32,
        pub b: u32,
    }
    pub static S: P = P { a: 1, b: 2 };
    pub static B: [u8; 3] = *b"abc";
    pub static R: &'static u32 = &S.b;
    pub static X: super::Never = super::Never(0);
    pub static PROJ: <u8 as super::Tr>::A = 7;
    pub static BL: [u8; super::LEN] = [1, 2, 3];
}

#[trusted]
pub mod a {
    pub static N: u32 = 3;
}
#[trusted]
pub mod b {
    pub static N: u32 = 3;
}

#[trusted]
pub static X9: u32 = 3;

// N1 (twin of T2, T3)
#[ensures(result == 3u32)]
pub fn n1() -> u32 {
    m::N
}

// N2 (twin of T4)
#[ensures(result == 2u32)]
pub fn n2() -> u32 {
    m::S.b
}

// N3 (twin of T5)
#[ensures(result == 97u8)]
pub fn n3() -> u8 {
    m::B[0]
}

// N4 (no invariant axiom)
pub fn n4() -> u32 {
    let x = &m::X;
    proof_assert!(false);
    x.0
}

// N4b (K4, twin of T2): the accessor's result invariant is a goal
pub fn n4b() -> &'static Never {
    &m::X
}

// N9 (twin of T9)
#[ensures(result == 3u32)]
pub fn n9() -> u32 {
    X9
}

// N10 (twin of T10)
pub const E: &u32 = &m::S.b;
#[ensures(result == 2u32)]
pub fn n10() -> u32 {
    *E
}

// N11 (twin of T11)
#[ensures(result == 2u32)]
pub fn n11() -> u32 {
    **&m::R
}

// N12 (two statics)
#[ensures(*result.0 == *result.1)]
pub fn n12() -> (&'static u32, &'static u32) {
    (&m::N, &m::M)
}

// N13 (two statics of one name)
#[ensures(*result.0 == *result.1)]
pub fn n13() -> (&'static u32, &'static u32) {
    (&a::N, &b::N)
}

// N17 (twin of T14)
#[ensures(*result == 7u32)]
pub fn n17_proj() -> &'static u32 {
    &m::PROJ
}

#[ensures(result == 1u8)]
pub fn n17_len() -> u8 {
    m::BL[0]
}
