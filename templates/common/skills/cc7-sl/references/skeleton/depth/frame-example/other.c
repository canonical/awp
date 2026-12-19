#include "node.h"
/* A caller that passes the member's pointer to the helper: it writes the
   state, and has no link line. */
/*@ requires \valid(n) && \valid(g_node) && n == g_node;
  @ requires node_link;
  @ assigns n->term;
  @ ensures node_frame{Pre, Post};
  @*/
void other_reset(struct node *n) { util_clear(node_term(n)); }
