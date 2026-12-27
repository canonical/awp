/*@ assigns *p \from *p, v; exits \false; terminates \true; */
int __sync_fetch_and_add_int32_t(int *p, int v);
/*@ exits \false; terminates \true; */
int g(int *p) { return __sync_fetch_and_add(p, 1); }
