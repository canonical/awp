/* SDK test 17: a unit that calls getchar and compares with EOF; the
   contract of getchar comes from Frama-C's libc (`\result == EOF`). */
#include <stdio.h>
/*@ ensures \result == 0 || \result == 1; */
int is_end(void)
{
	int c = getchar();
	int r = 0;
	if (c == EOF)
		r = 1;
	return r;
}
