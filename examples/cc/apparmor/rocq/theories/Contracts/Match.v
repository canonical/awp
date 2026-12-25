(* The matching engine (C2): a match, the verification and the unpacking of a
   machine, the older permission formats, and the matches built from it. *)
From Stdlib Require Import String List Arith Bool ZArith NArith Lia Strings.Byte.
From AppArmor Require Import Cleanroom DataModel MatchEngine.
From AppArmor Require Import Contracts.Base Contracts.Perms.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* A match, as a run of the system.                                    *)

(* The state reached, the trap state for a bad reference. *)
Definition run_to (d : Dfa) (s : nat) (codes : list nat) : nat :=
  match dfa_run d s codes with
  | Some (t, _) => t
  | None => trap_state
  end.

(* The actions of a match over input data, and of one over a separator. *)
Definition input_action (a : MatchAction) : Prop :=
  match a with
  | MBegin _ _ _ | MByte _ | MEnd => True
  | _ => False
  end.

Definition separator_action (a : MatchAction) : Prop :=
  match a with
  | MBegin _ _ _ | MSeparator | MEnd => True
  | _ => False
  end.

(* The match is over: a later one can go on from the state reached. *)
Definition ended (s : MatchState) (x : nat) : MatchState :=
  {| ms_expected := ms_expected s;
     ms_dfa := ms_dfa s;
     ms_encoding := ms_encoding s;
     ms_starts := x :: ms_starts s;
     ms_run := None;
     ms_alloc_failed := false |}.

Definition can_start (s : MatchState) (x : nat) : Prop :=
  ms_dfa s <> None /\ ms_run s = None /\ (x = first_state \/ In x (ms_starts s)).

