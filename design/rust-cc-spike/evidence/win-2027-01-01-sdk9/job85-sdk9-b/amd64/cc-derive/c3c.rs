// cc-derive case (3), third part (rust-cc.md §5.5 *How it is tested*; creusot-sdk-plan.md §5.2):
// P1's `T: DeepModel` is discharged at each call: `a == b` on a `Q<X>` whose `X` has no
// `DeepModel` still fails, at the call.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;

#[derive(PartialEq, DeepModel)]
pub enum Q<T> {
    A(T),
    B(T),
}

#[derive(PartialEq)]
pub struct X(pub u32);

pub fn cmp(a: &Q<X>, b: &Q<X>) -> bool {
    a == b
}
