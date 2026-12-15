/* lsl-mul-pow2-regression/mitigation-1-optin (decision D6 of
   design/frama-c-34-plan.md): the two-function unit of its README. Lean
   (no opt-in), the two shift goals stay unproved: the ensures of shl and
   the signed overflow of ov. With shift_optin.h and -wp-library, every goal
   is proved (the lemma shift_optin is one more goal). */
/*@ ensures \result == x * 256; */
unsigned shl(unsigned char x) { return (unsigned)x << 8; }
int ov(unsigned char x) { return x << 8; }
