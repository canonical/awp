/*@ assigns ((char *)d)[0 .. n-1] \from ((const char *)s)[0 .. n-1];
    assigns \result \from d;
    exits \false; terminates \true; */
void *__builtin_memcpy(void *d, const void *s, unsigned long n);
/*@ exits \false; terminates \true; */
void g(char *d, const char *s) { __builtin_memcpy(d, s, 4); }
