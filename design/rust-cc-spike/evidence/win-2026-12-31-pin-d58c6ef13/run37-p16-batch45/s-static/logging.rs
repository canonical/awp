// Patch P16 (`design/creusot-logging-spec-4.md` §6.1 T1, T8; §6.2 N6): sudo-rs's logging macro
// (`src/log/mod.rs:9-29`, `:69-115`, `:134-136` at e4cfa9cf) transcribed under `#[trusted] mod log`,
// as S1 run (3)'s E1m puts it, and `match_user`'s and `match_group_alias`'s shapes
// (`src/sudoers/mod.rs:631-645`, `:659-669`): closures returned as `impl Fn`, with the three
// messages. T1: translates; the two functions' own modules prove only that they build a closure; each closure is
// `[@coma:extspec]` (its body is its precondition, false on the logging branches at the unspecified `get`).
// N6: the caller `use_it` fails exactly one sub-goal, `call_closure0 requires`; controls (impl review 1, m6):
// `call_user` (match_user's closure on `Spec::User`) proves, `call_nonunix` (on `Spec::NonunixGroup`) fails
// exactly `call_closure0 requires`. T8: `match_group_alias`'s shape with a trusted `match_group`.
#![allow(unused_variables, dead_code)]
extern crate creusot_std;
use creusot_std::prelude::*;

#[trusted]
pub mod log {
    use std::fmt;
    use std::sync::OnceLock;
    pub static LOGGER: OnceLock<SudoLogger> = OnceLock::new();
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
        if let Some(logger) = crate::log::LOGGER.get() {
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

// the controls of N6 (impl review 1, m6): a verified call of match_user's closure
pub fn call_user(g: &G, i: Ident) -> bool {
    let s = Spec::User(i);
    match_user(g)(&s)
}

pub fn call_nonunix(g: &G, i: Ident) -> bool {
    let s = Spec::NonunixGroup(i);
    match_user(g)(&s)
}
