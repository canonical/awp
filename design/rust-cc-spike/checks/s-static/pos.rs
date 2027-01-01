// Patch P16 (`design/creusot-logging-spec-4.md` §6.1), the positive tests: each function proves.
// T2, T3 (claim B), T4 (a field), T5 (a byte array, today an ICE), T6 (a constant to a static),
// T7 (claim C: ghost, terminates), T9 (item-level trust, K1: a test of the tool's rule only),
// T10 (a constant to a field), T11 (a static pointing into a static), T14 (normalised static
// types, S2), N5c (the control of B with an interior-mutable static), T5c (impl review 1, m1: the control of
// T5: a trusted *constant* array knows its length through its invariant axiom, so its bounds goal proves).
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
use std::sync::OnceLock;

pub trait Tr {
    type A;
}
impl Tr for u8 {
    type A = u32;
}
pub const LEN: usize = 3;

#[trusted]
pub mod m {
    use std::sync::OnceLock;
    pub static N: u32 = 3;
    pub struct P {
        pub a: u32,
        pub b: u32,
    }
    pub static S: P = P { a: 1, b: 2 };
    pub static B: [u8; 3] = *b"abc";
    pub const CB: [u8; 3] = *b"abc";
    pub static R: &'static u32 = &S.b;
    pub static PROJ: <u8 as super::Tr>::A = 7;
    pub static BL: [u8; super::LEN] = [1, 2, 3];
    pub static L: OnceLock<u32> = OnceLock::new();
    pub fn init() {
        let _ = L.set(5);
    }
}

#[trusted]
pub static X9: u32 = 3;

// T2
pub fn t2() -> &'static u32 {
    &m::N
}

// T3
#[ensures(*result.0 == *result.1)]
pub fn t3() -> (&'static u32, &'static u32) {
    (&m::N, &m::N)
}

// T4
#[ensures(result)]
pub fn t4() -> bool {
    m::S.b == m::S.b
}

pub fn t4_borrow() -> &'static u32 {
    &m::S.b
}

// T5
pub fn t5() -> u8 {
    m::B[0]
}

// T5c (control): a P14-opaque trusted constant of the same array type
pub fn t5c() -> u8 {
    m::CB[0]
}

// T6
pub const D: &u32 = &m::N;
pub fn t6() -> u32 {
    *D
}

// T7
#[check(ghost)]
pub fn t7_ghost() -> u32 {
    m::N
}

#[check(terminates)]
pub fn t7_terminates() -> u32 {
    m::N
}

// T9
pub fn t9() -> u32 {
    X9
}

// T10
pub const E: &u32 = &m::S.b;
pub fn t10() -> u32 {
    *E
}

// T11
pub fn t11() -> u32 {
    **&m::R
}

// T14
pub fn t14_proj() -> &'static u32 {
    &m::PROJ
}

pub fn t14_len() -> u8 {
    m::BL[0]
}

// N5c
pub fn n5c() {
    let r1 = &m::L;
    m::init();
    let r2 = &m::L;
    proof_assert!(*r1 == *r2);
}

pub fn use_oncelock(_l: &OnceLock<u32>) {}
