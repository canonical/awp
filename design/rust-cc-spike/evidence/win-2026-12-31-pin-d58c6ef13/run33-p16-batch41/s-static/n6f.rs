// Patch P16 (`design/creusot-logging-spec-4.md` §6.2 N6f, evidence for Q2 and Q4, reported, not judged): N6e through a
// trusted accessor whose result invariant is assumed: match_group_alias's closure is expected to prove.
// The rest is logging.rs (T1's transcription).
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;

extern_spec! {
    impl<T> std::sync::OnceLock<T> {
        #[check(terminates)]
        fn get(&self) -> Option<&T>;
    }
}

#[trusted]
pub mod log {
    use std::fmt;
    use std::sync::OnceLock;
    pub static LOGGER: OnceLock<SudoLogger> = OnceLock::new();
    pub fn logger_ref() -> &'static OnceLock<SudoLogger> {
        &LOGGER
    }
    pub struct SudoLogger(Vec<(Sink, Box<dyn Log>)>);
    impl SudoLogger {
        pub fn log(&self, level: Level, target: Sink, args: impl fmt::Display) {
            for (sink, l) in self.0.iter() {
                if target == *sink {
                    l.log(level, &args);
                }
            }
        }
    }
    #[derive(PartialEq)]
    pub enum Sink {
        AuthLog,
        User,
    }
    #[derive(Clone, Copy, PartialEq)]
    pub enum Level {
        Error,
        Warn,
    }
    pub trait Log: Send + Sync {
        fn log(&self, level: Level, args: &dyn fmt::Display);
    }
}

macro_rules! auth_warn {
    ($($arg:tt)+) => {
        if let Some(logger) = crate::log::logger_ref().get() {
            logger.log(crate::log::Level::Warn, crate::log::Sink::AuthLog, format_args!($($arg)+));
        }
    };
}

pub struct Name(pub String);
impl std::fmt::Display for Name {
    #[trusted]
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str(&self.0)
    }
}

pub enum Ident {
    Name(Name),
    ID(u32),
}
pub enum Spec {
    User(Ident),
    Group(Ident),
    NonunixGroup(Ident),
}
pub struct G(pub u32);

// match_user's shape (`mod.rs:631-645`)
pub fn match_user(user: &G) -> impl Fn(&Spec) -> bool + '_ {
    move |spec| match spec {
        Spec::User(_) => false,
        Spec::Group(_) => false,
        Spec::NonunixGroup(group) => {
            match group {
                Ident::Name(name) => auth_warn!("warning: non-unix group {name} was ignored"),
                Ident::ID(num) => auth_warn!("warning: non-unix group #{num} was ignored"),
            }
            false
        }
    }
}

#[trusted]
fn match_group(group: &G) -> impl Fn(&Ident) -> bool + '_ {
    move |id| match id {
        Ident::ID(num) => group.0 == *num,
        Ident::Name(_) => false,
    }
}

// match_group_alias's shape (`mod.rs:659-669`), also T8
pub fn match_group_alias(group: &G) -> impl Fn(&Spec) -> bool + '_ {
    move |spec| match spec {
        Spec::User(ident) => match_group(group)(ident),
        _ => {
            auth_warn!("warning: ignoring %group syntax in runas_alias for checking sudo -g");
            false
        }
    }
}

// N6: the caller, recorded
#[ensures(!result)]
pub fn use_it(g: &G, s: &Spec) -> bool {
    match s {
        Spec::Group(_) => match_group_alias(g)(s),
        _ => false,
    }
}
