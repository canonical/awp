(* Fixture of tests/test_templates.py (TestCoqwpGate): the theorem lines of WP 34.0's
   coqwp/Zbits.v that coqwp-gate.sh --tier1 reads. It is read as text, never compiled. *)
Theorem uint_land_range: forall (x y: Z), 0 <= x -> 0 <= land x y <= x.
Proof. (* elided in the fixture *) Qed.
Theorem uint_lor_inf: forall (x y: Z), 0 <= x -> 0 <= y -> x <= lor x y.
Proof. (* elided in the fixture *) Qed.
Theorem land_commut: commutative land.
Proof. (* elided in the fixture *) Qed.
Theorem lor_commut: commutative lor.
Proof. (* elided in the fixture *) Qed.
Theorem land_1: neutral (-1) land.
Proof. (* elided in the fixture *) Qed.
Theorem land_lor_distrib_r: distributive_r land lor.
Proof. (* elided in the fixture *) Qed.
Theorem land_lnot_nilpotent: forall x: Z, land (lnot x) x = 0.
Proof. (* elided in the fixture *) Qed.
