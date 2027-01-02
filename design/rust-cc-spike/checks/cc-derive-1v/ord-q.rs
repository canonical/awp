// cc-derive case (1): a variant of cc-derive-1.rs, to locate job 95's ICE ("failed to normalize
// trait ref", validate/terminates.rs:927). Q only (PartialEq, PartialOrd), open model, no Qn, no caller.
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



