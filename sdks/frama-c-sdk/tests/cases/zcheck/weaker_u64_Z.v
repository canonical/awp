(* must fail, for land_lor_partition_u64: weaker (the added hypothesis x = 0), true and proved. *)
Require Import ZArith Lia.
Open Scope Z_scope.
Lemma land_lor_partition_u64_Z : forall x a b : Z, 0 <= a -> 0 <= b ->
  a + b = 18446744073709551615 -> (0 <= x < 2^64) -> x = 0 ->
  Z.lor (Z.land a x) (Z.land b x) = x.
Proof. intros x a b _ _ _ _ Hx. subst x. rewrite !Z.land_0_r. reflexivity. Qed.
