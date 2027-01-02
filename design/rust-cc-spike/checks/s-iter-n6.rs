// N6 (P8, route 1): a trait impl is not elaborated: `next` on `I: Iterator` in the impl's method,
// reached through a generic `U: Tr`, is refused (E0277 `I: IteratorSpec`).
extern crate creusot_std;
use creusot_std::prelude::*;

pub trait Tr {
    fn go(&mut self) -> Option<u32>;
}

pub struct W<I>(I);

impl<I: Iterator<Item = u32>> Tr for W<I> {
    fn go(&mut self) -> Option<u32> {
        self.0.next()
    }
}

pub fn use_tr<U: Tr>(u: &mut U) -> Option<u32> {
    u.go()
}
