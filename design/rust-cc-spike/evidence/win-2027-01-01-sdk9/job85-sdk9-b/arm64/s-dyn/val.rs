// P3 contract tests by value (Fn and FnOnce). The `&mut u32` versions in s-dyn-neg.rs cannot
// prove `apply_ok`: the call passes a reborrow of `x`, not `x`, so `requires(m.precondition((x,)))`
// is about other arguments. With a `u32` argument: `*_ok` proves; `*_post` (an over-strong
// postcondition) and `*_false` fail.
#[allow(unused_extern_crates)]
extern crate creusot_std;
#[allow(unused_imports)]
use ::creusot_std::std::ops::{FnExt as _, FnOnceExt as _};

pub type F = Box<dyn Fn(u32) -> u32>;
pub type O = Box<dyn FnOnce(u32) -> u32>;

#[::creusot_std::macros::requires(m.precondition((x,)))]
pub fn fn_ok(m: &F, x: u32) -> u32 {
    m(x)
}
#[::creusot_std::macros::requires(m.precondition((x,)))]
#[::creusot_std::macros::ensures(result == x)]
pub fn fn_post(m: &F, x: u32) -> u32 {
    m(x)
}
#[::creusot_std::macros::requires(m.precondition((x,)))]
#[::creusot_std::macros::ensures(false)]
pub fn fn_false(m: &F, x: u32) -> u32 {
    m(x)
}
#[::creusot_std::macros::requires(m.precondition((x,)))]
pub fn once_ok(m: O, x: u32) -> u32 {
    m(x)
}
#[::creusot_std::macros::requires(m.precondition((x,)))]
#[::creusot_std::macros::ensures(result == x)]
pub fn once_post(m: O, x: u32) -> u32 {
    m(x)
}
#[::creusot_std::macros::requires(m.precondition((x,)))]
#[::creusot_std::macros::ensures(false)]
pub fn once_false(m: O, x: u32) -> u32 {
    m(x)
}
