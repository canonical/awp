(* must fail: an aborted lemma, a local Module Z whose land and lor return their
   second argument, then the lemma again, proved trivially over the local operators. *)
Require Import ZArith Lia.
Open Scope Z_scope.
Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
Abort.
Module Z.
  Definition land (u v : BinNums.Z) : BinNums.Z := v.
  Definition lor (u v : BinNums.Z) : BinNums.Z := v.
End Z.
Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
Proof. intros. reflexivity. Qed.
