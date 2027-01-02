// M3 (review 1), the program case: `c` calls `S::go` through `mk`'s opaque type, and `S::go`
// calls `c`, all `check(terminates)`. The termination graph sees `mk().go()` as the trait method
// at the opaque type (no edge to `S::go`), with or without P7: a pre-existing gap. Must fail: a
// termination check should refuse the cycle; this test records whether it does.
extern crate creusot_std;
use creusot_std::prelude::*;

pub trait Go {
    #[check(terminates)]
    fn go(&self);
}

pub struct S;

#[check(terminates)]
pub fn mk() -> impl Go {
    S
}

impl Go for S {
    #[check(terminates)]
    fn go(&self) {
        c()
    }
}

#[check(terminates)]
pub fn c() {
    mk().go()
}
