// S2, control: the same with the one `extern crate` line of S1(b).
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::ensures(result == x)]
pub fn id(x: u32) -> u32 {
    x
}
