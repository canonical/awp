// P3 (FnOnce) negative test: a call with no contract must not prove, nor an over-strong
// postcondition.
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub type Once = Box<dyn FnOnce(&mut u32)>;

pub fn apply(m: Once, x: &mut u32) {
    m(x)
}

#[::creusot_std::macros::ensures(*x == 7u32)]
pub fn apply_claims(m: Once, x: &mut u32) {
    m(x);
}
