// S7: what `#[trusted]` gives, and the forms around it.
#[allow(unused_extern_crates)]
extern crate creusot_std;

// a trusted function with no contract, and a caller relying on nothing
#[::creusot_std::macros::trusted]
pub fn t_none(x: u32) -> u32 {
    x
}
#[::creusot_std::macros::ensures(result == x)]
pub fn needs_t_none(x: u32) -> u32 {
    t_none(x) // expected unproved: the trusted contract is `true`
}

// a check(terminates) caller of a trusted check(terminates) callee: accepted
#[::creusot_std::macros::trusted]
#[::creusot_std::macros::check(terminates)]
pub fn t_term(x: u32) -> u32 {
    x
}
#[::creusot_std::macros::check(terminates)]
pub fn calls_term(x: u32) -> u32 {
    t_term(x)
}

// `#[trusted] #[requires(false)]`: a reaching caller fails, an unreaching one proves
#[::creusot_std::macros::trusted]
#[::creusot_std::macros::requires(false)]
pub fn never(x: u32) -> u32 {
    x
}
pub fn reaches(x: u32) -> u32 {
    never(x)
}
pub fn unreaching(x: u32) -> u32 {
    if x > x { never(x) } else { x }
}

// a trusted impl method of a trait with a contract: does it get a `__refines` module?
// (first run: `result@ <= self@` on `fn halve(self) -> Self` failed, `Self` has no view)
pub trait Halve {
    #[::creusot_std::macros::ensures(result@ <= x@)]
    fn halve(x: u32) -> u32;
}
pub struct H;
impl Halve for H {
    #[::creusot_std::macros::trusted]
    fn halve(x: u32) -> u32 {
        x / 2
    }
}

// (b) `requires(false)` on a trait method: callers through the trait fail
pub trait Never {
    #[::creusot_std::macros::requires(false)]
    fn nope(&self) -> u32;
}
impl Never for u8 {
    fn nope(&self) -> u32 {
        1
    }
}
pub fn through_trait(x: u8) -> u32 {
    x.nope()
}

// (c) an E1m on an inline `mod` and on a `mod m;`: no module written under them, a derived
// PartialEq raises no E0277, a bare check(terminates) under it
#[::creusot_std::macros::trusted]
pub mod hatched {
    #[derive(PartialEq)]
    pub struct P<T>(pub T);

    #[::creusot_std::macros::check(terminates)]
    pub fn g(x: u32) -> u32 {
        x
    }
}
#[::creusot_std::macros::trusted]
pub mod filemod;
