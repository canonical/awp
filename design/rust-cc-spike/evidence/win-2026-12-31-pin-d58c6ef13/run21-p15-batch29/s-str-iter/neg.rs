// P15 must-not-prove tests (`creusot-str-iterator-spec-3.md` §5.2): N1-N5, N11, N12, N16-N19, one
// function each, so that the failing goals are exactly `vc_n1` ... `vc_n19`. Each is the twin of a
// positive test of `s-str-iter-pos.rs` with one claim made false, and calls no unspecified function,
// so that its failure comes from the claim, not from an unrelated `requires false`.
#![allow(unused_variables, unused_assignments)]
extern crate creusot_std;
use creusot_std::prelude::*;
#[cfg(creusot)]
use creusot_std::std::str_iter::split_char;

// N1, twin of T4: the first piece claimed to be `b`
#[requires(s@ == seq!['a', ':', 'b'])]
#[ensures(match result { Some(x) => x@ == seq!['b'], None => true })]
pub fn n1<'a>(s: &'a str) -> Option<&'a str> {
    proof_assert!(split_char(seq!['b'], ':') == seq![seq!['b']]);
    proof_assert!(split_char(seq![':', 'b'], ':') == seq![Seq::empty(), seq!['b']]);
    proof_assert!(split_char(seq!['a', ':', 'b'], ':') == seq![seq!['a'], seq!['b']]);
    s.split(':').next()
}

// N2, twin of T1: `next` claimed `None` on a non-empty string
#[requires(s@ == seq!['a'])]
#[ensures(result == None)]
pub fn n2(s: &str) -> Option<char> {
    s.chars().next()
}

// N3: every first piece claimed non-empty, for any string
#[ensures(match result { Some(x) => x@.len() > 0, None => true })]
pub fn n3<'a>(s: &'a str) -> Option<&'a str> {
    s.split(':').next()
}

// N4 (§3.4, the `completed` trap): after `None`, `RSplitN` claimed unchanged; std changes `count`
#[requires(s@ == seq!['a'])]
pub fn n4(s: &str) {
    let mut it = s.rsplitn(5, '.');
    let _ = it.next();
    let a = snapshot!(it);
    let _ = it.next();
    proof_assert!(it == *a);
}

// N5: the first `next` claimed never `None`; the string may be empty
pub fn n5(s: &str) {
    let mut c = s.chars();
    match c.next() {
        None => proof_assert!(false),
        Some(_) => (),
    }
}

// N11, twin of T5: `rsplitn(5, '.')` claimed to give five items
#[requires(s@ == seq!['1', '.', '2', '.', '3', '.', '4'])]
#[ensures(result)]
pub fn n11(s: &str) -> bool {
    let mut it = s.rsplitn(5, '.');
    let _ = it.next();
    let _ = it.next();
    let _ = it.next();
    let _ = it.next();
    it.next().is_some()
}

// N12, twin of T9: the lower bound claimed to be 2 (std gives 1)
#[requires(s@ == seq!['a', 'b'])]
pub fn n12(s: &str) {
    let mut it = s.chars();
    let h = it.size_hint();
    let a = it.next();
    let b = it.next();
    let c = it.next();
    proof_assert!(h.0@ == 2);
}

// N16, twin of T2: one more than the length
#[requires(s@.len() < 1000)]
#[ensures(result@ == s@.len() + 1)]
pub fn n16(s: &str) -> usize {
    let mut n = 0usize;
    #[invariant(n@ == produced.len())]
    for _ in s.chars() {
        n += 1;
    }
    n
}

// N17, twin of T3: `skip(1)` claimed to give the first char
#[requires(s@ == seq!['a', 'b'])]
#[ensures(result == Some('a'))]
pub fn n17(s: &str) -> Option<char> {
    s.chars().skip(1).next()
}

// N18, twin of T6: the second item claimed to be `2`
#[requires(s@ == seq!['1', '.', '2'])]
#[ensures(match result { Some(b) => b@ == seq!['2'], None => true })]
pub fn n18<'a>(s: &'a str) -> Option<&'a str> {
    proof_assert!(split_char(seq!['2'], '.') == seq![seq!['2']]);
    proof_assert!(split_char(seq!['.', '2'], '.') == seq![Seq::empty(), seq!['2']]);
    proof_assert!(split_char(seq!['1', '.', '2'], '.') == seq![seq!['1'], seq!['2']]);
    let mut it = s.rsplitn(5, '.');
    let a = (&mut it).take(1).next();
    it.next()
}

// N19, twin of T7: three pieces claimed
#[requires(s@ == seq!['a', ' ', 'b'])]
#[ensures(result@.len() == 3)]
pub fn n19(s: &str) -> Vec<usize> {
    proof_assert!(split_char(seq!['b'], ' ') == seq![seq!['b']]);
    proof_assert!(split_char(seq![' ', 'b'], ' ') == seq![Seq::empty(), seq!['b']]);
    proof_assert!(split_char(seq!['a', ' ', 'b'], ' ') == seq![seq!['a'], seq!['b']]);
    s.split(' ').map(|x: &str| x.len()).collect::<Vec<usize>>()
}
