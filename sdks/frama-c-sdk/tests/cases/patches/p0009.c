/* frama-c-patches 0009, SOUNDNESS (design/frama-c-upstream/0009.md): `p` is
   a const global initialised with &x, and g writes x through it. The
   postcondition `bad` is FALSE. Stock: proved Valid (by Qed). Patched: not
   proved. */
int x = 0;
int * const p = &x;
/*@ assigns *p; ensures bad: x == \old(x); */
void g(void) { *p = 1; }
