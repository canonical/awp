// S6: the goals per construct, no contracts (Creusot passes -Coverflow-checks=off).
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub fn add(a: u32, b: u32) -> u32 {
    a + b
}
pub fn index(v: &[u8], i: usize) -> u8 {
    v[i]
}
pub fn unwrap(o: Option<u8>) -> u8 {
    o.unwrap()
}
pub fn panics(x: u32) -> u32 {
    if x == 7 {
        panic!("seven")
    }
    x
}
pub fn divide(a: u32, b: u32) -> u32 {
    a / b
}
pub fn closure(x: u32) -> u32 {
    let f = |y: u32| y / 2;
    f(x)
}
// the same constructs made safe by a precondition
#[::creusot_std::macros::requires(a@ + b@ <= 4294967295)]
pub fn add_ok(a: u32, b: u32) -> u32 {
    a + b
}
#[::creusot_std::macros::requires(i@ < v@.len())]
pub fn index_ok(v: &[u8], i: usize) -> u8 {
    v[i]
}
#[::creusot_std::macros::requires(b@ != 0)]
pub fn divide_ok(a: u32, b: u32) -> u32 {
    a / b
}
// a closure whose body must fail (review round 1, finding 7): `y + 1` can overflow
pub fn closure_overflow(x: u32) -> u32 {
    let f = |y: u32| y + 1;
    f(x)
}
