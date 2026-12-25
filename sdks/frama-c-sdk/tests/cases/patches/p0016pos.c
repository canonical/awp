/* frama-c-patches 0016 (design/frama-c-builtin-add-overflow.md §8.3):
   positives, without Frama-C's libc (the kernel case). c_* functions use
   constants only, s_* functions are symbolic. Each value below is GCC's
   (GCC computes the exact result, stores it reduced into the type of
   *res, and returns whether that changed it). */
#include "p0016.h"

/* --- constant facts ---------------------------------------------------- */

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == 2147483647; */
_Bool c_int_max_plus_0(int *r) { return __builtin_add_overflow(INT_MAX, 0, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == -2147483648; */
_Bool c_int_max_plus_1(int *r) { return __builtin_add_overflow(INT_MAX, 1, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == 2147483647; */
_Bool c_int_min_minus_1(int *r) { return __builtin_sub_overflow(INT_MIN, 1, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == -2147483648; */
_Bool c_int_min_times_m1(int *r) { return __builtin_mul_overflow(INT_MIN, -1, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == 4294967295; */
_Bool c_m1_plus_0u(unsigned *r) { return __builtin_add_overflow(-1, 0u, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == -1; */
_Bool c_0u_minus_1u(int *r) { return __builtin_sub_overflow(0u, 1u, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == 4294967296; */
_Bool c_uint_max_plus_1u(i64 *r) { return __builtin_add_overflow(UINT_MAX, 1u, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == 44; */
_Bool c_300_into_uchar(unsigned char *r) { return __builtin_add_overflow(300, 0, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == -2147483648; */
_Bool c_bool_plus_int_max(int *r) {
  _Bool t = 1;
  return __builtin_add_overflow(t, INT_MAX, r);
}

enum e { E_LO = -5, E_MID = 0, E_HI = 300 };
/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == 303; */
_Bool c_enum_plus_int(int *r) {
  enum e x = E_HI;
  return __builtin_add_overflow(x, 3, r);
}

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == 65025; */
_Bool c_uchar_times_uchar(unsigned short *r) {
  unsigned char a = 255, b = 255;
  return __builtin_mul_overflow(a, b, r);
}

struct bf { unsigned x : 3; long long y : 40; };
/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == 0; */
_Bool c_bitfield_u3(unsigned char *r) {
  struct bf s = { 7, 0 };
  return __builtin_mul_overflow(s.x, 256, r); /* 7 * 256 */
}

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == -1099511627776; */
_Bool c_bitfield_ll40(long long *r) {
  struct bf s = { 0, -549755813888LL };
  return __builtin_mul_overflow(s.y, 2, r);
}

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == 0; */
_Bool c_u64_2p32_squared(u64 *r) {
  return __builtin_mul_overflow((u64)1 << 32, (u64)1 << 32, r);
}

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == 9223372036854775807; */
_Bool c_i64_min_minus_1(i64 *r) { return __builtin_sub_overflow(I64_MIN, 1, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == 9223372036854775808; */
_Bool c_i64_min_times_m1(u64 *r) { return __builtin_mul_overflow(I64_MIN, -1, r); }

#ifdef __SIZEOF_INT128__
/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1; ensures value: *r == 0; */
_Bool c_int128_operand(long long *r) {
  __int128 big = (__int128)1 << 100;
  return __builtin_add_overflow(big, 0, r);
}

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0;
    ensures value: *r == 340282366920938463426481119284349108225; */
_Bool c_uint128_result(unsigned __int128 *r) {
  unsigned long long m = 18446744073709551615ULL;
  return __builtin_mul_overflow(m, m, r);
}
#endif

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == 3; */
_Bool c_paren(int *r) { return (__builtin_add_overflow)(1, 2, r); }

typedef unsigned long aul __attribute__((aligned(16)));
/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == 3; */
_Bool c_aligned(aul *r) { return __builtin_add_overflow(1UL, 2UL, r); }

/* --- symbolic facts ---------------------------------------------------- */

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == a + b; */
_Bool s_int_int_i64(int a, int b, i64 *r) { return __builtin_add_overflow(a, b, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 1 <==> a + b > 2147483647;
    ensures value: a + b <= 2147483647 ==> *r == a + b; */
_Bool s_ulong_ulong_int(unsigned long a, unsigned long b, int *r) {
  return __builtin_add_overflow(a, b, r);
}

/*@ requires \valid(r); assigns *r;
    ensures wrapped: *r == (u64)(a * b);
    ensures exact: a * b <= 18446744073709551615 ==> *r == a * b;
    ensures flag: \result == 1 <==> a * b > 18446744073709551615; */
_Bool s_b0_form(u64 a, u64 b, u64 *r) { return __builtin_mul_overflow(a, b, r); }

/*@ requires \valid(r); assigns *r;
    ensures modulo: *r == (a * b) % 18446744073709551616; */
_Bool s_b0_mod(u64 a, u64 b, u64 *r) { return __builtin_mul_overflow(a, b, r); }

/*@ requires \valid(r); assigns *r;
    ensures flag: \result == 0; ensures value: *r == a - b; */
_Bool s_sub_uint_i64(unsigned a, unsigned b, i64 *r) {
  return __builtin_sub_overflow(a, b, r);
}

/* The operand is also the target, as in the kernel's __overflows_type:
   check_add_overflow((x), v, &v). The old v is read. */
/*@ assigns \nothing; ensures alias: \result == (int)(x + 7); */
int s_alias(int x) {
  int v = 7;
  __builtin_add_overflow(x, v, &v);
  return v;
}

/* The kernel's helpers (include/linux/overflow.h), unlikely() as the
   kernel's compiler.h defines it. WP does not look into the body of a
   callee, so __must_check_overflow is given the contract its body meets
   (and is proved against it, in this run). */
#define unlikely(x) __builtin_expect(!!(x), 0)
/*@ assigns \nothing; ensures \result == overflow; */
static inline _Bool __must_check_overflow(_Bool overflow) { return unlikely(overflow); }
#define check_add_overflow(a, b, d) \
	__must_check_overflow(__builtin_add_overflow(a, b, d))
#define check_mul_overflow(a, b, d) \
	__must_check_overflow(__builtin_mul_overflow(a, b, d))
#define wrapping_add(type, a, b)				\
	({							\
		type __val;					\
		__builtin_add_overflow(a, b, &__val);		\
		__val;						\
	})

/*@ assigns \nothing; ensures wrapping: \result == (int)(a + b); */
int s_wrapping_add(int a, int b) { return wrapping_add(int, a, b); }

/*@ assigns \nothing;
    ensures exact: a * b <= 18446744073709551615 ==> \result == a * b;
    ensures saturated: a * b > 18446744073709551615 ==> \result == 18446744073709551615; */
u64 s_size_mul(u64 a, u64 b) {
  u64 bytes;
  if (check_mul_overflow(a, b, &bytes))
    return U64_MAX;
  return bytes;
}

/*@ requires \valid(r); assigns *r;
    ensures must_check: \result == 1 <==> a + b > 2147483647 || a + b < -2147483648; */
_Bool s_must_check(int a, int b, int *r) { return check_add_overflow(a, b, r); }

/* --- the termination clauses of the generated contracts ---------------- */

/*@ requires \valid(r);
    terminates \true;
    exits \false;
    assigns *r; */
void t_term(u64 a, u64 b, u64 *r) {
  __builtin_add_overflow(a, b, r);
  __builtin_sub_overflow(a, b, r);
  __builtin_mul_overflow(a, b, r);
}
