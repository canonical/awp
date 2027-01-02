// N8 (F2): a user `impl PatternSpec`: refused (E0277 on `Sealed`).
extern crate creusot_std;
#[allow(unused_imports)]
use creusot_std::prelude::*;
#[cfg(creusot)]
use creusot_std::std::str_iter::PatternSpec;
pub struct Mine;
#[cfg(creusot)]
impl PatternSpec for Mine {
    #[logic(open)]
    fn split_pieces(self, _h: Seq<char>) -> Seq<Seq<char>> {
        Seq::empty()
    }
    #[logic(open)]
    fn rsplitn_pieces(self, _h: Seq<char>, _n: Int) -> Seq<Seq<char>> {
        Seq::empty()
    }
}
