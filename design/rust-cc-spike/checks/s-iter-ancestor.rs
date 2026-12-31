// Review 2, n4: the module rule's third side: the definer and its closure in `a::inner`, the
// caller in the ancestor `a`. `a` is not in the closure's module, so P7 keeps the opaque type
// rigid: the original E0277 at `it.next()`.
extern crate creusot_std;
use creusot_std::prelude::*;

pub mod a {
    use creusot_std::prelude::*;

    pub mod inner {
        pub struct P {
            v: Vec<u32>,
            k: u32,
        }

        impl P {
            pub fn new(v: Vec<u32>) -> P {
                P { v, k: 0 }
            }
        }

        pub fn halves(p: &P) -> impl Iterator<Item = u32> + '_ {
            p.v.iter().map(move |x| if *x < p.k { 0 } else { *x / 2 })
        }
    }

    #[ensures(result@ <= 10)]
    pub fn total(p: &inner::P) -> usize {
        let mut it = inner::halves(p);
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
