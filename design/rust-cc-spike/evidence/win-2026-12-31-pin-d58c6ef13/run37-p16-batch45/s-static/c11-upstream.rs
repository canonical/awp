// WHY3PROVE
// C11 (`design/creusot-logging-spec-4.md` §7.1): upstream `7d781eca0`'s test `tests/should_fail/const_type_invariant.rs`, verbatim
// below this comment. At the pin it proves (the circular check); with the fix it must fail (its golden).
extern crate creusot_std;
use creusot_std::prelude::*;

pub struct False;
impl Invariant for False {
    #[logic]
    fn invariant(self) -> bool {
        false
    }
}

// Check that the type invariant of a constant is not assumed when verifying this constant.
pub const C: False = False;

pub trait Tr {
    const C: False;
}

impl Tr for u8 {
    const C: False = False;
}
