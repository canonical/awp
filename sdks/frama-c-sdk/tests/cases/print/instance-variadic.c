/* A variadic prototype of the typed instance is accepted and its contract
   is used: the caller's exits and terminates are no longer trivial. */
/*@ terminates \false; exits \true; assigns *p \from *p, v; */
int __sync_fetch_and_add_int32_t(int volatile *p, int v, ...);
/*@ exits \false; terminates \true; */
int g(int *p) { return __sync_fetch_and_add(p, 1); }
