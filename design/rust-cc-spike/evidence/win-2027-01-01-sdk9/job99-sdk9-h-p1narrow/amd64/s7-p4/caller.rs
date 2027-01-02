// P4 caller-side test: a hatched generic type with its generated DeepModel, compared from scope.
// Expected: `f` proves with no contract; `f_true` (`ensures(result)`) and `f_false` fail.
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
