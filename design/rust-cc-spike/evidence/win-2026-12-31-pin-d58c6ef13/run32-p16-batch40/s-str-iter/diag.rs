// DIAGNOSTIC ONLY (not a test of the spec): T5's two hint lemmas cut into one lemma per hint,
// each assuming the hints before it, so that a failing hint is named by its own goal
// (`vc_t5_split_<i>`, `vc_t5_rsplitn_<i>`). Built from `s-str-iter-pos.rs`; P15 positive tests (`creusot-str-iterator-spec-3.md` §5.1): L1-L10 (the open logic against std's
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
#[ensures(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')))]
pub fn t5_split_0() {

}

#[logic]
#[ensures(seq!['4'] == Seq::<char>::empty().cons('4'))]
pub fn t5_split_1() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
}

#[logic]
#[ensures(split_step('4', Seq::<char>::empty(), '.') == ())]
pub fn t5_split_2() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
}

#[logic]
#[ensures(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()))]
pub fn t5_split_3() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
}

#[logic]
#[ensures(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty())]
pub fn t5_split_4() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
}

#[logic]
#[ensures(Seq::<char>::empty().cons('4').ext_eq(seq!['4']))]
pub fn t5_split_5() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
}

#[logic]
#[ensures(Seq::<char>::empty().cons('4') == seq!['4'])]
pub fn t5_split_6() {
    proof_assert!(seq!['4'].ext_eq(Seq::<char>::empty().cons('4')));
    proof_assert!(seq!['4'] == Seq::<char>::empty().cons('4'));
    proof_assert!(split_step('4', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('4').ext_eq(seq!['4']));
}

#[logic]
#[ensures(split_char(seq!['4'], '.').ext_eq(seq![seq!['4']]))]
pub fn t5_split_7() {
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
pub fn t5_split_8() {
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
pub fn t5_split_9() {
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
pub fn t5_split_10() {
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
pub fn t5_split_11() {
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
pub fn t5_split_12() {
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
pub fn t5_split_13() {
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
pub fn t5_split_14() {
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
pub fn t5_split_15() {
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
pub fn t5_split_16() {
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
pub fn t5_split_17() {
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
pub fn t5_split_18() {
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
pub fn t5_split_19() {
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
pub fn t5_split_20() {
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
pub fn t5_split_21() {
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
pub fn t5_split_22() {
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
pub fn t5_split_23() {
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
pub fn t5_split_24() {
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
pub fn t5_split_25() {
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
pub fn t5_split_26() {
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
pub fn t5_split_27() {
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
pub fn t5_split_28() {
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
pub fn t5_split_29() {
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
pub fn t5_split_30() {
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
pub fn t5_split_31() {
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
pub fn t5_split_32() {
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
pub fn t5_split_33() {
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
pub fn t5_split_34() {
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
pub fn t5_split_35() {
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
pub fn t5_split_36() {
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
pub fn t5_split_37() {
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
pub fn t5_split_38() {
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
pub fn t5_split_39() {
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
pub fn t5_split_40() {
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
pub fn t5_split_41() {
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
pub fn t5_split_42() {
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
pub fn t5_split_43() {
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
pub fn t5_split_44() {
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
pub fn t5_split_45() {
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
pub fn t5_split_46() {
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
pub fn t5_split_47() {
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
pub fn t5_split_48() {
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
pub fn t5_split_49() {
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
pub fn t5_split_50() {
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
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4)]
pub fn t5_split_51() {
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
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1'])]
pub fn t5_split_52() {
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
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2'])]
pub fn t5_split_53() {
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
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3'])]
pub fn t5_split_54() {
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
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4'])]
pub fn t5_split_55() {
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
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
}

#[logic]
#[ensures(t5_split() == ())]
pub fn t5_rsplitn_0() {

}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1)]
pub fn t5_rsplitn_1() {
    proof_assert!(t5_split() == ());
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1'])]
pub fn t5_rsplitn_2() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]))]
pub fn t5_rsplitn_3() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']])]
pub fn t5_rsplitn_4() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
}

#[logic]
#[ensures(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']))]
pub fn t5_rsplitn_5() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
}

#[logic]
#[ensures(join_char(seq![seq!['1']], '.') == seq!['1'])]
pub fn t5_rsplitn_6() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
}

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')))]
pub fn t5_rsplitn_7() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3)]
pub fn t5_rsplitn_8() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1])]
pub fn t5_rsplitn_9() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2])]
pub fn t5_rsplitn_10() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3])]
pub fn t5_rsplitn_11() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
}

#[logic]
#[ensures(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ())]
pub fn t5_rsplitn_12() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().len() == 3)]
pub fn t5_rsplitn_13() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse().snoc(join_char(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).len() == 3);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[1] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2]);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)) == ());
}

#[logic]
#[ensures(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4).reverse()[0] == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(1, 4)[2])]
pub fn t5_rsplitn_14() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_15() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_16() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_17() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_18() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_19() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_20() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_21() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_22() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_23() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_24() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_25() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_26() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_27() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_28() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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
pub fn t5_rsplitn_29() {
    proof_assert!(t5_split() == ());
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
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

#[logic]
#[ensures(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']])]
pub fn t5_split() {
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
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']].len() == 4);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][1] == seq!['2']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][2] == seq!['3']);
    proof_assert!(seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']][3] == seq!['4']);
}
