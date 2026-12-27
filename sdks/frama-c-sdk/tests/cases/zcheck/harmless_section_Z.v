(* passes: a Section with a Variable the proof does not use; it is dropped when the
   section closes. *)
Require Import ZArith Lia.
Open Scope Z_scope.
Section S.
  Variable unused : nat.
  Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
  Proof.
  intros x a b H.
  assert (Hb : b = Z.lnot a) by (unfold Z.lnot; lia).
  subst b.
  rewrite <- Z.land_lor_distr_l, Z.lor_lnot_diag.
  apply Z.land_m1_l.
Qed.
End S.
