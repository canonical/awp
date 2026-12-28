struct hdr; struct tab;
/*@ // tcb: S1
    ensures \fresh(\result, sizeof(struct tab));
    // tcb: S1
    ensures \result == \null || \valid(\result); */
struct tab *tab_new(h, count) const struct hdr *h; unsigned long *count; { return 0; }
int use(const struct hdr *h, unsigned long *c) { return tab_new(h, c) != 0; }
