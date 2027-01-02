// The `.coma` syntax error of the diagnostic run (sudo-rs `UserId::ROOT = Self(0)`,
// `src/system/interface.rs:14`, `:43`): a `const` of a type whose field is not visible where the
// constant is used. Creusot's constant setter (`set_ROOT`) then builds the value with the field
// name, which the caller's module does not bind: `ERROR_UNBOUND_f0`, a Coma syntax error.
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub mod m {
    pub struct UserId(u32);

    impl UserId {
        pub const ROOT: Self = Self(0);
    }
}

pub fn root() -> m::UserId {
    m::UserId::ROOT
}
