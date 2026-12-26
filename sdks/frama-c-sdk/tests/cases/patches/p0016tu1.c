/* frama-c-patches 0016 (§8.6): two units call the same combination
   (unsigned long, unsigned long, unsigned long *); they link with one
   declaration of __fc_add_overflow_ulong_ulong_ulong and one copy of each
   clause. Unit 1 of 2. */
/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == 0; */
_Bool f1(unsigned long *r) { return __builtin_add_overflow(~0UL, 1UL, r); }
