// cc-derive case (3), third part (rust-cc.md §5.5 *How it is tested*; creusot-sdk-plan.md §5.2):
// P1's `T: DeepModel` is discharged at each call: `a == b` on a `Q<X>` whose `X` has no
// `DeepModel` still fails, at the call. `X` is `std::net::Ipv4Addr`: `PartialEq`, and no
// `DeepModel` in creusot-std (it has no `net` module); a local `X` with a derived `PartialEq`
// would be refused at its own derive first (spike job 87).
extern crate creusot_std;
use creusot_std::prelude::DeepModel;
use std::net::Ipv4Addr;

#[derive(PartialEq, DeepModel)]
pub enum Q<T> {
    A(T),
    B(T),
}

pub fn cmp(a: &Q<Ipv4Addr>, b: &Q<Ipv4Addr>) -> bool {
    a == b
}
