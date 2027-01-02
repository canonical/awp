// DIAGNOSTIC ONLY (not a test of the spec): L3's and T5's hint chains cut into one lemma per
// hint, each assuming the hints before it, so that a failing hint is named by its own goal
// (`vc_l3_<i>`, `vc_t5_<i>`). Built from `s-str-iter-pos.rs`; P15 positive tests (`creusot-str-iterator-spec-3.md` §5.1): L1-L10 (the open logic against std's
// examples), T1-T7, T8b, T9, and N4c (the control of N4, §5.2). Every goal is expected to prove.
#![allow(unused_variables, unused_assignments)]
extern crate creusot_std;
use creusot_std::prelude::*;
#[cfg(creusot)]
use creusot_std::std::str_iter::{PendingExt, join_char, rsplitn_char, split_char};

// A test-local helper, proved here: one step of `split_char` on `t.cons(x)` (the tests give their
// strings as literals, whose tails need extensional equality; no claim of P15 is added).
#[logic]
#[ensures(split_char(t.cons(x), c) == if x == c {
    split_char(t, c).cons(Seq::empty())
} else {
    split_char(t, c).tail().cons(split_char(t, c)[0].cons(x))
})]
pub fn split_step(x: char, t: Seq<char>, c: char) {
    proof_assert!(t.cons(x).tail().ext_eq(t));
    proof_assert!(t.cons(x).tail() == t);
}

// A test-local helper, proved here: the elements of a reversed sequence.
#[logic]
#[ensures(s.reverse().len() == s.len())]
#[ensures(forall<i> 0 <= i && i < s.len() ==> s.reverse()[i] == s[s.len() - 1 - i])]
pub fn rev_get(s: Seq<Seq<char>>) {}


#[logic]
#[ensures(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')))]
pub fn l3_0() {

}

#[logic]
#[ensures(seq!['c'] == Seq::<char>::empty().cons('c'))]
pub fn l3_1() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
}

#[logic]
#[ensures(split_step('c', Seq::<char>::empty(), 'X') == ())]
pub fn l3_2() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
}

#[logic]
#[ensures(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()))]
pub fn l3_3() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
}

#[logic]
#[ensures(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty())]
pub fn l3_4() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
}

#[logic]
#[ensures(Seq::<char>::empty().cons('c').ext_eq(seq!['c']))]
pub fn l3_5() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
}

#[logic]
#[ensures(Seq::<char>::empty().cons('c') == seq!['c'])]
pub fn l3_6() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
}

#[logic]
#[ensures(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]))]
pub fn l3_7() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
}

#[logic]
#[ensures(split_char(seq!['c'], 'X') == seq![seq!['c']])]
pub fn l3_8() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
}

#[logic]
#[ensures(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')))]
pub fn l3_9() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
}

#[logic]
#[ensures(seq!['X', 'c'] == seq!['c'].cons('X'))]
pub fn l3_10() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
}

#[logic]
#[ensures(split_step('X', seq!['c'], 'X') == ())]
pub fn l3_11() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
}

#[logic]
#[ensures(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]))]
pub fn l3_12() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
}

#[logic]
#[ensures(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']])]
pub fn l3_13() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
}

#[logic]
#[ensures(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')))]
pub fn l3_14() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
}

#[logic]
#[ensures(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'))]
pub fn l3_15() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
}

#[logic]
#[ensures(split_step('b', seq!['X', 'c'], 'X') == ())]
pub fn l3_16() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]))]
pub fn l3_17() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']])]
pub fn l3_18() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
}

#[logic]
#[ensures(Seq::<char>::empty().cons('b').ext_eq(seq!['b']))]
pub fn l3_19() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
}

#[logic]
#[ensures(Seq::<char>::empty().cons('b') == seq!['b'])]
pub fn l3_20() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
}

#[logic]
#[ensures(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]))]
pub fn l3_21() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
}

#[logic]
#[ensures(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']])]
pub fn l3_22() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
}

#[logic]
#[ensures(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')))]
pub fn l3_23() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
}

#[logic]
#[ensures(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'))]
pub fn l3_24() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
}

