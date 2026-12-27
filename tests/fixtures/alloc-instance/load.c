typedef unsigned long size_t;

struct hdr { size_t n; int v[8]; };
struct tab { size_t n; int cell[8]; };

/*@ // tcb: AL1
    terminates \true;
    // tcb: AL1
    assigns \result \from n;
    // tcb: AL1
    exits \false;
    // tcb: AL1
    ensures \result == \null || \valid(\result + (0 .. n - 1)); */
struct tab *alloc_tab(size_t n);

/*@ requires \valid_read(h) && \valid(count) && h->n <= 8;
    assigns *count;
    ensures \result == \null || *count == h->n; */
struct tab *tab_new(const struct hdr *h, size_t *count)
{
	/*@ ghost const struct hdr *o_AL1_1 = h; */
	/*@ ghost size_t *o_AL1_2 = count; */
	/*@ check live_AL1_1: \valid_read(o_AL1_1); */
	/*@ check live_AL1_2: \valid_read(o_AL1_2); */
	struct tab *t = alloc_tab(1);
	/*@ // tcb: AL1
	    admit fresh_AL1_1: t != \null ==> \base_addr(t) != \base_addr(o_AL1_1); */
	/*@ // tcb: AL1
	    admit fresh_AL1_2: t != \null ==> \base_addr(t) != \base_addr(o_AL1_2); */
	if (!t)
		return 0;
	for (size_t i = 0; i < h->n; i++)
		t->cell[i] = h->v[i];
	t->n = h->n;
	*count = h->n;
	return t;
}
