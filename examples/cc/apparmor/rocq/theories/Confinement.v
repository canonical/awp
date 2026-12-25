(* C6, the task confinement: the label of each task, and its changes by exec,
   profile change, hat change and stacking. *)
From Stdlib Require Import String List Arith Bool.
From AppArmor Require Import Cleanroom DataModel PermissionCheck.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* What policy says of transitions.                                    *)

(* The transition of one profile: the profiles that take its place, and the
   namespace it switches to, if any. *)
Record Transition : Type := {
  tr_to : list ProfileId;
  tr_ns : option NsPath }.

(* For one profile: its transition for an executable, for a profile change
   and for a profile change on exec; whether it lets the task change to a
   hat; whether it lets the task stack a label, with a switch of namespace or
   without; and its rules. None: not allowed. *)
Record ConfPolicy : Type := {
  cp_exec : ProfileId -> string -> option Transition;
  cp_change : ProfileId -> list ProfileId -> option Transition;
  cp_change_onexec : ProfileId -> list ProfileId -> option Transition;
  cp_hat : ProfileId -> string -> bool;
  cp_stack : ProfileId -> list ProfileId -> option NsPath -> bool;
  cp_body : ProfileId -> Profile }.

(* ------------------------------------------------------------------ *)
(* The context of a task.                                              *)

(* A request held until the next exec. *)
Inductive Delayed : Type :=
  | DelayChange (target : list ProfileId)
  | DelayStack (l : list ProfileId) (n : option NsPath).

(* tc_previous: the label before the change to a hat, and the token.
   tc_left: the namespaces the task has switched away from (a history, that
   no step reads). *)
Record TaskCtx : Type := {
  tc_current : list ProfileId;
  tc_ns : NsPath;
  tc_onexec : option Delayed;
  tc_previous : option (list ProfileId * nat);
  tc_left : list NsPath }.

(* The access decision for a task. *)
Definition mediate (pol : ConfPolicy) (c : TaskCtx) (rq : Request)
    (k : LookupKind) : bool :=
  stack_passes rq k (map (cp_body pol) (tc_current c)).

Inductive TaskOp : Type :=
  | OpExec (exe : string)
  | OpChange (target : list ProfileId)
  | OpDelay (d : Delayed)
  | OpHat (h : string) (token : nat)
  | OpHatReturn (token : nat)
  | OpStack (l : list ProfileId) (n : option NsPath).

(* What an operation does, once an exec has looked at the delayed request. *)
Inductive Effect : Type :=
  | EfTransition (f : ProfileId -> option Transition)
  | EfStack (l : list ProfileId) (n : option NsPath)
  | EfHat (h : string) (token : nat)
  | EfReturn (token : nat)
  | EfDelay (d : Delayed).

Definition effect_of (pol : ConfPolicy) (c : TaskCtx) (op : TaskOp) : Effect :=
  match op with
  | OpExec exe =>
      match tc_onexec c with
      | None => EfTransition (fun p => cp_exec pol p exe)
      | Some (DelayChange target) =>
          EfTransition (fun p => cp_change_onexec pol p target)
      | Some (DelayStack l n) => EfStack l n
      end
  | OpChange target => EfTransition (fun p => cp_change pol p target)
  | OpDelay d => EfDelay d
  | OpHat h token => EfHat h token
  | OpHatReturn token => EfReturn token
  | OpStack l n => EfStack l n
  end.

(* The transitions of all the profiles of a stack, or None when one of them
   does not allow it. *)
Fixpoint all_transitions (f : ProfileId -> option Transition)
    (l : list ProfileId) : option (list Transition) :=
  match l with
  | [] => Some []
  | p :: r =>
      match f p, all_transitions f r with
      | Some tr, Some rest => Some (tr :: rest)
      | _, _ => None
      end
  end.

(* The switch asked by the profiles of the stack that are in the current
   namespace; those of other namespaces are not read. *)
Fixpoint switch_of (n : NsPath) (f : ProfileId -> option Transition)
    (l : list ProfileId) : option NsPath :=
  match l with
  | [] => None
  | p :: r =>
      if ns_eqb (pid_ns p) n
      then match option_map tr_ns (f p) with
           | Some (Some m) => Some m
           | _ => switch_of n f r
           end
      else switch_of n f r
  end.

(* The new view after a request to switch. A task sees its namespace and
   those below it only, so it can enter no other. *)
Definition switch_view (spaces : list NsPath) (c : TaskCtx) (want : option NsPath)
    : option (NsPath * list NsPath) :=
  match want with
  | None => Some (tc_ns c, tc_left c)
  | Some n =>
      if ns_eqb n (tc_ns c) then Some (tc_ns c, tc_left c)
      else if existsb (ns_eqb n) spaces && ns_child (tc_ns c) n
           then Some (n, tc_ns c :: tc_left c)
           else None
  end.

