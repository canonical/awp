// P3 (FnOnce, decision of 2026-12-31) positive test: a struct with a
// `Vec<Box<dyn FnOnce(&mut u32)>>` field translates, and store, move and drop prove
// (sudo-rs's `SettingsModifier = Box<dyn FnOnce(&mut Settings)>` shape).
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub type Once = Box<dyn FnOnce(&mut u32)>;

pub struct Defaults {
    pub mods: Vec<Once>,
    pub n: u32,
}

#[::creusot_std::macros::ensures(result.n == n)]
pub fn make(mods: Vec<Once>, n: u32) -> Defaults {
    Defaults { mods, n }
}

#[::creusot_std::macros::ensures(result == d.n)]
pub fn count(d: Defaults) -> u32 {
    let Defaults { mods, n } = d;
    drop(mods);
    n
}

#[::creusot_std::macros::ensures(result.n == d.n)]
pub fn pass(d: Defaults) -> Defaults {
    let e = d;
    e
}
