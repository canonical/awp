(* Appendix D of design/better-formal-model-for-cc-6.md, as compiled: over the
   format-1 fixture skeleton/depth/formal-rocq and the format-2 prelude
   (tests/test_depth.py TestAppendices). *)
From Stdlib Require Import String ZArith List Lia.
From Toy Require Import Cleanroom System.Session System.Frame.
Open Scope string_scope.
(* theories/System/Gate.v (system layer): a decision and an assumption guard behind two helpers *)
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

(* theories/Contracts/Gate.v (contract layer): a relates contract and its implies theorem *)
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

(* contract layer, on the session system of skeleton/depth/ *)
Definition s0 : St := {| isOpen := false; opened := 0 |}.
Definition s1 : St := {| isOpen := true; opened := 1 |}.
Lemma s0_reach : Reachable Session s0.
Proof. apply R_init. split; reflexivity. Qed.
Lemma s1_reach : Reachable Session s1.
Proof. apply (R_step Session s0 OpenS s1 s0_reach). split; reflexivity. Qed.
(* a performs member: when the result is 0, when it is -1, and what the state does *)
Definition OpenRel (_ : unit) (s s' : St) (r : option Z) : Prop :=
  (isOpen s = false /\ s' = {| isOpen := true; opened := Datatypes.S (opened s) |} /\ r = Some 0%Z) \/
  (isOpen s = true /\ s' = s /\ r = Some (-1)%Z).
Lemma open_sound : forall i s s' r, Reachable Session s -> True -> OpenRel i s s' r ->
  Steps Session (fun a => a = OpenS) s s'.
Proof.
  intros i s s' r _ _ [[H1 [H2 _]]|[_ [H2 _]]].
  - eapply S_tail; [apply S_refl|reflexivity|]. split; assumption.
  - subst s'. apply S_refl.
Qed.
Lemma open_narrows : exists a, ~ (fun a => a = OpenS) a.
Proof. exists CloseS. discriminate. Qed.
Lemma open_sat : exists i s s' r, Reachable Session s /\ True /\ OpenRel i s s' r.
Proof. exists tt, s0, s1, (Some 0%Z). split; [exact s0_reach|split; [exact I|]]. left. repeat split. Qed.
Lemma open_binds : PerformsBinds Session (fun a => a = OpenS) (fun _ _ => True) OpenRel.
Proof.
  right. exists tt, s0, s1, (Some 0%Z), tt, s1, s1, (Some (-1)%Z).
  split; [exact s0_reach|]. split; [exact I|]. split; [left; repeat split|].
  split; [exact s1_reach|]. split; [exact I|]. split; [right; repeat split|].
  intros [[H _]|[_ [_ H]]]; discriminate.
Qed.
Definition p_toy_open : Contract :=
  performs 1 "toy_open" Session unit (option Z) (fun a => a = OpenS) (fun _ _ => True) OpenRel
    open_sound open_narrows open_sat open_binds.

(* differs, against a decision: "returns 0 when the claimed length is at least the frame length" *)
Definition LaxRel (x : list nat * nat) (r : Z) : Prop :=
  (frameLen (fst x) <= snd x -> r = 0%Z) /\ (snd x < frameLen (fst x) -> (r < 0)%Z).
Lemma lax_binds : RelatesBinds (fun _ : list nat * nat => True) LaxRel.
Proof.
  exists (nil, 4), 0%Z, (nil, 3), (-1)%Z. unfold LaxRel, frameLen. simpl.
  split; [exact I|]. split; [split; intros; lia|]. split; [exact I|]. split; [split; intros; lia|].
  intros [_ H]. assert (h : 3 < 4) by lia. specialize (H h). lia.
Qed.
Definition r_toy_check_lax : Contract :=
  relates 2 "toy_check_lax" (list nat * nat) Z (fun _ => True) LaxRel lax_binds.
Theorem toy_check_lax_differs :
  Differs r_toy_check_lax (fun (x : list nat * nat) (r : Z) => r = 0%Z -> snd x = frameLen (fst x)).
Proof.
  exists (nil, 5), 0%Z. simpl. unfold LaxRel, frameLen. simpl. split; [exact I|].
  split; [split; intros; lia|]. intros H. specialize (H eq_refl). discriminate H.
Qed.

(* differs, against an invariant: the entry says "marks the session open and returns 0", with no
   word of the count. No performs holds that relation (reopen_not_sound, Appendix F): it is a
   relates over the state, and the key is no member. *)
Definition ReopenRel (x : unit * St) (y : St * Z) : Prop :=
  fst y = {| isOpen := true; opened := opened (snd x) |} /\ snd y = 0%Z.
Lemma reopen_binds : RelatesBinds (fun x : unit * St => Reachable Session (snd x)) ReopenRel.
Proof.
  exists (tt, s0), ({| isOpen := true; opened := 0 |}, 0%Z), (tt, s1), ({| isOpen := true; opened := 1 |}, 0%Z).
  unfold ReopenRel. simpl. repeat split; try exact s0_reach; try exact s1_reach.
  intros [H _]. discriminate.
Qed.
Definition r_toy_reopen : Contract :=
  relates 1 "toy_reopen" (unit * St) (St * Z) (fun x => Reachable Session (snd x)) ReopenRel reopen_binds.
Theorem toy_reopen_differs :
  Differs r_toy_reopen (fun (_ : unit * St) (y : St * Z) => OpenedCounted (fst y)).
Proof.
  exists (tt, s0), ({| isOpen := true; opened := 0 |}, 0%Z). simpl. split; [exact s0_reach|].
  split; [split; reflexivity|]. unfold OpenedCounted. simpl. intros H. specialize (H eq_refl). inversion H.
Qed.
