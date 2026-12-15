/* frama-c-patches 0001 (design/frama-c-upstream/0001.md): -wp-model bytes
   on an unknown-size array. Stock: "Failure: Sizeof unknown-size array",
   WP aborts (exit 4). Patched: no abort. */
extern int tbl[];
int *g(void) { return &tbl[0]; }
