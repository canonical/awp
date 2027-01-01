// X2 (spec-3 §5.3): 20 000 pseudo-random strings of 0 to 200 chars of 1 to 4 bytes, `nth(j)` then
// the rest, and `skip(j)`, at j in {0, 1, 31..34, 63..65, 100, 199..201} (`Chars::advance_by`'s
// 32-byte chunk path), `size_hint` against the char count, and the §3.4 state change of `RSplitN`
// printed with `Debug`. Prints `strings=<n> bad=<n>`.
fn main() {
    let alpha = ['a', 'é', '€', '😀'];
    let mut seed = 0x2026_1231u64;
    let mut next = || { seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407); seed >> 33 };
    let (mut count, mut bad) = (0u64, 0u64);
    for _ in 0..20000 {
        let len = (next() % 201) as usize;
        let h: Vec<char> = (0..len).map(|_| alpha[(next() % 4) as usize]).collect();
        let s: String = h.iter().collect();
        for j in [0usize, 1, 31, 32, 33, 34, 63, 64, 65, 100, 199, 200, 201] {
            let a: Vec<char> = s.chars().skip(j).collect();
            if a[..] != h[j.min(h.len())..] { bad += 1; }
            let mut it = s.chars();
            if it.nth(j) != h.get(j).copied() { bad += 1; }
            let rest: Vec<char> = it.collect();
            if rest[..] != h[(j + 1).min(h.len())..] { bad += 1; }
        }
        let sh = s.chars().size_hint();
        if !(sh.0 <= h.len() && sh.1.map_or(true, |u| u >= h.len())) { bad += 1; }
        count += 1;
    }
    let mut it = "a".rsplitn(5, '.');
    let first = it.next();
    let after_first = format!("{:?}", it);
    let second = it.next();
    println!("rsplitn-state first={:?} after-first={} second={:?} after-none={:?}", first, after_first, second, it);
    println!("strings={} bad={}", count, bad);
    std::process::exit(if bad == 0 { 0 } else { 1 });
}
