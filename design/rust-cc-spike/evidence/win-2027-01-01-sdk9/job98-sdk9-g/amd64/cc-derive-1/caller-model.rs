// s7-p4-caller.rs with `f_model` and `f_model_neg` (creusot-sdk-tree-review-1.md m5): `f` has no
// contract, so it proves whether the inherited contract of the hatched derived `eq` was kept or
// dropped; `f_model` states it and proves only if it was kept (P1's normalisation, assumed under
// the E1m); `f_model_neg` states its negation and must fail. Expected failing: `vc_f_false`,
// `vc_f_model_neg`, `vc_f_true`.
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::trusted]
pub mod hatched {
    #[derive(PartialEq)]
    pub enum Q<T> {
        A(T),
        B(T),
    }

    #[cfg(creusot)]
    #[allow(unused_imports)]
    mod __awp_spec {
        use super::*;

        impl<T: ::creusot_std::model::DeepModel> ::creusot_std::model::DeepModel for Q<T> {
            type DeepModelTy = (::creusot_std::logic::Int, (::core::option::Option<<T as ::creusot_std::model::DeepModel>::DeepModelTy>, ::core::option::Option<<T as ::creusot_std::model::DeepModel>::DeepModelTy>));

            #[::creusot_std::macros::logic]
            fn deep_model(self) -> Self::DeepModelTy {
                match self {
                    Self::A(f0) => (0, (::core::option::Option::Some(f0.deep_model()), ::core::option::Option::None)),
                    Self::B(f0) => (1, (::core::option::Option::None, ::core::option::Option::Some(f0.deep_model()))),
                }
            }
        }
    }
}

pub fn f(a: &hatched::Q<u32>, b: &hatched::Q<u32>) -> bool {
    a == b
}

#[::creusot_std::macros::ensures(result)]
pub fn f_true(a: &hatched::Q<u32>, b: &hatched::Q<u32>) -> bool {
    a == b
}

#[::creusot_std::macros::ensures(false)]
pub fn f_false(a: &hatched::Q<u32>, b: &hatched::Q<u32>) -> bool {
    a == b
}

#[::creusot_std::macros::ensures(result == (::creusot_std::model::DeepModel::deep_model(a) == ::creusot_std::model::DeepModel::deep_model(b)))]
pub fn f_model(a: &hatched::Q<u32>, b: &hatched::Q<u32>) -> bool {
    a == b
}

#[::creusot_std::macros::ensures(result != (::creusot_std::model::DeepModel::deep_model(a) == ::creusot_std::model::DeepModel::deep_model(b)))]
pub fn f_model_neg(a: &hatched::Q<u32>, b: &hatched::Q<u32>) -> bool {
    a == b
}
