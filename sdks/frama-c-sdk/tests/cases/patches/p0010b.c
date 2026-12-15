/* frama-c-patches 0010, SOUNDNESS (design/frama-c-upstream/0010.md): w
   assigns *gp, and set() stores gp = &g. The assertion `keep` is FALSE.
   Stock: proved Valid (by Qed). Patched: not proved. */
int g;
int *gp;
void set(void) { gp = &g; }
/*@ requires \valid(gp); assigns *gp; */
void w(void);
/*@ requires \valid(gp); */
void caller(void) {
    w();
    //@ assert keep: g == \at(g, Pre);
}
