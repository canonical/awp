// Patch 0004 and 0001 at a caller: a `#[trusted]` module with a generic derived `PartialEq` and its
// model, compared from scope. `f` has no contract; `f_model` states the inherited contract
// (`result == (a.deep_model() == b.deep_model())`) and proves only if the contract was kept;
// `f_model_neg`, `f_true` and `f_false` must fail.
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
