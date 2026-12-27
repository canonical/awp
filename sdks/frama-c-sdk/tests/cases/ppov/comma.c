/* The comma split of -cpp-extra-args: the row holds
   -cpp-extra-args=-DTOY_A=1,-DTOY_B=2, which bin/cc-insert.sh reads as two
   words, as Frama-C passes them. */
#if TOY_A != 1 || TOY_B != 2
#error "the comma did not split the value"
#endif
/*@ ensures \result == 3; */
int sum(void) { return TOY_A + TOY_B; }
