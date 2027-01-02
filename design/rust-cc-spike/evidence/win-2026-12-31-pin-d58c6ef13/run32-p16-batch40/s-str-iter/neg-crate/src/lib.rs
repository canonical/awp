// P15 must-not-prove tests (`creusot-str-iterator-spec-3.md` §5.2): N1-N5, N11, N12, N16-N19, one
// function each, so that the failing goals are exactly `vc_n1` ... `vc_n19`. Each is the twin of a
// positive test of `s-str-iter-pos.rs` with one claim made false, and calls no unspecified function,
// so that its failure comes from the claim, not from an unrelated `requires false`.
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

// N1, twin of T4 (with T4's hints up to its first `next`, impl review 1 n5): the first piece
// claimed to be `b`
#[requires(s@ == seq!['a', ':', 'b'])]
#[ensures(match result { Some(x) => x@ == seq!['b'], None => true })]
pub fn n1<'a>(s: &'a str) -> Option<&'a str> {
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
    x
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

// N11's hints, moved into two proved lemmas so that the function's own context stays small
// (batch36: with all of them inline, the hints after the first `join_char` one time out at 10 s).
#[logic]
#[ensures(split_char(seq!['1', '.', '2', '.', '3', '.', '4'], '.') == seq![seq!['1'], seq!['2'], seq!['3'], seq!['4']])]
pub fn n11_split() {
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
pub fn n11_rsplitn() {
    proof_assert!(n11_split() == ());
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

// N11, twin of T5: `rsplitn(5, '.')` claimed to give five items
#[requires(s@ == seq!['1', '.', '2', '.', '3', '.', '4'])]
#[ensures(result)]
pub fn n11(s: &str) -> bool {
    proof_assert!(n11_rsplitn() == ());
    let mut it = s.rsplitn(5, '.');
    proof_assert!(it.pending().len() == 4);
    proof_assert!(it.pending()[0] == seq!['4']);
    proof_assert!(it.pending()[1] == seq!['3']);
    proof_assert!(it.pending()[2] == seq!['2']);
    proof_assert!(it.pending()[3] == seq!['1']);
    proof_assert!(it.pending().ext_eq(seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']]));
    proof_assert!(it.pending() == seq![seq!['4'], seq!['3'], seq!['2'], seq!['1']]);
    let _ = it.next();
    proof_assert!(it.pending().len() == 3);
    proof_assert!(it.pending()[0] == seq!['3']);
    proof_assert!(it.pending()[1] == seq!['2']);
    proof_assert!(it.pending()[2] == seq!['1']);
    proof_assert!(it.pending().ext_eq(seq![seq!['3'], seq!['2'], seq!['1']]));
    proof_assert!(it.pending() == seq![seq!['3'], seq!['2'], seq!['1']]);
    let _ = it.next();
    proof_assert!(it.pending().len() == 2);
    proof_assert!(it.pending()[0] == seq!['2']);
    proof_assert!(it.pending()[1] == seq!['1']);
    proof_assert!(it.pending().ext_eq(seq![seq!['2'], seq!['1']]));
    proof_assert!(it.pending() == seq![seq!['2'], seq!['1']]);
    let _ = it.next();
    proof_assert!(it.pending().len() == 1);
    proof_assert!(it.pending()[0] == seq!['1']);
    proof_assert!(it.pending().ext_eq(seq![seq!['1']]));
    proof_assert!(it.pending() == seq![seq!['1']]);
    let _ = it.next();
    proof_assert!(it.pending().len() == 0);
    proof_assert!(it.pending().ext_eq(Seq::<Seq<char>>::empty()));
    proof_assert!(it.pending() == Seq::<Seq<char>>::empty());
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
    it.next()
}

// N19, twin of T7: three pieces claimed
#[requires(s@ == seq!['a', ' ', 'b'])]
#[ensures(result@.len() == 3)]
pub fn n19(s: &str) -> Vec<usize> {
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