(* The context after a domain transition: nothing stored is kept. *)
Definition enter_domain (spaces : list NsPath) (c : TaskCtx)
    (l : list ProfileId) (want : option NsPath) : option TaskCtx :=
  match switch_view spaces c want with
  | Some (n, past) =>
      Some {| tc_current := canon l;
              tc_ns := n;
              tc_onexec := None;
              tc_previous := None;
              tc_left := past |}
  | None => None
  end.

Definition with_label (c : TaskCtx) (l : list ProfileId)
    (prev : option (list ProfileId * nat)) : TaskCtx :=
  {| tc_current := l;
     tc_ns := tc_ns c;
     tc_onexec := tc_onexec c;
     tc_previous := prev;
     tc_left := tc_left c |}.

(* The operation, or None when it is refused. *)
Definition run_effect (pol : ConfPolicy) (spaces : list NsPath) (c : TaskCtx)
    (e : Effect) : option TaskCtx :=
  match e with
  | EfTransition f =>
      match all_transitions f (tc_current c) with
      | Some trs =>
          enter_domain spaces c (flat_map tr_to trs)
            (switch_of (tc_ns c) f (tc_current c))
      | None => None
      end
  | EfStack l n =>
      if forallb (fun p => cp_stack pol p l n) (tc_current c)
      then enter_domain spaces c (tc_current c ++ l) n
      else None
  | EfHat h token =>
      match tc_previous c with
      | None =>
          if forallb (fun p => cp_hat pol p h) (tc_current c)
          then Some (with_label c (canon (map (hat_of h) (tc_current c)))
                       (Some (tc_current c, token)))
          else None
      | Some (orig, k) =>
          if Nat.eqb token k && forallb (fun p => cp_hat pol p h) orig
          then Some (with_label c (canon (map (hat_of h) orig)) (Some (orig, k)))
          else None
      end
  | EfReturn token =>
      match tc_previous c with
      | Some (orig, k) =>
          if Nat.eqb token k then Some (with_label c orig None) else None
      | None => None
      end
  | EfDelay d =>
      Some {| tc_current := tc_current c;
              tc_ns := tc_ns c;
              tc_onexec := Some d;
              tc_previous := tc_previous c;
              tc_left := tc_left c |}
  end.

(* ------------------------------------------------------------------ *)
(* The environment.                                                    *)

(* An update of the credentials of a task: who makes it, and of whom. *)
Record CredUpdate : Type := {
  cu_actor : nat;
  cu_subject : nat }.

(* A4: a task is the only entity that can update its own credentials. *)
Definition I4 (u : CredUpdate) : Prop := cu_actor u = cu_subject u.

Theorem I4_assumes : Assumes I4.
Proof.
  split.
  - exists {| cu_actor := 0; cu_subject := 0 |}. reflexivity.
  - exists {| cu_actor := 0; cu_subject := 1 |}. discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* The confinement of tasks, as a state machine.                       *)

Record ConfState : Type := {
  cf_policy : ConfPolicy;
  cf_spaces : list NsPath;
  cf_task : nat -> TaskCtx;
  cf_last : option (nat * bool) }.

Inductive ConfAction : Type :=
  | CTask (u : CredUpdate) (op : TaskOp)
  | CAccess (t : nat) (rq : Request) (k : LookupKind)
  | CPolicy (pol : ConfPolicy)
  | CDefine (n : NsPath).

Definition op_result (s : ConfState) (t : nat) (op : TaskOp) : option TaskCtx :=
  run_effect (cf_policy s) (cf_spaces s) (cf_task s t)
    (effect_of (cf_policy s) (cf_task s t) op).

Definition set_ctx (s : ConfState) (t : nat) (c : TaskCtx) : ConfState :=
  {| cf_policy := cf_policy s;
     cf_spaces := cf_spaces s;
     cf_task := upd (cf_task s) t c;
     cf_last := cf_last s |}.

