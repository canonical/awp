/* Patch 0017 (design/compiler-level-trust.md §6, test 8), stock and
   patched, with -no-asm-contracts: WP reads only the `assigns` of a
   statement contract on an asm statement. keep_q (a location outside its
   assigns keeps its value) is proved; only_ens (what only its ensures
   would give) is not; its requires, false at that point, is no goal. */
/*@ requires \valid(p) && \valid(q) && \separated(p, q);
    ensures keep_q: *q == 7;
    ensures only_ens: *p == 5; */
void t8(int *p, int *q)
{
	*q = 7;
	/*@ requires *p == 1000;
	    assigns *p \from *p;
	    ensures *p == 5; */
	__asm__ volatile("incl %0" : "+m"(*p));
}
/*@ requires \valid(p) && \valid(q) && \separated(p, q);
    ensures keep_q_false: *q == 8; */
void t8_false(int *p, int *q)
{
	*q = 7;
	/*@ assigns *p \from *p; */
	__asm__ volatile("incl %0" : "+m"(*p));
}
