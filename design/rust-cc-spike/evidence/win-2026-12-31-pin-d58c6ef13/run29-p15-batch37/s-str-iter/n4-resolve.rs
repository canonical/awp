#![allow(unused_variables)]
extern crate creusot_std;
use creusot_std::prelude::*;
// N4 (§3.4, the `completed` trap): after `None`, `RSplitN` claimed unchanged; std changes `count`
#[requires(s@ == seq!['a'])]
pub fn n4(s: &str) {
    let mut it = s.rsplitn(5, '.');
    let _ = it.next();
    let a = snapshot!(it);
    let _ = it.next();
    proof_assert!(it == *a);
}

