// P3 negative test: a call through the opaque `dyn Fn` must not prove (its precondition is
// opaque); a translation error here would also mean "not silently proved", and is recorded.
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub type Modifier = Box<dyn Fn(&mut u32)>;

pub fn apply(m: &Modifier, x: &mut u32) {
    m(x)
}

// the same with a postcondition the call cannot give
#[::creusot_std::macros::ensures(*x == 0u32)]
pub fn apply_claims(m: &Modifier, x: &mut u32) {
    m(x);
    *x = 0;
}
