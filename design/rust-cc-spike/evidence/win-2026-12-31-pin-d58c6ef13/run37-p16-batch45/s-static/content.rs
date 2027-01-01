// Patch P16 (`design/creusot-logging-spec-4.md` §6.2): the content of an interior-mutable static is
// not determined by claim B. A test-local extern spec of `OnceLock::get` (terminates, no `ensures`:
// the test's own truthful, weak assumption; not in the patch).
// N5: through the static: must not prove, failing exactly at the two `get` calls' `self`
//     invariant and at the `proof_assert!` (three sub-goals).
// N5a: through one trusted accessor whose result invariant is assumed: must not prove, failing
//     only at the `proof_assert!`.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;
use std::sync::OnceLock;

extern_spec! {
    impl<T> std::sync::OnceLock<T> {
        #[check(terminates)]
        fn get(&self) -> Option<&T>;
    }
}

#[trusted]
pub mod m {
    use std::sync::OnceLock;
    pub static L: OnceLock<u32> = OnceLock::new();
    pub fn init() {
        let _ = L.set(5);
    }
    pub fn lock() -> &'static OnceLock<u32> {
        &L
    }
}

pub fn n5() {
    let a = m::L.get();
    m::init();
    let b = m::L.get();
    proof_assert!(a == b);
}

pub fn n5a() {
    let r: &OnceLock<u32> = m::lock();
    let a = r.get();
    m::init();
    let b = r.get();
    proof_assert!(a == b);
}
