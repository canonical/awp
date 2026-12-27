/* Test 9: a call to an undeclared function, with the warning key at error
   and without. */
/*@ ensures \true; */
int caller(int x) { return undeclared_fn(x); }
