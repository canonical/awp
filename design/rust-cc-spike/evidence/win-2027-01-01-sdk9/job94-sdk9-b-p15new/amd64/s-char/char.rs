// P6 tests (`match` on `char`, the person's decision of 2026-12-31). Expected to prove: `is_nl`,
// `is_space3`, `next_shape` (translates; no contract), `a_or_not`, `utf8`. Expected to fail:
// `is_nl_claim`, `is_nl_wrong`, `default_claim`.
#[allow(unused_extern_crates)]
extern crate creusot_std;

#[::creusot_std::macros::ensures(result == (c == '\n'))]
pub fn is_nl(c: char) -> bool {
    matches!(c, '\n')
}

// the three-char or-pattern shape of `src/sudoers/tokens.rs:404`
#[::creusot_std::macros::ensures(result == (c == ' ' || c == '\t' || c == '\n'))]
pub fn is_space3(c: char) -> bool {
    matches!(c, ' ' | '\t' | '\n')
}

// the `Some('\n') / Some(_) / _` shape of `CharStream::next_if`
pub fn next_shape(item: Option<char>, line: &mut u8, col: &mut u8) {
    match item {
        Some('\n') => {
            *line = 0;
            *col = 1;
        }
        Some(_) => *col = 0,
        _ => {}
    }
}

#[::creusot_std::macros::ensures(c != 'a' ==> result == 0u8)]
pub fn a_or_not(c: char) -> u8 {
    match c {
        'a' => 1,
        _ => 0,
    }
}

#[::creusot_std::macros::ensures(result == (c == 'é' || c == '😀'))]
pub fn utf8(c: char) -> bool {
    matches!(c, 'é' | '😀')
}

#[::creusot_std::macros::ensures(result)]
pub fn is_nl_claim(c: char) -> bool {
    matches!(c, '\n')
}

#[::creusot_std::macros::ensures(result == (c == 'x'))]
pub fn is_nl_wrong(c: char) -> bool {
    matches!(c, '\n')
}

#[::creusot_std::macros::ensures(result == 0u8)]
pub fn default_claim(c: char) -> u8 {
    match c {
        'a' => 1,
        _ => 0,
    }
}

pub fn eq_nl(c: char) -> bool {
    c == '\n'
}
