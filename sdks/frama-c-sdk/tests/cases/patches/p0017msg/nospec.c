/* Test 9: a call to a body-less function with no contract. */
int ext_nospec(int x);
/*@ ensures \true; */
int caller(int x) { return ext_nospec(x); }