Inductive conf_step : ConfState -> ConfAction -> ConfState -> Prop :=
  | CF_done (s : ConfState) (u : CredUpdate) (op : TaskOp) (c : TaskCtx) :
      I4 u ->
      op_result s (cu_subject u) op = Some c ->
      conf_step s (CTask u op) (set_ctx s (cu_subject u) c)
  | CF_refused (s : ConfState) (u : CredUpdate) (op : TaskOp) :
      I4 u ->
      op_result s (cu_subject u) op = None ->
      conf_step s (CTask u op) s
  | CF_access (s : ConfState) (t : nat) (rq : Request) (k : LookupKind) :
      conf_step s (CAccess t rq k)
        {| cf_policy := cf_policy s;
           cf_spaces := cf_spaces s;
           cf_task := cf_task s;
           cf_last := Some (t, mediate (cf_policy s) (cf_task s t) rq k) |}
  | CF_policy (s : ConfState) (pol : ConfPolicy) :
      conf_step s (CPolicy pol)
        {| cf_policy := pol;
           cf_spaces := cf_spaces s;
           cf_task := cf_task s;
           cf_last := cf_last s |}
  | CF_define (s : ConfState) (n : NsPath) :
      conf_step s (CDefine n)
        {| cf_policy := cf_policy s;
           cf_spaces := n :: cf_spaces s;
           cf_task := cf_task s;
           cf_last := cf_last s |}.

Definition unconfined_ctx : TaskCtx :=
  {| tc_current := [unconfined_of ns_root];
     tc_ns := ns_root;
     tc_onexec := None;
     tc_previous := None;
     tc_left := [] |}.

Definition conf_init (s : ConfState) : Prop :=
  cf_spaces s = [ns_root] /\ (forall t, cf_task s t = unconfined_ctx) /\
  cf_last s = None.

Definition ConfinementSystem : System :=
  {| State := ConfState;
     Action := ConfAction;
     init := conf_init;
     step := conf_step |}.

(* ------------------------------------------------------------------ *)
(* Lemmas on the operations.                                           *)

Lemma all_transitions_spec (f : ProfileId -> option Transition)
    (l : list ProfileId) (trs : list Transition) :
  all_transitions f l = Some trs ->
  (forall p, In p l -> exists tr, f p = Some tr) /\
  (forall q, In q (flat_map tr_to trs) <->
     exists p tr, In p l /\ f p = Some tr /\ In q (tr_to tr)).
Proof.
  revert trs. induction l as [|x l IH]; intros trs H; simpl in H.
  - injection H as <-. split.
    + intros p Hp. destruct Hp.
    + intros q. simpl. split; [tauto|]. intros [p [tr [Hp _]]]. exact Hp.
  - destruct (f x) as [tx|] eqn:Ex; [|discriminate].
    destruct (all_transitions f l) as [rest|]; [|discriminate].
    injection H as <-. destruct (IH rest eq_refl) as [H1 H2]. split.
    + intros p [<-|Hp]; [eauto|auto].
    + intros q. simpl. rewrite in_app_iff, H2. split.
      * intros [Hq|[p [tr [Hp Hr]]]]; [exists x, tx; auto|exists p, tr; auto].
      * intros [p [tr [[<-|Hp] [Hf Hq]]]].
        -- left. congruence.
        -- right. eauto.
Qed.

Lemma switch_of_spec (n m : NsPath) (f : ProfileId -> option Transition)
    (l : list ProfileId) :
  switch_of n f l = Some m ->
  exists p tr, In p l /\ pid_ns p = n /\ f p = Some tr /\ tr_ns tr = Some m.
Proof.
  induction l as [|x l IH]; simpl; [discriminate|]. intros H.
  assert (HT : switch_of n f l = Some m ->
    exists p tr, (x = p \/ In p l) /\ pid_ns p = n /\ f p = Some tr /\
      tr_ns tr = Some m).
  { intros E. destruct (IH E) as [p [tr [Hp Hr]]]. exists p, tr. auto. }
  destruct (ns_eqb (pid_ns x) n) eqn:E; [|auto]. apply ns_eqb_eq in E.
  destruct (f x) as [tr|] eqn:F; simpl in H; [|auto].
  destruct (tr_ns tr) as [k|] eqn:G; [|auto].
  injection H as ->. exists x, tr. auto.
Qed.

Lemma switch_of_ext (n : NsPath) (f g : ProfileId -> option Transition)
    (l : list ProfileId) :
  (forall p, In p l -> pid_ns p = n -> f p = g p) ->
  switch_of n f l = switch_of n g l.
Proof.
  induction l as [|x l IH]; simpl; intros H; [reflexivity|].
  rewrite IH by auto. destruct (ns_eqb (pid_ns x) n) eqn:E; [|reflexivity].
  apply ns_eqb_eq in E. rewrite (H x (or_introl eq_refl) E). reflexivity.
Qed.

