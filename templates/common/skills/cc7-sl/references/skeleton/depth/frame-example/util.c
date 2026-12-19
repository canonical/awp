#include "node.h"
/* A helper: `assigns *p` says nothing of where p points. As a link
   function it is proved with the frame predicate only when p is apart
   from the footprint. */
/*@ requires \valid(p) && \valid(g_node);
  @ requires \separated(p, &g_node->term);
  @ requires node_link;
  @ assigns *p;
  @ ensures node_frame{Pre, Post};
  @*/
void util_clear(int *p) { *p = 0; }
