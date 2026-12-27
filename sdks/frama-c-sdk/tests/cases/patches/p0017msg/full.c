/* Test 9: a prototype with explicit `assigns`, `exits` and `terminates`:
   no annot:missing-spec warning. */
/*@ terminates \true;
    exits \false;
    assigns \result \from x; */
int ext_full(int x);
/*@ ensures \true; */
int caller(int x) { return ext_full(x); }
