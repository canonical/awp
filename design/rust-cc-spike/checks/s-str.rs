// P5 tests: a `&str` pattern translates as the same string constant as `s == "ALL"`, and claims
// nothing by itself. Expected: `is_all` and `eq_all` translate and prove; `is_all_claim`
// (`ensures(result)`) fails.
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub fn is_all(s: &str) -> bool {
    matches!(s, "ALL")
}

pub fn eq_all(s: &str) -> bool {
    s == "ALL"
}

#[::creusot_std::macros::ensures(result)]
pub fn is_all_claim(s: &str) -> bool {
    matches!(s, "ALL")
}

// the multi-arm and or-pattern shape of `src/sudoers/ast.rs:703-706` (review of
// creusot-enhancement.md): must translate; `kind_claim` (`ensures(result == 1u8)`) fails
pub fn kind(s: &str) -> u8 {
    match s {
        "User_Alias" => 1,
        "Host_Alias" | "Cmnd_Alias" | "Cmd_Alias" => 2,
        _ => 0,
    }
}

#[::creusot_std::macros::ensures(result == 1u8)]
pub fn kind_claim(s: &str) -> u8 {
    match s {
        "User_Alias" => 1,
        "Host_Alias" | "Cmnd_Alias" | "Cmd_Alias" => 2,
        _ => 0,
    }
}
