// P15 positive tests (`creusot-str-iterator-spec-3.md` §5.1): L1-L10 (the open logic against std's
// examples), T1-T7, T8b, T9, and N4c (the control of N4, §5.2). Every goal is expected to prove.
#![allow(unused_variables, unused_assignments)]
extern crate creusot_std;
use creusot_std::prelude::*;
#[cfg(creusot)]
use creusot_std::std::str_iter::{join_char, rsplitn_char, split_char};

// ---------- L1-L10: the open logic on literal sequences ----------

#[logic]
#[ensures(split_char(Seq::empty(), 'X') == Seq::singleton(Seq::empty()))]
pub fn l1() {}

#[logic]
#[ensures(split_char(seq!['a', 'X', 'X', 'b'], 'X') == seq![seq!['a'], Seq::empty(), seq!['b']])]
pub fn l2() {
    proof_assert!(split_char(seq!['b'], 'X') == seq![seq!['b']]);
    proof_assert!(split_char(seq!['X', 'b'], 'X') == seq![Seq::empty(), seq!['b']]);
    proof_assert!(split_char(seq!['X', 'X', 'b'], 'X') == seq![Seq::empty(), Seq::empty(), seq!['b']]);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)
    == seq![seq!['c'], seq!['b'], seq!['a', 'X']])]
pub fn l3() {
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::empty(), seq!['c']]);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::empty(), seq!['b'], seq!['c']]);
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X')
        == seq![Seq::empty(), Seq::empty(), seq!['b'], seq!['c']]);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X')
        == seq![seq!['a'], Seq::empty(), seq!['b'], seq!['c']]);
    proof_assert!(join_char(seq![seq!['a'], Seq::empty()], 'X') == seq!['a', 'X']);
}

#[logic]
#[ensures(rsplitn_char(h, c, 0) == Seq::empty())]
#[ensures(rsplitn_char(h, c, 1) == seq![h])]
pub fn l4(h: Seq<char>, c: char) {
    creusot_std::std::str_iter::split_join(h, c);
}

#[logic]
#[ensures(split_char(seq!['X'], 'X') == seq![Seq::empty(), Seq::empty()])]
pub fn l5() {}

#[logic]
#[ensures(split_char(seq!['a', 'X'], 'X') == seq![seq!['a'], Seq::empty()])]
pub fn l6() {
    proof_assert!(split_char(seq!['X'], 'X') == seq![Seq::empty(), Seq::empty()]);
}

#[logic]
#[ensures(split_char(seq!['X', 'a'], 'X') == seq![Seq::empty(), seq!['a']])]
pub fn l7() {
    proof_assert!(split_char(seq!['a'], 'X') == seq![seq!['a']]);
}

#[logic]
#[ensures(rsplitn_char(seq!['a'], 'X', 5) == seq![seq!['a']])]
pub fn l8() {
    proof_assert!(split_char(seq!['a'], 'X') == seq![seq!['a']]);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'b'], 'X', 2) == seq![seq!['b'], seq!['a']])]
pub fn l9() {
    proof_assert!(split_char(seq!['b'], 'X') == seq![seq!['b']]);
    proof_assert!(split_char(seq!['X', 'b'], 'X') == seq![Seq::empty(), seq!['b']]);
    proof_assert!(split_char(seq!['a', 'X', 'b'], 'X') == seq![seq!['a'], seq!['b']]);
}

#[logic]
#[ensures(rsplitn_char(Seq::empty(), 'X', 1) == seq![Seq::empty()])]
pub fn l10() {}

// ---------- T1-T9 ----------

// T1 (`Chars`, `next`)
#[requires(s@ == seq!['a', 'b'])]
#[ensures(result == Some('a'))]
pub fn t1(s: &str) -> Option<char> {
    s.chars().next()
}

// T2 (`Chars`, `for`), with the bounded length of review 2 (S2)
#[requires(s@.len() < 1000)]
#[ensures(result@ == s@.len())]
pub fn t2(s: &str) -> usize {
    let mut n = 0usize;
    #[invariant(n@ == produced.len())]
    for _ in s.chars() {
        n += 1;
    }
    n
}

// T3 (`Chars`, `skip`, site S2)
#[requires(s@ == seq!['a', 'b'])]
#[ensures(result == Some('b'))]
pub fn t3(s: &str) -> Option<char> {
    s.chars().skip(1).next()
}

