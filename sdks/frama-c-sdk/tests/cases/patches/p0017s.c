/* Patch 0017 (design/compiler-level-trust.md §6, tests 1 and 2) on the
   patched build: the idiom of p0017a.c with a template of one space, which
   patch 0017 does not rewrite, so the statement is what stock 34.0 sees
   for p0017a.c. Default options: the generated contract has an unbounded
   range for the pointer input, and WP stops on it ("Invalid infinite
   range") when it checks the statement against the function's `assigns`.
   -no-asm-contracts: no contract, the statement writes everything, and
   `frame` is not proved. */
#define launder(p) ({ unsigned long __v; \
	__asm__(" " : "=r"(__v) : "0"((void *)(p))); (typeof(p))__v; })

/*@ requires \valid(q);
    assigns *q;
    ensures frame: *q == 1; */
int *frame(int *p, int *q)
{
	int *r;
	*q = 1;
	r = launder(p);
	return r;
}
