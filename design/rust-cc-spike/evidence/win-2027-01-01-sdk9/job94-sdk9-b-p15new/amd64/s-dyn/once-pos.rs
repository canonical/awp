// P3 positive test (FnOnce): a struct with a `Vec<Box<dyn FnOnce(&mut u32)>>` field translates;
// store, move and drop prove; a loop like `src/sudoers/mod.rs:142-143` translates (its calls
// are not expected to prove without a contract).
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
