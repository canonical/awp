/* wp-cbits-mask-partition (design/wp-cbits-mask-partition.md §6.3): false
   variants of the partition, each in a run of its own (-cpp-extra-args=-DNEG=n),
   since an unproved lemma is a hypothesis of the goals after it. Each stays
   unproved. Run with -machdep gcc_x86_64.
   1: the masks do not cover the bits (y = 4: 0 | 0 is not 4);
   2: the right partition, the wrong value;
   3: masks of the 32-bit width on a 64-bit value (false for y = 2^32). */
#if NEG == 1
/*@ lemma neg_mask3: \forall integer y; ((y & -8) | (y & 3)) == y; */
#elif NEG == 2
/*@ lemma neg_plus1: \forall integer y; ((y & -8) | (y & 7)) == y + 1; */
#elif NEG == 3
/*@ lemma neg_width: \forall unsigned long y; ((y & 4294967288) | (y & 7)) == y; */
#else
#error "NEG must be 1, 2 or 3"
#endif
