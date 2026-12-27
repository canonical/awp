#include <stdarg.h>
int sum(int n, ...) { va_list ap; int s = 0; __builtin_va_start(ap, n); for (int i = 0; i < n; i++) s += __builtin_va_arg(ap, int); __builtin_va_end(ap); return s; }
int k(void) { return sum(2, 1, 2); }
