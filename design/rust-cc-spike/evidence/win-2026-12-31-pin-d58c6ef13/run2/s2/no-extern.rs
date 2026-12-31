// S2: `::creusot_std::macros::…` with the Cargo dependency alone: no `extern crate`, no `use`.
#[::creusot_std::macros::ensures(result == x)]
pub fn id(x: u32) -> u32 {
    x
}
