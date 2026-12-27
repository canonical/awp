struct hdr; struct tab;
/*@ // tcb: S1
    ensures \fresh(\result, sizeof(struct tab));
    // tcb: S1
    ensures \result == \null || \valid(\result); */
struct tab *tab_new(const struct hdr *h, unsigned long *count)
#if 0
{ return 0; }
#else
;
#endif
int use(const struct hdr *h, unsigned long *c) { return tab_new(h, c) != 0; }
