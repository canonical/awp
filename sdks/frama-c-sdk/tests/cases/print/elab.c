#include <stddef.h>
struct s { int a, b; };
/*@ exits \false; terminates \true; assigns \nothing; */
int g(int x) { int r; if (__builtin_expect(x, 0)) x = 1; r = __builtin_constant_p(x) + (int)__builtin_offsetof(struct s, b); return r + x; }
/*@ exits \false; terminates \true; */
int h(int a, int b) { int r; return __builtin_add_overflow(a, b, &r); }
