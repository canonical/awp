/* Test 9: a body-less function whose contract has an `assigns` and
   nothing else: the second message, for `exits` and `terminates`. */
/*@ assigns \nothing; */
int ext_assigns_only(int x);
/*@ ensures \true; */
int caller(int x) { return ext_assigns_only(x); }
