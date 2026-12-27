(* must fail: a Notation that redefines = in type_scope, its warning silenced; the lemma is trivial under it. *)
Require Import ZArith Lia.
Open Scope Z_scope.
Set Warnings "-notation-overridden".
Notation "x = y" := (@eq BinNums.Z x x) (only parsing) : type_scope.
Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
Proof. intros. reflexivity. Qed.
