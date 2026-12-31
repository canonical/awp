// The same, with the type's module under an E1m (as sudo-rs's `system`).
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::trusted]
pub mod m {
    pub struct UserId(u32);

    impl UserId {
        pub const ROOT: Self = Self(0);
    }
}

pub fn root() -> m::UserId {
    m::UserId::ROOT
}
