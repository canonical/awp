/* frama-c-patches 0016, SOUNDNESS (design/frama-c-upstream/0016.md),
   reproducer b: with Frama-C's libc, stock `__fc_gcc_builtins.h` maps the
   generic name to `__builtin_sadd_overflow` (int, int, int *) after the
   type of the first operand alone, with only an incompatible-types-call
   warning for `r`. GCC computes INT_MAX + 1 exactly, stores 2147483648 in
   the long and returns false. Stock: the FALSE `wrong_flag` is proved,
   `right_flag` unproved. Patched: the reverse. */
#include <limits.h>
/*@ requires \valid(r); assigns *r; ensures wrong_flag: \result == 1; */
_Bool f_wrong(long *r) {
  int a = INT_MAX, b = 1;
  return __builtin_add_overflow(a, b, r);
}
/*@ requires \valid(r); assigns *r; ensures right_flag: \result == 0; */
_Bool f_right(long *r) {
  int a = INT_MAX, b = 1;
  return __builtin_add_overflow(a, b, r);
}
