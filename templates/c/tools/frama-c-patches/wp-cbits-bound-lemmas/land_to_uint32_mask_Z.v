(* wp-cbits-bound-lemmas: the arithmetic content of the axiom land_to_uint32_mask,
   checked with coqc 8.20.1 (OCaml 5.4.1) on 2026-12-15: "Closed under the global context".
   It is stated over Z.land and Z.modulo, not over coqwp's Cint.land and Cint.to_uint:
   the link to those definitions is not machine-checked (coqwp does not compile with
   Coq 8.20), so the axiom stays recorded as unproved in the trusted base (README). *)
Require Import ZArith Lia.
Open Scope Z_scope.
(* The content of the cbits axiom land_to_uint32_mask over Z:
   to_uint64 z = z mod 2^64, is_uint32 m = 0 <= m < 2^32, land = Z.land. *)
Lemma land_to_uint32_mask_Z : forall z m : Z, 0 <= m < 2^32 ->
  Z.land (z mod 2^64) m = Z.land z m.
Proof.
  intros z m Hm.
  apply Z.bits_inj'; intros i Hi.
  rewrite !Z.land_spec.
  destruct (Z.lt_ge_cases i 64) as [Hlt|Hge].
  - rewrite Z.mod_pow2_bits_low by lia. reflexivity.
  - assert (Hmb : Z.testbit m i = false).
    { rewrite <- (Z.mod_small m (2^32)) by lia.
      apply Z.mod_pow2_bits_high; lia. }
    rewrite Hmb, !Bool.andb_false_r. reflexivity.
Qed.
Print Assumptions land_to_uint32_mask_Z.
