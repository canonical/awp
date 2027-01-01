// Patch P16 refusal R10's dependency: a trusted module with two statics, in another crate.
extern crate creusot_std;
#[creusot_std::macros::trusted]
pub mod m {
    pub static N: u32 = 3;
    pub static B: [u8; 3] = *b"abc";
}
