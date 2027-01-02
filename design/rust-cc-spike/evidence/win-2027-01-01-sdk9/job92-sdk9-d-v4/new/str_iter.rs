//! Models of the `str` iterators `Chars`, `Split<'_, char>` and `RSplitN<'_, char>`, and
//! specifications of `str::chars`, `str::split` and `str::rsplitn` with a `char` pattern
//! (awp patch P15, `design/creusot-str-iterator-spec-3.md`).
//!
//! The module exists only under `cfg(creusot)`: `Split<'a, P>` cannot be named without
//! `P: Pattern`, which is unstable (feature `pattern`).
use crate::prelude::*;
use core::str::{
    Chars, RSplitN, Split,
    pattern::{Pattern, ReverseSearcher},
};

// ---------------------------------------------------------------------------------------------
// The open logic: what `split` and `rsplitn` return (spec §2.1). Not trusted.
// ---------------------------------------------------------------------------------------------

/// The pieces of `h` between the occurrences of `c`, as `h.split(c)` yields them.
#[logic(open)]
#[variant(h.len())]
#[ensures(result.len() >= 1)]
pub fn split_char(h: Seq<char>, c: char) -> Seq<Seq<char>> {
    if h.len() == 0 {
        Seq::singleton(Seq::empty())
    } else {
        let p = split_char(h.tail(), c);
        if h[0] == c { p.cons(Seq::empty()) } else { p.tail().cons(p[0].cons(h[0])) }
    }
}

/// The pieces joined back with `c` between them.
#[logic(open)]
#[variant(ps.len())]
pub fn join_char(ps: Seq<Seq<char>>, c: char) -> Seq<char> {
    if ps.len() == 0 {
        Seq::empty()
    } else if ps.len() == 1 {
        ps[0]
    } else {
        ps[0].snoc(c).concat(join_char(ps.tail(), c))
    }
}

/// What `h.rsplitn(n, c)` yields: the last `m = min(n - 1, k)` pieces, last first, then the rest
/// joined.
#[logic(open)]
pub fn rsplitn_char(h: Seq<char>, c: char, n: Int) -> Seq<Seq<char>> {
    if n <= 0 {
        Seq::empty()
    } else {
        let p = split_char(h, c);
        let k = p.len() - 1;
        let m = if n - 1 < k { n - 1 } else { k };
        p.subsequence(k - m + 1, k + 1).reverse().snoc(join_char(p.subsequence(0, k - m + 1), c))
    }
}

// ---------------------------------------------------------------------------------------------
// Lemmas (spec §2.1), proved: never trusted.
// ---------------------------------------------------------------------------------------------

/// Helper: prepending a char to the first piece prepends it to the join.
#[logic]
#[requires(p.len() >= 1)]
#[ensures(join_char(p.tail().cons(p[0].cons(x)), c) == join_char(p, c).cons(x))]
pub fn join_cons_head(p: Seq<Seq<char>>, x: char, c: char) {
    proof_assert!(p.tail().cons(p[0].cons(x)).tail() == p.tail());
    proof_assert!(p.tail().cons(p[0].cons(x))[0] == p[0].cons(x));
    proof_assert!(p.tail().cons(p[0].cons(x)).len() == p.len());
    // hints only (the shipped provers, creusot-sdk-plan.md R6): one unfolding of `join_char` on
    // each side, then `cons` moved past `snoc` and `concat`
    proof_assert!(p.len() == 1 ==> (join_char(p.tail().cons(p[0].cons(x)), c) == p[0].cons(x) && join_char(p, c) == p[0]));
    proof_assert!(p.len() >= 2 ==> join_char(p.tail().cons(p[0].cons(x)), c) == p[0].cons(x).snoc(c).concat(join_char(p.tail(), c)));
    proof_assert!(p.len() >= 2 ==> join_char(p, c) == p[0].snoc(c).concat(join_char(p.tail(), c)));
    proof_assert!(p[0].cons(x).snoc(c).ext_eq(p[0].snoc(c).cons(x)));
    proof_assert!(p[0].snoc(c).cons(x).concat(join_char(p.tail(), c)).ext_eq(p[0].snoc(c).concat(join_char(p.tail(), c)).cons(x)));
}

/// Helper: prepending an empty piece prepends the separator to the join.
#[logic]
#[requires(p.len() >= 1)]
#[ensures(join_char(p.cons(Seq::empty()), c) == join_char(p, c).cons(c))]
pub fn join_cons_empty(p: Seq<Seq<char>>, c: char) {
    proof_assert!(p.cons(Seq::empty()).tail() == p);
    proof_assert!(Seq::<char>::empty().snoc(c) == Seq::singleton(c));
}

