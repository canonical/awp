// cc-derive case (1) with a generic `#[derive(PartialEq, Eq)]` type (creusot-p1-narrowed-review-1.md
// m4): as `cc-derive-1.rs`, `Q<T>` also deriving `Eq`. P1's second disjunct, `lang_items().eq_trait()`,
// names `Eq` and is inert at the pin (m1). Expected: translates on the tree, with the same goals as
// `cc-derive-1.rs` (only `vc_f_true` fails); the bare pin refuses it at `PartialEq` (E0277).
extern crate creusot_std;
use creusot_std::{logic::Int, macros::{ensures, logic}, model::DeepModel};

#[derive(PartialEq, Eq)]
pub enum Q<T> {
    A(T),
    B(T),
}

// the non-generic twin: P1 adds nothing to its derived impls (no type parameter)
#[derive(PartialEq, PartialOrd)]
pub enum Qn {
    A(u32),
    B(u32),
}

impl<T: DeepModel> DeepModel for Q<T> {
    type DeepModelTy = (Int, (Option<T::DeepModelTy>, Option<T::DeepModelTy>));

    #[logic(open)]
    fn deep_model(self) -> Self::DeepModelTy {
        match self {
            Self::A(f0) => (0, (Some(f0.deep_model()), None)),
            Self::B(f0) => (1, (None, Some(f0.deep_model()))),
        }
    }
}

impl DeepModel for Qn {
    type DeepModelTy = (Int, (Option<Int>, Option<Int>));

    #[logic(open)]
    fn deep_model(self) -> Self::DeepModelTy {
        match self {
            Self::A(f0) => (0, (Some(f0.deep_model()), None)),
            Self::B(f0) => (1, (None, Some(f0.deep_model()))),
        }
    }
}

// B3: an in-scope caller gets the derived `eq`'s inherited contract (at the call, `Q<u32>:
// DeepModel`, whence `u32: DeepModel` through the model impl's bound)
#[ensures(result == (a.deep_model() == b.deep_model()))]
pub fn f(a: &Q<u32>, b: &Q<u32>) -> bool {
    a == b
}

// and the contract is not vacuous: this must fail
#[ensures(result)]
pub fn f_true(a: &Q<u32>, b: &Q<u32>) -> bool {
    a == b
}

#[ensures(result == (a.deep_model() == b.deep_model()))]
pub fn fn_(a: &Qn, b: &Qn) -> bool {
    a == b
}
