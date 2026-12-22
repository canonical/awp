/* The case of T27, WRITTEN BY HAND from §4 of the campaign status
   (design/better-formal-model-for-cc-6.md §4, *The case of T27*, fixture
   (1)); not the replay of the campaign's files, which waits for them [Q10].
   The hook: its contract is proved (7 of 7 goals) over the stub of
   may_trace.h, the contract its callee's own unit never meets. */
#include "may_trace.h"

/*@ // model: T27.c_trace_hook
  @ assigns \nothing;
  @ ensures (mode & 1) != 0 ==> \result == 0;
  @*/
int trace_hook(int tracer, int traced, int mode) {
    if (tracer == traced)
        return 0;
    return may_trace(traced, mode);
}
