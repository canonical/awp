/* frama-c-patches 0016 (design/frama-c-builtin-add-overflow.md §5.5,
   §8.6): a binding of a generic name other than `_Bool name()` is refused;
   that one is accepted and has no effect. One case per -DCASE=n. */
#if CASE == 1   /* the campaign's B0: a prototype with a contract */
/*@ assigns *res; */
extern _Bool __builtin_mul_overflow(unsigned long a, unsigned long b, unsigned long *res);
_Bool f(unsigned long x, unsigned long *r) { return __builtin_mul_overflow(x, x, r); }
#elif CASE == 2
extern _Bool __builtin_add_overflow(unsigned long a, unsigned long b, unsigned long *res);
_Bool f(unsigned long x, unsigned long *r) { return __builtin_add_overflow(x, x, r); }
#elif CASE == 3
extern _Bool __builtin_sub_overflow(unsigned long a, unsigned long b, unsigned long *res);
_Bool f(unsigned long x, unsigned long *r) { return __builtin_sub_overflow(x, x, r); }
#elif CASE == 4  /* at block scope */
_Bool f(unsigned long x, unsigned long *r) {
  extern _Bool __builtin_add_overflow(unsigned long, unsigned long, unsigned long *);
  return __builtin_add_overflow(x, x, r);
}
#elif CASE == 5  /* through a typedef of a function type */
typedef _Bool f_t(unsigned long, unsigned long, unsigned long *);
extern f_t __builtin_add_overflow;
_Bool f(unsigned long x, unsigned long *r) { return __builtin_add_overflow(x, x, r); }
#elif CASE == 6  /* an old-style definition */
_Bool __builtin_add_overflow(a, b, r) int a, b; int *r; { *r = a + b; return 0; }
#elif CASE == 7  /* a prototyped definition */
_Bool __builtin_add_overflow(int a, int b, int *r) { *r = a + b; return 0; }
#elif CASE == 8  /* a function pointer at file scope (GCC calls it) */
_Bool mine(int a, int b, int *r) { *r = 42; return 1; }
_Bool (*__builtin_add_overflow)(int, int, int *) = mine;
_Bool f(int *r) { return __builtin_add_overflow(1, 2, r); }
#elif CASE == 9  /* ... as a local */
_Bool mine(int a, int b, int *r) { *r = 42; return 1; }
_Bool f(int *r) {
  _Bool (*__builtin_add_overflow)(int, int, int *) = mine;
  return __builtin_add_overflow(1, 2, r);
}
#elif CASE == 10 /* ... as a parameter */
_Bool f(_Bool (*__builtin_add_overflow)(int, int, int *), int *r) {
  return __builtin_add_overflow(1, 2, r);
}
#elif CASE == 11
int __builtin_add_overflow;
#elif CASE == 12
extern int __builtin_add_overflow();
#elif CASE == 13
static _Bool __builtin_add_overflow();
#elif CASE == 14
/*@ ghost int __builtin_add_overflow; */
#elif CASE == 15
typedef int __builtin_add_overflow;
#elif CASE == 16
enum e { __builtin_add_overflow };
#elif CASE == 17 /* accepted, with a warning: its contract is not used */
/*@ assigns \nothing; ensures \result == 1; */
extern _Bool __builtin_add_overflow();
/*@ requires \valid(r); assigns *r; ensures flag: \result == 0; ensures value: *r == 3; */
_Bool f(int *r) { return __builtin_add_overflow(1, 2, r); }
#elif CASE == 18 /* accepted, no effect: GCC's C17 result */
extern _Bool __builtin_add_overflow();
/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == 2147483648; */
_Bool f(long long *r) { int a = 2147483647, b = 1; return __builtin_add_overflow(a, b, r); }
#endif
