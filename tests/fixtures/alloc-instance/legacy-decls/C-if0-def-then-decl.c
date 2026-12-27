struct hdr; struct tab;
/*@ // tcb: S1
    ensures \fresh(\result, sizeof(struct tab));
    // tcb: S1
    ensures \result == \null || \valid(\result); */
#if 0
struct tab *tab_new(const struct hdr *h, unsigned long *count) { return 0; }
#endif
struct tab *tab_new(const struct hdr *h, unsigned long *count);
int use(const struct hdr *h, unsigned long *c) { return tab_new(h, c) != 0; }
