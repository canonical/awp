/* frama-c-patches 0016 (design/frama-c-builtin-add-overflow.md §8.6): what
   GCC refuses is a User Error, one case per -cpp-extra-args=-DCASE=n. */
struct s { int x; };
enum e { E0 };
int r;
#if CASE == 15
_Bool g15 = __builtin_add_overflow(1, 2, &r); /* not a constant */
#else
int f(double d, int *p, struct s st, _Bool *pb, enum e *pe, const int *pc,
      volatile int *pv, int i, void *pvoid)
{
#if CASE == 1
  return __builtin_add_overflow(d, 1, &r);
#elif CASE == 2
  return __builtin_add_overflow(1, p, &r);
#elif CASE == 3
  return __builtin_add_overflow(st, 1, &r);
#elif CASE == 4
  return __builtin_add_overflow(1, 2, pb);
#elif CASE == 5
  return __builtin_add_overflow(1, 2, pe);
#elif CASE == 6
  return __builtin_add_overflow(1, 2, pc);
#elif CASE == 7
  return __builtin_add_overflow(1, 2, pv);
#elif CASE == 8
  return __builtin_add_overflow(1, 2, i);
#elif CASE == 9
  return __builtin_add_overflow(1, 2, pvoid);
#elif CASE == 10
  return __builtin_add_overflow();
#elif CASE == 11
  return __builtin_add_overflow(1);
#elif CASE == 12
  return __builtin_add_overflow(1, 2);
#elif CASE == 13
  return __builtin_add_overflow(1, 2, &r, 4);
#elif CASE == 14
  /*@ ghost int g; */
  /*@ ghost _Bool gf = __builtin_add_overflow(1, 2, &g); */
  return 0;
#endif
}
#endif
