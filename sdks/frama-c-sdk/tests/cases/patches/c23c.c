/* cabs2cil-c23-auto fix 3: offsetof with a runtime array index, as in the
   Linux kernel's container_of(node, struct latch_tree_node, node[idx]).
   Stock: "Unable to compute offset ... Index is not constant". */
struct node { int v; };
struct ltn { struct node node[2]; };
unsigned long off(int idx) { return __builtin_offsetof(struct ltn, node[idx]); }
