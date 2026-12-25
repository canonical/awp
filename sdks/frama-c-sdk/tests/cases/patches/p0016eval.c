/* frama-c-patches 0016 (design/frama-c-builtin-add-overflow.md §8.3): each
   argument is elaborated, so evaluated, once. -print shows each argument
   expression once, no `missing proto`, no implicit declaration and no
   declaration of `__builtin_add_overflow`. */
#include "p0016.h"

/* An operand with a side effect. */
/*@ requires \valid(i) && \valid(r) && \separated(i, r) && *i == 5;
    assigns *i, *r;
    ensures incr: *i == 6; ensures value: *r == 6; ensures flag: \result == 0; */
_Bool c_eval_incr(int *i, int *r) { return __builtin_add_overflow((*i)++, 1, r); }

/*@ requires \valid(i) && \valid(r) && \separated(i, r) && *i < 1000;
    assigns *i, *r;
    ensures incr: *i == \old(*i) + 1; ensures value: *r == \old(*i) + 1;
    ensures flag: \result == 0; */
_Bool s_eval_incr(int *i, int *r) { return __builtin_add_overflow((*i)++, 1, r); }

/* An operand that is a call, as include/vdso/math64.h:72 does. */
/*@ terminates \true; exits \false; assigns \nothing;
    ensures \result == a * b; */
unsigned long long mul_u32_u32(unsigned int a, unsigned int b);

/*@ requires \valid(ret); assigns *ret;
    ensures value: *ret == (unsigned long long)(x * y + b);
    ensures flag: \result == 1 <==> x * y + b > 18446744073709551615; */
_Bool s_eval_call(unsigned x, unsigned y, unsigned long long b,
                  unsigned long long *ret) {
  return __builtin_add_overflow(mul_u32_u32(x, y), b, ret);
}

/*@ requires \valid(ret); assigns *ret;
    ensures value: *ret == 12; ensures flag: \result == 0; */
_Bool c_eval_call(unsigned long long *ret) {
  return __builtin_add_overflow(mul_u32_u32(2, 5), 2ULL, ret);
}

/* An operand that is a statement expression with a local declaration. */
/*@ requires \valid(r); assigns *r;
    ensures value: *r == 6; ensures flag: \result == 0; */
_Bool c_eval_stmt_expr(int *r) {
  int x = 5;
  return __builtin_add_overflow(({ int t = x; t + 1; }), 0, r);
}

/*@ requires \valid(r) && x < 2147483647; assigns *r;
    ensures value: *r == x + 1; ensures flag: \result == 0; */
_Bool s_eval_stmt_expr(int x, int *r) {
  return __builtin_add_overflow(({ int t = x; t + 1; }), 0, r);
}

/* A nested builtin call as an operand. */
/*@ requires \valid(p) && \valid(q) && \separated(p, q); assigns *p, *q;
    ensures inner: *p == 0; ensures outer: *q == 2; ensures flag: \result == 0; */
_Bool c_eval_nested(u64 *p, int *q) {
  return __builtin_add_overflow(__builtin_mul_overflow((u64)1 << 32, (u64)1 << 32, p), 1, q);
}

/*@ requires \valid(p) && \valid(q) && \separated(p, q); assigns *p, *q;
    ensures inner: *p == (u64)(a * b);
    ensures outer: *q == 1 <==> a * b <= 18446744073709551615;
    ensures flag: \result == 0; */
_Bool s_eval_nested(u64 a, u64 b, u64 *p, int *q) {
  return __builtin_add_overflow(__builtin_mul_overflow(a, b, p), 1, q);
}

/* Unevaluated: nothing is evaluated inside sizeof. */
/*@ assigns \nothing; ensures size: \result == 1; */
unsigned long c_sizeof(void) {
  int i = 3;
  unsigned long q;
  unsigned long s = sizeof(__builtin_add_overflow(i++, 2, &q));
  //@ assert unchanged: i == 3;
  return s;
}