#[logic]
#[ensures(split_step('X', seq!['b', 'X', 'c'], 'X') == ())]
pub fn l3_25() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
}

#[logic]
#[ensures(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]))]
pub fn l3_26() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
}

#[logic]
#[ensures(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']])]
pub fn l3_27() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
}

#[logic]
#[ensures(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')))]
pub fn l3_28() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
}

#[logic]
#[ensures(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'))]
pub fn l3_29() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
}

#[logic]
#[ensures(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ())]
pub fn l3_30() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
}

#[logic]
#[ensures(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]))]
pub fn l3_31() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
}

#[logic]
#[ensures(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']])]
pub fn l3_32() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
}

#[logic]
#[ensures(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')))]
pub fn l3_33() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
}

#[logic]
#[ensures(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'))]
pub fn l3_34() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
}

#[logic]
#[ensures(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ())]
pub fn l3_35() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]))]
pub fn l3_36() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']])]
pub fn l3_37() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
}

#[logic]
#[ensures(Seq::<char>::empty().cons('a').ext_eq(seq!['a']))]
pub fn l3_38() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
}

#[logic]
#[ensures(Seq::<char>::empty().cons('a') == seq!['a'])]
pub fn l3_39() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
}

#[logic]
#[ensures(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]))]
pub fn l3_40() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
}

#[logic]
#[ensures(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']])]
pub fn l3_41() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2)]
pub fn l3_42() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a'])]
pub fn l3_43() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty())]
pub fn l3_44() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]))]
pub fn l3_45() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()])]
pub fn l3_46() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
}

#[logic]
#[ensures(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()))]
pub fn l3_47() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
}

#[logic]
#[ensures(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty())]
pub fn l3_48() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]))]
pub fn l3_49() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()])]
pub fn l3_50() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
}

#[logic]
#[ensures(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']))]
pub fn l3_51() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
}

#[logic]
#[ensures(seq!['a'].snoc('X') == seq!['a', 'X'])]
pub fn l3_52() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
}

#[logic]
#[ensures(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']))]
pub fn l3_53() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
}

#[logic]
#[ensures(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X'])]
pub fn l3_54() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
}

#[logic]
#[ensures(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']))]
pub fn l3_55() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
}

#[logic]
#[ensures(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X'])]
pub fn l3_56() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4)]
pub fn l3_57() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a'])]
pub fn l3_58() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty())]
pub fn l3_59() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b'])]
pub fn l3_60() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c'])]
pub fn l3_61() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')))]
pub fn l3_62() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2)]
pub fn l3_63() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2])]
pub fn l3_64() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3])]
pub fn l3_65() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
}

#[logic]
#[ensures(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ())]
pub fn l3_66() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2)]
pub fn l3_67() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1])]
pub fn l3_68() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0])]
pub fn l3_69() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
}

#[logic]
#[ensures(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X'])]
pub fn l3_70() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3)]
pub fn l3_71() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0])]
pub fn l3_72() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1])]
pub fn l3_73() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0]);
}

