/* wp-cbits-bound-lemmas (design/frama-c-upstream/wp-cbits-bound-lemmas.md):
   the bound and nilpotence lemmas the patch adds to WP's cbits theory.
   Stock: the three goals time out. Patched: and_le, nil and or_ge proved.
   `nil` is on int: for an unsigned `a`, WP writes `~a` as
   to_uint32(lnot a), which the trigger `land x (lnot x)` of
   land_lnot_zero does not match, and the goal still times out (measured on
   the 32.1 SDK, revision 12). The shift goal `shl` of the draft needs
   lsl_mul_pow2, which is not global (see lsl-mul-pow2-regression/): it is
   not checked here. */
/*@ ensures and_le: \result <= a; */
unsigned and_le(unsigned a, unsigned b) { return a & b; }
/*@ ensures nil: \result == 0; */
int nil(int a) { return a & ~a; }
/*@ ensures or_ge: a <= \result; */
unsigned or_ge(unsigned a, unsigned b) { return a | b; }
