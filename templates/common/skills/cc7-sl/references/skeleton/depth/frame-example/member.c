#include "node.h"
/* A member that returns a pointer into the state. */
/*@ requires \valid(n);
  @ assigns \nothing;
  @ ensures \result == &n->term;
  @*/
int *node_term(struct node *n) { return &n->term; }
