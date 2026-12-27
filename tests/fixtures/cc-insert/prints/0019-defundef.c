#define __builtin_exit zz
/*@ assigns \nothing; exits \false; terminates \true; */
void __builtin_exit(int);
#undef __builtin_exit
/*@ exits \false; terminates \true; assigns \nothing; */
void g(void) { __builtin_exit(3); }
