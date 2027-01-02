// P15 positive tests (`creusot-str-iterator-spec-3.md` §5.1): L1-L10 (the open logic against std's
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

// ---------- L1-L10: the open logic on literal sequences ----------

#[logic]
#[ensures(split_char(Seq::empty(), 'X') == Seq::singleton(Seq::empty()))]
pub fn l1() {}

#[logic]
#[ensures(split_char(seq!['a', 'X', 'X', 'b'], 'X') == seq![seq!['a'], Seq::empty(), seq!['b']])]
pub fn l2() {
    proof_assert!(seq!['b'].ext_eq(Seq::<char>::empty().cons('b')));
    proof_assert!(seq!['b'] == Seq::<char>::empty().cons('b'));
    proof_assert!(split_step('b', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b'], 'X').ext_eq(seq![seq!['b']]));
    proof_assert!(split_char(seq!['b'], 'X') == seq![seq!['b']]);
    proof_assert!(seq!['X', 'b'].ext_eq(seq!['b'].cons('X')));
    proof_assert!(seq!['X', 'b'] == seq!['b'].cons('X'));
    proof_assert!(split_step('X', seq!['b'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b']]));
    proof_assert!(split_char(seq!['X', 'b'], 'X') == seq![Seq::<char>::empty(), seq!['b']]);
    proof_assert!(seq!['X', 'X', 'b'].ext_eq(seq!['X', 'b'].cons('X')));
    proof_assert!(seq!['X', 'X', 'b'] == seq!['X', 'b'].cons('X'));
    proof_assert!(split_step('X', seq!['X', 'b'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'X', 'b'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b']]));
    proof_assert!(split_char(seq!['X', 'X', 'b'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b']]);
    proof_assert!(seq!['a', 'X', 'X', 'b'].ext_eq(seq!['X', 'X', 'b'].cons('a')));
    proof_assert!(seq!['a', 'X', 'X', 'b'] == seq!['X', 'X', 'b'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'X', 'b'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b']].tail().ext_eq(seq![Seq::<char>::empty(), seq!['b']]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty(), seq!['b']].tail() == seq![Seq::<char>::empty(), seq!['b']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty(), seq!['b']]));
    proof_assert!(split_char(seq!['a', 'X', 'X', 'b'], 'X') == seq![seq!['a'], Seq::<char>::empty(), seq!['b']]);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3)
    == seq![seq!['c'], seq!['b'], seq!['a', 'X']])]
pub fn l3() {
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
    proof_assert!(rsplitn_char(seq!['a', 'X', 'X', 'b', 'X', 'c'], 'X', 3) == seq![seq!['c'], seq!['b'], seq!['a', 'X']]);
}

#[logic]
#[ensures(rsplitn_char(h, c, 0) == Seq::empty())]
#[ensures(rsplitn_char(h, c, 1) == seq![h])]
pub fn l4(h: Seq<char>, c: char) {
    creusot_std::std::str_iter::split_join(h, c);
    let p = split_char(h, c);
    proof_assert!(p.subsequence(0, p.len()).ext_eq(p));
    proof_assert!(p.subsequence(0, p.len()) == p);
    proof_assert!(p.subsequence(p.len(), p.len()).ext_eq(Seq::empty()));
    proof_assert!(p.subsequence(p.len(), p.len()) == Seq::empty());
    proof_assert!(Seq::<Seq<char>>::empty().reverse().ext_eq(Seq::empty()));
    proof_assert!(Seq::<Seq<char>>::empty().reverse() == Seq::empty());
    proof_assert!(Seq::<Seq<char>>::empty().snoc(join_char(p, c)).ext_eq(seq![h]));
    proof_assert!(Seq::<Seq<char>>::empty().snoc(join_char(p, c)) == seq![h]);
}

#[logic]
#[ensures(split_char(seq!['X'], 'X') == seq![Seq::empty(), Seq::empty()])]
pub fn l5() {}

#[logic]
#[ensures(split_char(seq!['a', 'X'], 'X') == seq![seq!['a'], Seq::empty()])]
pub fn l6() {
    proof_assert!(seq!['X'].ext_eq(Seq::<char>::empty().cons('X')));
    proof_assert!(seq!['X'] == Seq::<char>::empty().cons('X'));
    proof_assert!(split_step('X', Seq::<char>::empty(), 'X') == ());
    proof_assert!(split_char(seq!['X'], 'X').ext_eq(seq![Seq::<char>::empty(), Seq::<char>::empty()]));
    proof_assert!(split_char(seq!['X'], 'X') == seq![Seq::<char>::empty(), Seq::<char>::empty()]);
    proof_assert!(seq!['a', 'X'].ext_eq(seq!['X'].cons('a')));
    proof_assert!(seq!['a', 'X'] == seq!['X'].cons('a'));
    proof_assert!(split_step('a', seq!['X'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty()].tail().ext_eq(seq![Seq::<char>::empty()]));
    proof_assert!(seq![Seq::<char>::empty(), Seq::<char>::empty()].tail() == seq![Seq::<char>::empty()]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X'], 'X').ext_eq(seq![seq!['a'], Seq::<char>::empty()]));
    proof_assert!(split_char(seq!['a', 'X'], 'X') == seq![seq!['a'], Seq::<char>::empty()]);
}

#[logic]
#[ensures(split_char(seq!['X', 'a'], 'X') == seq![Seq::empty(), seq!['a']])]
pub fn l7() {
    proof_assert!(seq!['a'].ext_eq(Seq::<char>::empty().cons('a')));
    proof_assert!(seq!['a'] == Seq::<char>::empty().cons('a'));
    proof_assert!(split_step('a', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a'], 'X').ext_eq(seq![seq!['a']]));
    proof_assert!(split_char(seq!['a'], 'X') == seq![seq!['a']]);
    proof_assert!(seq!['X', 'a'].ext_eq(seq!['a'].cons('X')));
    proof_assert!(seq!['X', 'a'] == seq!['a'].cons('X'));
    proof_assert!(split_step('X', seq!['a'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'a'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['a']]));
    proof_assert!(split_char(seq!['X', 'a'], 'X') == seq![Seq::<char>::empty(), seq!['a']]);
}

#[logic]
#[ensures(rsplitn_char(seq!['a'], 'X', 5) == seq![seq!['a']])]
pub fn l8() {
    proof_assert!(seq!['a'].ext_eq(Seq::<char>::empty().cons('a')));
    proof_assert!(seq!['a'] == Seq::<char>::empty().cons('a'));
    proof_assert!(split_step('a', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a'], 'X').ext_eq(seq![seq!['a']]));
    proof_assert!(split_char(seq!['a'], 'X') == seq![seq!['a']]);
    proof_assert!(Seq::<Seq<char>>::empty().reverse().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(Seq::<Seq<char>>::empty().reverse() == Seq::<Seq<char>>::empty());
    proof_assert!(join_char(seq![seq!['a']], 'X').ext_eq(seq!['a']));
    proof_assert!(join_char(seq![seq!['a']], 'X') == seq!['a']);
    proof_assert!(Seq::<Seq<char>>::empty().snoc(seq!['a']).ext_eq(seq![seq!['a']]));
    proof_assert!(Seq::<Seq<char>>::empty().snoc(seq!['a']) == seq![seq!['a']]);
    proof_assert!(seq![seq!['a']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['a']].subsequence(0, 1)[0] == seq!['a']);
    proof_assert!(seq![seq!['a']].subsequence(0, 1).ext_eq(seq![seq!['a']]));
    proof_assert!(seq![seq!['a']].subsequence(0, 1) == seq![seq!['a']]);
    proof_assert!(seq![seq!['a']].len() == 1);
    proof_assert!(seq![seq!['a']][0] == seq!['a']);
    proof_assert!(rsplitn_char(seq!['a'], 'X', 5) == seq![seq!['a']].subsequence(1, 1).reverse().snoc(join_char(seq![seq!['a']].subsequence(0, 1), 'X')));
    proof_assert!(seq![seq!['a']].subsequence(1, 1).len() == 0);
    proof_assert!(rev_get(seq![seq!['a']].subsequence(1, 1)) == ());
    proof_assert!(seq![seq!['a']].subsequence(1, 1).reverse().len() == 0);
    proof_assert!(join_char(seq![seq!['a']].subsequence(0, 1), 'X') == seq!['a']);
    proof_assert!(seq![seq!['a']].subsequence(1, 1).reverse().snoc(join_char(seq![seq!['a']].subsequence(0, 1), 'X')).len() == 1);
    proof_assert!(seq![seq!['a']].subsequence(1, 1).reverse().snoc(join_char(seq![seq!['a']].subsequence(0, 1), 'X'))[0] == seq!['a']);
    proof_assert!(rsplitn_char(seq!['a'], 'X', 5).len() == 1);
    proof_assert!(rsplitn_char(seq!['a'], 'X', 5)[0] == seq!['a']);
    proof_assert!(rsplitn_char(seq!['a'], 'X', 5).ext_eq(seq![seq!['a']]));
    proof_assert!(rsplitn_char(seq!['a'], 'X', 5) == seq![seq!['a']]);
}

#[logic]
#[ensures(rsplitn_char(seq!['a', 'X', 'b'], 'X', 2) == seq![seq!['b'], seq!['a']])]
pub fn l9() {
    proof_assert!(seq!['b'].ext_eq(Seq::<char>::empty().cons('b')));
    proof_assert!(seq!['b'] == Seq::<char>::empty().cons('b'));
    proof_assert!(split_step('b', Seq::<char>::empty(), 'X') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b'], 'X').ext_eq(seq![seq!['b']]));
    proof_assert!(split_char(seq!['b'], 'X') == seq![seq!['b']]);
    proof_assert!(seq!['X', 'b'].ext_eq(seq!['b'].cons('X')));
    proof_assert!(seq!['X', 'b'] == seq!['b'].cons('X'));
    proof_assert!(split_step('X', seq!['b'], 'X') == ());
    proof_assert!(split_char(seq!['X', 'b'], 'X').ext_eq(seq![Seq::<char>::empty(), seq!['b']]));
    proof_assert!(split_char(seq!['X', 'b'], 'X') == seq![Seq::<char>::empty(), seq!['b']]);
    proof_assert!(seq!['a', 'X', 'b'].ext_eq(seq!['X', 'b'].cons('a')));
    proof_assert!(seq!['a', 'X', 'b'] == seq!['X', 'b'].cons('a'));
    proof_assert!(split_step('a', seq!['X', 'b'], 'X') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['b']].tail().ext_eq(seq![seq!['b']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['b']].tail() == seq![seq!['b']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', 'X', 'b'], 'X').ext_eq(seq![seq!['a'], seq!['b']]));
    proof_assert!(split_char(seq!['a', 'X', 'b'], 'X') == seq![seq!['a'], seq!['b']]);
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(0, 1)[0] == seq!['a']);
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(0, 1).ext_eq(seq![seq!['a']]));
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(0, 1) == seq![seq!['a']]);
    proof_assert!(join_char(seq![seq!['a']], 'X').ext_eq(seq!['a']));
    proof_assert!(join_char(seq![seq!['a']], 'X') == seq!['a']);
    proof_assert!(seq![seq!['a'], seq!['b']].len() == 2);
    proof_assert!(seq![seq!['a'], seq!['b']][0] == seq!['a']);
    proof_assert!(seq![seq!['a'], seq!['b']][1] == seq!['b']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'b'], 'X', 2) == seq![seq!['a'], seq!['b']].subsequence(1, 2).reverse().snoc(join_char(seq![seq!['a'], seq!['b']].subsequence(0, 1), 'X')));
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(1, 2).len() == 1);
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(1, 2)[0] == seq![seq!['a'], seq!['b']][1]);
    proof_assert!(rev_get(seq![seq!['a'], seq!['b']].subsequence(1, 2)) == ());
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(1, 2).reverse().len() == 1);
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(1, 2).reverse()[0] == seq![seq!['a'], seq!['b']].subsequence(1, 2)[0]);
    proof_assert!(join_char(seq![seq!['a'], seq!['b']].subsequence(0, 1), 'X') == seq!['a']);
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(1, 2).reverse().snoc(join_char(seq![seq!['a'], seq!['b']].subsequence(0, 1), 'X')).len() == 2);
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(1, 2).reverse().snoc(join_char(seq![seq!['a'], seq!['b']].subsequence(0, 1), 'X'))[0] == seq![seq!['a'], seq!['b']].subsequence(1, 2).reverse()[0]);
    proof_assert!(seq![seq!['a'], seq!['b']].subsequence(1, 2).reverse().snoc(join_char(seq![seq!['a'], seq!['b']].subsequence(0, 1), 'X'))[1] == seq!['a']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'b'], 'X', 2).len() == 2);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'b'], 'X', 2)[0] == seq!['b']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'b'], 'X', 2)[1] == seq!['a']);
    proof_assert!(rsplitn_char(seq!['a', 'X', 'b'], 'X', 2).ext_eq(seq![seq!['b'], seq!['a']]));
    proof_assert!(rsplitn_char(seq!['a', 'X', 'b'], 'X', 2) == seq![seq!['b'], seq!['a']]);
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
    proof_assert!(seq!['b'].ext_eq(Seq::<char>::empty().cons('b')));
    proof_assert!(seq!['b'] == Seq::<char>::empty().cons('b'));
    proof_assert!(split_step('b', Seq::<char>::empty(), ':') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b'], ':').ext_eq(seq![seq!['b']]));
    proof_assert!(split_char(seq!['b'], ':') == seq![seq!['b']]);
    proof_assert!(seq![':', 'b'].ext_eq(seq!['b'].cons(':')));
    proof_assert!(seq![':', 'b'] == seq!['b'].cons(':'));
    proof_assert!(split_step(':', seq!['b'], ':') == ());
    proof_assert!(split_char(seq![':', 'b'], ':').ext_eq(seq![Seq::<char>::empty(), seq!['b']]));
    proof_assert!(split_char(seq![':', 'b'], ':') == seq![Seq::<char>::empty(), seq!['b']]);
    proof_assert!(seq!['a', ':', 'b'].ext_eq(seq![':', 'b'].cons('a')));
    proof_assert!(seq!['a', ':', 'b'] == seq![':', 'b'].cons('a'));
    proof_assert!(split_step('a', seq![':', 'b'], ':') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['b']].tail().ext_eq(seq![seq!['b']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['b']].tail() == seq![seq!['b']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', ':', 'b'], ':').ext_eq(seq![seq!['a'], seq!['b']]));
    proof_assert!(split_char(seq!['a', ':', 'b'], ':') == seq![seq!['a'], seq!['b']]);
    let mut it = s.split(':');
    proof_assert!(it.pending().len() == 2);
    proof_assert!(it.pending()[0] == seq!['a']);
    proof_assert!(it.pending()[1] == seq!['b']);
    proof_assert!(it.pending().ext_eq(seq![seq!['a'], seq!['b']]));
    proof_assert!(it.pending() == seq![seq!['a'], seq!['b']]);
    let x = it.next();
    proof_assert!(it.pending().len() == 1);
    proof_assert!(it.pending()[0] == seq!['b']);
    proof_assert!(it.pending().ext_eq(seq![seq!['b']]));
    proof_assert!(it.pending() == seq![seq!['b']]);
    let y = it.next();
    proof_assert!(it.pending().len() == 0);
    proof_assert!(it.pending().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(it.pending() == Seq::<Seq<char>>::empty());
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

// T5's hints, moved into two proved lemmas so that the function's own context stays small
// (batch36: with all of them inline, the hints after the first `join_char` one time out at 10 s).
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

#[logic]
#[ensures(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']])]
pub fn t5_rsplitn() {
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
    proof_assert!(rsplitn_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.', 5) == seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']]);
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
    proof_assert!(t5_rsplitn() == ());
    let mut it = s.rsplitn(5, '.');
    proof_assert!(it.pending().len() == 4);
    proof_assert!(it.pending()[0] == seq!['4']);
    proof_assert!(it.pending()[1] == seq!['3']);
    proof_assert!(it.pending()[2] == seq!['2']);
    proof_assert!(it.pending()[3] == seq!['1']);
    proof_assert!(it.pending().ext_eq(seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']]));
    proof_assert!(it.pending() == seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']]);
    let a = it.next();
    proof_assert!(it.pending().len() == 3);
    proof_assert!(it.pending()[0] == seq!['3']);
    proof_assert!(it.pending()[1] == seq!['2']);
    proof_assert!(it.pending()[2] == seq!['1']);
    proof_assert!(it.pending().ext_eq(seq![seq!['3'], seq!['2'], seq!['1']]));
    proof_assert!(it.pending() == seq![seq!['3'], seq!['2'], seq!['1']]);
    let b = it.next();
    proof_assert!(it.pending().len() == 2);
    proof_assert!(it.pending()[0] == seq!['2']);
    proof_assert!(it.pending()[1] == seq!['1']);
    proof_assert!(it.pending().ext_eq(seq![seq!['2'], seq!['1']]));
    proof_assert!(it.pending() == seq![seq!['2'], seq!['1']]);
    let c = it.next();
    proof_assert!(it.pending().len() == 1);
    proof_assert!(it.pending()[0] == seq!['1']);
    proof_assert!(it.pending().ext_eq(seq![seq!['1']]));
    proof_assert!(it.pending() == seq![seq!['1']]);
    let d = it.next();
    proof_assert!(it.pending().len() == 0);
    proof_assert!(it.pending().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(it.pending() == Seq::<Seq<char>>::empty());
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
    proof_assert!(seq!['2'].ext_eq(Seq::<char>::empty().cons('2')));
    proof_assert!(seq!['2'] == Seq::<char>::empty().cons('2'));
    proof_assert!(split_step('2', Seq::<char>::empty(), '.') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('2').ext_eq(seq!['2']));
    proof_assert!(Seq::<char>::empty().cons('2') == seq!['2']);
    proof_assert!(split_char(seq!['2'], '.').ext_eq(seq![seq!['2']]));
    proof_assert!(split_char(seq!['2'], '.') == seq![seq!['2']]);
    proof_assert!(seq!['.', '2'].ext_eq(seq!['2'].cons('.')));
    proof_assert!(seq!['.', '2'] == seq!['2'].cons('.'));
    proof_assert!(split_step('.', seq!['2'], '.') == ());
    proof_assert!(split_char(seq!['.', '2'], '.').ext_eq(seq![Seq::<char>::empty(), seq!['2']]));
    proof_assert!(split_char(seq!['.', '2'], '.') == seq![Seq::<char>::empty(), seq!['2']]);
    proof_assert!(seq!['1', '.', '2'].ext_eq(seq!['.', '2'].cons('1')));
    proof_assert!(seq!['1', '.', '2'] == seq!['.', '2'].cons('1'));
    proof_assert!(split_step('1', seq!['.', '2'], '.') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['2']].tail().ext_eq(seq![seq!['2']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['2']].tail() == seq![seq!['2']]);
    proof_assert!(Seq::<char>::empty().cons('1').ext_eq(seq!['1']));
    proof_assert!(Seq::<char>::empty().cons('1') == seq!['1']);
    proof_assert!(split_char(seq!['1', '.', '2'], '.').ext_eq(seq![seq!['1'], seq!['2']]));
    proof_assert!(split_char(seq!['1', '.', '2'], '.') == seq![seq!['1'], seq!['2']]);
    proof_assert!(join_char(seq![seq!['1']], '.').ext_eq(seq!['1']));
    proof_assert!(join_char(seq![seq!['1']], '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(0, 1).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(0, 1)[0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(0, 1).ext_eq(seq![seq!['1']]));
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(0, 1) == seq![seq!['1']]);
    proof_assert!(seq![seq!['1'], seq!['2']].len() == 2);
    proof_assert!(seq![seq!['1'], seq!['2']][0] == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2']][1] == seq!['2']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2'], '.', 5) == seq![seq!['1'], seq!['2']].subsequence(1, 2).reverse().snoc(join_char(seq![seq!['1'], seq!['2']].subsequence(0, 1), '.')));
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(1, 2).len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(1, 2)[0] == seq![seq!['1'], seq!['2']][1]);
    proof_assert!(rev_get(seq![seq!['1'], seq!['2']].subsequence(1, 2)) == ());
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(1, 2).reverse().len() == 1);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(1, 2).reverse()[0] == seq![seq!['1'], seq!['2']].subsequence(1, 2)[0]);
    proof_assert!(join_char(seq![seq!['1'], seq!['2']].subsequence(0, 1), '.') == seq!['1']);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(1, 2).reverse().snoc(join_char(seq![seq!['1'], seq!['2']].subsequence(0, 1), '.')).len() == 2);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(1, 2).reverse().snoc(join_char(seq![seq!['1'], seq!['2']].subsequence(0, 1), '.'))[0] == seq![seq!['1'], seq!['2']].subsequence(1, 2).reverse()[0]);
    proof_assert!(seq![seq!['1'], seq!['2']].subsequence(1, 2).reverse().snoc(join_char(seq![seq!['1'], seq!['2']].subsequence(0, 1), '.'))[1] == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2'], '.', 5).len() == 2);
    proof_assert!(rsplitn_char(seq!['1', '.', '2'], '.', 5)[0] == seq!['2']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2'], '.', 5)[1] == seq!['1']);
    proof_assert!(rsplitn_char(seq!['1', '.', '2'], '.', 5).ext_eq(seq![seq!['2'], seq!['1']]));
    proof_assert!(rsplitn_char(seq!['1', '.', '2'], '.', 5) == seq![seq!['2'], seq!['1']]);
    let mut it = s.rsplitn(5, '.');
    proof_assert!(it.pending().len() == 2);
    proof_assert!(it.pending()[0] == seq!['2']);
    proof_assert!(it.pending()[1] == seq!['1']);
    let a = (&mut it).take(1).next();
    proof_assert!(it.pending().len() == 1);
    proof_assert!(it.pending()[0] == seq!['1']);
    let b = it.next();
    (a, b)
}

// T7 (`Map` and `collect` on `Split`, site S4's shape)
#[requires(s@ == seq!['a', ' ', 'b'])]
#[ensures(result@.len() == 2)]
pub fn t7(s: &str) -> Vec<usize> {
    proof_assert!(seq!['b'].ext_eq(Seq::<char>::empty().cons('b')));
    proof_assert!(seq!['b'] == Seq::<char>::empty().cons('b'));
    proof_assert!(split_step('b', Seq::<char>::empty(), ' ') == ());
    proof_assert!(seq![Seq::<char>::empty()].tail().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(seq![Seq::<char>::empty()].tail() == Seq::<Seq<char>>::empty());
    proof_assert!(Seq::<char>::empty().cons('b').ext_eq(seq!['b']));
    proof_assert!(Seq::<char>::empty().cons('b') == seq!['b']);
    proof_assert!(split_char(seq!['b'], ' ').ext_eq(seq![seq!['b']]));
    proof_assert!(split_char(seq!['b'], ' ') == seq![seq!['b']]);
    proof_assert!(seq![' ', 'b'].ext_eq(seq!['b'].cons(' ')));
    proof_assert!(seq![' ', 'b'] == seq!['b'].cons(' '));
    proof_assert!(split_step(' ', seq!['b'], ' ') == ());
    proof_assert!(split_char(seq![' ', 'b'], ' ').ext_eq(seq![Seq::<char>::empty(), seq!['b']]));
    proof_assert!(split_char(seq![' ', 'b'], ' ') == seq![Seq::<char>::empty(), seq!['b']]);
    proof_assert!(seq!['a', ' ', 'b'].ext_eq(seq![' ', 'b'].cons('a')));
    proof_assert!(seq!['a', ' ', 'b'] == seq![' ', 'b'].cons('a'));
    proof_assert!(split_step('a', seq![' ', 'b'], ' ') == ());
    proof_assert!(seq![Seq::<char>::empty(), seq!['b']].tail().ext_eq(seq![seq!['b']]));
    proof_assert!(seq![Seq::<char>::empty(), seq!['b']].tail() == seq![seq!['b']]);
    proof_assert!(Seq::<char>::empty().cons('a').ext_eq(seq!['a']));
    proof_assert!(Seq::<char>::empty().cons('a') == seq!['a']);
    proof_assert!(split_char(seq!['a', ' ', 'b'], ' ').ext_eq(seq![seq!['a'], seq!['b']]));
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
