// P4 positive test: a generic derived PartialEq under an E1m, no DeepModel (crashed before P4).
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::trusted]
pub mod hatched {
    #[derive(PartialEq)]
    pub struct P<T>(pub T);
}
