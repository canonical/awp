// P2's `as_os_str` specification (the person's decision 2 of 2026-12-31, A6): `view` proves with
// it; `view_wrong` states the negation and must stay unproved (the specification is not vacuous).
#[allow(unused_extern_crates)]
extern crate creusot_std;
use ::creusot_std::model::DeepModel;
use std::ffi::{OsStr, OsString};

#[::creusot_std::macros::ensures(result.deep_model() == s.deep_model())]
pub fn view(s: &OsString) -> &OsStr {
    s.as_os_str()
}

#[::creusot_std::macros::ensures(result.deep_model() != s.deep_model())]
pub fn view_wrong(s: &OsString) -> &OsStr {
    s.as_os_str()
}
