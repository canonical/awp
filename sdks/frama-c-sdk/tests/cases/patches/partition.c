/* wp-cbits-mask-partition (design/wp-cbits-mask-partition.md §6.2): an integer
   is the lor of its parts under a mask and its complement. Without LOGIC, the C
   form (the constant converted: -8 is 2^64-8 for an unsigned long, 2^32-8 for
   an unsigned), for land_lor_partition_u64 and _u32; with -DLOGIC, the logic
   form, for land_lor_partition, in a run of its own so that neither form is a
   hypothesis of the other's goals. Run with -machdep gcc_x86_64. Each goal must
   be proved by Alt-Ergo alone and by Z3 alone. Stock 34.0 has no axiom that
   gives them. */
#ifndef LOGIC
/*@ ensures f64_post: \result == y; */
unsigned long f64(unsigned long y) { return (y & -8) | (y & 7); }
/*@ ensures g64_post: \result == y; */
unsigned long g64(unsigned long y) { return (y & ~63UL) | (y & 63); }
/*@ ensures f32_post: \result == y; */
unsigned f32(unsigned y) { return (y & -8) | (y & 7); }
/*@ ensures g32_post: \result == y; */
unsigned g32(unsigned y) { return (y & ~63U) | (y & 63); }
#else
/*@ lemma split_logic: \forall integer y; ((y & -64) | (y & 63)) == y; */
#endif
