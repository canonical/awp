// Patch 0002's `as_os_str` specification: `view` proves with it; `view_wrong` states the negation
// and must fail (the specification is not vacuous).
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
