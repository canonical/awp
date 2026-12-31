// P14 (trusted constants are opaque, the person's decision of 2026-12-31): one crate with
// - positive: `root`, the reproducer of `s-const-opaque-e1m.rs` (a constant of a type whose field
//   is private, under `#[trusted]`): translates, its `.coma` parses (no `ERROR_UNBOUND`), proves;
// - negative: `zero_u32` and `zero_field` claim a trusted constant's value: must not prove;
// - unchanged: `w`, a non-trusted constant with a setter (upstream `bug/2053.rs`), and `one`, a
//   non-trusted constant as a logical definition: both prove.
// - negative (review 1, m8): `#[trusted]` on the constant item itself (`ITEM`): must not prove;
// - consistent (review 1, m8): a trait constant resolved to a `#[trusted]` impl of a trusted trait
//   (`<X as K>::C`; a trusted impl of an untrusted trait is refused by Creusot) is *not* a trusted
//   item for Creusot (`is_trusted_item` does not look through an `impl`, so the impl's methods are
//   translated and verified too, `translation.rs:40`), so P14 leaves it visible and `kc` proves.
// Expected to fail: exactly `vc_item vc_zero_field vc_zero_u32`.
#[allow(unused_extern_crates)]
extern crate creusot_std;
use creusot_std::prelude::*;

#[trusted]
pub mod m {
    pub struct UserId(u32);

    impl UserId {
        pub const ROOT: Self = Self(0);
    }

    pub struct Pub(pub u32);

    impl Pub {
        pub const ZERO: Self = Pub(0);
    }

    pub const ZERO_U32: u32 = 0;
}

pub fn root() -> m::UserId {
    m::UserId::ROOT
}

#[ensures(result == 0u32)]
pub fn zero_u32() -> u32 {
    m::ZERO_U32
}

#[ensures(result == 0u32)]
pub fn zero_field() -> u32 {
    m::Pub::ZERO.0
}

struct Q<T>(T);

impl<T> Q<T> {
    const W: Option<T> = const { None };
}

#[ensures(result == None)]
pub fn w<T>() -> Option<Option<T>> {
    <Q<Option<T>>>::W
}

pub const ONE: u32 = 1;

#[ensures(result == 1u32)]
pub fn one() -> u32 {
    ONE
}

#[trusted]
pub const ITEM: u32 = 3;

#[ensures(result == 3u32)]
pub fn item() -> u32 {
    ITEM
}

#[trusted]
pub trait K {
    const C: u32;
}

pub struct X;

#[trusted]
impl K for X {
    const C: u32 = 2;
}

#[ensures(result == 2u32)]
pub fn kc() -> u32 {
    <X as K>::C
}
