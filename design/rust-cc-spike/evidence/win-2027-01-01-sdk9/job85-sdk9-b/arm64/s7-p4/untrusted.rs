// P4 negative test: the same normalisation failure in an untrusted item still errors (a
// non-generic derived PartialEq with no DeepModel, not under `#[trusted]`).
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub mod open {
    #[derive(PartialEq)]
    pub struct S(pub u32);
}
