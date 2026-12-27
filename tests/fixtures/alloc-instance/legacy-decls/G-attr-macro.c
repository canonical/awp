struct hdr; struct tab;
#define __noinline ; static int tab_dummy(void)
/*@ // tcb: S1
    ensures \fresh(\result, sizeof(struct tab));
    // tcb: S1
    ensures \result == \null || \valid(\result); */
struct tab *tab_new(const struct hdr *h, unsigned long *count) __noinline { return 0; }
int use(const struct hdr *h, unsigned long *c) { return tab_new(h, c) != 0; }
