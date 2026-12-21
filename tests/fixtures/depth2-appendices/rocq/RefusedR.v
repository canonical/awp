(* Appendix F of design/better-formal-model-for-cc-6.md, as compiled: over the
   format-1 fixture skeleton/depth/formal-rocq and the format-2 prelude
   (tests/test_depth.py TestAppendices). *)
From Stdlib Require Import String ZArith List Lia.
From Toy Require Import Cleanroom System.Session System.Frame Contracts.Session Contracts.Frame ExamplesR.
Open Scope string_scope.
Definition CheckRel (x : list nat * nat) (r : Z) : Prop :=
  (snd x = frameLen (fst x) -> r = 0%Z) /\ (snd x <> frameLen (fst x) -> (r < 0)%Z).
Lemma check_binds : RelatesBinds (fun _ : list nat * nat => True) CheckRel.
Proof.
  exists (nil, 4), 0%Z, (nil, 5), (-1)%Z. unfold CheckRel, frameLen. simpl.
  split; [exact I|]. split; [split; intros; lia|]. split; [exact I|]. split; [split; intros; lia|].
  intros [_ H]. specialize (H ltac:(lia)). lia.
Qed.
Definition r_toy_check : Contract :=
  relates 2 "toy_check" (list nat * nat) Z (fun _ => True) CheckRel check_binds.

(* 1. the degenerate terms are refused *)
(* a performs whose relation is only its Steps and one excluded result *)
Theorem vac1_refused :
  ~ PerformsBinds Session (fun a => a = OpenS) (fun (_ : unit) _ => True)
      (fun _ s s' (r : option Z) => Steps Session (fun a => a = OpenS) s s' /\ r <> Some 424242%Z).
