// P3 negative and contract tests (FnOnce). Expected: `apply` fails, `apply_ok` proves,
// `apply_post` fails, `apply_false` fails, `build_then_call` fails.
#[allow(unused_extern_crates)]
extern crate creusot_std;
#[allow(unused_imports)]
use ::creusot_std::std::ops::{FnExt as _, FnOnceExt as _};   // the `precondition` methods

pub type Once = Box<dyn FnOnce(&mut u32)>;

pub fn apply(m: Once, x: &mut u32) {
    m(x)
}

#[::creusot_std::macros::requires(m.precondition((x,)))]
pub fn apply_ok(m: Once, x: &mut u32) {
    m(x)
}

#[::creusot_std::macros::requires(m.precondition((x,)))]
#[::creusot_std::macros::ensures(^x == *x)]
pub fn apply_post(m: Once, x: &mut u32) {
    m(x)
}

#[::creusot_std::macros::requires(m.precondition((x,)))]
#[::creusot_std::macros::ensures(false)]
pub fn apply_false(m: Once, x: &mut u32) {
    m(x)
}

pub fn build_then_call() {
    let mut v = 0u32;
    let m: Once = Box::new(|x: &mut u32| *x = 1);
    m(&mut v);
}
