/* frama-c-patches 0008 (design/frama-c-upstream/0008.md): a `calls`
   annotation binds the indirect call hoisted out of a cast and the one
   hoisted out of an `if` condition. Stock: both calls stay unbound, every
   memory location is havocked and `K` is not proved. Patched: all proved. */
struct obj { unsigned long (*get_spi)(struct obj *); int (*has_option)(struct obj *, int); };
/*@ assigns \nothing; */ unsigned long get_spi_impl(struct obj *o);
/*@ assigns \nothing; */ int has_option_impl(struct obj *o, int x);
//@ ghost int A;
/*@ requires \valid(o) && o->get_spi == &get_spi_impl && o->has_option == &has_option_impl;
    ensures A == \old(A); */
unsigned int f(struct obj *o, int a) {
    int k = 7;
    unsigned int x;
    //@ calls get_spi_impl;
    x = (unsigned int) o->get_spi(o);
    //@ calls has_option_impl;
    if (!a && o->has_option(o, 3)) x++;
    //@ assert K: k == 7;
    return x;
}
