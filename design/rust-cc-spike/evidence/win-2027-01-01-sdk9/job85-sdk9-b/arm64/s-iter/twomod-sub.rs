// m7 (review 1), the complement of `s-iter-twomod.rs`: the caller is in a module *inside* the
// definer's (`a::c`), which sees everything `a` sees. P7 reveals the hidden type there, the
// closure reading the private field is inlined, and `total` proves.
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

    pub mod c {
        use creusot_std::prelude::*;

        #[ensures(result@ <= 10)]
        pub fn total(p: &super::P) -> usize {
            let mut it = super::halves(p);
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
}
