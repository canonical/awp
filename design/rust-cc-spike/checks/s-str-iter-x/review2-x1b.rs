// transcription of spec §2.1
fn split_char(h: &[char], c: char) -> Vec<Vec<char>> {
    if h.is_empty() { vec![vec![]] } else {
        let p = split_char(&h[1..], c);
        if h[0] == c { let mut r = vec![vec![]]; r.extend(p); r }
        else { let mut first = vec![h[0]]; first.extend(p[0].iter()); let mut r = vec![first]; r.extend(p[1..].iter().cloned()); r }
    }
}
fn join_char(ps: &[Vec<char>], c: char) -> Vec<char> {
    if ps.is_empty() { vec![] } else if ps.len() == 1 { ps[0].clone() }
    else { let mut r = ps[0].clone(); r.push(c); r.extend(join_char(&ps[1..], c)); r }
}
fn rsplitn_char(h: &[char], c: char, n: i64) -> Vec<Vec<char>> {
    if n <= 0 { vec![] } else {
        let p = split_char(h, c);
        let k = p.len() as i64 - 1;
        let m = if n - 1 < k { n - 1 } else { k };
        let mut r: Vec<Vec<char>> = p[(k - m + 1) as usize..(k + 1) as usize].iter().rev().cloned().collect();
        r.push(join_char(&p[0..(k - m + 1) as usize], c));
        r
    }
}
fn main() {
    let alpha = ['a', '.', 'é', '©', '€', '😀', 'ꁁ', '\u{81}'];
    let seps = ['.', 'é', '©', '€', '😀', 'ꁁ', '\u{81}', 'z'];
    let maxlen: usize = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut count = 0u64; let mut bad = 0u64;
    let mut idx = vec![];
    loop {
        let h: Vec<char> = idx.iter().map(|&i| alpha[i]).collect();
        let s: String = h.iter().collect();
        if s.chars().collect::<Vec<_>>() != h { bad += 1; }
        // skip(j) on chars
        for j in 0..=h.len()+1 { let a: Vec<char> = s.chars().skip(j).collect(); let b: Vec<char> = h.iter().skip(j).cloned().collect(); if a != b { bad += 1; } }
        for &c in &seps {
            let sp: Vec<Vec<char>> = s.split(c).map(|x| x.chars().collect()).collect();
            let m = split_char(&h, c);
            if sp != m { bad += 1; println!("split diff {:?} {:?}", s, c); }
            if join_char(&m, c) != h { bad += 1; }
            if m.iter().any(|p| p.contains(&c)) { bad += 1; }
            for n in 0..=8usize {
                let mut it = s.rsplitn(n, c);
                let mut r: Vec<Vec<char>> = vec![];
                while let Some(x) = it.next() { r.push(x.chars().collect()); }
                // fused: None again
                if it.next().is_some() || it.next().is_some() { bad += 1; println!("not fused"); }
                if n>=1 { let m = rsplitn_char(&h, c, n as i64); let sp = split_char(&h, c); if m.len() != std::cmp::min(n, sp.len()) { bad += 1; println!("shape len"); } let mut rv = m.clone(); rv.reverse(); if join_char(&rv, c) != h { bad += 1; println!("shape join"); } }
                // size_hint before every next
                { let mut it2 = s.rsplitn(n, c); let total = rsplitn_char(&h, c, n as i64).len(); let mut left = total; loop { let (lo, hi) = it2.size_hint(); if lo > left || hi.map_or(false, |u| u < left) { bad += 1; } if it2.next().is_none() { break; } left -= 1; } }
                if r != rsplitn_char(&h, c, n as i64) { bad += 1; println!("rsplitn diff {:?} {:?} {}", s, c, n); }
            }
        }
        count += 1;
        // next
        let mut i = 0;
        loop {
            if i == idx.len() { if idx.len() == maxlen { println!("strings {} bad {}", count, bad); return; } idx.push(0); for x in idx.iter_mut() { *x = 0; } break; }
            idx[i] += 1; if idx[i] < alpha.len() { break; } idx[i] = 0; i += 1;
        }
    }
}
