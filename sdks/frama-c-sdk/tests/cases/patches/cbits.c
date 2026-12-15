/* wp-cbits-bound-lemmas (design/frama-c-upstream/wp-cbits-bound-lemmas.md):
   the bound and nilpotence lemmas the patch adds to WP's cbits theory.
   Stock: the three goals time out. Patched: and_le, nil and or_ge proved.
   The shift goal `shl` needs lsl_mul_pow2, which is not global (see
   lsl-mul-pow2-regression/): it is not checked here. */
/*@ ensures and_le: \result <= a; */
unsigned and_le(unsigned a, unsigned b) { return a & b; }
/*@ ensures nil: \result == 0; */
unsigned nil(unsigned a) { return a & ~a; }
/*@ ensures or_ge: a <= \result; */
unsigned or_ge(unsigned a, unsigned b) { return a | b; }
