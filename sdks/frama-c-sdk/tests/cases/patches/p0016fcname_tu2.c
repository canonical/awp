/* frama-c-patches 0016 (§8.6): unit 2 of 2 (see p0016fcname_tu1.c). */
/*@ assigns *res; ensures \result == 0; */
extern _Bool __fc_add_overflow_int_int_int(int a, int b, int *res);
int g(void) { return 0; }
