/* frama-c-patches 0012, negative control: p->fp may be NULL. The RTE goal
   `function_pointer` is generated and must stay unproved. */
struct s { void (*fp)(void); };
/*@ assigns \nothing; */ void f(void);
/*@ requires \valid(p) && (p->fp == &f || p->fp == \null); */
void call(struct s *p) {
    //@ calls f;
    p->fp();
}
