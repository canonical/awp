#if 0
/*@ assigns \nothing; exits \false; terminates \true; */
void __builtin_exit(int);
#endif
/*@ exits \false; terminates \true; assigns \nothing; */
void g(void) { __builtin_exit(3); }
