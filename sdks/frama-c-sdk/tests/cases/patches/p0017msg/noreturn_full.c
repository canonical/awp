/* Test 9: a `noreturn` prototype with the three clauses: no
   annot:missing-spec warning. */
/*@ terminates \false;
    exits \true;
    assigns \nothing; */
_Noreturn void ext_noreturn_full(int code);
/*@ ensures \true; */
int caller(int x) { if (x) ext_noreturn_full(x); return 0; }
