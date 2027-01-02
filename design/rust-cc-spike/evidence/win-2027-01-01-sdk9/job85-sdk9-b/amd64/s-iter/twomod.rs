// m7 (review 1): the definer and the caller in two sibling modules. The hidden type's closure
// reads a private field of the definer's module. Before P7's module rule, `b` inlined the closure
// and Creusot wrote `ERROR_UNBOUND_k`, a `.coma` Why3 cannot parse (run17-review1). With it, `b` is
// not in the closure's module, so the opaque type stays rigid: the original E0277 at `it.next()`.
extern crate creusot_std;
use creusot_std::prelude::*;

pub mod a {
    use creusot_std::prelude::*;

    pub struct P {
        v: Vec<u32>,
        k: u32,
    }

    impl P {
        #[ensures(result.k == 0u32)]
        pub fn new(v: Vec<u32>) -> P {
            P { v, k: 0 }
        }
    }

    pub fn halves(p: &P) -> impl Iterator<Item = u32> + '_ {
        p.v.iter().map(move |x| if *x < p.k { 0 } else { *x / 2 })
    }
}

pub mod b {
    use creusot_std::prelude::*;

    #[ensures(result@ <= 10)]
    pub fn total(p: &super::a::P) -> usize {
        let mut it = super::a::halves(p);
        let mut n = 0usize;
        #[invariant(n@ <= 10)]
        while let Some(_) = it.next() {
            if n < 10 {
                n += 1
            }
        }
        n
    }
}
