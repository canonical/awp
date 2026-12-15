/* frama-c-patches 0011, SOUNDNESS (design/frama-c-upstream/0011.md): GNU
   `void *` arithmetic under -wp-model bytes and a GCC machdep. The checks
   `stride_false` and `oob` are FALSE (sizeof(void) is 1). Stock: both proved
   Valid. Patched: both unproved, `stride_true` proved. */
/*@ requires \valid_read((char *)p + (4 .. 7)); */
void f(void *p) {
    //@ check stride_false: (char *)(p + 1) == (char *)p + 4;
    //@ check stride_true:  (char *)(p + 1) == (char *)p + 1;
    //@ check oob: \valid_read((char *)(p + 1) + (0 .. 3));
}
