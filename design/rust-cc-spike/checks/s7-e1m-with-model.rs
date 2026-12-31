// S7(c): the same with the generated DeepModel of S beside it (awp-rust-erase deep-model's shape).
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::trusted]
pub mod hatched {
    #[derive(PartialEq)]
    pub struct S(pub u32);

    #[cfg(creusot)]
    mod __awp_spec {
        use super::*;
        impl ::creusot_std::model::DeepModel for S {
            type DeepModelTy = <u32 as ::creusot_std::model::DeepModel>::DeepModelTy;

            #[::creusot_std::macros::logic]
            fn deep_model(self) -> Self::DeepModelTy {
                match self {
                    Self(f0) => f0.deep_model(),
                }
            }
        }
    }
}
