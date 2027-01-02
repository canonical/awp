// S3: each form with its full path, no `use` but E8, on the fixture's functions.
#[allow(unused_extern_crates)]
extern crate creusot_std;

// E1: requires, ensures, check(terminates)
#[::creusot_std::macros::requires(lo@ <= hi@)]
#[::creusot_std::macros::ensures(lo@ <= result@ && result@ <= hi@)]
#[::creusot_std::macros::check(terminates)]
pub fn clamp(x: u32, lo: u32, hi: u32) -> u32 {
    if x < lo {
        lo
    } else if x > hi {
        hi
    } else {
        x
    }
}

// E2 on a `while`: one invariant (a conjunction), then one variant
#[::creusot_std::macros::requires(n@ <= 1000)]
#[::creusot_std::macros::ensures(result@ == n@ * (n@ + 1) / 2)]
pub fn sum_to(n: u32) -> u64 {
    let mut i = 0u32;
    let mut s = 0u64;
    #[::creusot_std::macros::invariant(i@ <= n@ && s@ == i@ * (i@ + 1) / 2)]
    #[::creusot_std::macros::variant(n@ - i@)]
    while i < n {
        i += 1;
        s += i as u64;
    }
    s
}

// E2 on a `loop`: the same facts
#[::creusot_std::macros::requires(n@ <= 1000)]
#[::creusot_std::macros::ensures(result@ == n@ * (n@ + 1) / 2)]
pub fn sum_to_loop(n: u32) -> u64 {
    let mut i = 0u32;
    let mut s = 0u64;
    #[::creusot_std::macros::invariant(i@ <= n@ && s@ == i@ * (i@ + 1) / 2)]
    #[::creusot_std::macros::variant(n@ - i@)]
    loop {
        if i >= n {
            break;
        }
        i += 1;
        s += i as u64;
    }
    s
}

// a second E2 clause with a full path: grouped with the first, or not? (`invariant.rs:129-135`)
#[::creusot_std::macros::requires(n@ <= 1000)]
#[::creusot_std::macros::ensures(result@ == n@ * (n@ + 1) / 2)]
pub fn sum_to_two(n: u32) -> u64 {
    let mut i = 0u32;
    let mut s = 0u64;
    #[::creusot_std::macros::invariant(i@ <= n@)]
    #[::creusot_std::macros::invariant(s@ == i@ * (i@ + 1) / 2)]
    while i < n {
        i += 1;
        s += i as u64;
    }
    s
}

// E3 and E4
#[::creusot_std::macros::ensures(result@ <= x@)]
pub fn half(x: u32) -> u32 {
    let y = x / 2;
    ::creusot_std::macros::proof_assert!(y@ <= x@);
    y
}

#[::creusot_std::macros::ensures(result@ >= x@)]
pub fn bump(x: u32) -> u32 {
    let mut v = x;
    let __awp_s1 = ::creusot_std::macros::snapshot!(v);
    if v < 10 {
        v += 1;
    }
    ::creusot_std::macros::proof_assert!((*__awp_s1)@ <= v@);
    v
}

// E2 on a `for`, with E8 in its module
pub mod forloop {
    use ::creusot_std::macros::snapshot;

    #[::creusot_std::macros::ensures(result@ <= v@.len())]
    pub fn count_zeros(v: &[u8]) -> usize {
        let mut c = 0;
        #[::creusot_std::macros::invariant(c@ <= produced.len())]
        for b in v {
            if *b == 0 {
                c += 1;
            }
        }
        c
    }
}
