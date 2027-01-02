// cc-derive case (1), the derived `PartialOrd` of a generic type (creusot-sdk-tree-review-1.md §4):
// `Q<T>` derives `PartialEq` and `PartialOrd`, with the open model. Kept as the evidence of the
// person's decision of 2027-01-02 ("Narrow P1 to PartialEq"): with P1 as it was (`d17b403ea7e4`,
// bounds for `PartialOrd`/`Ord` too), translation stopped with an ICE, "failed to normalize trait
// ref" (delayed at creusot/src/validate/terminates.rs:927), fail-closed (jobs 97-98). With P1
// narrowed, expected: refused as at the bare pin, E0277 `T: DeepModel`, no ICE.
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



