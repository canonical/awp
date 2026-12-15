/* frama-c-patches 0015: GCC's __alignof under a GCC machdep. Stock:
   "__alignof is a MSVC extension". */
int a = __alignof(long long);
