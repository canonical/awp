// S7(c): a non-generic derived PartialEq under an E1m, no DeepModel for it.
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::trusted]
pub mod hatched {
    #[derive(PartialEq)]
    pub struct S(pub u32);
}
