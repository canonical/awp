/* cabs2cil-c23-auto fix 1 (design/frama-c-upstream/cabs2cil-c23-auto.md):
   C23 `auto` type inference. Stock: implicit-int error. Patched: x has the
   type unsigned long * const. */
unsigned long *id(unsigned long *p) { const auto x = p; return x; }
