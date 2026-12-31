// S4: `x@` in an attribute with no trait in scope (no `use` at all).
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::requires(x@ < 100)]
#[::creusot_std::macros::ensures(result@ == x@ + 1)]
pub fn inc(x: u32) -> u32 {
    x + 1
}