#[logic]
#[ensures(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[2] == seq!['a', 'X'])]
pub fn l3_74() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1]);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3).len() == 3)]
pub fn l3_75() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[2] == seq!['a', 'X']);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[0] == seq!['c'])]
pub fn l3_76() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[2] == seq!['a', 'X']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3).len() == 3);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[1] == seq!['b'])]
pub fn l3_77() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[2] == seq!['a', 'X']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3).len() == 3);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[0] == seq!['c']);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[2] == seq!['a', 'X'])]
pub fn l3_78() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[2] == seq!['a', 'X']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3).len() == 3);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[0] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[1] == seq!['b']);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3).ext_eq(seq![seq!['c'], seq!['b'], seq!['a', 'X']]))]
pub fn l3_79() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[2] == seq!['a', 'X']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3).len() == 3);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[0] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[1] == seq!['b']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[2] == seq!['a', 'X']);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['c'], seq!['b'], seq!['a', 'X']])]
pub fn l3_80() {
    proof_assert!(seq!['c'].ext_eq(Seq::<char>::empty().cons('c')));
    proof_assert!(seq!['c'] == Seq::<char>::empty().cons('c'));
    proof_assert!(split_step('c', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('c').ext_eq(seq!['c']));
    proof_assert!(Seq::<char>::empty().cons('c') == seq!['c']);
    proof_assert!(split_char(seq!['c'], 'X').ext_eq(seq![seq!['c']]));
    proof_assert!(split_char(seq!['c'], 'X') == seq![seq!['c']]);
    proof_assert!(seq!['X', 'c'].ext_eq(seq!['c'].cons('X')));
    proof_assert!(seq!['X', 'c'] == seq!['c'].cons('X'));
    proof_assert!(split_step('X', seq!['c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['c']]));
    proof_assert!(split_char(seq!['X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['c']]);
    proof_assert!(seq!['b', 'X', 'c'].ext_eq(seq!['X', 'c'].cons('b')));
    proof_assert!(seq!['b', 'X', 'c'] == seq!['X', 'c'].cons('b'));
    proof_assert!(split_step('b', seq!['X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail().ext_eq(seq![seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['c']].tail() == seq![seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X').ext_eq(seq![seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['b', 'X', 'c'], 'X') == seq![seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'b', 'X', 'c'].ext_eq(seq!['b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'b', 'X', 'c'] == seq!['b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'b', 'X', 'c'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b', 'X', 'c'] == seq!['X', 'b', 'X', 'c'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['X', 'X', 'b', 'X', 'c'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'].ext_eq(seq!['X', 'X', 'b', 'X', 'c'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b', 'X', 'c'] == seq!['X', 'X', 'b', 'X', 'c'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b', 'X', 'c'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b'], seq!['c']].tail() == seq![Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2)[1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2).ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2) == seq![seq!['a'], Seq::<char>::empty()]);
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X').ext_eq(Seq::<char>::empty()));
    proof_assert!(join_char(seq![Seq::<char>::empty()], 'X') == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(seq!['a'].snoc('X').ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a'].snoc('X') == seq!['a', 'X']);
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()).ext_eq(seq!['a', 'X']));
    proof_assert!(seq!['a', 'X'].concat(Seq::<char>::empty()) == seq!['a', 'X']);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X').ext_eq(seq!['a', 'X']));
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty()], 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].len() == 4);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][1] == Seq::<char>::empty());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2] == seq!['b']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')));
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][2]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']][3]);
    proof_assert!(rev_get(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)) == ());
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().len() == 2);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4)[0]);
    proof_assert!(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X') == seq!['a', 'X']);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X')).len() == 3);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[0] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[0]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[1] == seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse()[1]);
    proof_assert!(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(2, 4).reverse().snoc(join_char(seq![seq!['a'], Seq::<char>::empty(), seq!['b'], seq!['c']].subsequence(0, 2), 'X'))[2] == seq!['a', 'X']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3).len() == 3);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[0] == seq!['c']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[1] == seq!['b']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)[2] == seq!['a', 'X']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3).ext_eq(seq![seq!['c'], seq!['b'], seq!['a', 'X']]));
}

#[logic]
#[ensures(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')))]
pub fn t5_0() {

}

#[logic]
#[ensures(seq!['4'] == Seq::<char>::empty().cons('4'))]
pub fn t5_1() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
}

#[logic]
#[ensures(split_step('4', Seq::<char>::empty(), '.') == ())]
pub fn t5_2() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
}

#[logic]
#[ensures(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()))]
pub fn t5_3() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
}

#[logic]
#[ensures(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty())]
pub fn t5_4() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
}

#[logic]
#[ensures(Seq::<char>::empty().cons('4').ext_eq(seq!['4']))]
pub fn t5_5() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
}

#[logic]
#[ensures(Seq::<char>::empty().cons('4') == seq!['4'])]
pub fn t5_6() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
}

#[logic]
#[ensures(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]))]
pub fn t5_7() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
}

#[logic]
#[ensures(split_char(seq!['4'], '.') == seq![seq!['4']])]
pub fn t5_8() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
}

#[logic]
#[ensures(seq!['.', '4'].ext_eq(seq!['4'].cons('.')))]
pub fn t5_9() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
}

#[logic]
#[ensures(seq!['.', '4'] == seq!['4'].cons('.'))]
pub fn t5_10() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
}

