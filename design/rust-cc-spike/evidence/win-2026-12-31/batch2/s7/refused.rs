// S7: a `check(terminates)` caller of a `#[trusted]` without `check(terminates)`: refused?
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::trusted]
pub fn t_plain(x: u32) -> u32 {
    x
}

#[::creusot_std::macros::check(terminates)]
pub fn calls_plain(x: u32) -> u32 {
    t_plain(x)
}
