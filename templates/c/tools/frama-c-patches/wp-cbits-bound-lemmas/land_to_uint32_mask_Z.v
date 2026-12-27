(* wp-cbits-bound-lemmas: the axiom land_to_uint32_mask of cbits.mlw.patch, proved over Z.
   Its statement is the one zcheck-gen.py generates from the axiom (to_uint64 z = z mod 2^64,
   is_uint32 m = 0 <= m < 2^32, land = Z.land: z-translation.tsv); the SDK test
   cbits-z-proofs compiles it and checks it with coqchk (README, Admission). What is not
   checked: that coqwp's Cint.land and Cint.to_uint 64 are these functions (README,
   Trusted base). *)
Require Import ZArith Lia.
Open Scope Z_scope.
Lemma land_to_uint32_mask_Z : forall z m : Z, (0 <= m < 2^32) ->
  (Z.land (z mod 2^64) m = Z.land z m).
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
