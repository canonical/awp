// SudoString's model, option (b) of 2026-12-31: the model of `inner` without its last character
// (the trailing NUL that `new` pushes, `src/common/string.rs:21-27`, and that `Deref` strips,
// `:90-96`). A copy of the type and its impls under an E1m, as in sudo-rs; `new` carries an
// assumed `ensures` (it is under the E1m). Expected: `include_ok` proves; `include_wrong` fails.
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::trusted]
pub mod common {
    #[derive(Clone, PartialEq, Eq)]
    pub struct SudoString {
        inner: String,
    }

    const NULL_BYTE: char = '\0';

    impl SudoString {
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
        fn deref(&self) -> &Self::Target {
            let num_bytes = self.inner.len();
            &self.inner[..num_bytes - 1]
        }
    }

    impl PartialEq<&'_ str> for SudoString {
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

            #[::creusot_std::macros::logic(open)]
            fn deep_model(self) -> Self::DeepModelTy {
                pearlite! { self.inner@.subsequence(0, self.inner@.len() - 1) }
            }
        }
    }
}

#[::creusot_std::macros::ensures(result)]
pub fn include_ok() -> bool {
    match common::SudoString::new("include".to_owned()) {
        Ok(s) => s == "include",
        Err(_) => true,
    }
}

#[::creusot_std::macros::ensures(result)]
pub fn include_wrong() -> bool {
    match common::SudoString::new("include".to_owned()) {
        Ok(s) => s == "exclude",
        Err(_) => true,
    }
}
