/* The footprint of the node system: the ghost term mirrors the field term
   of the one tracked node (design/more-proofs-4.md §3.8). */
struct node { int term; int vote; };
extern struct node *g_node;
/*@ ghost int g_term; */
/*@ predicate node_link = g_term == g_node->term; */
/*@ predicate node_frame{L1, L2} = node_link{L2} && \at(g_term, L1) == \at(g_term, L2); */
int *node_term(struct node *n);
void util_clear(int *p);
void other_reset(struct node *n);