Lemma enter_domain_spec (sp : list NsPath) (c c' : TaskCtx) (l : list ProfileId)
    (want : option NsPath) :
  enter_domain sp c l want = Some c' ->
  tc_current c' = canon l /\ tc_onexec c' = None /\ tc_previous c' = None /\
  ((tc_ns c' = tc_ns c /\ tc_left c' = tc_left c) \/
   (want = Some (tc_ns c') /\ In (tc_ns c') sp /\
    ns_child (tc_ns c) (tc_ns c') = true /\ tc_left c' = tc_ns c :: tc_left c)).
Proof.
  unfold enter_domain, switch_view. destruct want as [n|].
  - destruct (ns_eqb n (tc_ns c)).
    + intros H. injection H as <-. simpl. auto 10.
    + destruct (existsb (ns_eqb n) sp && ns_child (tc_ns c) n) eqn:E;
        [|discriminate].
      intros H. injection H as <-. simpl.
      apply andb_true_iff in E. destruct E as [E1 E2].
      apply existsb_exists in E1. destruct E1 as [m [Hm Em]].
      apply ns_eqb_eq in Em. subst m. auto 10.
  - intros H. injection H as <-. simpl. auto 10.
Qed.

(* The view changes only through a switch that the effect asks for. *)
Definition switch_wanted (pol : ConfPolicy) (c : TaskCtx) (e : Effect)
    (n : NsPath) : Prop :=
  match e with
  | EfTransition f =>
      exists p tr, In p (tc_current c) /\ pid_ns p = tc_ns c /\
        f p = Some tr /\ tr_ns tr = Some n
  | EfStack l m =>
      m = Some n /\ forall p, In p (tc_current c) -> cp_stack pol p l m = true
  | _ => False
  end.

Lemma run_effect_ns (pol : ConfPolicy) (sp : list NsPath) (c c' : TaskCtx)
    (e : Effect) :
  run_effect pol sp c e = Some c' ->
  (tc_ns c' = tc_ns c /\ tc_left c' = tc_left c) \/
  (switch_wanted pol c e (tc_ns c') /\ In (tc_ns c') sp /\
   ns_child (tc_ns c) (tc_ns c') = true /\ tc_left c' = tc_ns c :: tc_left c).
Proof.
  destruct e as [f|l n|h tok|tok|d]; simpl.
  - destruct (all_transitions f (tc_current c)); [|discriminate]. intros H.
    destruct (enter_domain_spec _ _ _ _ _ H) as [_ [_ [_ [K|[K1 K2]]]]]; [auto|].
    right. split; [|exact K2]. apply switch_of_spec. exact K1.
  - destruct (forallb (fun p => cp_stack pol p l n) (tc_current c)) eqn:E;
      [|discriminate].
    intros H. destruct (enter_domain_spec _ _ _ _ _ H) as [_ [_ [_ [K|[K1 K2]]]]];
      [auto|].
    right. split; [|exact K2]. split; [exact K1|].
    rewrite forallb_forall in E. exact E.
  - destruct (tc_previous c) as [[orig k]|].
    + destruct (Nat.eqb tok k && forallb (fun p => cp_hat pol p h) orig);
        [|discriminate]. intros H. injection H as <-. simpl. auto.
    + destruct (forallb (fun p => cp_hat pol p h) (tc_current c)); [|discriminate].
      intros H. injection H as <-. simpl. auto.
  - destruct (tc_previous c) as [[orig k]|]; [|discriminate].
    destruct (Nat.eqb tok k); [|discriminate].
    intros H. injection H as <-. simpl. auto.
  - intros H. injection H as <-. simpl. auto.
Qed.

Lemma set_ctx_same (s : ConfState) (t : nat) (c : TaskCtx) :
  cf_task (set_ctx s t c) t = c.
Proof. simpl. apply upd_same. Qed.

Lemma set_ctx_other (s : ConfState) (t x : nat) (c : TaskCtx) :
  x <> t -> cf_task (set_ctx s t c) x = cf_task s x.
Proof. intros H. simpl. apply upd_other. exact H. Qed.

(* ------------------------------------------------------------------ *)
(* The invariants.                                                     *)

(* P42: the namespaces a task has left never hold its current one. *)
Definition never_returns (s : ConfState) : Prop :=
  forall t, ~ In (tc_ns (cf_task s t)) (tc_left (cf_task s t)).

(* While a task is in a hat, its label is that hat of each profile of the
   label it will return to. *)
Definition ctx_ok (c : TaskCtx) : Prop :=
  (forall n, In n (tc_left c) -> ns_child n (tc_ns c) = true) /\
  (forall orig k, tc_previous c = Some (orig, k) ->
     exists h, tc_current c = canon (map (hat_of h) orig)).

Lemma run_effect_ok (pol : ConfPolicy) (sp : list NsPath) (c c' : TaskCtx)
    (e : Effect) :
  ctx_ok c -> run_effect pol sp c e = Some c' -> ctx_ok c'.
Proof.
  intros [H1 H2] H. split.
  - destruct (run_effect_ns _ _ _ _ _ H) as [[E1 E2]|[_ [_ [Hc E2]]]].
    + rewrite E1, E2. exact H1.
    + rewrite E2. intros n [<-|Hn]; [exact Hc|].
      specialize (H1 n Hn). apply ns_child_spec in H1.
      apply ns_child_spec in Hc. destruct H1 as [B1 N1], Hc as [B2 N2].
      apply ns_child_spec. split; [eapply ns_below_trans; eauto|].
      intros E. apply N1. apply ns_below_antisym; [exact B1|]. rewrite E. exact B2.
  - destruct e as [f|l n|h tok|tok|d]; simpl in H.
    + destruct (all_transitions f (tc_current c)); [|discriminate].
      destruct (enter_domain_spec _ _ _ _ _ H) as [_ [_ [E _]]].
      intros orig k K. congruence.
    + destruct (forallb (fun p => cp_stack pol p l n) (tc_current c));
        [|discriminate].
      destruct (enter_domain_spec _ _ _ _ _ H) as [_ [_ [E _]]].
      intros orig k K. congruence.
    + destruct (tc_previous c) as [[orig k]|].
      * destruct (Nat.eqb tok k && forallb (fun p => cp_hat pol p h) orig);
          [|discriminate].
        injection H as <-. intros o j K. simpl in K. injection K as <- <-.
        exists h. reflexivity.
      * destruct (forallb (fun p => cp_hat pol p h) (tc_current c));
          [|discriminate].
        injection H as <-. intros o j K. simpl in K. injection K as <- <-.
        exists h. reflexivity.
    + destruct (tc_previous c) as [[orig k]|]; [|discriminate].
      destruct (Nat.eqb tok k); [|discriminate].
      injection H as <-. intros o j K. discriminate.
    + injection H as <-. exact H2.
Qed.

Lemma ctx_ok_holds :
  Invariant ConfinementSystem (fun s => forall t, ctx_ok (cf_task s t)).
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [H _]] t. rewrite H. split.
    + intros n Hn. destruct Hn.
    + intros orig k K. discriminate.
  - intros s a s' HI Hst t. simpl in Hst. destruct Hst; simpl; auto.
    unfold upd. destruct (Nat.eqb t (cu_subject u)); [|auto].
    eapply run_effect_ok; [|eassumption]. apply HI.
Qed.

Theorem never_returns_holds : Invariant ConfinementSystem never_returns.
Proof.
  intros s Hs t Hin. destruct (ctx_ok_holds s Hs t) as [H _].
  specialize (H _ Hin). apply ns_child_spec in H. destruct H as [_ H].
  apply H. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* The laws of the steps.                                              *)

(* P38: the decision is the one that any context with the same current label
   would get, whatever its on-exec label, previous label and token. *)
Theorem only_current_label_mediates (s s' : ConfState) (t : nat) (rq : Request)
    (k : LookupKind) (c : TaskCtx) :
  Reachable ConfinementSystem s ->
  conf_step s (CAccess t rq k) s' ->
  tc_current c = tc_current (cf_task s t) ->
  cf_last s' = Some (t, mediate (cf_policy s) c rq k).
Proof.
  intros _ Hst Hc. inversion Hst; subst. simpl. unfold mediate. rewrite Hc.
  reflexivity.
Qed.

(* Policy lets profile p go out of the label by this operation. *)
Definition leave_allowed (pol : ConfPolicy) (c : TaskCtx) (op : TaskOp)
    (p : ProfileId) : Prop :=
  match effect_of pol c op with
  | EfTransition f => exists tr, f p = Some tr /\ ~ In p (tr_to tr)
  | EfStack _ _ => False
  | EfDelay _ => False
  | EfHat h token =>
      match tc_previous c with
      | None => cp_hat pol p h = true
      | Some (orig, k) => token = k /\
          exists g q, In q orig /\ p = hat_of g q /\ cp_hat pol q h = true
      end
  | EfReturn token =>
      exists orig k g q, tc_previous c = Some (orig, k) /\ token = k /\
        In q orig /\ p = hat_of g q
  end.

(* P39: a stacking request, now or on exec, keeps every profile of the label.
   A profile goes only by a transition that policy allows it, or, for a hat,
   by the return to the profile it is the hat of. *)
Theorem no_unstacking (s s' : ConfState) (u : CredUpdate) (op : TaskOp) :
  Reachable ConfinementSystem s ->
  conf_step s (CTask u op) s' ->
  (forall l n, effect_of (cf_policy s) (cf_task s (cu_subject u)) op = EfStack l n ->
     incl (tc_current (cf_task s (cu_subject u)))
          (tc_current (cf_task s' (cu_subject u)))) /\
  (forall p, In p (tc_current (cf_task s (cu_subject u))) ->
     ~ In p (tc_current (cf_task s' (cu_subject u))) ->
     leave_allowed (cf_policy s) (cf_task s (cu_subject u)) op p).
Proof.
  intros Hr Hst. pose proof (ctx_ok_holds s Hr (cu_subject u)) as [_ HO].
  cbv beta in HO.
  inversion Hst as [s0 u0 op0 c Hi Hop| s0 u0 op0 Hi Hop | | |]; subst.
  - rewrite set_ctx_same. unfold op_result in Hop. unfold leave_allowed.
    set (x := cf_task s (cu_subject u)) in *.
    destruct (effect_of (cf_policy s) x op) as [f|l n|h tok|tok|d]; simpl in Hop.
    + split; [discriminate|]. intros p Hp Hn.
      destruct (all_transitions f (tc_current x)) as [trs|] eqn:E; [|discriminate].
      destruct (all_transitions_spec _ _ _ E) as [H1 H2].
      destruct (enter_domain_spec _ _ _ _ _ Hop) as [Ec _].
      destruct (H1 p Hp) as [tr Htr]. exists tr. split; [exact Htr|].
      intros Hin. apply Hn. rewrite Ec, canon_in, H2. eauto.
    + destruct (forallb (fun p => cp_stack (cf_policy s) p l n) (tc_current x));
        [|discriminate].
      destruct (enter_domain_spec _ _ _ _ _ Hop) as [Ec _].
      assert (HK : incl (tc_current x) (tc_current c)).
      { intros p Hp. rewrite Ec, canon_in. apply in_or_app. left. exact Hp. }
      split; [auto|]. intros p Hp Hn. exact (Hn (HK p Hp)).
    + split; [discriminate|]. intros p Hp Hn.
      destruct (tc_previous x) as [[orig k]|].
      * destruct (Nat.eqb tok k && forallb (fun p => cp_hat (cf_policy s) p h) orig)
          eqn:E; [|discriminate].
        apply andb_true_iff in E. destruct E as [E1 E2].
        apply Nat.eqb_eq in E1. split; [exact E1|].
        destruct (HO orig k eq_refl) as [g Eg]. rewrite Eg, canon_in in Hp.
        apply in_map_iff in Hp. destruct Hp as [q [<- Hq]].
        rewrite forallb_forall in E2. exists g, q.
        split; [exact Hq|]. split; [reflexivity|exact (E2 q Hq)].
      * destruct (forallb (fun p => cp_hat (cf_policy s) p h) (tc_current x)) eqn:E;
          [|discriminate].
        rewrite forallb_forall in E. auto.
    + split; [discriminate|]. intros p Hp Hn.
      destruct (tc_previous x) as [[orig k]|]; [|discriminate].
      destruct (Nat.eqb_spec tok k) as [Ek|_]; [|discriminate].
      destruct (HO orig k eq_refl) as [g Eg]. rewrite Eg, canon_in in Hp.
      apply in_map_iff in Hp. destruct Hp as [q [<- Hq]].
      exists orig, k, g, q. auto.
    + split; [discriminate|]. intros p Hp Hn. injection Hop as <-.
      exact (Hn Hp).
  - split; [intros l n _; apply incl_refl|]. intros p Hp Hn. contradiction.
Qed.

(* P40. *)
Theorem switch_is_voluntary (s s' : ConfState) (a : ConfAction) (t : nat) :
  Reachable ConfinementSystem s ->
  conf_step s a s' ->
  tc_ns (cf_task s' t) <> tc_ns (cf_task s t) ->
  exists u op, a = CTask u op /\ cu_subject u = t /\ cu_actor u = t.
Proof.
  intros _ Hst Hd. destruct Hst as [s u op c Hi Hop| | | |]; simpl in Hd;
    try contradiction.
  exists u, op. unfold upd in Hd.
  destruct (Nat.eqb_spec t (cu_subject u)) as [->|_]; [|contradiction].
  split; [reflexivity|]. split; [reflexivity|exact Hi].
Qed.

(* The step behind a change of the current namespace of a task. *)
Lemma switch_step (s s' : ConfState) (a : ConfAction) (t : nat) :
  conf_step s a s' ->
  tc_ns (cf_task s' t) <> tc_ns (cf_task s t) ->
  exists u op, a = CTask u op /\ cu_subject u = t /\
    switch_wanted (cf_policy s) (cf_task s t)
      (effect_of (cf_policy s) (cf_task s t) op) (tc_ns (cf_task s' t)) /\
    In (tc_ns (cf_task s' t)) (cf_spaces s).
Proof.
  intros Hst Hd. destruct Hst as [s u op c Hi Hop| | | |];
    try (simpl in Hd; contradiction).
  destruct (Nat.eq_dec t (cu_subject u)) as [->|Hne].
  - rewrite set_ctx_same in *. exists u, op.
    destruct (run_effect_ns _ _ _ _ _ Hop) as [[E _]|[H1 [H2 _]]]; [contradiction|].
    auto.
  - rewrite set_ctx_other in Hd by exact Hne. contradiction.
Qed.

(* P41: the permission is that of the profiles of the label: the transition
   of one that is in the current namespace, or the leave of all of them to
   stack with that switch. *)
Theorem switch_conditions (s s' : ConfState) (a : ConfAction) (t : nat) :
  Reachable ConfinementSystem s ->
  conf_step s a s' ->
  tc_ns (cf_task s' t) <> tc_ns (cf_task s t) ->
  In (tc_ns (cf_task s' t)) (cf_spaces s) /\
  exists u op, a = CTask u op /\ cu_subject u = t /\
    switch_wanted (cf_policy s) (cf_task s t)
      (effect_of (cf_policy s) (cf_task s t) op) (tc_ns (cf_task s' t)).
Proof.
  intros _ Hst Hd. destruct (switch_step s s' a t Hst Hd) as
    [u [op [H1 [H2 [H3 H4]]]]].
  split; [exact H4|]. eauto.
Qed.

(* P43. *)
Theorem hat_return_needs_token (s s' : ConfState) (u : CredUpdate) (op : TaskOp)
    (token k : nat) (orig : list ProfileId) :
  Reachable ConfinementSystem s ->
  conf_step s (CTask u op) s' ->
  op = OpHatReturn token \/ (exists h, op = OpHat h token) ->
  tc_previous (cf_task s (cu_subject u)) = Some (orig, k) ->
  (tc_current (cf_task s' (cu_subject u)) <> tc_current (cf_task s (cu_subject u)) ->
   token = k) /\
  (op = OpHatReturn token -> token = k ->
   tc_current (cf_task s' (cu_subject u)) = orig).
Proof.
  intros _ Hst Hop Hp.
  inversion Hst as [s0 u0 op0 c Hi Hr| s0 u0 op0 Hi Hr | | |]; subst.
  - rewrite set_ctx_same. unfold op_result in Hr.
    destruct Hop as [->|[h ->]]; simpl in Hr; rewrite Hp in Hr.
    + destruct (Nat.eqb_spec token k); [|discriminate].
      injection Hr as <-. split; auto.
    + destruct (Nat.eqb_spec token k); [|discriminate].
      split; [auto|discriminate].
  - split; [intros H; contradiction|]. intros -> ->.
    unfold op_result in Hr. simpl in Hr. rewrite Hp, Nat.eqb_refl in Hr.
    discriminate.
Qed.

(* P44: exec, profile change, and profile change on exec. *)
Theorem independent_transitions (s : ConfState) (t : nat) (op : TaskOp)
    (f : ProfileId -> option Transition) (c : TaskCtx) :
  Reachable ConfinementSystem s ->
  effect_of (cf_policy s) (cf_task s t) op = EfTransition f ->
  op_result s t op = Some c ->
  (forall p, In p (tc_current (cf_task s t)) -> exists tr, f p = Some tr) /\
  (forall q, In q (tc_current c) <->
     exists p tr, In p (tc_current (cf_task s t)) /\ f p = Some tr /\
       In q (tr_to tr)).
Proof.
  intros _ He Hop. unfold op_result in Hop. rewrite He in Hop. simpl in Hop.
  destruct (all_transitions f (tc_current (cf_task s t))) as [trs|] eqn:E;
    [|discriminate].
  destruct (all_transitions_spec _ _ _ E) as [H1 H2]. split; [exact H1|].
  intros q. destruct (enter_domain_spec _ _ _ _ _ Hop) as [-> _].
  rewrite canon_in. apply H2.
Qed.

(* P45: a stacking request that names the namespace, or the transition of a
   profile that is itself in the current namespace. What the transitions of
   the other profiles of the stack say of namespaces makes no difference. *)
Theorem current_namespace_of_stack (s s' : ConfState) (a : ConfAction) (t : nat) :
  Reachable ConfinementSystem s ->
  conf_step s a s' ->
  (tc_ns (cf_task s' t) <> tc_ns (cf_task s t) ->
   exists u op, a = CTask u op /\ cu_subject u = t /\
     ((exists l, effect_of (cf_policy s) (cf_task s t) op =
                 EfStack l (Some (tc_ns (cf_task s' t)))) \/
      (exists f p tr, effect_of (cf_policy s) (cf_task s t) op = EfTransition f /\
         In p (tc_current (cf_task s t)) /\
         pid_ns p = tc_ns (cf_task s t) /\ f p = Some tr /\
         tr_ns tr = Some (tc_ns (cf_task s' t))))) /\
  (forall f g, (forall p, In p (tc_current (cf_task s t)) ->
                  pid_ns p = tc_ns (cf_task s t) -> f p = g p) ->
     switch_of (tc_ns (cf_task s t)) f (tc_current (cf_task s t)) =
     switch_of (tc_ns (cf_task s t)) g (tc_current (cf_task s t))).
Proof.
  intros _ Hst. split; [|intros f g; apply switch_of_ext].
  intros Hd. destruct (switch_step s s' a t Hst Hd) as [u [op [H1 [H2 [H3 _]]]]].
  exists u, op. split; [exact H1|]. split; [exact H2|].
  destruct (effect_of (cf_policy s) (cf_task s t) op) as [f|l n|h tok|tok|d];
    simpl in H3; try contradiction.
  - right. destruct H3 as [p [tr H3]]. exists f, p, tr. tauto.
  - left. destruct H3 as [-> _]. eauto.
Qed.

(* The operations that are domain transitions. A change to a hat is not one:
   it stores the previous label and the token. *)
Definition domain_transition (op : TaskOp) : Prop :=
  match op with
  | OpExec _ => True
  | OpChange _ => True
  | OpStack _ _ => True
  | _ => False
  end.

(* P46. *)
Theorem transition_clears_context (s s' : ConfState) (u : CredUpdate)
    (op : TaskOp) :
  Reachable ConfinementSystem s ->
  domain_transition op ->
  op_result s (cu_subject u) op <> None ->
  conf_step s (CTask u op) s' ->
  tc_onexec (cf_task s' (cu_subject u)) = None /\
  tc_previous (cf_task s' (cu_subject u)) = None.
Proof.
  intros _ Hop Hn Hst.
  inversion Hst as [s0 u0 op0 c Hi Hr| s0 u0 op0 Hi Hr | | |]; subst;
    [|contradiction].
  rewrite set_ctx_same. unfold op_result in Hr.
  assert (HE : (exists f, effect_of (cf_policy s) (cf_task s (cu_subject u)) op =
                 EfTransition f) \/
               (exists l n, effect_of (cf_policy s) (cf_task s (cu_subject u)) op =
                 EfStack l n)).
  { destruct op; simpl in *; try contradiction; eauto.
    destruct (tc_onexec (cf_task s (cu_subject u))) as [[|]|]; eauto. }
  destruct HE as [[f E]|[l [n E]]]; rewrite E in Hr; simpl in Hr.
  - destruct (all_transitions f (tc_current (cf_task s (cu_subject u))));
      [|discriminate].
    destruct (enter_domain_spec _ _ _ _ _ Hr) as [_ [H1 [H2 _]]]. auto.
  - destruct (forallb (fun p => cp_stack (cf_policy s) p l n)
      (tc_current (cf_task s (cu_subject u)))); [|discriminate].
    destruct (enter_domain_spec _ _ _ _ _ Hr) as [_ [H1 [H2 _]]]. auto.
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

Definition sample_policy : ConfPolicy :=
  {| cp_exec := fun p _ => Some {| tr_to := [p]; tr_ns := None |};
     cp_change := fun _ l => Some {| tr_to := l; tr_ns := None |};
     cp_change_onexec := fun _ l => Some {| tr_to := l; tr_ns := None |};
     cp_hat := fun _ _ => true;
     cp_stack := fun _ _ _ => true;
     cp_body := fun _ => sample_profile MEnforce |}.

Definition sample_conf (c : TaskCtx) : ConfState :=
  {| cf_policy := sample_policy;
     cf_spaces := [ns_root];
     cf_task := fun _ => c;
     cf_last := None |}.

Theorem never_returns_excludes : Excludes never_returns.
Proof.
  exists (sample_conf {| tc_current := [];
                         tc_ns := ns_root;
                         tc_onexec := None;
                         tc_previous := None;
                         tc_left := [ns_root] |}).
  intros H. apply (H 0). left. reflexivity.
Qed.

Theorem I4_moves :
  Moves ConfinementSystem (fun a => exists u op, a = CTask u op).
Proof.
  eexists (sample_conf unconfined_ctx),
    (CTask {| cu_actor := 0; cu_subject := 0 |} (OpHat "worker"%string 7)), _.
  split; [apply R_init; repeat split|]. split; [eauto|].
  eapply CF_done; [reflexivity|]. reflexivity.
Qed.