/// `split_join`: the pieces joined with `c` give `h` back.
#[logic]
#[variant(h.len())]
#[ensures(join_char(split_char(h, c), c) == h)]
pub fn split_join(h: Seq<char>, c: char) {
    if h.len() > 0 {
        split_join(h.tail(), c);
        let p = split_char(h.tail(), c);
        proof_assert!(h == h.tail().cons(h[0]));
        if h[0] == c {
            join_cons_empty(p, c);
        } else {
            join_cons_head(p, h[0], c);
        }
    }
}

/// `split_no_sep`: no piece contains `c`.
#[logic]
#[variant(h.len())]
#[ensures(forall<j> 0 <= j && j < split_char(h, c).len() ==> !split_char(h, c)[j].contains(c))]
pub fn split_no_sep(h: Seq<char>, c: char) {
    if h.len() > 0 {
        split_no_sep(h.tail(), c);
    }
}

/// Helper: the join of a concatenation of two non-empty sequences of pieces.
#[logic]
#[variant(a.len())]
#[requires(a.len() >= 1 && b.len() >= 1)]
#[ensures(join_char(a.concat(b), c) == join_char(a, c).snoc(c).concat(join_char(b, c)))]
pub fn join_concat(a: Seq<Seq<char>>, b: Seq<Seq<char>>, c: char) {
    proof_assert!(a.concat(b).len() >= 2);
    proof_assert!(a.concat(b)[0] == a[0]);
    if a.len() >= 2 {
        proof_assert!(a.concat(b).tail() == a.tail().concat(b));
        join_concat(a.tail(), b, c);
        // hints only (the shipped provers, creusot-sdk-plan.md R6): with x = a[0].snoc(c),
        // y = join_char(a.tail(), c), z = join_char(b, c) and w = [c] ++ z: one unfolding of
        // `join_char` on each side, `snoc` as a concatenation, then `Seq::concat_assoc` (proved
        // upstream), one rewriting a step
        proof_assert!(
            join_char(a.concat(b), c) == a[0].snoc(c).concat(join_char(a.tail().concat(b), c))
        );
        proof_assert!(join_char(a, c) == a[0].snoc(c).concat(join_char(a.tail(), c)));
        proof_assert!(join_char(a.tail(), c).snoc(c).ext_eq(join_char(a.tail(), c).concat(Seq::singleton(c))));
        proof_assert!(a[0].snoc(c).concat(join_char(a.tail(), c)).snoc(c).ext_eq(a[0].snoc(c).concat(join_char(a.tail(), c)).concat(Seq::singleton(c))));
        Seq::concat_assoc(join_char(a.tail(), c), Seq::singleton(c), join_char(b, c));
        Seq::concat_assoc(a[0].snoc(c), join_char(a.tail(), c), Seq::singleton(c).concat(join_char(b, c)));
        Seq::concat_assoc(a[0].snoc(c).concat(join_char(a.tail(), c)), Seq::singleton(c), join_char(b, c));
        proof_assert!(join_char(a.concat(b), c) == a[0].snoc(c).concat(join_char(a.tail(), c).snoc(c).concat(join_char(b, c))));
        proof_assert!(join_char(a.tail(), c).snoc(c).concat(join_char(b, c)) == join_char(a.tail(), c).concat(Seq::singleton(c).concat(join_char(b, c))));
        proof_assert!(join_char(a.concat(b), c) == a[0].snoc(c).concat(join_char(a.tail(), c)).concat(Seq::singleton(c).concat(join_char(b, c))));
        proof_assert!(join_char(a, c).snoc(c).concat(join_char(b, c)) == a[0].snoc(c).concat(join_char(a.tail(), c)).concat(Seq::singleton(c).concat(join_char(b, c))));
    } else {
        proof_assert!(a.concat(b).tail() == b);
        proof_assert!(join_char(a.concat(b), c) == a[0].snoc(c).concat(join_char(b, c)));
        proof_assert!(join_char(a, c) == a[0]);
    }
}

/// `rsplitn_shape`: for `n >= 1`, `rsplitn_char` has `min(n, k + 1)` pieces, and joined back in
/// order they give `h`.
#[logic]
#[requires(n >= 1)]
#[ensures(rsplitn_char(h, c, n).len()
    == if n < split_char(h, c).len() { n } else { split_char(h, c).len() })]
