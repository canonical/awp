#define J(a, b) a##b
/*@ exits \false; terminates \true; */
void g(char *d, const char *s) { J(__built, in_memcpy)(d, s, 4); }
