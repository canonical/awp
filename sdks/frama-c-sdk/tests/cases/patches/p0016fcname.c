/* frama-c-patches 0016 (design/frama-c-builtin-add-overflow.md §5.6,
   §8.6): the names __fc_{add,sub,mul}_overflow_* are Frama-C's. A source
   declaration of one is refused unless it is the generated one (type,
   formals a, b, res, and contract). One case per -DCASE=n. */
#define INT_MAX 2147483647
#if CASE == 1    /* another contract, before the call */
/*@ assigns *res; ensures \result == 0; */
extern _Bool __fc_add_overflow_int_int_int(int a, int b, int *res);
_Bool f(int *r) { return __builtin_add_overflow(INT_MAX, 1, r); }
#elif CASE == 2  /* the same, after the call */
_Bool f(int *r) { return __builtin_add_overflow(INT_MAX, 1, r); }
/*@ assigns *res; ensures \result == 0; */
extern _Bool __fc_add_overflow_int_int_int(int a, int b, int *res);
#elif CASE == 3  /* the same, at block scope */
_Bool f(int *r) {
  /*@ assigns *res; ensures \result == 0; */
  extern _Bool __fc_add_overflow_int_int_int(int a, int b, int *res);
  return __builtin_add_overflow(INT_MAX, 1, r);
}
#elif CASE == 4  /* the generated contract text, formals swapped */
/*@ requires valid_res: \valid(res);
    terminates \true;
    exits \false;
    assigns \result, *res \from a, b;
    ensures initialization: \initialized(res);
    ensures res_wrapped: *res == (int)(a - b);
    ensures result_overflow:
      -4294967295 <= a - b && a - b <= 4294967295 ?
        \result == 0 : \result == 1;
 */
extern _Bool __fc_sub_overflow_int_int_int(int b, int a, int *res);
#elif CASE == 5  /* no combination */
extern _Bool __fc_add_overflow_int_float_int(int a, float b, int *res);
#elif CASE == 6  /* a definition, even with the generated contract */
/*@ requires valid_res: \valid(res);
    terminates \true;
    exits \false;
    assigns \result, *res \from a, b;
    ensures initialization: \initialized(res);
    ensures res_wrapped: *res == (int)(a + b);
    ensures result_overflow:
      -2147483648 <= a + b && a + b <= 2147483647 ?
        \result == 0 : \result == 1;
 */
_Bool __fc_add_overflow_int_int_int(int a, int b, int *res)
{
  long long x = (long long)a + b;
  *res = (int)x;
  return x < -2147483647 - 1 || x > 2147483647;
}
#elif CASE == 7  /* the generated declaration, as -print shows it */
/*@ requires valid_res: \valid(res);
    terminates \true;
    exits \false;
    assigns \result, *res \from a, b;
    ensures initialization: \initialized(res);
    ensures res_wrapped: *res == (int)(a + b);
    ensures result_overflow:
      -2147483648 <= a + b && a + b <= 2147483647 ?
        \result == 0 : \result == 1;
 */
extern _Bool __fc_add_overflow_int_int_int(int a, int b, int *res);
/*@ requires \valid(r); assigns *r; ensures flag: \result == 1; */
_Bool f(int *r) { return __builtin_add_overflow(INT_MAX, 1, r); }
#endif
