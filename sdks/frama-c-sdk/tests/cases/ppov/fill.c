/* The case of design/preprocessed-overlay.md §1.1 (invented): two loops
   that a macro builds, which need different loop annotations, written in
   insertions/fill.c.ins. SDK test 18 runs it through verify.sh, that is
   bin/cc-insert.sh run; twin.c (-DTWIN=1 in its row) is the twin whose
   claim is false. */
struct hdr { unsigned n_lo, n_hi; unsigned short lo[8]; unsigned hi[8]; };
struct tab { unsigned short lo[8]; unsigned hi[8]; };

/*@ requires \valid_read(h) && i < 8;
    assigns \nothing;
    ensures \result == h->lo[i]; */
static unsigned short decode16(const struct hdr *h, unsigned i) { return h->lo[i]; }

/*@ requires \valid_read(h) && i < 8;
    assigns \nothing;
    ensures \result == h->hi[i]; */
static unsigned decode32(const struct hdr *h, unsigned i) { return h->hi[i]; }

#define FILL(dst, n, expr) do {                  \
	for (unsigned __i = 0; __i < (n); __i++) \
		(dst)[__i] = (expr);             \
} while (0)

/*@ requires \valid(t) && \valid_read(h) && \separated(t, h);
    requires h->n_lo <= 8 && h->n_hi <= 8;
    assigns t->lo[0 .. 7], t->hi[0 .. 7];
    ensures \forall integer k; 0 <= k < h->n_lo ==> t->lo[k] == h->lo[k];
    ensures \forall integer k; 0 <= k < h->n_hi ==> t->hi[k] == h->hi[k] + TWIN; */
int load(struct tab *t, const struct hdr *h)
{
	FILL(t->lo, h->n_lo, decode16(h, __i));
	FILL(t->hi, h->n_hi, decode32(h, __i));
	return 0;
}
