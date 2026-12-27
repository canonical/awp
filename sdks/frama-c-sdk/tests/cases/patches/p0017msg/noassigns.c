/* Test 9: a body-less function whose contract lacks `assigns`. */
/*@ requires x >= 0; */
int ext_noassigns(int x);
/*@ requires x >= 0; ensures \true; */
int caller(int x) { return ext_noassigns(x); }
