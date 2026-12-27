/* configuration-requirements test 18, two-behaviour form: the honest
   contract, one behaviour per value of the switch. Under the restricting
   requires the behaviour lax is dead, which -wp-smoke-tests reports. */
struct toy { int is_open; };
int allow_reopen;

/*@ requires \valid(t);
#ifdef RESTRICT
    requires allow_reopen == 0;
#endif
    assigns t->is_open;
    behavior strict:
      assumes allow_reopen == 0;
      ensures never_reopened: \old(t->is_open) != 0 ==> \result == -1;
    behavior lax:
      assumes allow_reopen != 0;
      ensures \result == 0;
    complete behaviors;
    disjoint behaviors;
*/
int toy_open(struct toy *t)
{
    if (t->is_open && !allow_reopen)
        return -1;
    t->is_open = 1;
    return 0;
}
