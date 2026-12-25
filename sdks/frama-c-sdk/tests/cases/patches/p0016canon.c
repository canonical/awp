/* frama-c-patches 0016 (§5.3, §8.6): calls with size_t, unsigned long and
   const unsigned long operands want the same function: -print shows one
   declaration, __fc_add_overflow_ulong_ulong_ulong. */
typedef unsigned long size_t;
/*@ requires \valid(r) && \valid(q) && \valid(p); assigns *r, *q, *p; */
void f(size_t a, size_t *r, unsigned long b, unsigned long *q,
       const unsigned long c, size_t *p) {
  __builtin_add_overflow(a, a, r);
  __builtin_add_overflow(b, b, q);
  __builtin_add_overflow(c, b, p);
}
