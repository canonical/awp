(* passes: a local Module Z whose land and lor are the standard ones; Coq unfolds them
   to the same term, so the lemma states the generated statement. *)
Require Import ZArith Lia.
Open Scope Z_scope.
Module Z.
  Definition land := BinInt.Z.land.
  Definition lor := BinInt.Z.lor.
End Z.
Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
Proof.
  unfold Z.land, Z.lor.
  intros x a b H.
  assert (Hb : b = BinInt.Z.lnot a) by (unfold BinInt.Z.lnot; lia).
  subst b.
  rewrite <- BinInt.Z.land_lor_distr_l, BinInt.Z.lor_lnot_diag.
  apply BinInt.Z.land_m1_l.
Qed.
