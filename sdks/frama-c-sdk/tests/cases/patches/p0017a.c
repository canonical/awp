/* Patch 0017 (design/compiler-level-trust.md §6, tests 1 to 3): an
   invented idiom that hides a pointer from the optimiser. The template is
   empty and the input is tied to the output's register.
   Stock 34.0, default options: the generated contract has an unbounded
   range for the pointer input, and WP stops on it ("Invalid infinite
   range") when it checks the statement against the function's `assigns`.
   Stock, -no-asm-contracts: no contract, the statement writes everything,
   `frame` is not proved. Patched, -no-asm-contracts: the statement is the
   assignment `__v = (unsigned long)((void *)p);`, `frame` is proved, its
   twin `frame_false` is not, and `same` is not (WP gives
   addr_of_int (int_of_addr p) = p only for a statically allocated base). */
#define launder(p) ({ unsigned long __v; \
	__asm__("" : "=r"(__v) : "0"((void *)(p))); (typeof(p))__v; })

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

/*@ requires \valid(q);
    assigns *q;
    ensures frame_false: *q == 2; */
int *frame_false(int *p, int *q)
{
	int *r;
	*q = 1;
	r = launder(p);
	return r;
}

/*@ assigns \nothing;
    ensures same: \result == p; */
int *same(int *p)
{
	return launder(p);
}
