// SudoString's model, option (b) of 2026-12-31: the model of `inner` without its last character
// (the trailing NUL that `new` pushes, `src/common/string.rs:21-28`, and that `Deref` strips,
// `:90-96`). The model's body names the private field `inner`, so it can be `open` only as far as
// the field is visible: `#[logic(open(super))]`, the type's own module. The written comparison is
// `#[trusted]` here as under sudo-rs's E1m on `common` (its inherited contract assumed). The
// derived `PartialEq` is left untrusted here: its inherited contract holds only under the
// invariant "every `inner` ends with one NUL", which Creusot does not know, so `vc_eq_SudoString`
// fails; under sudo-rs's E1m it is the row's third assumed contract. Expected failures:
// `vc_eq_SudoString`, `vc_include_wrong` (and, outside the module, `vc_is_inc_claim`); with a
// model that keeps the NUL, `include_ok` fails too.
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub mod string {
    #[derive(Clone, PartialEq, Eq)]
    pub struct SudoString {
        inner: String,
    }

    const NULL_BYTE: char = '\0';

    impl SudoString {
        #[::creusot_std::macros::trusted]
        #[::creusot_std::macros::ensures(match result { Ok(s) => s.inner@ == string@.concat(::creusot_std::logic::Seq::singleton('\0')), Err(_) => true })]
        pub fn new(mut string: String) -> Result<Self, ()> {
            if string.as_bytes().contains(&0) {
                return Err(());
            }
            string.push(NULL_BYTE);
            Ok(Self { inner: string })
        }
    }

    impl std::ops::Deref for SudoString {
        type Target = str;

        #[::creusot_std::macros::check(ghost)]
        #[::creusot_std::macros::trusted]
        fn deref(&self) -> &Self::Target {
            let num_bytes = self.inner.len();
            &self.inner[..num_bytes - 1]
        }
    }

    impl PartialEq<&'_ str> for SudoString {
        #[::creusot_std::macros::trusted]
        fn eq(&self, other: &&str) -> bool {
            let s: &str = self;
            s == *other
        }
    }

    #[cfg(creusot)]
    mod __awp_spec {
        use super::*;
        use ::creusot_std::macros::pearlite;

        impl ::creusot_std::model::DeepModel for SudoString {
            type DeepModelTy = ::creusot_std::logic::Seq<char>;

            #[::creusot_std::macros::logic(open(super))]
            fn deep_model(self) -> Self::DeepModelTy {
                pearlite! { self.inner@.subsequence(0, self.inner@.len() - 1) }
            }
        }
    }

    #[::creusot_std::macros::ensures(result)]
    pub fn include_ok() -> bool {
        match SudoString::new("include".to_owned()) {
            Ok(s) => s == "include",
            Err(_) => true,
        }
    }

    #[::creusot_std::macros::ensures(result)]
    pub fn include_wrong() -> bool {
        match SudoString::new("include".to_owned()) {
            Ok(s) => s == "exclude",
            Err(_) => true,
        }
    }
}

// called from outside the type's module, where the model's body is not visible: `is_inc` proves,
// `is_inc_claim` fails, `both_x` proves (two values equal to "x" compare equal)
pub mod outside {
    use super::string::SudoString;

    pub fn is_inc(k: &SudoString) -> bool {
        *k == "include"
    }

    #[::creusot_std::macros::ensures(result)]
    pub fn is_inc_claim(k: &SudoString) -> bool {
        *k == "include"
    }

    #[::creusot_std::macros::ensures(result)]
    pub fn both_x(a: &SudoString, b: &SudoString) -> bool {
        if *a == "x" && *b == "x" { a == b } else { true }
    }
}
