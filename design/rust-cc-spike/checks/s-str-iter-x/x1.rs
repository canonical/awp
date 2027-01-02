// X1 (spec-3 §5.3): exhaustive, every string of length 0 to 5 over eight chars (1 to 4 bytes),
// eight separators (six multi-byte), n in 0 to 8. Checks B (explicit `next`, two more after the
// first `None`), C (`size_hint` before every `next`), D, E, F, the lemmas `split_join`,
// `split_no_sep` and `rsplitn_shape` (executed), and `chars().skip(j)`. Prints `strings=<n> bad=<n>`.
mod model;
use model::*;

fn hint_ok(h: (usize, Option<usize>), left: usize) -> bool {
    h.0 <= left && h.1.map_or(true, |u| u >= left)
}

fn main() {
    let alpha = ['a', '.', 'é', '©', '€', '😀', 'ꁁ', '\u{81}'];
    let seps = ['.', 'é', '©', '€', '😀', 'ꁁ', '\u{81}', 'z'];
    let maxlen = 5usize;
    let (mut count, mut bad) = (0u64, 0u64);
    let mut idx: Vec<usize> = vec![];
    loop {
        let h: Vec<char> = idx.iter().map(|&i| alpha[i]).collect();
        let s: String = h.iter().collect();
        // D, B, C on chars
        {
            let mut it = s.chars();
            let mut got = vec![];
            loop {
                if !hint_ok(it.size_hint(), h.len() - got.len()) { bad += 1; println!("chars hint {:?}", s); }
                match it.next() { Some(x) => got.push(x), None => break }
            }
            if it.next().is_some() || it.next().is_some() { bad += 1; println!("chars not fused {:?}", s); }
            if got != h { bad += 1; println!("chars {:?}", s); }
            for j in 0..=h.len() + 1 {
                let a: Vec<char> = s.chars().skip(j).collect();
                if a[..] != h[j.min(h.len())..] { bad += 1; println!("skip {:?} {}", s, j); }
            }
        }
        for &c in &seps {
            // E, B, C on split
            let m = split_char(&h, c);
            let mut it = s.split(c);
            let mut got: Vec<Vec<char>> = vec![];
            loop {
                if !hint_ok(it.size_hint(), m.len() - got.len().min(m.len())) { bad += 1; println!("split hint {:?} {:?}", s, c); }
                match it.next() { Some(x) => got.push(x.chars().collect()), None => break }
            }
            if it.next().is_some() || it.next().is_some() { bad += 1; println!("split not fused {:?} {:?}", s, c); }
            if got != m { bad += 1; println!("split {:?} {:?}", s, c); }
            if join_char(&m, c) != h { bad += 1; println!("split_join {:?} {:?}", s, c); }
            if m.iter().any(|p| p.contains(&c)) { bad += 1; println!("split_no_sep {:?} {:?}", s, c); }
            // F, B, C on rsplitn
            for n in 0..=8usize {
                let r = rsplitn_char(&h, c, n as i64);
                let mut it = s.rsplitn(n, c);
                let mut got: Vec<Vec<char>> = vec![];
                loop {
                    if !hint_ok(it.size_hint(), r.len() - got.len().min(r.len())) { bad += 1; println!("rsplitn hint"); }
                    match it.next() { Some(x) => got.push(x.chars().collect()), None => break }
                }
                if it.next().is_some() || it.next().is_some() { bad += 1; println!("rsplitn not fused {:?} {:?} {}", s, c, n); }
                if got != r { bad += 1; println!("rsplitn {:?} {:?} {}", s, c, n); }
                if n >= 1 {
                    // rsplitn_shape
                    if r.len() != n.min(m.len()) { bad += 1; println!("rsplitn_shape len {:?} {:?} {}", s, c, n); }
                    let rev: Vec<Vec<char>> = r.iter().rev().cloned().collect();
                    if join_char(&rev, c) != h { bad += 1; println!("rsplitn_shape join {:?} {:?} {}", s, c, n); }
                }
            }
        }
        count += 1;
        let mut i = 0;
        loop {
            if i == idx.len() {
                if idx.len() == maxlen { println!("strings={} bad={}", count, bad); std::process::exit(if bad == 0 { 0 } else { 1 }); }
                idx.push(0);
                for x in idx.iter_mut() { *x = 0; }
                break;
            }
            idx[i] += 1;
            if idx[i] < alpha.len() { break; }
            idx[i] = 0;
            i += 1;
        }
    }
}
