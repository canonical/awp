From Stdlib Require Import String ZArith List Lia.
From Toy Require Import Cleanroom System.Session.
Open Scope string_scope.

Definition c_toy_new : Contract :=
  establishes 1 "toy_new" Session r_void
    (ex_intro _ {| isOpen := false; opened := 0 |} (conj eq_refl eq_refl)).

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

Definition c_toy_poke : Contract :=
  writes 1 "toy_poke" Session r_unbounded
    (ex_intro _ {| isOpen := false; opened := 0 |} (conj eq_refl eq_refl)).

Definition c_toy_flush : Contract :=
  codes 1 "toy_flush" 0%Z (cons (-1)%Z nil).

Definition c_toy_log : Contract :=
  opaque 1 "toy_log".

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
