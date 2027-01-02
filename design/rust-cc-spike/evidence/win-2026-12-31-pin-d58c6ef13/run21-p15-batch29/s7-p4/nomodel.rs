// P4 caller-side test: a hatched type with no DeepModel compared from scope must give E0277.
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::trusted]
pub mod hatched {
    #[derive(PartialEq)]
    pub struct S(pub u32);
}

pub fn g(a: &hatched::S, b: &hatched::S) -> bool {
    a == b
}
