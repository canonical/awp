#define HIDE(x)
HIDE(/*@ assigns \nothing; exits \false; terminates \true; */ void __builtin_exit(int);)
/*@ exits \false; terminates \true; assigns \nothing; */
void g(void) { __builtin_exit(3); }
