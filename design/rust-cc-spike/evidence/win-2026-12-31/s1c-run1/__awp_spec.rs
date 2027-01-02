#[cfg(creusot)]
#[allow(unused_imports, non_snake_case)]
mod __awp_spec {
    use super::*;

    impl ::creusot_std::model::DeepModel for Span {
        type DeepModelTy = (<usize as ::creusot_std::model::DeepModel>::DeepModelTy, <usize as ::creusot_std::model::DeepModel>::DeepModelTy);

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            ::creusot_std::macros::pearlite! {
                match self {
                    Self { start: f0, end: f1 } => (f0.deep_model(), f1.deep_model()),
                }
            }
        }
    }

    impl ::creusot_std::model::DeepModel for Version {
        type DeepModelTy = <u32 as ::creusot_std::model::DeepModel>::DeepModelTy;

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            ::creusot_std::macros::pearlite! {
                match self {
                    Self(f0) => f0.deep_model(),
                }
            }
        }
    }

    impl ::creusot_std::model::DeepModel for Name {
        type DeepModelTy = <String as ::creusot_std::model::DeepModel>::DeepModelTy;

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            ::creusot_std::macros::pearlite! {
                match self {
                    Self(f0) => f0.deep_model(),
                }
            }
        }
    }

    impl<T: ::creusot_std::model::DeepModel> ::creusot_std::model::DeepModel for Q<T> {
        type DeepModelTy = (::creusot_std::logic::Int, (::core::option::Option<<T as ::creusot_std::model::DeepModel>::DeepModelTy>, ::core::option::Option<<T as ::creusot_std::model::DeepModel>::DeepModelTy>));

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            ::creusot_std::macros::pearlite! {
                match self {
                    Self::A(f0) => (0, (::core::option::Option::Some(f0.deep_model()), ::core::option::Option::None)),
                    Self::B(f0) => (1, (::core::option::Option::None, ::core::option::Option::Some(f0.deep_model()))),
                }
            }
        }
    }

    impl ::creusot_std::model::DeepModel for WithOs {
        type DeepModelTy = (<OsString as ::creusot_std::model::DeepModel>::DeepModelTy, <u32 as ::creusot_std::model::DeepModel>::DeepModelTy);

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            ::creusot_std::macros::pearlite! {
                match self {
                    Self { path: f0, n: f1 } => (f0.deep_model(), f1.deep_model()),
                }
            }
        }
    }

    impl ::creusot_std::model::DeepModel for Level {
        type DeepModelTy = <u8 as ::creusot_std::model::DeepModel>::DeepModelTy;

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            ::creusot_std::macros::pearlite! {
                match self {
                    Self(f0) => f0.deep_model(),
                }
            }
        }
    }

    impl ::creusot_std::model::DeepModel for Tagged {
        type DeepModelTy = (::creusot_std::logic::Int, (::core::option::Option<<Level as ::creusot_std::model::DeepModel>::DeepModelTy>, ::core::option::Option<<Level as ::creusot_std::model::DeepModel>::DeepModelTy>));

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            ::creusot_std::macros::pearlite! {
                match self {
                    Self::Low(f0) => (0, (::core::option::Option::Some(f0.deep_model()), ::core::option::Option::None)),
                    Self::High(f0) => (1, (::core::option::Option::None, ::core::option::Option::Some(f0.deep_model()))),
                }
            }
        }
    }

    impl ::creusot_std::model::DeepModel for Flag {
        type DeepModelTy = ::creusot_std::logic::Int;

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            ::creusot_std::macros::pearlite! {
                match self {
                    Self::Off => 0,
                    Self::On => 1,
                }
            }
        }
    }

    impl ::creusot_std::model::DeepModel for Maybe {
        type DeepModelTy = (::creusot_std::logic::Int, ::core::option::Option<<u32 as ::creusot_std::model::DeepModel>::DeepModelTy>);

        #[::creusot_std::macros::logic]
        fn deep_model(self) -> Self::DeepModelTy {
            ::creusot_std::macros::pearlite! {
                match self {
                    Self::Nothing => (0, ::core::option::Option::None),
                    Self::Just(f0) => (1, ::core::option::Option::Some(f0.deep_model())),
                }
            }
        }
    }
}