(* The input gives a start state and the codes fed to the machine. *)
Definition match_rel (codes : list nat) (start : nat) (s s' : MatchState) (r : nat)
    : Prop :=
  exists d w, ms_dfa s = Some d /\ dfa_run d start codes = Some (r, w) /\
    s' = ended s r.

Lemma begin_step (s : MatchState) (x : nat) :
  can_start s x ->
  exists start al, start_of start = x /\
    match_step s (MBegin start al true) (with_match s (Some (new_run start)) false).
Proof.
  intros [Hd [Hr Hx]]. destruct (ms_dfa s) as [d|] eqn:E; [|contradiction].
  set (al := {| al_point_can_sleep := false;
                al_may_sleep := false;
                al_may_fail := true |}).
  assert (HI : I6 al) by (split; [right; reflexivity|reflexivity]).
  destruct Hx as [->|Hx].
  - exists None, al. split; [reflexivity|].
    apply (MS_begin s d None al true); auto; discriminate.
  - exists (Some x), al. split; [reflexivity|].
    apply (MS_begin s d (Some x) al true); auto.
    intros y H. injection H as <-. exact Hx.
Qed.

Lemma bytes_steps (d : Dfa) (l : list byte) :
  forall (s : MatchState) (r : MatchRun) (x y w : nat),
  ms_dfa s = Some d -> ms_run s = Some r -> mr_state r = Some x ->
  dfa_run d x (map byte_code l) = Some (y, w) ->
  exists r', mr_state r' = Some y /\
    Steps MatchSystem input_action s
      (with_match s (Some r') (match l with
                               | [] => ms_alloc_failed s
                               | _ :: _ => false
                               end)).
Proof.
  induction l as [|b l IH]; intros s r x y w Hd Hr Hx H; simpl in H.
  - injection H as <- _. exists r. split; [exact Hx|].
    destruct s. simpl in *. subst. apply S_refl.
  - destruct (dfa_next d x (byte_code b)) as [[t v]|] eqn:E; [|discriminate].
    destruct (dfa_run d t (map byte_code l)) as [[u v']|] eqn:F; [|discriminate].
    injection H as <- _.
    set (r1 := feed d r (byte_code b) FromInput).
    assert (H1 : mr_state r1 = Some t).
    { unfold r1, feed. simpl. rewrite Hx, E. reflexivity. }
    destruct (IH (with_match s (Some r1) false) r1 t u v' Hd eq_refl H1 F)
      as [r' [Hr' Hs]].
    exists r'. split; [exact Hr'|].
    assert (Hc : forall a b0 c, Steps MatchSystem input_action a b0 ->
      Steps MatchSystem input_action b0 c -> Steps MatchSystem input_action a c).
    { intros a b0 c H2 H3.
      induction H3 as [|s0 t0 u0 e0 _ IH3 Hx1 Hx2]; [exact H2|].
      exact (S_tail _ _ _ _ _ e0 (IH3 H2) Hx1 Hx2). }
    eapply Hc.
    + eapply S_tail; [apply S_refl| |apply (MS_byte s d r b Hd Hr)]. exact I.
    + destruct l; exact Hs.
Qed.

Lemma match_steps (l : list byte) (start : nat) (s s' : MatchState) (r : nat) :
  can_start s start -> match_rel (map byte_code l) start s s' r ->
  Steps MatchSystem input_action s s'.
Proof.
  intros Hc [d [w [Hd [Hrun ->]]]].
  destruct (begin_step s start Hc) as [o [al [Ho Hb]]].
  set (s1 := with_match s (Some (new_run o)) false) in *.
  assert (Hx : mr_state (new_run o) = Some start) by (simpl; rewrite Ho; reflexivity).
  destruct (bytes_steps d l s1 (new_run o) start r w Hd eq_refl Hx Hrun)
    as [r' [Hr' Hs]].
  assert (Hj : forall a c, Steps MatchSystem input_action s1 a ->
    match_step a MEnd c -> Steps MatchSystem input_action s c).
  { intros a c H1 H2.
    apply (S_tail MatchSystem input_action s a c MEnd); [|exact I|exact H2].
    clear H2. induction H1 as [a|a b1 c1 x H1 IH Hx1 Hx2].
    - apply (S_tail MatchSystem input_action s s a (MBegin o al true));
        [apply S_refl|exact I|exact Hb].
    - apply (S_tail MatchSystem input_action s b1 c1 x);
        [apply IH; auto|exact Hx1|exact Hx2]. }
  apply (Hj _ _ Hs).
  exact (MS_end (with_match s1 (Some r') _) r' r eq_refl Hr').
Qed.

Lemma separator_steps (start : nat) (s s' : MatchState) (r : nat) :
  can_start s start -> match_rel [oob_code] start s s' r ->
  Steps MatchSystem separator_action s s'.
Proof.
  intros Hc [d [w [Hd [Hrun ->]]]].
  destruct (begin_step s start Hc) as [o [al [Ho Hb]]].
  set (s1 := with_match s (Some (new_run o)) false) in *.
  simpl in Hrun.
  destruct (dfa_next d start oob_code) as [[t v]|] eqn:E; [|discriminate].
  injection Hrun as <- _.
  assert (Hx : mr_state (feed d (new_run o) oob_code FromMatcher) = Some t).
  { unfold feed. simpl. rewrite Ho, E. reflexivity. }
  apply (S_tail MatchSystem separator_action s
    (with_match s1 (Some (feed d (new_run o) oob_code FromMatcher)) false)
    (ended s t) MEnd); [|exact I|].
  { apply (S_tail MatchSystem separator_action s s1 _ MSeparator); [|exact I|].
    - apply (S_tail MatchSystem separator_action s s s1 (MBegin o al true));
        [apply S_refl|exact I|exact Hb].
    - exact (MS_separator s1 d (new_run o) Hd eq_refl). }
  exact (MS_end (with_match s1 (Some (feed d (new_run o) oob_code FromMatcher)) false)
    _ t eq_refl Hx).
Qed.

(* The calls: the start state and the bytes that each takes from its input. *)
Definition byte_rel {A : Type} (f : A -> nat * list byte) (i : A) (s s' : MatchState)
    (r : nat) : Prop :=
  match_rel (map byte_code (snd (f i))) (fst (f i)) s s' r.

Definition byte_pre {A : Type} (f : A -> nat * list byte) (i : A) (s : MatchState)
    : Prop :=
  can_start s (fst (f i)).

Lemma byte_sound {A : Type} (f : A -> nat * list byte) (i : A) (s s' : MatchState)
    (r : nat) :
  Reachable MatchSystem s -> byte_pre f i s -> byte_rel f i s s' r ->
  Steps MatchSystem input_action s s'.
Proof. intros _ Hp Hr. eapply match_steps; eauto. Qed.

Lemma input_narrows : exists a, ~ input_action a.
Proof. exists MSeparator. intros H. exact H. Qed.

Lemma separator_narrows : exists a, ~ separator_action a.
Proof. exists (MByte x00). intros H. exact H. Qed.

Lemma loaded_reachable : Reachable MatchSystem loaded_match.
Proof. exact (R_step MatchSystem _ _ _ empty_match_reachable load_sample). Qed.

Lemma loaded_can_start : can_start loaded_match first_state.
Proof. split; [discriminate|]. split; [reflexivity|left; reflexivity]. Qed.

(* The witness: an input that begins in the first state and whose bytes the
   sample machine walks. *)
Lemma byte_sat {A : Type} (f : A -> nat * list byte) (i : A) :
  fst (f i) = first_state ->
  is_some (dfa_run sample_dfa first_state (map byte_code (snd (f i)))) = true ->
  exists i s s' r, Reachable MatchSystem s /\ byte_pre f i s /\ byte_rel f i s s' r.
Proof.
  intros H1 H2.
  destruct (dfa_run sample_dfa first_state (map byte_code (snd (f i))))
    as [[r w]|] eqn:E; [|discriminate].
  exists i, loaded_match, (ended loaded_match r), r.
  split; [exact loaded_reachable|]. unfold byte_pre, byte_rel. rewrite H1.
  split; [exact loaded_can_start|]. exists sample_dfa, w. auto.
Qed.

(* A call that changes nothing is a run of the actions, and is refused. *)
Lemma byte_binds {A : Type} (f : A -> nat * list byte) (i : A) :
  fst (f i) = first_state ->
  PerformsBinds MatchSystem input_action (byte_pre f) (byte_rel f).
Proof.
  intros H1. left. exists i, loaded_match, loaded_match.
  split; [exact loaded_reachable|]. unfold byte_pre. rewrite H1.
  split; [exact loaded_can_start|]. split; [apply S_refl|].
  intros r [d [w [_ [_ H]]]]. discriminate.
Qed.

Definition string_bytes (x : nat * list byte) : nat * list byte :=
  (fst x, until_nul (snd x)).

Definition counted_bytes (x : nat * list byte * nat) : nat * list byte :=
  (fst (fst x), firstn (snd x) (snd (fst x))).

Definition be16_bytes (x : nat * (byte * byte)) : nat * list byte :=
  (fst x, [fst (snd x); snd (snd x)]).

Definition one_byte (x : nat * byte) : nat * list byte := (fst x, [snd x]).

Definition null_byte (x : nat) : nat * list byte := (x, [x00]).

Definition contract_aa_dfa_match : Contract :=
  performs 2 "aa_dfa_match" MatchSystem (nat * list byte) nat input_action
    (byte_pre string_bytes) (byte_rel string_bytes) (byte_sound string_bytes)
    input_narrows (byte_sat string_bytes (1, []) eq_refl eq_refl)
    (byte_binds string_bytes (1, []) eq_refl).

Definition contract_aa_dfa_match_len : Contract :=
  performs 2 "aa_dfa_match_len" MatchSystem (nat * list byte * nat) nat input_action
    (byte_pre counted_bytes) (byte_rel counted_bytes) (byte_sound counted_bytes)
    input_narrows (byte_sat counted_bytes (1, [], 0) eq_refl eq_refl)
    (byte_binds counted_bytes (1, [], 0) eq_refl).

(* The value is given by its two bytes, the higher one first. *)
Definition contract_aa_dfa_match_be16 : Contract :=
  performs 2 "aa_dfa_match_be16" MatchSystem (nat * (byte * byte)) nat input_action
    (byte_pre be16_bytes) (byte_rel be16_bytes) (byte_sound be16_bytes)
    input_narrows (byte_sat be16_bytes (1, (x00, x01)) eq_refl eq_refl)
    (byte_binds be16_bytes (1, (x00, x01)) eq_refl).

Definition contract_aa_dfa_next : Contract :=
  performs 2 "aa_dfa_next" MatchSystem (nat * byte) nat input_action
    (byte_pre one_byte) (byte_rel one_byte) (byte_sound one_byte)
    input_narrows (byte_sat one_byte (1, x01) eq_refl eq_refl)
    (byte_binds one_byte (1, x01) eq_refl).

Definition contract_aa_dfa_null_transition : Contract :=
  performs 2 "aa_dfa_null_transition" MatchSystem nat nat input_action
    (byte_pre null_byte) (byte_rel null_byte) (byte_sound null_byte)
    input_narrows (byte_sat null_byte 1 eq_refl eq_refl)
    (byte_binds null_byte 1 eq_refl).

(* The code outside the bytes is fed by the matching code. A state without an
   out-of-band transition is one whose transition leads to the trap state. *)
Lemma oob_sound (i : nat) (s s' : MatchState) (r : nat) :
  Reachable MatchSystem s -> can_start s i -> match_rel [oob_code] i s s' r ->
  Steps MatchSystem separator_action s s'.
Proof. intros _. apply separator_steps. Qed.

Lemma oob_sat : exists i s s' r, Reachable MatchSystem s /\ can_start s i /\
  match_rel [oob_code] i s s' r.
Proof.
  exists first_state, loaded_match, (ended loaded_match 0), 0.
  split; [exact loaded_reachable|]. split; [exact loaded_can_start|].
  exists sample_dfa, 1. split; [reflexivity|]. split; [|reflexivity].
  vm_compute. reflexivity.
Qed.

Lemma oob_binds :
  PerformsBinds MatchSystem separator_action (fun i s => can_start s i)
    (fun i s s' r => match_rel [oob_code] i s s' r).
Proof.
  left. exists first_state, loaded_match, loaded_match.
  split; [exact loaded_reachable|]. split; [exact loaded_can_start|].
  split; [apply S_refl|]. intros r [d [w [_ [_ H]]]]. discriminate.
Qed.

Definition contract_aa_dfa_outofband_transition : Contract :=
  performs 2 "aa_dfa_outofband_transition" MatchSystem nat nat separator_action
    (fun i s => can_start s i) (fun i s s' r => match_rel [oob_code] i s s' r)
    oob_sound separator_narrows oob_sat oob_binds.

(* P14 for a match: once the bytes consumed led to the trap state, the others do
   not lead out of it. The machines of the states of the system passed its own
   verification; that the one of the entries asks less is the row of
   verify_dfa. *)
Definition p14_match {A : Type} (f : A -> nat * list byte) (x : A * MatchState)
    (y : MatchState * nat) : Prop :=
  forall d l1 l2 w, ms_dfa (snd x) = Some d -> snd (f (fst x)) = l1 ++ l2 ->
    dfa_run d (fst (f (fst x))) (map byte_code l1) = Some (trap_state, w) ->
    snd y = trap_state.

Lemma match_keeps_trap {A : Type} (f : A -> nat * list byte) (i : A)
    (s s' : MatchState) (r : nat) :
  Reachable MatchSystem s -> byte_rel f i s s' r -> p14_match f (i, s) (s', r).
Proof.
  intros Hs [d [w [Hd [Hrun _]]]] d' l1 l2 w1 Hd' Hl H1. simpl in *.
  rewrite Hd in Hd'. injection Hd' as <-. rewrite Hl, map_app in Hrun.
  destruct (refs_inv_holds s Hs) as [HD _]. destruct (HD d Hd) as [V _].
  destruct (trap_is_final d V) as [HT _].
  assert (HC : codes_ok (map byte_code l2)).
  { intros c Hc. apply in_map_iff in Hc. destruct Hc as [b [<- _]]. apply byte_code_ok. }
  destruct (HT _ _ _ _ HC H1) as [v E].
  rewrite Hrun in E. injection E as E _. exact E.
Qed.

(* A match of the sample machine that ended in the trap state. *)
Lemma trapped_reachable : Reachable MatchSystem (ended loaded_match trap_state).
Proof.
  apply (steps_reachable MatchSystem input_action loaded_match); [exact loaded_reachable|].
  apply (match_steps [x01] first_state loaded_match _ trap_state loaded_can_start).
  exists sample_dfa, 1. split; [reflexivity|]. split; [vm_compute; reflexivity|].
  reflexivity.
Qed.

Lemma trapped_can_start : can_start (ended loaded_match trap_state) trap_state.
Proof. split; [discriminate|]. split; [reflexivity|right; left; reflexivity]. Qed.

Theorem dfa_match_implies_p14 : Implies contract_aa_dfa_match (p14_match string_bytes).
Proof.
  split.
  - intros [i s] [s' r] [Hs _] [_ H]. exact (match_keeps_trap string_bytes i s s' r Hs H).
  - exists ((trap_state, []), ended loaded_match trap_state),
      (ended loaded_match trap_state, 1).
    split; [split; [exact trapped_reachable|exact trapped_can_start]|]. intros H.
    discriminate (H sample_dfa [] [] 0 eq_refl eq_refl eq_refl).
Qed.

Theorem dfa_next_implies_p14 : Implies contract_aa_dfa_next (p14_match one_byte).
Proof.
  split.
  - intros [i s] [s' r] [Hs _] [_ H]. exact (match_keeps_trap one_byte i s s' r Hs H).
  - exists ((trap_state, x01), ended loaded_match trap_state),
      (ended loaded_match trap_state, 1).
    split; [split; [exact trapped_reachable|exact trapped_can_start]|]. intros H.
    discriminate (H sample_dfa [] [x01] 0 eq_refl eq_refl eq_refl).
Qed.

(* The same where the number of bytes is given: null ones are bytes like the
   others. *)
Theorem dfa_match_len_implies_p14 :
  Implies contract_aa_dfa_match_len (p14_match counted_bytes).
Proof.
  split.
  - intros [i s] [s' r] [Hs _] [_ H]. exact (match_keeps_trap counted_bytes i s s' r Hs H).
  - exists ((trap_state, [], 0), ended loaded_match trap_state),
      (ended loaded_match trap_state, 1).
    split; [split; [exact trapped_reachable|exact trapped_can_start]|]. intros H.
    discriminate (H sample_dfa [] [] 0 eq_refl eq_refl eq_refl).
Qed.

(* The same for the two bytes of a value, and for one null byte. *)
Theorem dfa_be16_implies_p14 : Implies contract_aa_dfa_match_be16 (p14_match be16_bytes).
Proof.
  split.
  - intros [i s] [s' r] [Hs _] [_ H]. exact (match_keeps_trap be16_bytes i s s' r Hs H).
  - exists ((trap_state, (x00, x01)), ended loaded_match trap_state),
      (ended loaded_match trap_state, 1).
    split; [split; [exact trapped_reachable|exact trapped_can_start]|]. intros H.
    discriminate (H sample_dfa [] [x00; x01] 0 eq_refl eq_refl eq_refl).
Qed.

Theorem dfa_null_implies_p14 : Implies contract_aa_dfa_null_transition (p14_match null_byte).
Proof.
  split.
  - intros [i s] [s' r] [Hs _] [_ H]. exact (match_keeps_trap null_byte i s s' r Hs H).
  - exists (trap_state, ended loaded_match trap_state),
      (ended loaded_match trap_state, 1).
    split; [split; [exact trapped_reachable|exact trapped_can_start]|]. intros H.
    discriminate (H sample_dfa [] [x00] 0 eq_refl eq_refl eq_refl).
Qed.

(* P14 for the code outside the bytes: it does not lead out of the trap state
   either. *)
Theorem dfa_outofband_implies_p14 :
  Implies contract_aa_dfa_outofband_transition
    (fun (x : nat * MatchState) (y : MatchState * nat) =>
       fst x = trap_state -> snd y = trap_state).
Proof.
  split.
  - intros [i s] [s' r] [Hs _] [_ [d [w [Hd [Hrun _]]]]] E. cbn [fst snd] in *. subst i.
    destruct (refs_inv_holds s Hs) as [HD _]. destruct (HD d Hd) as [V _].
    destruct (trap_run d [oob_code] (verify_verified d V)) as [v Ev].
    + intros c [<-|[]]. exact oob_code_ok.
    + rewrite Ev in Hrun. injection Hrun as <- _. reflexivity.
  - exists (trap_state, ended loaded_match trap_state),
      (ended loaded_match trap_state, 1).
    split; [split; [exact trapped_reachable|exact trapped_can_start]|]. intros H.
    discriminate (H eq_refl).
Qed.

(* ------------------------------------------------------------------ *)
(* Matches that stop early.                                            *)

Definition accepting (d : Dfa) (s : nat) : bool :=
  negb (Nat.eqb (nth s (d_accept d) 0) 0).

(* The state, and how many bytes were consumed. *)
Fixpoint match_until (d : Dfa) (s : nat) (l : list byte) (pos : nat) : nat * nat :=
  match l with
  | [] => (s, pos)
  | b :: r =>
      let t := run_to d s [byte_code b] in
      if accepting d t then (t, S pos) else match_until d t r (S pos)
  end.

(* None: the position is not written. *)
Definition until_result (d : Dfa) (s : nat) (l : list byte) : nat * option nat :=
  if Nat.eqb s trap_state then (trap_state, None)
  else (fst (match_until d s l 0), Some (snd (match_until d s l 0))).

Definition contract_aa_dfa_match_until : Contract :=
  functional 2 "aa_dfa_match_until" (Dfa * nat * list byte) (nat * option nat)
    (fun x => until_result (fst (fst x)) (snd (fst x)) (until_nul (snd x)))
    (varies_on _ (sample_dfa, 1, []) (sample_dfa, 0, []) (fun r => is_some (snd r))
       eq_refl eq_refl).

Definition contract_aa_dfa_matchn_until : Contract :=
  functional 2 "aa_dfa_matchn_until" (Dfa * nat * list byte * nat) (nat * option nat)
    (fun x => until_result (fst (fst (fst x))) (snd (fst (fst x)))
                (firstn (snd x) (snd (fst x))))
    (varies_on _ (sample_dfa, 1, [], 0) (sample_dfa, 0, [], 0)
       (fun r => is_some (snd r)) eq_refl eq_refl).

(* P14 for these two: a start in the trap state gives the trap state, for any
   machine; and on a machine that passed the verification of the system, once some
   of the bytes led to the trap state, the others do not lead out of it. *)
Definition p14_until (d : Dfa) (s : nat) (l : list byte) (r : nat) : Prop :=
  (s = trap_state -> r = trap_state) /\
  (MatchEngine.verify_dfa d = true -> forall l1 l2, l = l1 ++ l2 ->
     fst (match_until d s l1 0) = trap_state -> r = trap_state).

Lemma until_trapped (d : Dfa) (l : list byte) :
  MatchEngine.verify_dfa d = true ->
  forall n, fst (match_until d trap_state l n) = trap_state.
Proof.
  intros V. induction l as [|b l IH]; intros n; simpl; [reflexivity|].
  assert (E : run_to d trap_state [byte_code b] = trap_state).
  { unfold run_to. destruct (trap_run d [byte_code b] (verify_verified d V)) as [w E].
    - intros c [<-|[]]. pose proof (byte_code_small b). unfold code_count, oob_code in *.
      lia.
    - rewrite E. reflexivity. }
  rewrite E. destruct (accepting d trap_state); [reflexivity|apply IH].
Qed.

Lemma until_goes_on (d : Dfa) (l1 l2 : list byte) :
  MatchEngine.verify_dfa d = true ->
  forall s n, fst (match_until d s l1 n) = trap_state ->
    fst (match_until d s (l1 ++ l2) n) = trap_state.
Proof.
  intros V. induction l1 as [|b l IH]; intros s n H; simpl in *.
  - subst s. apply until_trapped. exact V.
  - destruct (accepting d (run_to d s [byte_code b])); [exact H|apply IH; exact H].
Qed.

Lemma until_p14 (d : Dfa) (s : nat) (l : list byte) :
  p14_until d s l (fst (until_result d s l)).
Proof.
  unfold p14_until, until_result. split.
  - intros ->. reflexivity.
  - intros V l1 l2 -> H. destruct (Nat.eqb s trap_state); [reflexivity|].
    exact (until_goes_on d l1 l2 V s 0 H).
Qed.

Theorem match_until_implies_p14 :
  Implies contract_aa_dfa_match_until
    (fun (x : Dfa * nat * list byte) (r : nat * option nat) =>
       p14_until (fst (fst x)) (snd (fst x)) (until_nul (snd x)) (fst r)).
Proof.
  split; [intros x r _ ->; apply until_p14|].
  exists (sample_dfa, trap_state, []), (1, None). split; [exact I|].
  intros [H _]. discriminate (H eq_refl).
Qed.

Theorem matchn_until_implies_p14 :
  Implies contract_aa_dfa_matchn_until
    (fun (x : Dfa * nat * list byte * nat) (r : nat * option nat) =>
       p14_until (fst (fst (fst x))) (snd (fst (fst x)))
         (firstn (snd x) (snd (fst x))) (fst r)).
Proof.
  split; [intros x r _ ->; apply until_p14|].
  exists (sample_dfa, trap_state, [], 0), (1, None). split; [exact I|].
  intros [H _]. discriminate (H eq_refl).
Qed.

(* The states met before, the last one first. *)
Fixpoint steps_back (s : nat) (l : list nat) (n : nat) : option nat :=
  match l with
  | [] => None
  | x :: r => if Nat.eqb x s then Some n else steps_back s r (S n)
  end.

Definition loop_length (x : list nat * nat) : option nat :=
  match fst x with
  | [] => None
  | h :: _ => if Nat.ltb h (snd x) then None else steps_back (snd x) (fst x) 0
  end.

Definition contract_is_loop : Contract :=
  functional 2 "is_loop" (list nat * nat) (option nat) loop_length
    (varies_on _ ([3; 2], 2) ([3; 4], 2) is_some eq_refl eq_refl).

(* A start in the trap state gives the trap state at once, and the count 0. Else the
   final state is that of the whole string; the count is no more than its
   length, and 0 for a string that does not match. *)
Definition leftmatch_post (x : Dfa * nat * list byte) (r : nat * nat) : Prop :=
  let l := until_nul (snd x) in
  if Nat.eqb (snd (fst x)) trap_state then r = (trap_state, 0)
  else fst r = run_to (fst (fst x)) (snd (fst x)) (map byte_code l) /\
       snd r <= length l /\ (fst r = trap_state -> snd r = 0).

Lemma leftmatch_binds : RelatesBinds any_input leftmatch_post.
Proof.
  exists (sample_dfa, 1, []), (1, 0), (sample_dfa, 0, []), (0, 0).
  split; [exact I|]. split; [split; [reflexivity|split; [simpl; lia|discriminate]]|].
  split; [exact I|]. split; [reflexivity|]. intros H. discriminate.
Qed.

Definition contract_leftmatch_fb : Contract :=
  relates 2 "leftmatch_fb" (Dfa * nat * list byte) (nat * nat) any_input
    leftmatch_post leftmatch_binds.

Definition contract_aa_dfa_leftmatch : Contract :=
  relates 2 "aa_dfa_leftmatch" (Dfa * nat * list byte) (nat * nat) any_input
    leftmatch_post leftmatch_binds.

(* P14 for this match: a start in the trap state gives the trap state, for any machine;
   and on a machine that passed the verification of the system, once some of the bytes
   led to the trap state, the others do not lead out of it. *)
Definition p14_left (x : Dfa * nat * list byte) (r : nat * nat) : Prop :=
  (snd (fst x) = trap_state -> fst r = trap_state) /\
  (MatchEngine.verify_dfa (fst (fst x)) = true -> forall l1 l2 w,
     until_nul (snd x) = l1 ++ l2 ->
     dfa_run (fst (fst x)) (snd (fst x)) (map byte_code l1) = Some (trap_state, w) ->
     fst r = trap_state).

Theorem leftmatch_fb_implies_p14 : Implies contract_leftmatch_fb p14_left.
Proof.
  split.
  - intros [[d s] l] r _ H. simpl in H. unfold leftmatch_post in H. simpl in H.
    unfold p14_left. simpl. destruct (Nat.eqb_spec s trap_state) as [->|Hs].
    + rewrite H. split; reflexivity.
    + destruct H as [H _]. split; [intros E; contradiction|].
      intros V l1 l2 w Hl H1. rewrite H, Hl, map_app. unfold run_to.
      destruct (trap_is_final d V) as [HT _].
      assert (HC : codes_ok (map byte_code l2)).
      { intros c Hc. apply in_map_iff in Hc. destruct Hc as [b [<- _]].
        apply byte_code_ok. }
      destruct (HT _ _ _ _ HC H1) as [v E]. rewrite E. reflexivity.
  - exists (sample_dfa, trap_state, []), (1, 0). split; [exact I|].
    intros [H _]. discriminate (H eq_refl).
Qed.

Theorem dfa_leftmatch_implies_p14 : Implies contract_aa_dfa_leftmatch p14_left.
Proof. exact leftmatch_fb_implies_p14. Qed.

(* ------------------------------------------------------------------ *)
(* Verification and unpacking.                                         *)

(* What the base entries and the header carry beside the tables of the system:
   for each state, whether its base entry has an invalid match flag, and
   whether it has the out-of-band flag; the least index of an out-of-band
   entry; and the header flags for difference encoding and for out-of-band
   transitions. *)
Record BaseFlags : Type := {
  bf_invalid : list bool;
  bf_oob : list bool;
  bf_max_oob : nat;
  bf_hdr_diff : bool;
  bf_hdr_oob : bool }.

Definition no_flags (diff : bool) : BaseFlags :=
  {| bf_invalid := []; bf_oob := []; bf_max_oob := 1; bf_hdr_diff := diff;
     bf_hdr_oob := false |}.

Definition flags_ok (x : Dfa * BaseFlags) : bool :=
  forallb negb (bf_invalid (snd x)) &&
  forallb (fun e => negb (snd e) ||
                    (bf_hdr_oob (snd x) && Nat.leb (bf_max_oob (snd x)) (fst e)))
    (combine (d_base (fst x)) (bf_oob (snd x))).

(* The conditions that the entry lists. *)
Definition states_ok (x : Dfa * BaseFlags) : bool :=
  let d := fst x in
  flags_ok x &&
  Nat.leb 2 (d_count d) &&
  forallb (fun n => Nat.ltb n (d_count d)) (d_default d) &&
  (bf_hdr_diff (snd x) || forallb negb (d_diff d)) &&
  forallb (fun b => Nat.ltb (b + 255) (length (d_next d))) (d_base d) &&
  forallb (fun n => Nat.ltb n (d_count d)) (d_next d) &&
  forallb (fun n => Nat.ltb n (d_count d)) (d_check d) &&
  forallb (chain_ends (d_count d) d) (seq 0 (d_count d)).

(* What the check of the table headers left true. *)
Definition headers_ok (d : Dfa) : bool :=
  Nat.eqb (length (d_base d)) (d_count d) &&
  Nat.eqb (length (d_default d)) (d_count d) &&
  Nat.eqb (length (d_diff d)) (d_count d) &&
  Nat.eqb (length (d_check d)) (length (d_next d)).

Definition verify_pre (x : Dfa * BaseFlags) : Prop := headers_ok (fst x) = true.

Definition verify_states (x : Dfa * BaseFlags) (r : Z) : Prop :=
  r = if states_ok x then 0%Z else e_proto.

(* A machine whose trap state leads out of it. *)
Definition open_trap : Dfa :=
  {| d_count := 2;
     d_base := [0; 0];
     d_default := [1; 0];
     d_diff := [false; false];
     d_accept := [0; 0];
     d_next := repeat 1 code_count;
     d_check := repeat 0 code_count;
     d_perms := [empty_entry] |}.

(* A machine whose default entries are not states. *)
Definition wild_dfa : Dfa :=
  {| d_count := 2;
     d_base := [0; 0];
     d_default := [9; 9];
     d_diff := [false; false];
     d_accept := [0; 0];
     d_next := repeat 0 code_count;
     d_check := repeat 0 code_count;
     d_perms := [empty_entry] |}.

Lemma verify_binds : RelatesBinds verify_pre verify_states.
Proof.
  exists (sample_dfa, no_flags true), 0%Z, (wild_dfa, no_flags true), e_proto.
  split; [vm_compute; reflexivity|]. split; [vm_compute; reflexivity|].
  split; [vm_compute; reflexivity|]. split; [vm_compute; reflexivity|].
  intros H. vm_compute in H. discriminate.
Qed.

Definition contract_verify_dfa : Contract :=
  relates 2 "verify_dfa" (Dfa * BaseFlags) Z verify_pre verify_states verify_binds.

(* P15: a machine that passed has a transition to one of its states for every
   state and byte. *)
Definition p15_verified (x : Dfa * BaseFlags) (r : Z) : Prop :=
  r = 0%Z -> forall s b, s < d_count (fst x) ->
    exists t w, dfa_next (fst x) s (byte_code b) = Some (t, w) /\ t < d_count (fst x).

Lemma states_total (d : Dfa) (c : nat) :
  length (d_base d) = d_count d -> length (d_default d) = d_count d ->
  length (d_diff d) = d_count d -> length (d_check d) = length (d_next d) ->
  (forall b, In b (d_base d) -> b + 255 < length (d_next d)) ->
  (forall n, In n (d_next d) -> n < d_count d) ->
  (forall n, In n (d_default d) -> n < d_count d) ->
  c < 256 ->
  forall f s, s < d_count d -> chain_ends f d s = true ->
  exists t w, dfa_lookup f d s c = Some (t, w) /\ t < d_count d.
Proof.
  intros L1 L2 L3 L4 Hb Hn Hd Hc f. induction f as [|f IH]; intros s Hs Hch;
    [discriminate|].
  simpl in *.
  destruct (nth_error_some _ (d_base d) s) as [b Eb]; [lia|].
  destruct (nth_error_some _ (d_default d) s) as [df Ed]; [lia|].
  destruct (nth_error_some _ (d_diff d) s) as [dd Ef]; [lia|].
  rewrite Eb, Ed, Ef in *. specialize (Hb b (nth_error_In _ _ Eb)).
  destruct (nth_error_some _ (d_next d) (b + c)) as [n En]; [lia|].
  destruct (nth_error_some _ (d_check d) (b + c)) as [k Ek]; [lia|].
  rewrite En, Ek. destruct (Nat.eqb k s).
  - exists n, 1. split; [reflexivity|]. exact (Hn n (nth_error_In _ _ En)).
  - pose proof (Hd df (nth_error_In _ _ Ed)) as Hdf. destruct dd.
    + destruct (IH df Hdf Hch) as [t [w [E Ht]]]. rewrite E.
      exists t, (S w). auto.
    + exists df, 1. auto.
Qed.

Lemma forallb_ltb (l : list nat) (f : nat -> nat) (n : nat) :
  forallb (fun x => Nat.ltb (f x) n) l = true -> forall x, In x l -> f x < n.
Proof.
  intros H x Hx. rewrite forallb_forall in H. apply Nat.ltb_lt. exact (H x Hx).
Qed.

Theorem verify_dfa_implies_p15 : Implies contract_verify_dfa p15_verified.
Proof.
  split.
  - intros [d f] r Hp Hr Hz s b Hs. simpl in *. unfold verify_pre in Hp. simpl in Hp.
    unfold verify_states in Hr. subst r.
    destruct (states_ok (d, f)) eqn:E; [|discriminate]. clear Hz.
    unfold states_ok in E. simpl fst in E. unfold headers_ok in Hp.
    repeat (apply andb_true_iff in E; let K := fresh "K" in destruct E as [E K]).
    repeat (apply andb_true_iff in Hp; let L := fresh "L" in destruct Hp as [Hp L]).
    apply Nat.eqb_eq in Hp, L, L0, L1.
    rewrite forallb_forall in K.
    apply states_total; auto.
    + exact (forallb_ltb (d_base d) (fun x => x + 255) _ K2).
    + exact (forallb_ltb (d_next d) (fun x => x) _ K1).
    + exact (forallb_ltb (d_default d) (fun x => x) _ K4).
    + pose proof (byte_code_small b) as H. unfold oob_code in H. exact H.
    + apply K. apply in_seq. lia.
  - exists (wild_dfa, no_flags true), 0%Z.
    split; [vm_compute; reflexivity|]. intros H.
    destruct (H eq_refl 1 x01) as [t [w [E Ht]]]; [simpl; lia|].
    vm_compute in E. injection E as <- _. simpl in Ht. lia.
Qed.

(* P14 rests on a row of the trap state that leads nowhere else; that is no
   condition of the entry. *)
Definition p14_verified (x : Dfa * BaseFlags) (r : Z) : Prop :=
  r = 0%Z -> trap_row_ok (fst x) = true.

Theorem verify_dfa_differs_p14 : Differs contract_verify_dfa p14_verified.
Proof.
  exists (open_trap, no_flags true), 0%Z. split; [vm_compute; reflexivity|].
  split; [vm_compute; reflexivity|]. intros H. specialize (H eq_refl).
  vm_compute in H. discriminate.
Qed.

(* A blob: what its tables read as, None when a header or a table is refused;
   the flag that asks for the verification of the states. *)
Record DfaBlob : Type := {
  db_tables : option (Dfa * BaseFlags);
  db_verify : bool }.

Definition dfa_unpacked (x : DfaBlob) : Z * option Dfa :=
  match db_tables x with
  | None => (e_proto, None)
  | Some t =>
      if headers_ok (fst t) && (negb (db_verify x) || states_ok t)
      then (0%Z, Some (fst t)) else (e_proto, None)
  end.

Definition blob_of (d : option Dfa) (v : bool) : DfaBlob :=
  {| db_tables := option_map (fun t => (t, no_flags true)) d; db_verify := v |}.

Definition contract_aa_dfa_unpack : Contract :=
  relates 2 "aa_dfa_unpack" DfaBlob (Z * option Dfa) any_input
    (may_fail [(e_nomem, None)] dfa_unpacked)
    (may_fail_binds _ _ (blob_of (Some sample_dfa) true) (blob_of None true)
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl eq_refl).

(* P15 and P19: what is unpacked passed the verification of the system. *)
Definition unpacked_verified (x : DfaBlob) (r : Z * option Dfa) : Prop :=
  forall d, snd r = Some d -> MatchEngine.verify_dfa d = true.

Theorem dfa_unpack_differs_p15 : Differs contract_aa_dfa_unpack unpacked_verified.
Proof.
  exists (blob_of (Some wild_dfa) false), (0%Z, Some wild_dfa).
  split; [exact I|]. split; [left; vm_compute; reflexivity|]. intros H.
  specialize (H wild_dfa eq_refl). vm_compute in H. discriminate.
Qed.

Inductive TableKind : Type :=
  | TkAccept
  | TkBase
  | TkCheck
  | TkDefault
  | TkEquivalence
  | TkNext
  | TkAccept2.

(* The size of the header of a table is part of the input. *)
Definition size_max : N := (2 ^ 64 - 1)%N.

Definition table_bytes (x : N * N * N) : N :=
  let total := (fst (fst x) * snd (fst x) + snd x)%N in
  if N.ltb (size_max - 7) total then 0%N else (8 * ((total + 7) / 8))%N.

Definition contract_table_size : Contract :=
  functional 2 "table_size" (N * N * N) N table_bytes
    (varies_on _ (0%N, 0%N, 0%N) (1%N, 1%N, 0%N) (N.eqb 0) eq_refl eq_refl).

(* A table of a blob: the size of the blob, that of the header, the identifier
   minus one is a known one, the width of the entries, their number. *)
Record TableBlob : Type := {
  tb_blob : N;
  tb_header : N;
  tb_known : bool;
  tb_width : option N;
  tb_length : N }.

Definition table_unpacked (x : TableBlob) : Z :=
  match tb_width x with
  | None => e_proto
  | Some w =>
      let size := table_bytes (tb_length x, w, tb_header x) in
      if N.ltb (tb_blob x) (tb_header x) || negb (tb_known x) ||
         N.eqb (tb_length x) 0 || N.eqb size 0 || N.ltb (tb_blob x) size
      then e_proto else 0%Z
  end.

Definition table_blob (n : N) : TableBlob :=
  {| tb_blob := n; tb_header := 12; tb_known := true; tb_width := Some 1%N;
     tb_length := 4 |}.

Definition contract_unpack_table : Contract :=
  relates 2 "unpack_table" TableBlob Z any_input (may_fail [e_nomem] table_unpacked)
    (may_fail_binds _ _ (table_blob 16) (table_blob 8) (Z.eqb 0)
       eq_refl eq_refl eq_refl).

(* The lengths of the tables that are there; the two flags ask for the accept
   tables. *)
Record TableSet : Type := {
  ts_base : option nat;
  ts_default : option nat;
  ts_next : option nat;
  ts_check : option nat;
  ts_accept : option nat;
  ts_accept2 : option nat;
  ts_ec : option nat }.

Definition same_length (a b : option nat) : bool :=
  match a, b with
  | Some x, Some y => Nat.eqb x y
  | _, _ => false
  end.

Definition table_headers_ok (x : TableSet * (bool * bool)) : bool :=
  let t := fst x in
  same_length (ts_default t) (ts_base t) && same_length (ts_next t) (ts_check t) &&
  (negb (fst (snd x)) || same_length (ts_accept t) (ts_base t)) &&
  (negb (snd (snd x)) || same_length (ts_accept2 t) (ts_base t)) &&
  match ts_ec t with
  | None => true
  | Some n => Nat.eqb n 256
  end.

Definition tables (n : nat) : TableSet :=
  {| ts_base := Some 2;
     ts_default := Some n;
     ts_next := Some 9;
     ts_check := Some 9;
     ts_accept := Some 2;
     ts_accept2 := None;
     ts_ec := None |}.

Definition contract_verify_table_headers : Contract :=
  functional 2 "verify_table_headers" (TableSet * (bool * bool)) Z
    (fun x => if table_headers_ok x then 0%Z else e_proto)
    (varies_on _ (tables 2, (true, false)) (tables 3, (true, false)) (Z.eqb 0)
       eq_refl eq_refl).

(* The tables are those of the machine: one base entry, with its flag for the
   difference encoding, for each state. *)
Definition headers_of (d : Dfa) (t : TableSet) : Prop :=
  ts_base t = Some (length (d_base d)) /\ ts_default t = Some (length (d_default d)) /\
  ts_next t = Some (length (d_next d)) /\ ts_check t = Some (length (d_check d)) /\
  d_count d = length (d_base d) /\ length (d_diff d) = length (d_base d).

(* P15: the verification of the states reads the tables as far as the headers say; for
   a machine whose headers and states both passed, every state and byte has a next
   state. *)
Definition p15_headers (x : TableSet * (bool * bool)) (r : Z) : Prop :=
  r = 0%Z -> forall d f, headers_of d (fst x) -> states_ok (d, f) = true ->
    p15_verified (d, f) 0%Z.

(* A machine without check entries. *)
Definition unchecked_dfa : Dfa :=
  {| d_count := 2;
     d_base := [0; 0];
     d_default := [0; 0];
     d_diff := [false; false];
     d_accept := [0; 0];
     d_next := repeat 0 code_count;
     d_check := [];
     d_perms := [empty_entry] |}.

Definition unchecked_tables : TableSet :=
  {| ts_base := Some 2;
     ts_default := Some 2;
     ts_next := Some code_count;
     ts_check := Some 0;
     ts_accept := Some 2;
     ts_accept2 := None;
     ts_ec := None |}.

Theorem table_headers_implies_p15 : Implies contract_verify_table_headers p15_headers.
Proof.
  split.
  - intros [t fl] r _ Hr Hz d f [B [D [N [C [K L]]]]] S. simpl in Hr, B, D, N, C.
    subst r. destruct (table_headers_ok (t, fl)) eqn:E; [|discriminate].
    unfold table_headers_ok in E. simpl in E.
    repeat (apply andb_true_iff in E; let X := fresh "X" in destruct E as [E X]).
    rewrite D, B in E. rewrite N, C in X2. simpl in E, X2.
    apply Nat.eqb_eq in E, X2.
    assert (H : headers_ok d = true).
    { unfold headers_ok. rewrite K, E, L, X2, !Nat.eqb_refl. reflexivity. }
    apply (proj1 verify_dfa_implies_p15 (d, f) 0%Z H).
    simpl. unfold verify_states. rewrite S. reflexivity.
  - exists (unchecked_tables, (true, false)), 0%Z. split; [exact I|]. intros H.
    assert (T : headers_of unchecked_dfa unchecked_tables) by (vm_compute; auto 10).
    assert (S : states_ok (unchecked_dfa, no_flags true) = true)
      by (vm_compute; reflexivity).
    destruct (H eq_refl unchecked_dfa (no_flags true) T S eq_refl 1 x01)
      as [t [w [E _]]]; [simpl; lia|]. vm_compute in E. discriminate.
Qed.

(* The widened table holds the same entries; None: it could not be made. *)
Definition contract_remap_data16_to_data32 : Contract :=
  relates 2 "remap_data16_to_data32" (list N) (option (list N)) any_input
    (may_fail [None] Some)
    (may_fail_binds _ _ [] [1%N]
       (fun r => match r with
                 | Some [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

Definition contract_dfa_free : Contract :=
  functional 2 "dfa_free" (option nat) (list nat) frees frees_varies.

Definition contract_aa_dfa_free_kref : Contract := opaque 2 "aa_dfa_free_kref".

Definition contract_aa_get_dfa : Contract :=
  functional 2 "aa_get_dfa" (option Ref) (option Ref) ref_get ref_get_varies.

Definition contract_aa_put_dfa : Contract :=
  functional 2 "aa_put_dfa" (option Ref) (option nat * bool) ref_put ref_put_varies.

Definition contract_aa_setup_dfa_engine : Contract :=
  codes 2 "aa_setup_dfa_engine" 0 [-12; -71]%Z.

Definition contract_aa_teardown_dfa_engine : Contract :=
  opaque 2 "aa_teardown_dfa_engine".

(* ------------------------------------------------------------------ *)
(* The older permission formats.                                       *)

(* The accept entry holds two groups of 14 bits, one for the owner and one for
   the others. Where the audit and quiet bits lie in the second entry is not
   said, so only the allowed permissions and the exec index are given. *)
Definition owner_group (a : N) : N := N.land a 16383.
Definition other_group (a : N) : N := N.land (N.shiftr a 14) 16383.

Definition added_allow (a : N) : list Perm :=
  [p_getattr] ++ (if N.testbit a 31 then [PermChangeProfile] else []) ++
  (if N.testbit a 30 then [PermChangeOnexec] else []).

Definition file_entry (group : N -> N) (a : N) : list Perm * XIndex :=
  (old_mask (group a) ++ added_allow a, old_xindex (group a)).

Definition contract_compute_fperms_user : Contract :=
  functional 2 "compute_fperms_user" N (list Perm * XIndex) (file_entry owner_group)
    (varies_on _ 256%N 0%N (fun r => xi_unsafe (snd r)) eq_refl eq_refl).

Definition contract_compute_fperms_other : Contract :=
  functional 2 "compute_fperms_other" N (list Perm * XIndex) (file_entry other_group)
    (varies_on _ 4194304%N 0%N (fun r => xi_unsafe (snd r)) eq_refl eq_refl).

Definition contract_compute_fperms_allow : Contract :=
  functional 2 "compute_fperms_allow" (list Perm * N) (list Perm)
    (fun x => fst x ++ added_allow (snd x))
    (varies_on _ ([], 0%N) ([], 1073741824%N) (fun l => Nat.eqb (length l) 1)
       eq_refl eq_refl).

(* Two entries for each state. *)
Definition contract_compute_fperms : Contract :=
  relates 2 "compute_fperms" (list N) (option (list (list Perm * XIndex))) any_input
    (may_fail [None] (fun l => Some (flat_map (fun a =>
       [file_entry owner_group a; file_entry other_group a]) l)))
    (may_fail_binds _ _ [] [0%N]
       (fun r => match r with
                 | Some [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* P14: the trap state grants no permission, to the owner or to the others. The
   entry fills the two records of every state, the trap state too, and each gets
   the permission to read attributes. *)
Definition trap_grants_nothing (x : list N) (r : option (list (list Perm * XIndex)))
    : Prop :=
  forall t e, r = Some t ->
    nth_error t (2 * trap_state) = Some e \/ nth_error t (2 * trap_state + 1) = Some e ->
    fst e = [].

Theorem compute_fperms_differs_p14 :
  Differs contract_compute_fperms trap_grants_nothing.
Proof.
  exists [0%N], (Some [file_entry owner_group 0; file_entry other_group 0]).
  split; [exact I|]. split; [left; reflexivity|]. intros H.
  specialize (H _ _ eq_refl (or_introl eq_refl)). vm_compute in H. discriminate.
Qed.

(* The fields of a state, before the remapping: allow, audit and quiet of the
   owner and of the others, and the exec bits. *)
Record OldFields : Type := {
  of_user_allow : N;
  of_other_allow : N;
  of_user_audit : N;
  of_other_audit : N;
  of_user_quiet : N;
  of_other_quiet : N;
  of_user_xbits : N;
  of_other_xbits : N }.

Definition remap_other (x : N) : N :=
  N.lor (N.shiftl (N.land x 3) 8)
    (N.lor (N.shiftl (N.land x 28) 18) (N.shiftl (N.land x 96) 19)).

Definition remap_xbits (x : N) : N :=
  N.lor (N.shiftl (N.land x 1) 7) (N.shiftl (N.land x 126) 9).

(* The allowed bits, whether the lock permission is added to them, the audited
   and the quiet bits. *)
Definition policy_entry (x : OldFields * nat) : N * bool * N * N :=
  let f := fst x in
  let late := Nat.ltb 8 (snd x) in
  let allow := N.lor (of_user_allow f) (remap_other (of_other_allow f)) in
  let quiet := N.lor (of_user_quiet f) (remap_other (of_other_quiet f)) in
  (if late then N.lor allow (remap_xbits (of_user_xbits f)) else allow, negb late,
   N.lor (of_user_audit f) (remap_other (of_other_audit f)),
   if late then N.lor quiet (remap_xbits (of_other_xbits f)) else quiet).

Definition no_fields : OldFields :=
  {| of_user_allow := 0;
     of_other_allow := 0;
     of_user_audit := 0;
     of_other_audit := 0;
     of_user_quiet := 0;
     of_other_quiet := 0;
     of_user_xbits := 0;
     of_other_xbits := 0 |}.

Definition contract_compute_perms_entry : Contract :=
  functional 2 "compute_perms_entry" (OldFields * nat) (N * bool * N * N) policy_entry
    (varies_on _ (no_fields, 8) (no_fields, 9) (fun r => snd (fst (fst r)))
       eq_refl eq_refl).

(* The first state keeps null permissions: None. *)
Definition but_first {A B : Type} (f : A -> B) (l : list A) : list (option B) :=
  match l with
  | [] => []
  | _ :: r => None :: map (fun x => Some (f x)) r
  end.

Definition contract_compute_perms : Contract :=
  relates 2 "compute_perms" (list OldFields * nat)
    (option (list (option (N * bool * N * N)))) any_input
    (may_fail [None] (fun x => Some (but_first (fun f => policy_entry (f, snd x))
                                       (fst x))))
    (may_fail_binds _ _ ([], 8) ([no_fields], 8)
       (fun r => match r with
                 | Some [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* The allow mask alone is set, from the user allow field. *)
Definition contract_compute_xmatch_perms : Contract :=
  relates 2 "compute_xmatch_perms" (list OldFields) (option (list (option N))) any_input
    (may_fail [None] (fun l => Some (but_first of_user_allow l)))
    (may_fail_binds _ _ [] [no_fields]
       (fun r => match r with
                 | Some [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* P14 for these two tables: the entry of the trap state is the null one, which
   allows nothing. *)
Definition trap_is_null {A B : Type} (x : A) (r : option (list (option B))) : Prop :=
  forall t e, r = Some t -> nth_error t trap_state = Some e -> e = None.

Lemma but_first_null {A B : Type} (f : A -> B) (l : list A) (e : option B) :
  nth_error (but_first f l) trap_state = Some e -> e = None.
Proof. destruct l; simpl; intros H; [discriminate|]. injection H as <-. reflexivity. Qed.

Theorem compute_perms_implies_p14 : Implies contract_compute_perms trap_is_null.
Proof.
  split.
  - intros x r _ Hr t e E He. simpl in Hr. subst r.
    destruct Hr as [Hr|[Hr|[]]]; [|discriminate]. injection Hr as ->.
    exact (but_first_null _ _ e He).
  - exists ([no_fields], 8), (Some [Some (0%N, false, 0%N, 0%N)]). split; [exact I|].
    intros H. discriminate (H _ _ eq_refl eq_refl).
Qed.

Theorem compute_xmatch_implies_p14 : Implies contract_compute_xmatch_perms trap_is_null.
Proof.
  split.
  - intros x r _ Hr t e E He. simpl in Hr. subst r.
    destruct Hr as [Hr|[Hr|[]]]; [|discriminate]. injection Hr as ->.
    exact (but_first_null _ _ e He).
  - exists [no_fields], (Some [Some 1%N]). split; [exact I|].
    intros H. discriminate (H _ _ eq_refl eq_refl).
Qed.

(* The accept entry of a state, and whether the owner flag is set. *)
Definition accept_table (x : nat * nat) : list (nat * bool) :=
  map (fun s => (s * snd x, Nat.ltb 1 (snd x))) (seq 0 (fst x)).

Definition contract_remap_dfa_accept : Contract :=
  functional 2 "remap_dfa_accept" (nat * nat) (list (nat * bool)) accept_table
    (varies_on _ (0, 1) (1, 1) is_nil eq_refl eq_refl).

(* The size of the table and the accept entries; None: no memory. *)
Definition compat_map (factor states : nat) : option (nat * list (nat * bool)) :=
  Some (factor * states, accept_table (states, factor)).

Definition contract_aa_compat_map_file : Contract :=
  relates 2 "aa_compat_map_file" nat (option (nat * list (nat * bool))) any_input
    (may_fail [None] (compat_map 2))
    (may_fail_binds _ _ 0 1
       (fun r => match r with
                 | Some (0, _) => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

Definition contract_aa_compat_map_policy : Contract :=
  relates 2 "aa_compat_map_policy" nat (option (nat * list (nat * bool))) any_input
    (may_fail [None] (compat_map 1))
    (may_fail_binds _ _ 0 1
       (fun r => match r with
                 | Some (0, _) => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

Definition contract_aa_compat_map_xmatch : Contract :=
  relates 2 "aa_compat_map_xmatch" nat (option (nat * list (nat * bool))) any_input
    (may_fail [None] (compat_map 1))
    (may_fail_binds _ _ 0 1
       (fun r => match r with
                 | Some (0, _) => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Matches in stages.                                                  *)

(* The permissions of a state are taken early when they already give what is
   asked, or do not ask to go on. *)
Definition contract_early_match : Contract :=
  functional 2 "early_match" (AaPerms * bool * list Perm) (option AaPerms)
    (fun x => if negb (forallb (pb_allow (fst (fst x))) (snd x)) && snd (fst x)
              then None else Some (fst (fst x)))
    (varies_on _ (all_perms, true, [PermR]) (null_perms, true, [PermR]) is_some
       eq_refl eq_refl).

(* The states after the family, the type and the protocol. pr_early: the
   permissions of the state after the type are wanted and are taken early. *)
Record ProtoMatch : Type := {
  pr_family : nat;
  pr_type : nat;
  pr_early : bool;
  pr_protocol : nat }.

Definition StageOut : Type := (nat * option string)%type.

Definition stage (s : nat) (msg : string) : StageOut :=
  (s, if Nat.eqb s 0 then Some msg else None).

Definition proto_match (x : ProtoMatch) : StageOut :=
  if Nat.eqb (pr_family x) 0 then stage 0 "failed af match"
  else if Nat.eqb (pr_type x) 0 then stage 0 "failed type match"
  else if pr_early x then (pr_type x, None)
  else stage (pr_protocol x) "failed protocol match".

Definition proto (a t p : nat) : ProtoMatch :=
  {| pr_family := a; pr_type := t; pr_early := false; pr_protocol := p |}.

Definition contract_aa_match_to_prot : Contract :=
  functional 2 "aa_match_to_prot" ProtoMatch StageOut proto_match
    (varies_on _ (proto 1 1 1) (proto 0 0 0) (fun r => Nat.eqb (fst r) 1)
       eq_refl eq_refl).

(* Then the local address, and the null transition for the local label. The input: the
   states after the family, the type and the protocol, after the address, and after the
   null transition. No early permission is asked for here. *)
Definition local_match (x : (nat * nat * nat) * nat * nat) : StageOut :=
  let '((a, t, n), addr, lbl) := x in
  let p := proto_match (proto a t n) in
  if Nat.eqb (fst p) 0 then p
  else if Nat.eqb addr 0 then stage 0 "failed local address match"
  else stage lbl "failed local label match".

Definition contract_match_to_local : Contract :=
  functional 2 "match_to_local" ((nat * nat * nat) * nat * nat) StageOut local_match
    (varies_on _ ((1, 1, 1), 1, 1) ((1, 1, 1), 0, 0) (fun r => Nat.eqb (fst r) 1)
       eq_refl eq_refl).

Definition contract_match_to_sk : Contract :=
  functional 2 "match_to_sk" ((nat * nat * nat) * nat * nat) StageOut local_match
    (varies_on _ ((1, 1, 1), 1, 1) ((1, 1, 1), 0, 0) (fun r => Nat.eqb (fst r) 1)
       eq_refl eq_refl).

(* The stage before, whether early permissions were found, the state after the
   next match. *)
Definition next_stage (msg : string) (x : StageOut * bool * nat) : StageOut :=
  if Nat.eqb (fst (fst (fst x))) 0 || snd (fst x) then fst (fst x)
  else stage (snd x) msg.

Definition contract_match_to_cmd : Contract :=
  functional 2 "match_to_cmd" (StageOut * bool * nat) StageOut
    (next_stage "failed cmd selection match")
    (varies_on _ ((1, None), false, 1) ((1, None), false, 0)
       (fun r => Nat.eqb (fst r) 1) eq_refl eq_refl).

Definition contract_match_to_peer : Contract :=
  functional 2 "match_to_peer" (StageOut * bool * nat) StageOut
    (next_stage "failed peer address match")
    (varies_on _ ((1, None), false, 1) ((1, None), false, 0)
       (fun r => Nat.eqb (fst r) 1) eq_refl eq_refl).

(* The codes fed for an address: its bytes, or the byte 1 for none, and then
   the null byte. They are given with the state reached. *)
Record AddrMatch : Type := {
  am_dfa : Dfa;
  am_state : nat;
  am_addr : option (list byte) }.

Definition addr_codes (a : option (list byte)) : list nat :=
  map byte_code (match a with
                 | Some l => l
                 | None => [x01]
                 end).

Definition addr_match (x : AddrMatch) : list nat * nat :=
  let l := addr_codes (am_addr x) ++ [byte_code x00] in
  (l, run_to (am_dfa x) (am_state x) l).

Definition at_addr (a : option (list byte)) : AddrMatch :=
  {| am_dfa := sample_dfa; am_state := 1; am_addr := a |}.

Definition contract_match_addr : Contract :=
  functional 2 "match_addr" AddrMatch (list nat * nat) addr_match
    (varies_on _ (at_addr None) (at_addr (Some []))
       (fun r => Nat.eqb (length (fst r)) 2) eq_refl eq_refl).

(* P18, with the separator of the system for a string: it is no code of the
   expression before it. An abstract address begins with a null byte. *)
Definition p18_holds (x : AddrMatch) (r : list nat * nat) : Prop :=
  forall l, fst r = l ++ [separator KindString] -> ~ In (separator KindString) l.

Theorem match_addr_differs_p18 : Differs contract_match_addr p18_holds.
Proof.
  exists (at_addr (Some [x00; x61])), (addr_match (at_addr (Some [x00; x61]))).
  split; [exact I|]. split; [reflexivity|]. intros H.
  apply (H (addr_codes (Some [x00; x61])) eq_refl). left. reflexivity.
Qed.

(* One transition for each flag that is set, on its position plus one. *)
Definition flag_codes (flags : nat -> bool) : list nat :=
  map S (filter flags (seq 0 32)).

Definition contract_match_mnt_flags : Contract :=
  functional 2 "match_mnt_flags" (Dfa * nat * (nat -> bool)) nat
    (fun x => run_to (fst (fst x)) (snd (fst x)) (flag_codes (snd x)))
    (varies_on _ (sample_dfa, 1, fun _ => false) (sample_dfa, 1, fun _ => true)
       (Nat.eqb 1) eq_refl eq_refl).

(* A mount request. mm_grants, mm_more: the permissions of a state give the
   mount, or ask to match the data too. *)
Record MountMatch : Type := {
  mm_dfa : Dfa;
  mm_start : nat;
  mm_point : list byte;
  mm_device : list byte;
  mm_type : list byte;
  mm_flags : nat -> bool;
  mm_data : option (list byte);
  mm_binary : bool;
  mm_grants : nat -> bool;
  mm_more : nat -> bool }.

Definition text_codes (l : list byte) : list nat := expr_codes KindString l.

(* The parts matched one after the other, each separated from the next by the
   null transition, as far as the match went; and the stage. *)
Definition mount_stage (x : MountMatch) : list (list nat) * nat :=
  let go s l := run_to (mm_dfa x) s (text_codes l ++ [byte_code x00]) in
  let s1 := go (mm_start x) (mm_point x) in
  let s2 := go s1 (mm_device x) in
  let s3 := go s2 (mm_type x) in
  let s4 := run_to (mm_dfa x) s3 (flag_codes (mm_flags x)) in
  let p1 := [text_codes (mm_point x)] in
  let p2 := p1 ++ [text_codes (mm_device x)] in
  let p3 := p2 ++ [text_codes (mm_type x)] in
  let p4 := p3 ++ [flag_codes (mm_flags x)] in
  if Nat.eqb s1 0 then (p1, 1)
  else if Nat.eqb s2 0 then (p2, 2)
  else if Nat.eqb s3 0 then (p3, 3)
  else if Nat.eqb s4 0 then (p4, 4)
  else if mm_grants x s4 then (p4, 0)
  else match mm_data x with
       | Some l =>
           if negb (mm_binary x) && mm_more x s4
           then let s5 := run_to (mm_dfa x) s4 [byte_code x00] in
                let s6 := run_to (mm_dfa x) s5 (text_codes l) in
                let p5 := p4 ++ [text_codes l] in
                if Nat.eqb s5 0 then (p4, 4) else if Nat.eqb s6 0 then (p5, 5)
                else if mm_grants x s6 then (p5, 0) else (p5, 6)
           else (p4, 6)
       | None => (p4, 6)
       end.

(* A machine that stays in its first state. *)
Definition loop_dfa : Dfa :=
  {| d_count := 2;
     d_base := [0; 0];
     d_default := [0; 1];
     d_diff := [false; false];
     d_accept := [0; 0];
     d_next := repeat 0 code_count;
     d_check := repeat 0 code_count;
     d_perms := [empty_entry] |}.

Definition mount_match (g : bool) : MountMatch :=
  {| mm_dfa := loop_dfa;
     mm_start := 1;
     mm_point := [];
     mm_device := [];
     mm_type := [];
     mm_flags := fun _ => false;
     mm_data := None;
     mm_binary := true;
     mm_grants := fun _ => g;
     mm_more := fun _ => false |}.

Definition contract_do_match_mnt : Contract :=
  functional 2 "do_match_mnt" MountMatch (list (list nat) * nat) mount_stage
    (varies_on _ (mount_match true) (mount_match false) (fun r => Nat.eqb 0 (snd r))
       eq_refl eq_refl).

(* P18: no part holds the code that separates it from the next one. *)
Definition parts_separated (x : MountMatch) (r : list (list nat) * nat) : Prop :=
  Forall (fun part => ~ In (separator KindString) part) (fst r).

Lemma flags_separated (f : nat -> bool) :
  ~ In (separator KindString) (flag_codes f).
Proof.
  unfold flag_codes. intros H. apply in_map_iff in H. destruct H as [n [E _]].
  discriminate.
Qed.

Theorem match_mount_implies_p18 : Implies contract_do_match_mnt parts_separated.
Proof.
  split.
  - intros x r _ Hr. simpl in Hr. subst r. unfold parts_separated.
    assert (T : forall l, ~ In (separator KindString) (text_codes l))
      by exact (separator_fresh KindString).
    pose proof (flags_separated (mm_flags x)) as F.
    unfold mount_stage. cbv zeta.
    repeat match goal with
           | |- context [if ?b then _ else _] => destruct b
           | |- context [match mm_data x with _ => _ end] => destruct (mm_data x)
           end; cbn [fst app]; repeat constructor; auto.
  - exists (mount_match true), ([[0]], 0). split; [exact I|]. intros H.
    inversion H as [|a l Ha _]. apply Ha. left. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* The match of a label.                                               *)

(* lm_whole: the permissions of the state that the whole label leads to, None
   for the trap state. lm_parts: the same for each of its members that is
   visible. *)
Record LabelMatch : Type := {
  lm_whole : option AaPerms;
  lm_parts : list (option AaPerms);
  lm_request : list Perm }.

Definition gives (ps : AaPerms) (l : list Perm) : bool := forallb (pb_allow ps) l.

Definition whole_ok (x : LabelMatch) : bool :=
  is_nil (lm_parts x) ||
  match lm_whole x with
  | Some ps => gives ps (lm_request x)
  | None => false
  end.

(* Every visible member must match and give the request. *)
Definition parts_ok (x : LabelMatch) : bool :=
  forallb (fun o => match o with
                    | Some ps => gives ps (lm_request x)
                    | None => false
                    end) (lm_parts x).

Definition label_of (o : option AaPerms) : LabelMatch :=
  {| lm_whole := o; lm_parts := [o]; lm_request := [PermR] |}.

Definition ok_code (b : bool) : Z := if b then 0%Z else e_acces.

(* The walk over the visible members of a label. cp_names: the text that
   match_component matches for each of them, the first one with the ampersand of a
   stack; cp_state: the state that a text leads to; cp_table: the permissions of a
   state. *)
Record CompoundMatch : Type := {
  cp_names : list string;
  cp_state : string -> nat;
  cp_table : nat -> AaPerms;
  cp_request : list Perm }.

Definition stack_mark : string := "//&".

(* The texts that were matched, in sequence, as far as the match went, and the state
   reached. A separator that fails is taken with the member after it. *)
Fixpoint compound_walk (to : string -> nat) (done rest : list string)
    : list string * nat :=
  match rest with
  | [] => (done, to (String.concat "" done))
  | n :: r =>
      let now := done ++ [stack_mark; n] in
      if Nat.eqb (to (String.concat "" now)) 0 then (now, 0)
      else compound_walk to now r
  end.

(* The two definitions make this walk; the code is that of the one that checks the
   request. Without a visible member everything is allowed. *)
Definition compound_match (x : CompoundMatch) : list string * Z :=
  match cp_names x with
  | [] => ([], 0%Z)
  | n :: r =>
      let w := if Nat.eqb (cp_state x n) 0 then ([n], 0)
               else compound_walk (cp_state x) [n] r in
      (fst w, if Nat.eqb (snd w) 0 then e_acces
              else ok_code (gives (cp_table x (snd w)) (cp_request x)))
  end.

(* A machine that takes every text and allows everything, or nothing. *)
Definition compound_of (names : list string) (ps : AaPerms) : CompoundMatch :=
  {| cp_names := names;
     cp_state := fun _ => 1;
     cp_table := fun _ => ps;
     cp_request := [PermR] |}.

Definition contract_label_compound_match : Contract :=
  functional 1 "label_compound_match" CompoundMatch (list string * Z) compound_match
    (varies_on _ (compound_of ["a"] all_perms) (compound_of ["a"] null_perms)
       (fun r => Z.eqb 0 (snd r)) eq_refl eq_refl).

(* P18 where the separator is the one between two members: the entry does not say
   that the name before it holds none. *)
Definition members_separated (x : CompoundMatch) (r : list string * Z) : Prop :=
  forall before n after, fst r = before ++ [n; stack_mark] ++ after ->
    String.index 0 stack_mark n = None.

Theorem compound_match_differs_p18 :
  Differs contract_label_compound_match members_separated.
Proof.
  exists (compound_of ["a//&b"; "c"] all_perms), (["a//&b"; stack_mark; "c"], 0%Z).
  split; [exact I|]. split; [reflexivity|]. intros H.
  discriminate (H [] "a//&b" ["c"] eq_refl).
Qed.

(* The members' permissions are accumulated: a denial of one is taken from
   all, so success needs more than what each gives. *)
Definition components_post (x : LabelMatch) (r : Z) : Prop :=
  (r = 0%Z \/ r = e_acces) /\ (r = 0%Z -> parts_ok x = true) /\
  (lm_parts x = [] -> r = 0%Z).

Lemma components_binds : RelatesBinds any_input components_post.
Proof.
  exists (label_of (Some all_perms)), 0%Z, (label_of None), e_acces.
  split; [exact I|]. split; [repeat split; auto|]. split; [exact I|].
  split; [repeat split; [auto|discriminate|discriminate]|].
  intros [_ [H _]]. discriminate (H eq_refl).
Qed.

Definition contract_label_components_match : Contract :=
  relates 1 "label_components_match" LabelMatch Z any_input components_post
    components_binds.

Definition label_match_post (x : LabelMatch) (r : Z) : Prop :=
  (r = 0%Z \/ r = e_acces) /\ (r = 0%Z -> whole_ok x || parts_ok x = true) /\
  (whole_ok x = true -> r = 0%Z).

Lemma label_match_binds : RelatesBinds any_input label_match_post.
Proof.
  exists (label_of (Some all_perms)), 0%Z, (label_of None), e_acces.
  split; [exact I|]. split; [repeat split; auto|]. split; [exact I|].
  split; [repeat split; [auto|discriminate|discriminate]|].
  intros [_ [H _]]. discriminate (H eq_refl).
Qed.

Definition contract_label_match : Contract :=
  relates 6 "label_match" LabelMatch Z any_input label_match_post label_match_binds.

(* Here the result is the permissions computed: they give the request only if
   the label, or each of its members, does. *)
Definition label_perms_post (x : LabelMatch) (r : AaPerms) : Prop :=
  gives r (lm_request x) = true -> whole_ok x || parts_ok x = true.

Lemma label_perms_binds : RelatesBinds any_input label_perms_post.
Proof.
  exists (label_of (Some all_perms)), all_perms, (label_of None), null_perms.
  split; [exact I|]. split; [intros _; reflexivity|]. split; [exact I|].
  split; [discriminate|]. intros H. discriminate (H eq_refl).
Qed.

Definition contract_aa_label_match : Contract :=
  relates 1 "aa_label_match" LabelMatch AaPerms any_input label_perms_post
    label_perms_binds.

Definition contract_aa_profile_match_label : Contract :=
  relates 1 "aa_profile_match_label" LabelMatch AaPerms any_input label_perms_post
    label_perms_binds.

(* A member: whether it is in the namespace of the profile, the name of its
   namespace, its own name, and whether the match is of a stack. *)
Definition component_parts (x : bool * string * string * bool) : list string :=
  (if snd x then ["&"] else []) ++
  (if fst (fst (fst x)) then [] else [":"; snd (fst (fst x)); ":"]) ++ [snd (fst x)].

(* The texts matched in sequence, and the state that they lead to. *)
Definition contract_match_component : Contract :=
  functional 1 "match_component" ((string -> nat) * (bool * string * string * bool))
    (list string * nat)
    (fun x => (component_parts (snd x),
               fst x (String.concat "" (component_parts (snd x)))))
    (varies_on _ (String.length, (true, "n", "a", false))
       (String.length, (true, "n", "a", true)) (fun r => Nat.eqb 1 (snd r))
       eq_refl eq_refl).

(* P18 where the separator is the colon that ends the name of the namespace: the
   entry does not say that the name holds none. *)
Definition char_codes (s : string) : list nat :=
  map Ascii.nat_of_ascii (list_ascii_of_string s).

Definition colon_code : nat := 58.

Definition colon_separates(x : (string -> nat) * (bool * string * string * bool))
    (r : list string * nat) : Prop :=
  forall before n m, fst r = before ++ [":"; n; ":"; m] ->
    ~ In colon_code (char_codes n).

Theorem match_component_differs_p18 : Differs contract_match_component colon_separates.
Proof.
  exists (String.length, (false, "a:b", "p", false)), ([":"; "a:b"; ":"; "p"], 6).
  split; [exact I|]. split; [reflexivity|]. intros H.
  apply (H [] "a:b" "p" eq_refl). right. left. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* The separator of a stack, and extended attributes.                  *)

Definition contract_aa_label_str_split : Contract :=
  functional 5 "aa_label_str_split" string (option nat) (String.index 0 "//&")
    (varies_on _ "a//&b" "a//b" is_some eq_refl eq_refl).

Definition contract_aa_label_strn_split : Contract :=
  functional 5 "aa_label_strn_split" (string * nat) (option nat)
    (fun x => String.index 0 "//&" (substring 0 (snd x) (fst x)))
    (varies_on _ ("a//&b", 5) ("a//&b", 2) is_some eq_refl eq_refl).

(* What is found for each attribute that the attachment names: it is there, with
   its value, and matches, or not; it is absent and may be, or not. *)
Inductive XattrFound : Type :=
  | XaMatch (value : list byte)
  | XaMismatch (value : list byte)
  | XaAbsent
  | XaMissing.

Fixpoint xattrs_matched (l : list XattrFound) (n : Z) : Z :=
  match l with
  | [] => n
  | XaMatch _ :: r => xattrs_matched r (n + 1)%Z
  | XaAbsent :: r => xattrs_matched r n
  | _ => e_inval
  end.

(* What is matched of each attribute, as far as the match goes: a null transition
   and the bytes of the value for one that is there, nothing for one that is
   absent. The machine is moved out of band before the first and after each. *)
Definition value_codes (v : list byte) : list nat := expr_codes KindBinary (x00 :: v).

Fixpoint xattr_parts (l : list XattrFound) : list (list nat) :=
  match l with
  | [] => []
  | XaMatch v :: r => value_codes v :: xattr_parts r
  | XaMismatch v :: _ => [value_codes v]
  | XaAbsent :: r => [] :: xattr_parts r
  | XaMissing :: _ => [[]]
  end.

Definition contract_aa_xattrs_match : Contract :=
  functional 6 "aa_xattrs_match" (list XattrFound) (Z * list (list nat))
    (fun l => (xattrs_matched l 0%Z, xattr_parts l))
    (varies_on _ [] [XaMatch []] (fun r => Z.eqb 0 (fst r)) eq_refl eq_refl).

(* P18 for these parts, whose separator is that of binary data: a value holds any
   byte, a null one too, and never the code that ends it. *)
Definition values_separated (x : list XattrFound) (r : Z * list (list nat)) : Prop :=
  Forall (fun part => ~ In (separator KindBinary) part) (snd r).

Theorem xattrs_implies_p18 : Implies contract_aa_xattrs_match values_separated.
Proof.
  split.
  - intros l r _ Hr. simpl in Hr. subst r. unfold values_separated. simpl.
    assert (V : forall v, ~ In (separator KindBinary) (value_codes v))
      by (intros v; exact (separator_fresh KindBinary (x00 :: v))).
    induction l as [|[v|v| |] l IH]; simpl; repeat constructor; auto;
      intros H; destruct H.
  - exists [], (0%Z, [[oob_code]]). split; [exact I|]. intros H.
    inversion H as [|a l Ha _]. apply Ha. left. reflexivity.
Qed.
