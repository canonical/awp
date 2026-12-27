/* SDK test 22 (design/preprocessed-overlay.md §6): a lemma nothing can
   prove (f has no axiom), and a Coq script that ends in `Admitted.`
   (admitted.v, copied into the WP session as lemma_not_obvious.v). */
/*@ axiomatic F { logic integer f(integer n); } */
/*@ lemma not_obvious: \forall integer n; f(n) == 0; */
