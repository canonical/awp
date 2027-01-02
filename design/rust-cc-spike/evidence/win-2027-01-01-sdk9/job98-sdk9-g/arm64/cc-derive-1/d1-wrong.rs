// cc-derive case (1), level B, the WRONG-model crate (creusot-sdk-tree-review-1.md §4): as
// `cc-derive-1.rs`, but `Q`'s model maps `A(x)` and `B(x)` to the same value. Expected:
// `vc_eq_Q_T` fails (B2).
extern crate creusot_std;
use creusot_std::{logic::Int, macros::{ensures, logic}, model::DeepModel};

#[derive(PartialEq)]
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

    // WRONG on purpose: `A(x)` and `B(x)` get the same model, so `A(x) == B(x)` is false while
    // their models are equal; the derived `eq` cannot meet its inherited contract
    #[logic(open)]
    fn deep_model(self) -> Self::DeepModelTy {
        match self {
            Self::A(f0) => (0, (Some(f0.deep_model()), None)),
            Self::B(f0) => (0, (Some(f0.deep_model()), None)),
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
