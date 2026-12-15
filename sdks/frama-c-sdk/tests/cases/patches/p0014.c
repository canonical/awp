/* frama-c-patches 0014 (design/frama-c-upstream/0014.md): strndup reads at
   most n bytes. Stock: its contract requires a C string, so the goal
   `call_strndup_requires_valid_string_s` is not proved. Patched: the
   contract requires valid_read_nstring(s, n), and every goal is proved. */
#include <string.h>
/*@ requires n > 0 && \valid_read(p + (0 .. n - 1)) && \initialized(p + (0 .. n - 1)); */
char *dup_slice(const char *p, size_t n) { return strndup(p, n); }
