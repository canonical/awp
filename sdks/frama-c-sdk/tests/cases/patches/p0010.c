/* frama-c-patches 0010, SOUNDNESS (design/frama-c-upstream/0010.md): the
   callee's `assigns` is a set comprehension that may name &g. The assertion
   `keep` is FALSE. Stock: proved Valid (by Qed). Patched: not proved. */
void *g;
/*@ assigns {*p | void **p}; */
void clobber(void);
void caller(void) {
    clobber();
    //@ assert keep: g == \at(g, Pre);
}
