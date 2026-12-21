(* The gate (C3): a decision and an assumption guard behind two helpers. *)
From Stdlib Require Import Lia.
From Toy Require Import Cleanroom.

(* The decision, a named function: who may pass what. *)
Definition allowed (who what : nat) : Prop := who <= what.
(* I1 (source A1): the transport delivers no frame longer than 1500 bytes. *)
Definition I1 (len : nat) : Prop := len <= 1500.
Definition check1 (who what len : nat) : Prop := allowed who what /\ I1 len.
Definition check2 (who what len : nat) : Prop := check1 who what len.
(* intact stands for the checksum comparison *)
Inductive GateAct : Type := Pass (who what len : nat) (intact : bool).
Definition gateStep (s : option (nat * nat)) (a : GateAct) (s' : option (nat * nat)) : Prop :=
  match a with
  | Pass who what len intact => check2 who what len /\ s' = if intact then Some (who, what) else s
  end.
Definition Gate : System :=
  {| State := option (nat * nat); Action := GateAct; init := fun s => s = None; step := gateStep |}.
(* P4: what was last granted was allowed. *)
Definition Granted (s : option (nat * nat)) : Prop := forall w x, s = Some (w, x) -> allowed w x.
Theorem gate_granted : Invariant Gate Granted.
Proof.
  apply invariant_of_inductive. split.
  - intros s h w x e. simpl in h. subst s. discriminate e.
  - intros s a s' hp hs. destruct a as [who what len intact]. destruct hs as [[h1 _] ->].
    destruct intact; [|exact hp]. intros w x e. injection e as <- <-. exact h1.
Qed.
Theorem gate_granted_excludes : Excludes Granted.
Proof. exists (Some (1, 0)). intros h. specialize (h 1 0 eq_refl). unfold allowed in h. lia. Qed.
Theorem I1_assumes : Assumes I1.
Proof. split; [exists 0|exists 1501]; unfold I1; lia. Qed.
Theorem I1_moves : Moves Gate (fun a => exists w x l i, a = Pass w x l i).
Proof.
  exists None, (Pass 0 0 0 true), (Some (0, 0)). split; [apply R_init; reflexivity|].
  split; [exists 0, 0, 0, true; reflexivity|]. split; [split; [unfold allowed|unfold I1]; lia|reflexivity].
Qed.
