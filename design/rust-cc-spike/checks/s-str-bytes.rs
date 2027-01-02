// P5 negative test: a byte-string pattern still gets no term ("Unsupported constant expression").
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub fn is_all_bytes(b: &[u8]) -> bool {
    matches!(b, b"ALL")
}
