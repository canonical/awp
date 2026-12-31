// S9 (informative): a no_std crate.
#![no_std]
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::ensures(result == x)]
pub fn id(x: u32) -> u32 {
    x
}
