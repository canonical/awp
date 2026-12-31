// P3 negative and contract tests (Fn). Expected: `apply`, `apply_ok` (the `requires` names `x`,
// but the call passes a reborrow of it), `apply_post`, `apply_false`, `apply_q_false` and
// `build_then_call` fail; `apply_ok_q` (the contract quantifies over the reborrow) proves.
#[allow(unused_extern_crates)]
extern crate creusot_std;
#[allow(unused_imports)]
use ::creusot_std::std::ops::{FnExt as _, FnOnceExt as _};   // the `precondition` methods

pub type Modifier = Box<dyn Fn(&mut u32)>;

pub fn apply(m: &Modifier, x: &mut u32) {
    m(x)
}

#[::creusot_std::macros::requires(m.precondition((x,)))]
pub fn apply_ok(m: &Modifier, x: &mut u32) {
    m(x)
}

#[::creusot_std::macros::requires(m.precondition((x,)))]
#[::creusot_std::macros::ensures(^x == *x)]
pub fn apply_post(m: &Modifier, x: &mut u32) {
    m(x)
}

#[::creusot_std::macros::requires(m.precondition((x,)))]
#[::creusot_std::macros::ensures(false)]
pub fn apply_false(m: &Modifier, x: &mut u32) {
    m(x)
}

pub fn build_then_call() {
    let mut v = 0u32;
    let m: Modifier = Box::new(|x: &mut u32| *x = 1);
    m(&mut v);
}

#[::creusot_std::macros::requires(forall<b: &mut u32> *b == *x ==> m.precondition((b,)))]
pub fn apply_ok_q(m: &Modifier, x: &mut u32) {
    m(x)
}

#[::creusot_std::macros::requires(forall<b: &mut u32> *b == *x ==> m.precondition((b,)))]
#[::creusot_std::macros::ensures(false)]
pub fn apply_q_false(m: &Modifier, x: &mut u32) {
    m(x)
}
