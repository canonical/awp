// P3 positive test (Fn): a struct with a `Vec<Box<dyn Fn(&mut u32)>>` field translates, and code
// that only stores, moves or drops the values proves (sudo-rs's `Modifier` shape).
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub type Modifier = Box<dyn Fn(&mut u32)>;

pub struct Spec {
    pub mods: Vec<Modifier>,
    pub n: u32,
}

#[::creusot_std::macros::ensures(result.n == n)]
pub fn make(mods: Vec<Modifier>, n: u32) -> Spec {
    Spec { mods, n }
}

#[::creusot_std::macros::ensures(result == s.n)]
pub fn count(s: Spec) -> u32 {
    let Spec { mods, n } = s;
    drop(mods);
    n
}
