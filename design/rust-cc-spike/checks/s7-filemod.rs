// S7(c): the file module under an E1m
#[derive(PartialEq)]
pub enum E<T> {
    A(T),
    B,
}
pub fn h(x: u32) -> u32 {
    x + 1
}
