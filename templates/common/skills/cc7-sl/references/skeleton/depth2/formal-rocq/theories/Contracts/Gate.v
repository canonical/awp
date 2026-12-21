From Stdlib Require Import String ZArith Lia.
From Toy Require Import Cleanroom System.Gate.
Open Scope string_scope.

(* A function-level model of the contract layer; it calls the decision. *)
Definition passes (x : nat * nat) : Prop := allowed (fst x) (snd x).
Definition GateRel (x : nat * nat) (r : Z) : Prop := (passes x -> r = 0%Z) /\ (~ passes x -> (r < 0)%Z).
Lemma gate_binds : RelatesBinds (fun _ : nat * nat => True) GateRel.
Proof.
  exists (0, 0), 0%Z, (1, 0), (-1)%Z. unfold GateRel, passes, allowed. simpl.
  split; [exact I|]. split; [split; intros; lia|]. split; [exact I|]. split; [split; intros; lia|].
  intros [_ H]. specialize (H ltac:(lia)). lia.
Qed.
Definition r_toy_gate : Contract :=
  relates 3 "toy_gate" (nat * nat) Z (fun _ => True) GateRel gate_binds.
(* implies: Q is written with the decision function of the system layer. *)
Theorem toy_gate_implies :
  Implies r_toy_gate (fun (x : nat * nat) (r : Z) => r = 0%Z -> allowed (fst x) (snd x)).
Proof.
  split.
  - intros x r _ [_ H2] Hr. simpl in *. unfold passes, allowed in *.
    destruct (Compare_dec.le_dec (fst x) (snd x)) as [e|e]; [exact e|]. specialize (H2 e). lia.
  - exists (1, 0), 0%Z. split; [exact I|]. unfold allowed. simpl. intros H. specialize (H eq_refl). lia.
Qed.
