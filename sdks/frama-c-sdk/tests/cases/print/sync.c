/*@ terminates \false; exits \true; assigns *p \from *p, v; */
int __sync_fetch_and_add(int *p, int v);
/*@ exits \false; terminates \true; */
int g(int *p) { return __sync_fetch_and_add(p, 1); }
