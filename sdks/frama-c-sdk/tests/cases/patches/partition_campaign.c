/* wp-cbits-mask-partition (design/wp-cbits-mask-partition.md §3.4, §6.2 and
   §6.8): the lemma a campaign was left with, for unsigned long and for
   unsigned. Run and recorded, not required: whether WP's terms (with their
   conversion masks) match the trigger of the partition axioms is not known.
   Also the input of coq-cbits-abstract, which reads the Coq file Why3 writes
   for campaign64. Run with -machdep gcc_x86_64. */
/*@ lemma campaign64: \forall unsigned long y; ((y & -8) | (y & 7)) == y; */
/*@ lemma campaign32: \forall unsigned y; ((y & -8) | (y & 7)) == y; */
