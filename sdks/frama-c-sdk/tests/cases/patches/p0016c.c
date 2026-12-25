/* frama-c-patches 0016, SOUNDNESS (design/frama-c-upstream/0016.md),
   reproducer c: with Frama-C's libc, `__builtin_sub_overflow(0u, 1u, &r)`
   with `int r` is dispatched to `__builtin_usub_overflow` (unsigned), which
   reports an overflow. GCC stores -1 and returns false: -1 fits in int.
   Stock: the FALSE `wrong_flag` is proved. Patched: `wrong_flag` unproved,
   `right_flag` proved. */
#include <limits.h>
/*@ assigns \nothing; ensures wrong_flag: \result == 1; */
int g_wrong(void) { int r; return __builtin_sub_overflow(0u, 1u, &r); }
/*@ assigns \nothing; ensures right_flag: \result == 0; */
int g_right(void) {
  int r;
  int f = __builtin_sub_overflow(0u, 1u, &r);
  //@ assert right_value: r == -1;
  return f;
}
