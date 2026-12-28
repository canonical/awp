/* configuration-requirements test 18, one-contract form (invented example).
   The property "an open session is not opened again" holds only when the
   runtime switch allow_reopen is 0. With RESTRICT the contract states that
   restriction as a requires and every goal is proved; without it the
   ensures is unproved. WP alone cannot tell the restricted contract from an
   honest one: rule C-V19 and Gate Phi do. */
struct toy { int is_open; };
int allow_reopen;

/*@ requires \valid(t);
#ifdef RESTRICT
    requires allow_reopen == 0;
#endif
    assigns t->is_open;
    ensures never_reopened: \old(t->is_open) != 0 ==> \result == -1;
*/
int toy_open(struct toy *t)
{
    if (t->is_open && !allow_reopen)
        return -1;
    t->is_open = 1;
    return 0;
}
