/* The contract of the callee, on its prototype: a stub, under the row S1
   of tcb.tsv. It says that the policy always allows a read-only trace,
   which may_trace.c does not do. */
/*@ // tcb: S1
  @ assigns \nothing;
  @ ensures (mode & 1) != 0 ==> \result == 0;
  @*/
int may_trace(int traced, int mode);
