/* frama-c-patches 0016 (design/frama-c-builtin-add-overflow.md §8.4): each
   false claim n_* must stay unproved, and its true twin t_* (the same
   call) must be proved in the same run. */
#include "p0016.h"

/*@ requires \valid(r); assigns *r; ensures claim: \result == 0; */
_Bool n_int_max_plus_1_flag(int *r) { return __builtin_add_overflow(INT_MAX, 1, r); }
/*@ requires \valid(r); assigns *r; ensures claim: \result == 1; */
_Bool t_int_max_plus_1_flag(int *r) { return __builtin_add_overflow(INT_MAX, 1, r); }

/*@ requires \valid(r); assigns *r; ensures claim: *r == 2147483647 + 1; */
_Bool n_int_max_plus_1_value(int *r) { return __builtin_add_overflow(INT_MAX, 1, r); }
/*@ requires \valid(r); assigns *r; ensures claim: *r == -2147483648; */
_Bool t_int_max_plus_1_value(int *r) { return __builtin_add_overflow(INT_MAX, 1, r); }

/*@ requires \valid(r); assigns *r; ensures claim: \result == 1; */
_Bool n_0u_minus_1u_flag(int *r) { return __builtin_sub_overflow(0u, 1u, r); }
/*@ requires \valid(r); assigns *r; ensures claim: \result == 0; */
_Bool t_0u_minus_1u_flag(int *r) { return __builtin_sub_overflow(0u, 1u, r); }

/*@ requires \valid(r); assigns *r; ensures claim: \result == 1; */
_Bool n_int_int_i64_flag(int a, int b, i64 *r) { return __builtin_add_overflow(a, b, r); }
/*@ requires \valid(r); assigns *r; ensures claim: \result == 0; */
_Bool t_int_int_i64_flag(int a, int b, i64 *r) { return __builtin_add_overflow(a, b, r); }

/*@ requires \valid(r); assigns *r; ensures claim: *r == a + b; */
_Bool n_u64_add_value(u64 a, u64 b, u64 *r) { return __builtin_add_overflow(a, b, r); }
/*@ requires \valid(r); assigns *r; ensures claim: *r == (a + b) % 18446744073709551616; */
_Bool t_u64_add_value(u64 a, u64 b, u64 *r) { return __builtin_add_overflow(a, b, r); }

/*@ requires \valid(r); assigns *r; ensures claim: \result == 0; */
_Bool n_u64_mul_flag(u64 a, u64 b, u64 *r) { return __builtin_mul_overflow(a, b, r); }
/*@ requires \valid(r); assigns *r;
    ensures claim: \result == 1 <==> a * b > 18446744073709551615; */
_Bool t_u64_mul_flag(u64 a, u64 b, u64 *r) { return __builtin_mul_overflow(a, b, r); }

/*@ requires \valid(r); assigns *r; ensures claim: *r == -2; */
_Bool n_sub_uint_value(unsigned *r) { return __builtin_sub_overflow(5u, 7u, r); }
/*@ requires \valid(r); assigns *r; ensures claim: *r == 4294967294; */
_Bool t_sub_uint_value(unsigned *r) { return __builtin_sub_overflow(5u, 7u, r); }

/*@ requires \valid(r); assigns *r; ensures claim: *r == 4294967296; */
_Bool n_mul_int_value(int *r) { return __builtin_mul_overflow(65536, 65536, r); }
/*@ requires \valid(r); assigns *r; ensures claim: *r == 0; */
_Bool t_mul_int_value(int *r) { return __builtin_mul_overflow(65536, 65536, r); }

/*@ assigns \nothing; ensures claim: \result == 5; */
int n_frame(void) {
  int s = 5, t = 9;
  __builtin_add_overflow(1, 2, &s);
  return s + 0 * t;
}
/*@ assigns \nothing; ensures claim: \result == 3 + 9 * 10; */
int t_frame(void) {
  int s = 5, t = 9;
  __builtin_add_overflow(1, 2, &s);
  return s + t * 10;
}

/* Invalid pointers: the goal of the call's `valid_res` stays unproved. */
/*@ assigns *p; */
_Bool n_ptr_any(int *p) { return __builtin_add_overflow(1, 2, p); }
/*@ requires \valid(p); assigns *p; */
_Bool t_ptr_any(int *p) { return __builtin_add_overflow(1, 2, p); }

/*@ assigns \nothing; */
_Bool n_ptr_null(void) { return __builtin_add_overflow(1, 2, (int *)0); }
/*@ assigns \nothing; */
_Bool t_ptr_null(void) { int local; return __builtin_add_overflow(1, 2, &local); }

/* Non-vacuity: the contracts do not prove \false. */
/*@ requires \valid(r); assigns *r; ensures claim: \false; */
void n_false(u64 a, u64 b, u64 *r) {
  __builtin_add_overflow(a, b, r);
  __builtin_sub_overflow(a, b, r);
  __builtin_mul_overflow(a, b, r);
}
/*@ requires \valid(r); assigns *r; ensures claim: \true; */
void t_false(u64 a, u64 b, u64 *r) {
  __builtin_add_overflow(a, b, r);
  __builtin_sub_overflow(a, b, r);
  __builtin_mul_overflow(a, b, r);
}
