/*@ exits \false; terminates \true; */
void g(char *d, const char *s) { __builtin_memcpy(d, s, 4); }
