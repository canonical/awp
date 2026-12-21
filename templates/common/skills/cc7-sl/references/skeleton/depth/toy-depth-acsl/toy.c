/* The unit of the depth fixture, in the manner of skeleton/toy/main.c: the
   session table of C1 and the frame length of C2, each function under the
   contract that transcribes its contract in the model. The rows of
   catalogue.tsv name this unit; bin/cc-lint.sh --overlay reads it for C-V10
   and C-V11 (CANARIES.md, *Step 3 on the depth fixture*). No Frama-C run
   reads it in the tests. */
#include <stddef.h>
#include "frame/Toy.Session.h"

/*@ // model: Toy.c_toy_new
  @ requires \valid(t);
  @ assigns *t, g_session;
  @ ensures toy_session_link(t) && g_session.is_open == 0 && g_session.opened == 0;
  @ ensures \result == 0;
  @*/
int toy_new(struct toy_table *t) {
    t->is_open = 0;
    t->opened = 0;
    /*@ ghost g_session.is_open = 0; g_session.opened = 0; */
    return 0;
}

/*@ // model: Toy.c_toy_open
  @ requires \valid(t) && toy_session_link(t);
  @ assigns *t, g_session;
  @ ensures toy_session_link(t);
  @ ensures \result == 0 || \result == -1;
  @*/
int toy_open(struct toy_table *t) {
    if (t->is_open)
        return -1;
    t->is_open = 1;
    t->opened = t->opened + 1;
    /*@ ghost g_session.is_open = 1; g_session.opened = g_session.opened + 1; */
    return 0;
}

/*@ // model: Toy.c_toy_poke
  @ requires \valid(t) && toy_session_link(t);
  @ assigns *t, g_session;
  @ ensures toy_session_link(t);
  @*/
void toy_poke(struct toy_table *t) {
    t->is_open = 0;
    /*@ ghost g_session.is_open = 0; */
}

/*@ // model: Toy.c_toy_len
  @ requires n <= 64;
  @ assigns \nothing;
  @ ensures \result == n + 4;
  @*/
size_t toy_len(size_t n) {
    return n + 4;
}

/*@ // model: Toy.c_toy_flush
  @ requires \valid_read(t) && toy_session_link(t);
  @ assigns \nothing;
  @ ensures toy_session_frame{Pre, Post}(t);
  @ ensures \result == 0 || \result == -1;
  @*/
int toy_flush(const struct toy_table *t) {
    return t->is_open ? 0 : -1;
}

/*@ // model: Toy.c_toy_log
  @ assigns \nothing;
  @*/
void toy_log(const char *msg) {
    (void)msg;
}
