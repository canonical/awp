/* frama-c-patches 0016 (§8.6): unit 2 of 2 (see p0016tu1.c). */
/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == 5; */
_Bool f2(unsigned long *r) { return __builtin_add_overflow(2UL, 3UL, r); }
