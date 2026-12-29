(* wp-cbits-bound-lemmas: the axiom land_lnot_zero_bis of cbits.mlw.patch, proved over Z.
   Its statement is the one zcheck-gen.py generates from the axiom (land = Z.land, lnot =
   Z.lnot: z-translation.tsv); the SDK test cbits-z-proofs compiles it and checks it with
   coqchk (README, Admission). Why3 defines lnot x as -x-1 (cbits.mlw:23), which is Z.lnot;
   coqwp's Zbits.lnot is lxor (-1) x, so one apply of Zbits.land_lnot_nilpotent does not
   reach the axiom, and the realised form does not fit. What is not checked: that coqwp's
   Cint.land is Z.land (README, Trusted base). *)
Require Import ZArith Lia.
Open Scope Z_scope.
Lemma land_lnot_zero_bis_Z : forall x : Z, (Z.land (Z.lnot x) x) = 0.
Proof.
  intro x.
  rewrite Z.land_comm.
  apply Z.land_lnot_diag.
Qed.
Print Assumptions land_lnot_zero_bis_Z.
