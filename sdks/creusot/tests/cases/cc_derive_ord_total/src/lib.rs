// Patch 0001 covers derived `PartialEq` only: a generic type deriving `PartialOrd` and `Ord` is
// refused with E0277 (`T: DeepModel`), as without the patch, and with no internal error.
extern crate creusot_std;
use creusot_std::{logic::Int, macros::{ensures, logic}, model::DeepModel};

#[derive(PartialEq, Eq, PartialOrd, Ord)]
pub enum Q<T> {
    A(T),
    B(T),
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



