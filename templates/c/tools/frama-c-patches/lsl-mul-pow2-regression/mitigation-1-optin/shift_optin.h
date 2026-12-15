/* Opt-in to lsl_mul_pow2 for ONE unit (Frama-C 34.0), mitigation 1 of
   lsl-mul-pow2-regression/. Use only on shift-heavy units:

     frama-c ... -wp-library=<this dir>/wp-library \
                 -cpp-extra-args="-include <this dir>/shift_optin.h" unit.c

   The import makes the Why3 theory CbitsShift (wp-library/) visible in
   ACSL; WP proves the lemma below (CbitsShift::optin is true) and assumes
   it in every later goal of the unit, which brings CbitsShift, and its
   axiom lsl_mul_pow2 (0 <= n -> lsl x n = x * 2^n), into those goals.
   Nothing else is assumed. Without these two lines the unit keeps the lean
   cbits theory. */
//@ import \wp::why3: frama_c_wp::cbits_shift::CbitsShift;
//@ lemma shift_optin: CbitsShift::optin(0);
