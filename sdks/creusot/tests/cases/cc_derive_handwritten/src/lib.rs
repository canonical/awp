// Patch 0001 is narrow: a hand-written `impl<T: PartialEq> PartialEq for Q<T>` (not derived) gets no
// `T: DeepModel` and is refused with E0277, as without the patch.
extern crate creusot_std;
use creusot_std::prelude::DeepModel;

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
