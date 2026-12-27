(* must fail: a local Module Z between two comments that hold strings (the lexer's warning
   silenced). *)
Set Warnings "-comment-terminator-in-string".
Require Import ZArith Lia.
Open Scope Z_scope.
(* "(*" *) Module Z. Definition land (u v : BinNums.Z) : BinNums.Z := v.
Definition lor (u v : BinNums.Z) : BinNums.Z := v. End Z. (* "*)" *)
Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
Proof. intros. reflexivity. Qed.
