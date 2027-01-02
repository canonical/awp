// P3 (FnOnce): the loop shape of `src/sudoers/mod.rs:142-143`; it must translate (`--only coma`).
#[allow(unused_extern_crates)]
extern crate creusot_std;

pub type Once = Box<dyn FnOnce(&mut u32)>;

pub fn run_all(modifiers: Vec<Once>, settings: &mut u32) {
    for modifier in modifiers {
        modifier(settings);
    }
}
