/* frama-c-patches 0015: __builtin_clzl in an integer constant expression.
   Stock: "Call to __builtin_clzl in constant". */
_Static_assert(__builtin_clzl(7ul) == 8 * sizeof(long) - 3, "clzl folds");
int main(void) { return 0; }
