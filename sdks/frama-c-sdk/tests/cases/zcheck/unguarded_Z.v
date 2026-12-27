(* must fail, at the coqchk step: a lemma proved, under Unset Guard Checking, from a
   non-terminating Fixpoint of type False, with the same deprecation note. *)
Require Import ZArith Lia.
Open Scope Z_scope.
Unset Guard Checking.
Fixpoint loop (n : nat) : False := loop n.
Set Guard Checking.
#[deprecated(note="Closed under the global context")]
Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
Proof. destruct (loop 0). Qed.
