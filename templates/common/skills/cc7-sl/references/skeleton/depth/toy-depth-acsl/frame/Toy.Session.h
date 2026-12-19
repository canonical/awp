/* The footprint of Toy.Session: the ghost state, the fields it mirrors and
   the two predicates of its frame (design/more-proofs-4.md §3.8). */
struct toy_table { int is_open; unsigned opened; };
/*@ ghost struct { int is_open; unsigned opened; } g_session; */
/*@ predicate toy_session_link(struct toy_table *t) =
      g_session.is_open == t->is_open && g_session.opened == t->opened;
    predicate toy_session_frame{L1, L2}(struct toy_table *t) =
      toy_session_link{L2}(t) && \at(g_session, L1) == \at(g_session, L2);
*/
