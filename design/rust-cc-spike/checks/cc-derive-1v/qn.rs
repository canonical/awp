// cc-derive case (1): a variant of cc-derive-1.rs, to locate job 95's ICE ("failed to normalize
// trait ref", validate/terminates.rs:927). Qn only (PartialEq, PartialOrd) and its caller.
extern crate creusot_std;
use creusot_std::{logic::Int, macros::{ensures, logic}, model::DeepModel};


// the non-generic twin: P1 adds nothing to its derived impls (no type parameter)
#[derive(PartialEq, PartialOrd)]
pub enum Qn {
    A(u32),
    B(u32),
}


impl DeepModel for Qn {
    type DeepModelTy = (Int, (Option<Int>, Option<Int>));

    #[logic(open)]
    fn deep_model(self) -> Self::DeepModelTy {
        match self {
            Self::A(f0) => (0, (Some(f0.deep_model()), None)),
            Self::B(f0) => (1, (None, Some(f0.deep_model()))),
        }
    }
}


#[ensures(result == (a.deep_model() == b.deep_model()))]
pub fn fn_(a: &Qn, b: &Qn) -> bool {
    a == b
}
