//! Fixture crate of the rust-cc spike (design/rust-cc.md §11.1, S1(b), S1(c)).
//! Each item names the check it serves. The agreement twins of S1(c) and
//! the `#![feature(core_intrinsics)]` line are added by the spike on the
//! pinned nightly (scripts/s1.sh twins), not here: this file builds on stable.

use std::ffi::OsString;

// S1(b): a derived PartialEq on a struct of package types.
#[derive(Clone, PartialEq)]
pub struct Span {
    pub start: usize,
    pub end: usize,
}

// S1(b): a written PartialOrd.
pub struct Version(pub u32);

impl PartialEq for Version {
    fn eq(&self, other: &Self) -> bool {
        self.0 == other.0
    }
}

impl PartialOrd for Version {
    fn partial_cmp(&self, other: &Self) -> Option<std::cmp::Ordering> {
        self.0.partial_cmp(&other.0)
    }
}

// S1(b), 7N2: a written PartialEq<str>; its DeepModel is Seq<char>.
pub struct Name(pub String);

impl PartialEq<str> for Name {
    fn eq(&self, other: &str) -> bool {
        self.0 == other
    }
}

// S1(b): a local impl Iterator, expected `rust-context:bounded-impl`.
pub struct Countdown(pub u8);

impl Iterator for Countdown {
    type Item = u8;
    fn next(&mut self) -> Option<u8> {
        if self.0 == 0 {
            None
        } else {
            self.0 -= 1;
            Some(self.0)
        }
    }
}

// S1(c), 7B1: a bounded generic derive (the shape of `Qualified<T>`).
#[derive(PartialEq)]
pub enum Q<T> {
    A(T),
    B(T),
}

// S1(c): a struct with an OsString field (the shape of `Args`; P2).
#[derive(PartialEq)]
pub struct WithOs {
    pub path: OsString,
    pub n: u32,
}

// S1(c): derived PartialEq/PartialOrd struct and enum over package types.
#[derive(Clone, Copy, PartialEq, PartialOrd)]
pub struct Level(pub u8);

#[derive(PartialEq, PartialOrd)]
pub enum Tagged {
    Low(Level),
    High(Level),
}

// S1(c), 9B1: a fieldless enum (derived last arm `_ => true`).
#[derive(Clone, Copy, PartialEq, PartialOrd)]
pub enum Flag {
    Off,
    On,
}

// S1(c), 9B1: an enum with one fieldless variant.
#[derive(PartialEq)]
pub enum Maybe {
    Nothing,
    Just(u32),
}

// S1(c), 9N1: a projection field, refused by P1 (fails closed).
pub trait HasA {
    type A;
}

#[derive(PartialEq)]
pub struct Proj<T: HasA>
where
    T::A: PartialEq,
{
    pub a: T::A,
}

// S2-S7 targets: small functions the E1-E5 forms are written on.
pub fn clamp(x: u32, lo: u32, hi: u32) -> u32 {
    if x < lo {
        lo
    } else if x > hi {
        hi
    } else {
        x
    }
}

pub fn sum_to(n: u32) -> u64 {
    let mut i = 0u32;
    let mut s = 0u64;
    while i < n {
        i += 1;
        s += i as u64;
    }
    s
}

pub fn count_zeros(v: &[u8]) -> usize {
    let mut c = 0;
    for b in v {
        if *b == 0 {
            c += 1;
        }
    }
    c
}
