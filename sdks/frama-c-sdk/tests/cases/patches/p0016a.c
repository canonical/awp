/* frama-c-patches 0016 (design/frama-c-upstream/0016.md), reproducer a:
   no Frama-C header (the kernel case). Stock: the name gets an implicit
   prototype (`missing proto`) and a default `assigns *x_2`, so `sum` is
   unproved. Patched: the call has GCC's semantics, `sum` is proved. GCC
   (compiled and run): s == 3. */
typedef unsigned long size_t;
/*@ assigns \nothing; ensures sum: \result == 3; */
size_t f(void) { size_t s = 5; __builtin_add_overflow(1UL, 2UL, &s); return s; }
