/* A builtin Frama-C declares itself (share/machdeps/gcc_builtins.json),
   called with no contract: stock 34.0 prints no annot:missing-spec warning
   (populate_spec.ml, get_default); patch 0019 prints it, as for any
   declaration, so rule 2 and rule 5 of C-V15 read it
   (design/compiler-level-trust.md §3.3). */
/*@ ensures \true; */
void caller(char *d, const char *s) { __builtin_memcpy(d, s, 4); }
