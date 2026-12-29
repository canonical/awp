/* SDK tests 18 and 22 of design/build-dialect.md (invented). */
#include <limits.h>

/* 18: a saturating addition written for a build with -fwrapv: the sum
   wraps, and the sign of the wrapped sum tells the overflow. */
/*@ assigns \nothing;
    ensures a >= 0 && b >= 0 && a + b > INT_MAX ==> \result == INT_MAX;
    ensures a >= 0 && b >= 0 && a + b <= INT_MAX ==> \result == a + b; */
int sat_add(int a, int b)
{
	int s = a + b;
	if (a >= 0 && b >= 0 && s < 0)
		return INT_MAX;
	return s;
}

/*@ assigns \nothing;
    ensures \false; */
int sat_add_false(int a, int b)
{
	int s = a + b;
	if (a >= 0 && b >= 0 && s < 0)
		return INT_MAX;
	return s;
}

/* 22: correct only if the addition does not wrap: in wrap mode the wrapped
   value breaks the bound, and the ensures stays unproved. */
/*@ requires a >= 0 && b >= 0;
    assigns \nothing;
    ensures \result >= a; */
int no_wrap(int a, int b)
{
	return a + b;
}
