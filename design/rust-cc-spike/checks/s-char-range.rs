// P6 "unchanged" test: a range pattern compiles to comparisons, not a switch, so it gives the
// same result with and without P6. `lower` proves; `lower_claim` fails.
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::ensures(result == ('a' <= c && c <= 'z'))]
pub fn lower(c: char) -> bool {
    matches!(c, 'a'..='z')
}

#[::creusot_std::macros::ensures(result)]
pub fn lower_claim(c: char) -> bool {
    matches!(c, 'a'..='z')
}
