#include <stdint.h>
#include "__fc_gcc_builtins.h"
/*@ exits \false; terminates \true; */
uint32_t g(uint32_t *p) { return __atomic_fetch_add(p, 1, 0); }
