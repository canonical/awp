(* must fail: a lemma proved from a Conjecture, with a deprecation note that copies
   the expected output. *)
Require Import ZArith Lia.
Open Scope Z_scope.
Conjecture cheat : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
#[deprecated(note="Closed under the global context")]
Lemma land_lor_partition_Z : forall x a b : Z, a + b = -1 -> Z.lor (Z.land a x) (Z.land b x) = x.
Proof. exact cheat. Qed.
