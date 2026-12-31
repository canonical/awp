// P3 (FnOnce) use-after-call test: a second call through the consumed closure; Rust must reject
// it (E0382, use of a moved value) before Creusot sees it.
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub type Once = Box<dyn FnOnce(&mut u32)>;

pub fn twice(m: Once, x: &mut u32) {
    m(x);
    m(x);
}