#[logic]
#[ensures(split_step('.', seq!['4'], '.') == ())]
pub fn t5_11() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
}

#[logic]
#[ensures(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]))]
pub fn t5_12() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
}

#[logic]
#[ensures(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']])]
pub fn t5_13() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
}

#[logic]
#[ensures(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')))]
pub fn t5_14() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
}

#[logic]
#[ensures(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'))]
pub fn t5_15() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
}

#[logic]
#[ensures(split_step('3', seq!['.', '4'], '.') == ())]
pub fn t5_16() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]))]
pub fn t5_17() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']])]
pub fn t5_18() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
}

#[logic]
#[ensures(Seq::<char>::empty().cons('3').ext_eq(seq!['3']))]
pub fn t5_19() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
}

#[logic]
#[ensures(Seq::<char>::empty().cons('3') == seq!['3'])]
pub fn t5_20() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
}

#[logic]
#[ensures(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]))]
pub fn t5_21() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
}

#[logic]
#[ensures(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']])]
pub fn t5_22() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
}

#[logic]
#[ensures(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')))]
pub fn t5_23() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
}

#[logic]
#[ensures(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'))]
pub fn t5_24() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
}

#[logic]
#[ensures(split_step('.', seq!['3', '.', '4'], '.') == ())]
pub fn t5_25() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
}

#[logic]
#[ensures(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]))]
pub fn t5_26() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
}

#[logic]
#[ensures(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']])]
pub fn t5_27() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
}

#[logic]
#[ensures(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')))]
pub fn t5_28() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
}

#[logic]
#[ensures(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'))]
pub fn t5_29() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
}

#[logic]
#[ensures(split_step('2', seq!['.', '3', '.', '4'], '.') == ())]
pub fn t5_30() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]))]
pub fn t5_31() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']])]
pub fn t5_32() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
}

#[logic]
#[ensures(Seq::<char>::empty().cons('2').ext_eq(seq!['2']))]
pub fn t5_33() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
}

#[logic]
#[ensures(Seq::<char>::empty().cons('2') == seq!['2'])]
pub fn t5_34() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
}

#[logic]
#[ensures(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]))]
pub fn t5_35() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
}

#[logic]
#[ensures(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']])]
pub fn t5_36() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
}

#[logic]
#[ensures(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')))]
pub fn t5_37() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
}

#[logic]
#[ensures(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'))]
pub fn t5_38() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
}

#[logic]
#[ensures(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ())]
pub fn t5_39() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
}

#[logic]
#[ensures(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]))]
pub fn t5_40() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
}

#[logic]
#[ensures(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']])]
pub fn t5_41() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
}

#[logic]
#[ensures(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')))]
pub fn t5_42() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
}

#[logic]
#[ensures(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'))]
pub fn t5_43() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
}

#[logic]
#[ensures(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ())]
pub fn t5_44() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]))]
pub fn t5_45() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
}

#[logic]
#[ensures(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']])]
pub fn t5_46() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
}

#[logic]
#[ensures(Seq::<char>::empty().cons('1').ext_eq(seq!['1']))]
pub fn t5_47() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
}

#[logic]
#[ensures(Seq::<char>::empty().cons('1') == seq!['1'])]
pub fn t5_48() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
}

#[logic]
#[ensures(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]))]
pub fn t5_49() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
}

#[logic]
#[ensures(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']])]
pub fn t5_50() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1)]
pub fn t5_51() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1'])]
pub fn t5_52() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]))]
pub fn t5_53() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']])]
pub fn t5_54() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
}

#[logic]
#[ensures(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']))]
pub fn t5_55() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
}

#[logic]
#[ensures(join_char(seq![seq!['1']], '.') == seq!['1'])]
pub fn t5_56() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4)]
pub fn t5_57() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1'])]
pub fn t5_58() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2'])]
pub fn t5_59() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3'])]
pub fn t5_60() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4'])]
pub fn t5_61() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
}

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')))]
pub fn t5_62() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3)]
pub fn t5_63() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1])]
pub fn t5_64() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2])]
pub fn t5_65() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3])]
pub fn t5_66() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
}