// T4 (`Split`)
#[requires(s@ == seq!['a', ':', 'b'])]
#[ensures(match result { (Some(x), Some(y), None) => x@ == seq!['a'] && y@ == seq!['b'], _ => false })]
pub fn t4<'a>(s: &'a str) -> (Option<&'a str>, Option<&'a str>, Option<&'a str>) {
    proof_assert!(split_char(seq!['b'], ':') == seq![seq!['b']]);
    proof_assert!(split_char(seq![':', 'b'], ':') == seq![Seq::empty(), seq!['b']]);
    proof_assert!(split_char(seq!['a', ':', 'b'], ':') == seq![seq!['a'], seq!['b']]);
    let mut it = s.split(':');
    let x = it.next();
    let y = it.next();
    let z = it.next();
    (x, y, z)
}

// T4, the empty haystack
#[requires(s@ == Seq::empty())]
#[ensures(match result { (Some(x), None) => x@ == Seq::empty(), _ => false })]
pub fn t4_empty<'a>(s: &'a str) -> (Option<&'a str>, Option<&'a str>) {
    let mut it = s.split(':');
    let x = it.next();
    let y = it.next();
    (x, y)
}

// T5 (`RSplitN`, site S1)
#[requires(s@ == seq!['1', '.', '2', '.', '3', '.', '4'])]
#[ensures(match result {
    (Some(a), Some(b), Some(c), Some(d), None) =>
        a@ == seq!['4'] && b@ == seq!['3'] && c@ == seq!['2'] && d@ == seq!['1'],
    _ => false
})]
pub fn t5<'a>(
    s: &'a str,
) -> (Option<&'a str>, Option<&'a str>, Option<&'a str>, Option<&'a str>, Option<&'a str>) {
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::empty(), seq!['4']]);
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::empty(), seq!['3'], seq!['4']]);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.')
        == seq![Seq::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.')
        == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(rsplitn_char(s@, '.', 5) == seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']]);
    let mut it = s.rsplitn(5, '.');
    let a = it.next();
    let b = it.next();
    let c = it.next();
    let d = it.next();
    let e = it.next();
    (a, b, c, d, e)
}

// T5, `n = 0`
#[ensures(result == None)]
pub fn t5_zero(s: &str) -> Option<&str> {
    s.rsplitn(0, '.').next()
}

// T6 (`Take<&mut RSplitN>`, site S1's shape)
#[requires(s@ == seq!['1', '.', '2'])]
#[ensures(match result { (Some(a), Some(b)) => a@ == seq!['2'] && b@ == seq!['1'], _ => false })]
pub fn t6<'a>(s: &'a str) -> (Option<&'a str>, Option<&'a str>) {
    proof_assert!(split_char(seq!['2'], '.') == seq![seq!['2']]);
    proof_assert!(split_char(seq!['.', '2'], '.') == seq![Seq::empty(), seq!['2']]);
    proof_assert!(split_char(seq!['1', '.', '2'], '.') == seq![seq!['1'], seq!['2']]);
    proof_assert!(rsplitn_char(s@, '.', 5) == seq![seq!['2'], seq!['1']]);
    let mut it = s.rsplitn(5, '.');
    let a = (&mut it).take(1).next();
    let b = it.next();
    (a, b)
}

// T7 (`Map` and `collect` on `Split`, site S4's shape)
#[requires(s@ == seq!['a', ' ', 'b'])]
#[ensures(result@.len() == 2)]
pub fn t7(s: &str) -> Vec<usize> {
    proof_assert!(split_char(seq!['b'], ' ') == seq![seq!['b']]);
    proof_assert!(split_char(seq![' ', 'b'], ' ') == seq![Seq::empty(), seq!['b']]);
    proof_assert!(split_char(seq!['a', ' ', 'b'], ' ') == seq![seq!['a'], seq!['b']]);
    s.split(' ').map(|x: &str| x.len()).collect::<Vec<usize>>()
}

// T8b (P8 interplay, review 2 S3): T1b's `first`, with a `Chars` caller
#[requires(I::into_iter.precondition((it,)))]
pub fn first_req<I: IntoIterator<Item = char>>(it: I) -> Option<char> {
    for x in it {
        return Some(x);
    }
    None
}

pub fn t8b(s: &str) -> Option<char> {
    first_req(s.chars())
}

// T9 (item C, drained to `None`, review 2 S2)
#[requires(s@ == seq!['a', 'b'])]
pub fn t9(s: &str) {
    let mut it = s.chars();
    let h = it.size_hint();
    let a = it.next();
    let b = it.next();
    let c = it.next();
    proof_assert!(c == None);
    proof_assert!(h.0@ <= 2);
    proof_assert!(match h.1 { Some(u) => u@ >= 2, None => true });
}

// N4c, N4's control (§5.2): the same shape on `slice::Iter`, whose `completed` has `resolve`
#[requires(v@ == seq![1u32])]
pub fn n4c(v: &Vec<u32>) {
    let mut it = v.iter();
    let _ = it.next();
    let a = snapshot!(it);
    let _ = it.next();
    proof_assert!(it == *a);
}
