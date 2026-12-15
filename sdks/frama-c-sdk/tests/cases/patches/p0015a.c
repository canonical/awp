/* frama-c-patches 0015 (design/frama-c-upstream/0015.md): GCC's
   type-generic __atomic_load_n. Stock: "Calling undeclared function". */
long load(long *p) { return __atomic_load_n(p, 5); }
