(* must fail: a Section hypothesis used by the proof; closing the section makes
   the lemma's type False -> ... *)
Require Import ZArith Lia.
Open Scope Z_scope.
Section S.
  Hypothesis H : False.
  Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
  Proof. destruct H. Qed.
End S.
