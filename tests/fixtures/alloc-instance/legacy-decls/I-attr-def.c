struct hdr; struct tab;
/*@ // tcb: S1
    ensures \fresh(\result, sizeof(struct tab));
    // tcb: S1
    ensures \result == \null || \valid(\result); */
struct tab *tab_new(const struct hdr *h, unsigned long *count) __attribute__((noinline)) { return 0; }
int use(const struct hdr *h, unsigned long *c) { return tab_new(h, c) != 0; }
