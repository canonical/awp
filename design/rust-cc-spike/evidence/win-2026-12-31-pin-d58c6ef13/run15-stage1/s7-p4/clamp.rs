// P4's `requires`-keeping branch: a trusted `Ord` impl that overrides `clamp` (whose inherited
// contract has `requires(min.deep_model() <= max.deep_model())`) for a type with no DeepModel
// must still give the delayed bug ("Failed to normalize inherited contract").
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::trusted]
pub mod hatched {
    use std::cmp::Ordering;

    #[derive(PartialEq, Eq, PartialOrd)]
    pub struct S(pub u32);

    impl Ord for S {
        fn cmp(&self, other: &Self) -> Ordering {
            self.0.cmp(&other.0)
        }
        fn clamp(self, _min: Self, _max: Self) -> Self {
            self
        }
    }
}
