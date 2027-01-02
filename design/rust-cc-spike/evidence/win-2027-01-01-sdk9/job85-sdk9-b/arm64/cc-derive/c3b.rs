// cc-derive case (3), second part (rust-cc.md §5.5 *How it is tested*; creusot-sdk-plan.md §5.2):
// P1 is narrow. A hand-written `impl<T: PartialEq> PartialEq for Q<T>` (no
// `#[automatically_derived]`) gets no `T: DeepModel` from P1, so it still fails as at the bare pin.
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;

#[derive(DeepModel)]
pub enum Q<T> {
    A(T),
    B(T),
}

impl<T: PartialEq> PartialEq for Q<T> {
    fn eq(&self, other: &Self) -> bool {
        match (self, other) {
            (Q::A(a), Q::A(b)) => a == b,
            (Q::B(a), Q::B(b)) => a == b,
            _ => false,
        }
    }
}
