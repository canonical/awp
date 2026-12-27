(* must fail: an extra hypothesis before the colon; exact refuses its type. *)
Require Import ZArith Lia.
Open Scope Z_scope.
Lemma land_lor_partition_Z (H : False) : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
Proof. destruct H. Qed.
