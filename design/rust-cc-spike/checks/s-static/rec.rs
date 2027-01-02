// Patch P16 (`design/creusot-logging-spec-4.md` §6.1 T12, T13; §6.2 N7, N14, N15, N16): outcomes
// recorded. No claim about a static's content or a `dyn Fn` static's result may prove:
// n7, n15 must not prove (N14 is `rec-n14.rs`); t12, t13 are recorded; n16 (a constant used as a pattern, F6's
// exception: the value is rustc's) is expected to prove, recorded.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;

#[trusted]
pub mod m {
    pub struct W(pub core::cell::UnsafeCell<u32>);
    unsafe impl Sync for W {}
    pub static SW: W = W(core::cell::UnsafeCell::new(0));
    pub static A: core::sync::atomic::AtomicBool = core::sync::atomic::AtomicBool::new(false);
    fn g() -> u32 {
        3
    }
    pub static DF: &(dyn Fn() -> u32 + Sync) = &g;
    #[derive(PartialEq, Eq)]
    pub struct P {
        pub a: u32,
        pub b: u32,
    }
    pub static S: P = P { a: 1, b: 2 };
}

// T12
pub fn t12() -> *mut u32 {
    m::SW.0.get()
}

// T13
pub fn t13() -> bool {
    m::A.load(core::sync::atomic::Ordering::SeqCst)
}

// N15 (twin of T13)
#[ensures(!result)]
pub fn n15() -> bool {
    m::A.load(core::sync::atomic::Ordering::SeqCst)
}

// N7
#[ensures(result == 3u32)]
pub fn n7() -> u32 {
    (m::DF)()
}

// N16: a constant used as a pattern, the field form and the whole-struct form (V4)
pub const E: &u32 = &m::S.b;
#[ensures(result == (*r == 2u32))]
pub fn n16_field(r: &u32) -> bool {
    match r {
        E => true,
        _ => false,
    }
}

pub const EP: &m::P = &m::S;
#[ensures(result == (r.a == 1u32 && r.b == 2u32))]
pub fn n16_struct(r: &m::P) -> bool {
    match r {
        EP => true,
        _ => false,
    }
}
