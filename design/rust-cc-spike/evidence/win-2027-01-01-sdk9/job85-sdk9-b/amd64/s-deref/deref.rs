// E9 with the per-impl contract (the person's decision of 2026-12-31). In scope, `Hostname`'s
// shape: `#[check(ghost)] #[ensures(*result == self.0)]`, proved from the body. Under an E1m:
// `#[check(ghost)] #[ensures(true)]`. Expected: `deref` (in scope) proves; `name_of` proves and
// `name_claim` fails; `through_hatch` (a caller of the E1m `deref`) proves, and
// `through_hatch_claim` fails (it gets an unconstrained result, not a goal `false`).
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub struct Hostname(pub String);

impl std::ops::Deref for Hostname {
    type Target = String;

    #[::creusot_std::macros::check(ghost)]
    #[::creusot_std::macros::ensures(*result == self.0)]
    fn deref(&self) -> &Self::Target {
        &self.0
    }
}

#[::creusot_std::macros::ensures(*result == h.0)]
pub fn name_of(h: &Hostname) -> &String {
    &**h
}

#[::creusot_std::macros::ensures(result@.len() == 0)]
pub fn name_claim(h: &Hostname) -> &String {
    &**h
}

#[::creusot_std::macros::trusted]
pub mod hatched {
    pub struct Wrapped(pub Vec<u8>);

    impl std::ops::Deref for Wrapped {
        type Target = [u8];

        #[::creusot_std::macros::check(ghost)]
        #[::creusot_std::macros::ensures(true)]
        fn deref(&self) -> &Self::Target {
            &self.0
        }
    }
}

pub fn through_hatch(w: &hatched::Wrapped) -> usize {
    let s: &[u8] = &**w;
    s.len()
}

#[::creusot_std::macros::ensures(result == 0usize)]
pub fn through_hatch_claim(w: &hatched::Wrapped) -> usize {
    let s: &[u8] = &**w;
    s.len()
}
