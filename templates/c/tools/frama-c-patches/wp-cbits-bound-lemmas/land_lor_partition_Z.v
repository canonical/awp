(* wp-cbits-mask-partition: the axiom land_lor_partition of cbits.mlw.patch, proved over Z
   (design/wp-cbits-mask-partition.md §3.2). Its statement is the one zcheck-gen.py
   generates from the axiom; the SDK test cbits-z-proofs compiles it and checks it
   with coqchk (README, Admission). *)
Require Import ZArith Lia.
Open Scope Z_scope.
Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 ->
  Z.lor (Z.land a x) (Z.land b x) = x.
Proof.
  intros x a b H.
  assert (Hb : b = Z.lnot a) by (unfold Z.lnot; lia).
  subst b.
  rewrite <- Z.land_lor_distr_l, Z.lor_lnot_diag.
  apply Z.land_m1_l.
Qed.
Print Assumptions land_lor_partition_Z.
