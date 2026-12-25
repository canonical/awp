/* frama-c-patches 0016 (§8.6): unit 1 of 2. It calls the builtin; unit 2
   (p0016fcname_tu2.c) declares the generated name with another contract
   and calls nothing. The run is refused at unit 2, so no merged contract
   reaches this unit. */
/*@ requires \valid(r); assigns *r; ensures flag: \result == 1; */
_Bool f(int *r) { return __builtin_add_overflow(2147483647, 1, r); }
