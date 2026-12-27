static void *(*const fp)(void *, const void *, unsigned long) = __builtin_memcpy;
void g(char *d, const char *s) { /*@ calls __builtin_memcpy; */ fp(d, s, 4); }
void h(char *d, const char *s) { /*@ ghost __builtin_memcpy(d, s, 4); */ }
