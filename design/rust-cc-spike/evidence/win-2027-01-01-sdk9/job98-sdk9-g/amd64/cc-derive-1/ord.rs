// cc-derive case (1), the derived `PartialOrd` of a generic type (creusot-sdk-tree-review-1.md §4):
// `Q<T>` derives `PartialEq` and `PartialOrd`, with the open model. RECORDED, not an expectation of
// success: with P1 (the nine-file build and the P1-P6 build alike), translation stops with an ICE,
// "failed to normalize trait ref" (delayed at creusot/src/validate/terminates.rs:927), before any
// proof; the bare pin refuses the derive (E0277 `T: DeepModel`). Fail-closed: nothing proves.
extern crate creusot_std;
use creusot_std::{logic::Int, macros::{ensures, logic}, model::DeepModel};

#[derive(PartialEq, PartialOrd)]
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



