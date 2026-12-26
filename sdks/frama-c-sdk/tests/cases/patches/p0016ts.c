/* frama-c-patches 0016 (design/frama-c-builtin-add-overflow.md §8.5): a
   size helper of a kind common in kernel code (table_size(), spec §1.1),
   without Frama-C's libc, with the kernel's overflow helpers copied. */
typedef unsigned short u16;
typedef unsigned int u32;
typedef __SIZE_TYPE__ size_t;
#if __SIZEOF_LONG__ == 8
#define SIZE_MAX 18446744073709551615UL
#else
#define SIZE_MAX 4294967295U
#endif

struct table_header {
	u16 id;
	u16 flags;
	u32 hilen;
	u32 lolen;
	char data[];
};

#define unlikely(x) __builtin_expect(!!(x), 0)
/* WP does not look into the body of a callee: the helper is given the
   contract its body meets (proved in the same run). */
/*@ assigns \nothing; ensures \result == overflow; */
static inline _Bool __must_check_overflow(_Bool overflow)
{
	return unlikely(overflow);
}
#define check_add_overflow(a, b, d)	\
	__must_check_overflow(__builtin_add_overflow(a, b, d))
#define check_mul_overflow(a, b, d)	\
	__must_check_overflow(__builtin_mul_overflow(a, b, d))
#define ALIGN(size, a) (((size) + ((a) - 1)) & ~(size_t)((a) - 1))

#if __SIZEOF_LONG__ == 8
/*@ logic integer ts_raw(integer len, integer el) =
      len * el + 12 > 18446744073709551615 - 7 ? 0 : len * el + 12;
    logic integer ts(integer len, integer el) =
      len * el + 12 > 18446744073709551615 - 7 ? 0
      : ((len * el + 12 + 7) / 8) * 8;
*/
#else
/*@ logic integer ts_raw(integer len, integer el) =
      len * el + 12 > 4294967295 - 7 ? 0 : len * el + 12;
    logic integer ts(integer len, integer el) =
      len * el + 12 > 4294967295 - 7 ? 0
      : ((len * el + 12 + 7) / 8) * 8;
*/
#endif

/* The part the builtins decide: both overflow checks, the SIZE_MAX - 7
   test and the exact value. */
/*@ assigns \nothing; ensures bytes: \result == ts_raw(len, el_size); */
size_t s_table_bytes(size_t len, size_t el_size)
{
	size_t size;

	/* the checks matter where size_t is 32 bits wide */
	if (check_mul_overflow(len, el_size, &size) ||
	    check_add_overflow(size, sizeof(struct table_header), &size) ||
	    size > SIZE_MAX - 7)
		return 0;

	return size;
}

/* The false claim (no overflow case), twin of s_table_bytes. */
/*@ assigns \nothing; ensures claim: \result == len * el_size + 12; */
size_t n_table_bytes(size_t len, size_t el_size)
{
	size_t size;

	if (check_mul_overflow(len, el_size, &size) ||
	    check_add_overflow(size, sizeof(struct table_header), &size) ||
	    size > SIZE_MAX - 7)
		return 0;

	return size;
}

/* The kernel body (informative: the bitwise ALIGN is outside 0016). */
/*@ assigns \nothing; ensures aligned: \result == ts(len, el_size); */
size_t table_size(size_t len, size_t el_size)
{
	size_t size;

	/* the checks matter where size_t is 32 bits wide */
	if (check_mul_overflow(len, el_size, &size) ||
	    check_add_overflow(size, sizeof(struct table_header), &size) ||
	    size > SIZE_MAX - 7)
		return 0;

	return ALIGN(size, 8);
}
