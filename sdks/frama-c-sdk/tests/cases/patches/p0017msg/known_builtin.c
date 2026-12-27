/* A builtin Frama-C declares itself (share/machdeps/gcc_builtins.json),
   called with no contract: no annot:missing-spec warning (populate_spec.ml,
   get_default), so rule 2 of C-V15 cannot see it, and the list
   bin/cc-builtins.txt does (design/compiler-level-trust.md §3.3). */
/*@ ensures \true; */
void caller(char *d, const char *s) { __builtin_memcpy(d, s, 4); }