#[ensures(join_char(rsplitn_char(h, c, n).reverse(), c) == h)]
pub fn rsplitn_shape(h: Seq<char>, c: char, n: Int) {
    split_join(h, c);
    let p = split_char(h, c);
    let k = p.len() - 1;
    let m = if n - 1 < k { n - 1 } else { k };
    let a = p.subsequence(0, k - m + 1);
    let b = p.subsequence(k - m + 1, k + 1);
    let r = b.reverse().snoc(join_char(a, c));
    proof_assert!(r == rsplitn_char(h, c, n));
    // hints only (the shipped provers, creusot-sdk-plan.md R6): the pieces' lengths and elements
    proof_assert!(0 <= m && m <= k && k + 1 == p.len());
    proof_assert!(a.len() == k - m + 1 && b.len() == m);
    proof_assert!(a.concat(b).len() == p.len());
    proof_assert!(forall<i> 0 <= i && i < a.len() ==> a.concat(b)[i] == a[i] && a[i] == p[i]);
    proof_assert!(forall<i> a.len() <= i && i < p.len() ==> a.concat(b)[i] == b[i - a.len()]);
    proof_assert!(forall<i> a.len() <= i && i < p.len() ==> b[i - a.len()] == p[i]);
    proof_assert!(a.concat(b).ext_eq(p));
    proof_assert!(a.concat(b) == p);
    proof_assert!(r.len() == b.len() + 1);
    proof_assert!(r.reverse().len() == b.len() + 1);
    proof_assert!(r.reverse()[0] == join_char(a, c));
    proof_assert!(forall<i> 1 <= i && i <= b.len() ==> r.reverse()[i] == r[b.len() - i]);
    proof_assert!(forall<i> 0 <= i && i < b.len() ==> r[i] == b.reverse()[i]);
    proof_assert!(forall<i> 0 <= i && i < b.len() ==> b.reverse()[i] == b[b.len() - 1 - i]);
    proof_assert!(forall<i> 1 <= i && i <= b.len() ==> r.reverse()[i] == b[i - 1]);
    proof_assert!(b.cons(join_char(a, c)).len() == r.reverse().len());
    proof_assert!(forall<i> 1 <= i && i <= b.len() ==> b.cons(join_char(a, c))[i] == b[i - 1]);
    proof_assert!(r.reverse().ext_eq(b.cons(join_char(a, c))));
    proof_assert!(r.reverse() == b.cons(join_char(a, c)));
    if b.len() >= 1 {
        join_concat(a, b, c);
        proof_assert!(b.cons(join_char(a, c)).tail().len() == b.len());
        proof_assert!(forall<i> 0 <= i && i < b.len() ==> b.cons(join_char(a, c)).tail()[i] == b[i]);
        proof_assert!(b.cons(join_char(a, c)).tail().ext_eq(b));
        proof_assert!(b.cons(join_char(a, c)).tail() == b);
    } else {
        proof_assert!(a.ext_eq(p));
        proof_assert!(a == p);
    }
}

// ---------------------------------------------------------------------------------------------
// `PatternSpec`, sealed, for `char` only (spec §2.4).
// ---------------------------------------------------------------------------------------------

mod sealed {
    pub trait Sealed {}
    impl Sealed for char {}
}

/// The pieces a pattern splits a string into. Sealed: `char` is its only implementor.
pub trait PatternSpec: sealed::Sealed {
    #[logic]
    fn split_pieces(self, h: Seq<char>) -> Seq<Seq<char>>;
    #[logic]
    fn rsplitn_pieces(self, h: Seq<char>, n: Int) -> Seq<Seq<char>>;
}

impl PatternSpec for char {
    #[logic(open, inline)]
    fn split_pieces(self, h: Seq<char>) -> Seq<Seq<char>> {
        split_char(h, self)
    }
    #[logic(open, inline)]
    fn rsplitn_pieces(self, h: Seq<char>, n: Int) -> Seq<Seq<char>> {
        rsplitn_char(h, self, n)
    }
}

// ---------------------------------------------------------------------------------------------
// `Chars<'a>`: the chars not yet yielded (spec §2.2).
// ---------------------------------------------------------------------------------------------

impl<'a> View for Chars<'a> {
    type ViewTy = Seq<char>;
    #[logic(opaque)]
    fn view(self) -> Seq<char> {
        dead
    }
}

