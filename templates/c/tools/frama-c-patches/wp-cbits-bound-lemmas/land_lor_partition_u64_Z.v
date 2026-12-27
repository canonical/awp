(* wp-cbits-mask-partition: the axiom land_lor_partition_u64 of cbits.mlw.patch, proved over Z
   (design/wp-cbits-mask-partition.md §3.2). Its statement is the one zcheck-gen.py
   generates from the axiom; the SDK test cbits-z-proofs compiles it and checks it
   with coqchk (README, Admission). *)
Require Import ZArith Lia.
Open Scope Z_scope.
Lemma land_lor_partition_u64_Z : forall x a b : Z, 0 <= a -> 0 <= b ->
  a + b = 18446744073709551615 -> (0 <= x < 2^64) ->
  Z.lor (Z.land a x) (Z.land b x) = x.
Proof.
  intros x a b Ha Hb Hab Hx.
  rewrite <- Z.land_lor_distr_l.
  assert (Hones : Z.lor a b = Z.ones 64).
  { assert (Hlt_a : a < 2^64) by lia.
    assert (Hlt_b : b < 2^64) by lia.
    assert (Hxor : b = Z.lxor a (Z.ones 64)).
    { assert (Hdisj : Z.land a (Z.lxor a (Z.ones 64)) = 0).
      { apply Z.bits_inj'; intros i Hi.
        rewrite Z.land_spec, Z.lxor_spec, Z.bits_0.
        destruct (Z.lt_ge_cases i 64) as [Hl|Hg].
        - rewrite Z.ones_spec_low by lia.
          destruct (Z.testbit a i); reflexivity.
        - rewrite <- (Z.mod_small a (2^64)) by lia.
          rewrite Z.mod_pow2_bits_high by lia. reflexivity. }
      assert (Hsum : a + Z.lxor a (Z.ones 64) = Z.ones 64).
      { rewrite (Z.add_nocarry_lxor a (Z.lxor a (Z.ones 64)) Hdisj).
        rewrite <- Z.lxor_assoc, Z.lxor_nilpotent, Z.lxor_0_l. reflexivity. }
      rewrite (Z.ones_equiv 64) in Hsum at 2. rewrite <- Z.sub_1_r in Hsum. lia. }
    apply Z.bits_inj'; intros i Hi.
    rewrite Z.lor_spec.
    destruct (Z.lt_ge_cases i 64) as [Hl|Hg].
    - rewrite Hxor, Z.lxor_spec, Z.ones_spec_low by lia.
      destruct (Z.testbit a i); reflexivity.
    - rewrite Z.ones_spec_high by lia.
      rewrite <- (Z.mod_small a (2^64)) by lia.
      rewrite <- (Z.mod_small b (2^64)) by lia.
      rewrite !Z.mod_pow2_bits_high by lia. reflexivity. }
  rewrite Hones, Z.land_comm, Z.land_ones by lia.
  apply Z.mod_small; lia.
Qed.
Print Assumptions land_lor_partition_u64_Z.