Proof.
  intros [[i [s [s' [_ [_ [hs hn]]]]]]|[i [s [s' [r [i' [t [t' [r' [_ [_ [h1 [_ [_ [h2 hn]]]]]]]]]]]]]]].
  - apply (hn None). split; [exact hs|discriminate].
  - apply hn. split; [exact (proj1 h2)|exact (proj2 h1)].
Qed.
(* a relation that is only its Steps, from one state, with one result *)
Theorem vac2_refused :
  ~ PerformsBinds Session (fun a => a = OpenS) (fun (_ : unit) s => s = s0)
      (fun _ s s' (r : option Z) => Steps Session (fun a => a = OpenS) s s' /\ r = Some 0%Z).
Proof.
  intros [[i [s [s' [_ [_ [hs hn]]]]]]|[i [s [s' [r [i' [t [t' [r' [_ [_ [h1 [_ [_ [h2 hn]]]]]]]]]]]]]]].
  - apply (hn (Some 0%Z)). split; [exact hs|reflexivity].
  - apply hn. split; [exact (proj1 h2)|exact (proj2 h1)].
Qed.
(* a relates that constrains one input point; a result set that does not read the input *)
Theorem vac3_refused : ~ RelatesBinds (fun b : bool => b = true) (fun (_ : bool) (_ : unit) => True).
Proof. intros [a [b [a' [b' [_ [_ [_ [_ hn]]]]]]]]. exact (hn I). Qed.
Theorem g_codes_not_relates :
  ~ RelatesBinds (fun _ : nat => True) (fun (_ : nat) (b : Z) => b = 0%Z \/ b = (-1)%Z).
Proof. intros [a [b [a' [b' [_ [h1 [_ [_ hn]]]]]]]]. exact (hn h1). Qed.
(* an Implies whose Q refuses nothing; an assumption every value satisfies *)
Theorem vac4_refused : ~ Implies r_toy_check (fun _ _ => True).
Proof. intros [_ [x [y [_ hn]]]]. exact (hn I). Qed.
Theorem vac5_refused : ~ Assumes (fun _ : unit => True).
Proof. intros [_ [e hn]]. exact (hn I). Qed.
(* Implies and Differs have no proof for the five other forms *)
Theorem g_no_implies_opaque Q : ~ Implies c_toy_log Q.
Proof. intros [_ [x [y [h _]]]]. exact h. Qed.
Theorem g_no_differs_codes Q : ~ Differs c_toy_flush Q.
Proof. intros [x [y [h _]]]. exact h. Qed.
Theorem g_no_differs_refines Q : ~ Differs c_toy_open Q.
Proof. intros [x [y [h _]]]. exact h. Qed.
(* no performs holds the relation of toy_reopen: sound has no proof *)
Theorem reopen_not_sound :
  ~ forall (s s' : St) (r : Z), Reachable Session s ->
      (s' = {| isOpen := true; opened := opened s |} /\ r = 0%Z) -> Steps Session (fun a => a = OpenS) s s'.
Proof.
  intros h.
  pose proof (h s0 {| isOpen := true; opened := 0 |} 0%Z s0_reach (conj eq_refl eq_refl)) as hs.
  pose proof (opened_counted _ (steps_reachable _ _ _ _ s0_reach hs) eq_refl) as hc. simpl in hc. lia.
Qed.

(* 2. a member whose pre holds of one state cannot break an invariant from another *)
Definition NarrowPre (_ : bool) (s : St) : Prop := s = s0.
Definition NarrowRel (i : bool) (s s' : St) (r : option Z) : Prop :=
  s = s0 /\ s' = s1 /\ (i = true -> r = Some 0%Z) /\ (i = false -> r = Some 1%Z).
Lemma narrow_sound : forall i s s' r, Reachable Session s -> NarrowPre i s -> NarrowRel i s s' r ->
  Steps Session (fun a => a = OpenS) s s'.
Proof.
  intros i s s' r _ _ [-> [-> _]]. eapply S_tail; [apply S_refl|reflexivity|]. split; reflexivity.
Qed.
Lemma narrow_sat : exists i s s' r, Reachable Session s /\ NarrowPre i s /\ NarrowRel i s s' r.
Proof.
  exists true, s0, s1, (Some 0%Z). unfold NarrowPre, NarrowRel.
  repeat split; intros; first [exact s0_reach | reflexivity | discriminate].
Qed.
Lemma narrow_binds : PerformsBinds Session (fun a => a = OpenS) NarrowPre NarrowRel.
Proof.
  right. exists true, s0, s1, (Some 0%Z), false, s0, s1, (Some 1%Z). unfold NarrowPre, NarrowRel.
  repeat split; intros; first [exact s0_reach | reflexivity | discriminate | idtac].
  intros [_ [_ [_ h]]]. specialize (h eq_refl). discriminate h.
Qed.
Definition g_narrow : Contract :=
  performs 1 "toy_open" Session bool (option Z) (fun a => a = OpenS) NarrowPre NarrowRel
    narrow_sound open_narrows narrow_sat narrow_binds.
Theorem g_narrow_cannot_break (i : bool) (s' : St) (r : option Z) :
  PerformsCall Session (fun a => a = OpenS) NarrowPre NarrowRel i s1 s' r -> OpenedCounted s'.
Proof. exact (performs_preserves _ _ _ _ _ _ _ _ _ _ _ opened_counted s1_reach). Qed.

(* 3. what the witnesses do not refuse: one state, one call, one result, when the relation
   says more than its Steps (the run that does nothing is refused) *)
Definition OnePre (_ : unit) (s : St) : Prop := s = s0.
Definition OneRel (_ : unit) (s s' : St) (r : option Z) : Prop := s' = s1 /\ r = Some 0%Z.
Lemma one_binds : PerformsBinds Session (fun a => a = OpenS) OnePre OneRel.
Proof.
  left. exists tt, s0, s0. split; [exact s0_reach|]. split; [reflexivity|]. split; [apply S_refl|].
  intros r [h _]. discriminate h.
Qed.
(* a member's Implies of its own invariant is free *)
Theorem g_member_implies :
  Implies p_toy_open (fun (_ : unit * St) (y : St * option Z) => OpenedCounted (fst y)).
Proof.
  split.
  - intros x y [hr _] [hs _]. exact (opened_counted _ (steps_reachable _ _ _ _ hr hs)).
  - exists (tt, s0), ({| isOpen := true; opened := 0 |}, None). split; [split; [exact s0_reach|exact I]|].
    unfold OpenedCounted. simpl. intros h. specialize (h eq_refl). inversion h.
Qed.
