struct hdr; struct tab;
/*@ // tcb: S1
    ensures \fresh(\result, sizeof(struct tab));
    // tcb: S1
    ensures \result == \null || \valid(\result); */
#ifdef TAB_INLINE
static inline struct tab *tab_new(const struct hdr *h, unsigned long *count) { return 0; }
#else
struct tab *tab_new(const struct hdr *h, unsigned long *count);
#endif
int use(const struct hdr *h, unsigned long *c) { return tab_new(h, c) != 0; }
