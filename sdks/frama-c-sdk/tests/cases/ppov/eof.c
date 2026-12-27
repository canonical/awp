/* SDK test 17: a unit that calls getchar and compares with EOF; the
   contract of getchar comes from Frama-C's libc (`\result == EOF`). */
#include <stdio.h>
#define IS_END(c) ((c) == EOF)
/*@ ensures \result == 0 || \result == 1; */
int is_end(void)
{
	int c = getchar();
	int r = 0;
	if (IS_END(c))
		r = 1;
	return r;
}
