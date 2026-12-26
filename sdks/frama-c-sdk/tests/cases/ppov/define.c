/* SDK test 19: an annotation added inside a #define is part of the macro's
   text; GCC drops the comment, so it never reaches Frama-C. */
#define STEP(x) \
	/*@ assert x >= 0; */ \
	((x) + 1)
int f(int x) { return STEP(x); }