#[logic]
#[ensures(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ())]
pub fn t5_67() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3)]
pub fn t5_68() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2])]
pub fn t5_69() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1])]
pub fn t5_70() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0])]
pub fn t5_71() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
}

#[logic]
#[ensures(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1'])]
pub fn t5_72() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4)]
pub fn t5_73() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0])]
pub fn t5_74() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1])]
pub fn t5_75() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2])]
pub fn t5_76() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1]);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[3] == seq!['1'])]
pub fn t5_77() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2]);
}

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5).len() == 4)]
pub fn t5_78() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[3] == seq!['1']);
}

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[0] == seq!['4'])]
pub fn t5_79() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[3] == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5).len() == 4);
}

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[1] == seq!['3'])]
pub fn t5_80() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[3] == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5).len() == 4);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[0] == seq!['4']);
}

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[2] == seq!['2'])]
pub fn t5_81() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[3] == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5).len() == 4);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[0] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[1] == seq!['3']);
}

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[3] == seq!['1'])]
pub fn t5_82() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[3] == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5).len() == 4);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[0] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[1] == seq!['3']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[2] == seq!['2']);
}

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5).ext_eq(seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']]))]
pub fn t5_83() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[3] == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5).len() == 4);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[0] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[1] == seq!['3']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[2] == seq!['2']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[3] == seq!['1']);
}

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']])]
pub fn t5_84() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
    proof_assert!(Seq::<char>::empty().cons('4') == seq!['4']);
    proof_assert!(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]));
    proof_assert!(split_char(seq!['4'], '.') == seq![seq!['4']]);
    proof_assert!(seq!['.', '4'].ext_eq(seq!['4'].cons('.')));
    proof_assert!(seq!['.', '4'] == seq!['4'].cons('.'));
    proof_assert!(split_step('.', seq!['4'], '.') == ());
    proof_assert!(split_char(seq!['.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['4']]));
    proof_assert!(split_char(seq!['.', '4'], '.') == seq![Seq::<char>::empty(), seq!['4']]);
    proof_assert!(seq!['3', '.', '4'].ext_eq(seq!['.', '4'].cons('3')));
    proof_assert!(seq!['3', '.', '4'] == seq!['.', '4'].cons('3'));
    proof_assert!(split_step('3', seq!['.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail().ext_eq(seq![seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['4']].tail() == seq![seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('3').ext_eq(seq!['3']));
    proof_assert!(Seq::<char>::empty().cons('3') == seq!['3']);
    proof_assert!(split_char(seq!['3', '.', '4'], '.').ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['3', '.', '4'], '.') == seq![seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '3', '.', '4'].ext_eq(seq!['3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '3', '.', '4'] == seq!['3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['3'], seq!['4']]);
    proof_assert!(seq!['2', '.', '3', '.', '4'].ext_eq(seq!['.', '3', '.', '4'].cons('2')));
    proof_assert!(seq!['2', '.', '3', '.', '4'] == seq!['.', '3', '.', '4'].cons('2'));
    proof_assert!(split_step('2', seq!['.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['3'], seq!['4']].tail() == seq![seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['2', '.', '3', '.', '4'], '.') == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'].ext_eq(seq!['2', '.', '3', '.', '4'].cons('.')));
    proof_assert!(seq!['.', '2', '.', '3', '.', '4'] == seq!['2', '.', '3', '.', '4'].cons('.'));
    proof_assert!(split_step('.', seq!['2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['.', '2', '.', '3', '.', '4'], '.') == seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'].ext_eq(seq!['.', '2', '.', '3', '.', '4'].cons('1')));
    proof_assert!(seq!['1', '.', '2', '.', '3', '.', '4'] == seq!['.', '2', '.', '3', '.', '4'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2', '.', '3', '.', '4'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail().ext_eq(seq![seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2'], seq!['3'], seq!['4']].tail() == seq![seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.').ext_eq(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]));
    proof_assert!(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')).len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.'))[3] == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5).len() == 4);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[0] == seq!['4']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[1] == seq!['3']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[2] == seq!['2']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5)[3] == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5).ext_eq(seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']]));
}
