// Patch 0001's `T: DeepModel` is discharged at each call: `a == b` on a `Q<X>` whose `X`
// (`std::net::Ipv4Addr`) has no `DeepModel` is refused at the call with E0277.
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
