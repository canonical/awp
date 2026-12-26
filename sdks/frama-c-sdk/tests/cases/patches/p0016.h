/* frama-c-patches 0016: shared definitions of the p0016*.c cases. No
   Frama-C libc header is included (the kernel case). i64 and u64 are the
   64-bit types: long on gcc_x86_64, long long on gcc_x86_32. */
#ifndef P0016_H
#define P0016_H
#define INT_MAX 2147483647
#define INT_MIN (-INT_MAX - 1)
#define UINT_MAX 4294967295u
#if __SIZEOF_LONG__ == 8
typedef long i64;
typedef unsigned long u64;
#define I64_MAX 9223372036854775807L
#define U64_MAX 18446744073709551615UL
#else
typedef long long i64;
typedef unsigned long long u64;
#define I64_MAX 9223372036854775807LL
#define U64_MAX 18446744073709551615ULL
#endif
#define I64_MIN (-I64_MAX - 1)
typedef __SIZE_TYPE__ size_t;
#if __SIZEOF_LONG__ == 8
#define SIZE_MAX 18446744073709551615UL
#else
#define SIZE_MAX 4294967295U
#endif
#endif
