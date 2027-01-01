// P15's open logic (`creusot-std/src/std/str_iter.rs`, patch 0015), transcribed line for line into
// Rust over `Vec<char>`, for the differential tests X1 and X2 (spec-3 §5.3; review 2, S5: written
// again from the patch's Pearlite, not from the reviewers' programs). `Int` is `i64`.

/// `split_char(h, c)`: `if h.len() == 0 { [[]] } else { let p = split_char(h.tail(), c);
/// if h[0] == c { p.cons([]) } else { p.tail().cons(p[0].cons(h[0])) } }`
pub fn split_char(h: &[char], c: char) -> Vec<Vec<char>> {
    if h.len() == 0 {
        vec![vec![]]
    } else {
        let p = split_char(&h[1..], c);
        if h[0] == c {
            let mut r = vec![vec![]];
            r.extend(p.into_iter());
            r
        } else {
            let mut first = vec![h[0]];
            first.extend(p[0].iter().copied());
            let mut r = vec![first];
            r.extend(p[1..].iter().cloned());
            r
        }
    }
}

/// `join_char(ps, c)`: `if ps.len() == 0 { [] } else if ps.len() == 1 { ps[0] }
/// else { ps[0].snoc(c).concat(join_char(ps.tail(), c)) }`
pub fn join_char(ps: &[Vec<char>], c: char) -> Vec<char> {
    if ps.len() == 0 {
        vec![]
    } else if ps.len() == 1 {
        ps[0].clone()
    } else {
        let mut r = ps[0].clone();
        r.push(c);
        r.extend(join_char(&ps[1..], c));
        r
    }
}

/// `rsplitn_char(h, c, n)`: `if n <= 0 { [] } else { let p = split_char(h, c); let k = p.len() - 1;
/// let m = if n - 1 < k { n - 1 } else { k };
/// p.subsequence(k - m + 1, k + 1).reverse().snoc(join_char(p.subsequence(0, k - m + 1), c)) }`
pub fn rsplitn_char(h: &[char], c: char, n: i64) -> Vec<Vec<char>> {
    if n <= 0 {
        vec![]
    } else {
        let p = split_char(h, c);
        let k = p.len() as i64 - 1;
        let m = if n - 1 < k { n - 1 } else { k };
        let lo = (k - m + 1) as usize;
        let hi = (k + 1) as usize;
        let mut r: Vec<Vec<char>> = p[lo..hi].iter().rev().cloned().collect();
        r.push(join_char(&p[0..lo], c));
        r
    }
}
