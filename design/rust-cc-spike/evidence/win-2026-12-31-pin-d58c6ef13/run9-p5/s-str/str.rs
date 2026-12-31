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
