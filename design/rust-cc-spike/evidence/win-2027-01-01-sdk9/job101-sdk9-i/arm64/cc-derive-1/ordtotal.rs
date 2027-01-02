// cc-derive case (1), the derived `Ord` of a generic type (creusot-sdk-plan.md §7 step 3a): `Q<T>`
// derives `PartialEq`, `Eq`, `PartialOrd` and `Ord`, with the open model. With P1 narrowed to
// `PartialEq` (the person's decision of 2027-01-02), expected: refused as at the bare pin, E0277
// `T: DeepModel`, no ICE. (Never run with P1 as it was.)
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