impl<'a> IteratorSpec for Chars<'a> {
    /// No `resolve(self)`: the future is empty before and after (spec §3.4).
    #[logic(open, prophetic)]
    fn completed(&mut self) -> bool {
        pearlite! { (*self)@ == Seq::empty() && (^self)@ == Seq::empty() }
    }

    #[logic(open)]
    fn produces(self, visited: Seq<char>, o: Self) -> bool {
        pearlite! { self@ == visited.concat(o@) }
    }

    #[logic(law)]
    fn produces_refl(self) {
        let _ = Seq::<char>::concat_empty;
    }

    #[logic(law)]
    fn produces_trans(a: Self, ab: Seq<char>, b: Self, bc: Seq<char>, c: Self) {
        let _ = Seq::<char>::concat_assoc;
    }
}

// ---------------------------------------------------------------------------------------------
// `Split<'a, char>` and `RSplitN<'a, char>`: the pieces not yet yielded (spec §2.3).
// ---------------------------------------------------------------------------------------------

/// The views of the pieces still to come.
pub trait PendingExt {
    #[logic]
    fn pending(self) -> Seq<Seq<char>>;
}

impl<'a, P: Pattern> PendingExt for Split<'a, P> {
    #[logic(opaque)]
    fn pending(self) -> Seq<Seq<char>> {
        dead
    }
}

impl<'a, P: Pattern> PendingExt for RSplitN<'a, P> {
    #[logic(opaque)]
    fn pending(self) -> Seq<Seq<char>> {
        dead
    }
}

macro_rules! pending_iterator_spec {
    ($t:ty) => {
        impl<'a> IteratorSpec for $t {
            /// No `resolve(self)`: `RSplitN` changes its count on the `None` it returns (spec §3.4).
            #[logic(open, prophetic)]
            fn completed(&mut self) -> bool {
                pearlite! { (*self).pending() == Seq::empty() && (^self).pending() == Seq::empty() }
            }

            #[logic(open)]
            fn produces(self, visited: Seq<&'a str>, o: Self) -> bool {
                pearlite! {
                    visited.len() <= self.pending().len()
                    && (forall<i> 0 <= i && i < visited.len() ==> visited[i]@ == self.pending()[i])
                    && o.pending() == self.pending().subsequence(visited.len(), self.pending().len())
                }
            }

            #[logic(law)]
            fn produces_refl(self) {
                proof_assert!(self.pending().subsequence(0, self.pending().len()).ext_eq(self.pending()));
            }

            #[logic(law)]
            fn produces_trans(a: Self, ab: Seq<&'a str>, b: Self, bc: Seq<&'a str>, c: Self) {
                proof_assert!(b.pending().len() == a.pending().len() - ab.len());
                proof_assert!(forall<i> 0 <= i && i < bc.len() ==> bc[i]@ == a.pending()[ab.len() + i]);
                proof_assert!(forall<i> 0 <= i && i < ab.concat(bc).len() ==> ab.concat(bc)[i]@ == a.pending()[i]);
                proof_assert!(ab.concat(bc).len() == ab.len() + bc.len());
                proof_assert!(ab.concat(bc).len() <= a.pending().len());
                proof_assert!(c.pending().len() == a.pending().len() - ab.concat(bc).len());
                proof_assert!(forall<i> 0 <= i && i < c.pending().len() ==>
                    c.pending()[i] == a.pending()[ab.concat(bc).len() + i]);
                proof_assert!(c.pending().ext_eq(
                    a.pending().subsequence(ab.concat(bc).len(), a.pending().len())));
                proof_assert!(c.pending() == a.pending().subsequence(ab.concat(bc).len(), a.pending().len()));
            }
        }
    };
}

pending_iterator_spec!(Split<'a, char>);
pending_iterator_spec!(RSplitN<'a, char>);

// ---------------------------------------------------------------------------------------------
// The constructors (spec §2.5).
// ---------------------------------------------------------------------------------------------

extern_spec! {
    impl str {
        #[check(ghost)]
        #[ensures(result@ == self@)]
        fn chars(&self) -> Chars<'_>;

        #[check(ghost)]
        #[ensures(result.pending() == pat.split_pieces(self@))]
        fn split<P: Pattern + PatternSpec>(&self, pat: P) -> Split<'_, P>;

        #[check(ghost)]
        #[ensures(result.pending() == pat.rsplitn_pieces(self@, n@))]
        fn rsplitn<P: Pattern + PatternSpec>(&self, n: usize, pat: P) -> RSplitN<'_, P>
            where for<'a> P::Searcher<'a>: ReverseSearcher<'a>;
    }
}
