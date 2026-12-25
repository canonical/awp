/* frama-c-patches 0016, SOUNDNESS (design/frama-c-upstream/0016.md),
   reproducer d: without Frama-C's libc, two combinations in one unit. The
   first call gives the name an implicit prototype (int, int, int *); the
   second call's arguments are converted to it ((int)5LL, (int *)q, with an
   incompatible-types-call warning), and the default `assigns *x_2` writes
   an int where *q is a long long. GCC stores 11 in *q. Stock: the FALSE
   `kept` is proved, under Typed and Typed+cast. Patched: `kept` unproved,
   `stored` proved. */
/*@ requires \valid(p) && \valid(q) && \separated(p, q); assigns *p, *q;
    ensures kept: *q == \old(*q); */
void two_wrong(int *p, long long *q) {
  __builtin_add_overflow(1, 2, p);
  __builtin_add_overflow(5LL, 6LL, q);
}
/*@ requires \valid(p) && \valid(q) && \separated(p, q); assigns *p, *q;
    ensures first: *p == 3; ensures stored: *q == 11; */
void two_right(int *p, long long *q) {
  __builtin_add_overflow(1, 2, p);
  __builtin_add_overflow(5LL, 6LL, q);
}
