(* C8, the object labelling and delegation: the labels of objects and of open
   handles, and the passing of access along with a handle. *)
From Stdlib Require Import String List Arith Bool Lia.
From AppArmor Require Import Cleanroom DataModel.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Policy, objects and subjects.                                       *)

(* For one profile: its plain access path rule for a path; its rule for a
   path and an explicit label; whether it allows an object opened at a path
   to be passed; whether it agrees to an explicit label on that path. *)
Record DelPolicy : Type := {
  dp_path : ProfileId -> string -> bool;
  dp_label : ProfileId -> list ProfileId -> string -> bool;
  dp_pass : ProfileId -> string -> bool;
  dp_set_label : ProfileId -> list ProfileId -> string -> bool }.

Record DObject : Type := {
  do_path : string;
  do_implicit : list ProfileId;
  do_explicit : option (list ProfileId) }.

(* The label of a task, and its current namespace. *)
Record Subject : Type := {
  sj_label : list ProfileId;
  sj_ns : NsPath }.

(* The decision to open a new instance of an object. *)
Definition open_allowed (pol : DelPolicy) (sj : Subject) (ob : DObject) : bool :=
  match do_explicit ob with
  | None => forallb (fun p => dp_path pol p (do_path ob)) (sj_label sj)
  | Some l => forallb (fun p => dp_label pol p l (do_path ob)) (sj_label sj)
  end.

(* The profiles of a stack that are in its current namespace agree. *)
Definition agree_on_label (pol : DelPolicy) (sj : Subject) (ob : DObject)
    (l : list ProfileId) : bool :=
  forallb (fun p => dp_set_label pol p l (do_path ob))
    (filter (fun p => ns_eqb (pid_ns p) (sj_ns sj)) (sj_label sj)).

Definition pass_allowed (pol : DelPolicy) (sj : Subject) (ob : DObject) : bool :=
  forallb (fun p => dp_pass pol p (do_path ob)) (sj_label sj).

(* The labelling of the object covers the subject: its explicit label is one
   that every profile of the subject has a rule for, or its implicit label
   holds them all. *)
Definition labelling_allows (pol : DelPolicy) (sj : Subject) (ob : DObject)
    : bool :=
  match do_explicit ob with
  | Some l => forallb (fun p => dp_label pol p l (do_path ob)) (sj_label sj)
  | None => forallb (fun p => mem_pid p (do_implicit ob)) (sj_label sj)
  end.

(* ------------------------------------------------------------------ *)
(* Handles.                                                            *)

Inductive HowHeld : Type :=
  | HOpened
  | HDelegated
  | HRedelegated
  | HRevalidated.

(* hd_object is None for a handle replaced by the null device. hd_label is
   the label of the open file: the profiles it was validated for or passed
   to. *)
Record Handle : Type := {
  hd_task : nat;
  hd_id : nat;
  hd_object : option nat;
  hd_how : HowHeld;
  hd_label : list ProfileId }.

(* How a receiver holds an object passed to it. The opener delegates if its
   profiles allow the object to be passed; one that received it by delegation
   passes it on if the labelling of the object allows the receiver too.
   Otherwise the receiver must itself be allowed the object. None: the handle
   is not allowed. *)
Definition receive (pol : DelPolicy) (giver receiver : Subject) (ob : DObject)
    (how : HowHeld) : option HowHeld :=
  match how with
  | HOpened =>
      if pass_allowed pol giver ob then Some HDelegated
      else if open_allowed pol receiver ob then Some HRevalidated else None
  | HRevalidated =>
      if open_allowed pol receiver ob then Some HRevalidated else None
  | _ =>
      if pass_allowed pol giver ob && labelling_allows pol receiver ob
      then Some HRedelegated
      else if open_allowed pol receiver ob then Some HRevalidated else None
  end.

(* ------------------------------------------------------------------ *)
(* The environment.                                                    *)

Inductive KernelStruct : Type :=
  | KInode
  | KOpenFile
  | KOther (n : nat).

(* The security field that the framework gives a kernel structure. *)
Record SecField : Type := {
  sf_struct : KernelStruct;
  sf_present : bool }.

(* A7: inodes and open files have a security field. *)
Definition I7 (f : SecField) : Prop :=
  sf_struct f = KInode \/ sf_struct f = KOpenFile -> sf_present f = true.

Theorem I7_assumes : Assumes I7.
Proof.
  split.
  - exists {| sf_struct := KInode; sf_present := true |}. intros _. reflexivity.
  - exists {| sf_struct := KInode; sf_present := false |}. intros H.
    specialize (H (or_introl eq_refl)). discriminate.
Qed.

(* A label is kept in the field, when there is one. *)
Definition stored (f : SecField) (l : list ProfileId) : list ProfileId :=
  if sf_present f then l else [].

(* ------------------------------------------------------------------ *)
(* Objects and handles, as a state machine.                            *)

(* A record of a delegation: who passed what to whom, and the policy, the
   subjects and the object at that time. pa_again: the giver had received
   the object by delegation itself. *)
Record Pass : Type := {
  pa_from : nat;
  pa_to : nat;
  pa_object : nat;
  pa_again : bool;
  pa_policy : DelPolicy;
  pa_giver : Subject;
  pa_receiver : Subject;
  pa_target : DObject }.

(* ds_opens is the history of the opens that were granted, ds_passes that of
   the delegations. *)
Record DelState : Type := {
  ds_policy : DelPolicy;
  ds_subject : nat -> Subject;
  ds_objects : nat -> option DObject;
  ds_handles : list Handle;
  ds_next : nat;
  ds_opens : list (nat * nat);
  ds_passes : list Pass }.

Inductive DelAction : Type :=
  | DPolicy (pol : DelPolicy)
  | DAppear (o : nat) (path : string) (f : SecField)
  | DOpen (t o : nat) (f : SecField)
  | DSetLabel (t o : nat) (l : list ProfileId)
  | DPass (t id u : nat)
  | DExec (t : nat) (sj : Subject)
  | DClose (t id : nat)
  | DRename (o : nat) (path : string).

Definition set_object (s : DelState) (o : nat) (ob : DObject) : DelState :=
  {| ds_policy := ds_policy s;
     ds_subject := ds_subject s;
     ds_objects := upd (ds_objects s) o (Some ob);
     ds_handles := ds_handles s;
     ds_next := ds_next s;
     ds_opens := ds_opens s;
     ds_passes := ds_passes s |}.

Definition set_handles (s : DelState) (sub : nat -> Subject) (hs : list Handle)
    : DelState :=
  {| ds_policy := ds_policy s;
     ds_subject := sub;
     ds_objects := ds_objects s;
     ds_handles := hs;
     ds_next := ds_next s;
     ds_opens := ds_opens s;
     ds_passes := ds_passes s |}.

(* A granted access extends the implicit label of the object. *)
Definition do_open (s : DelState) (t o : nat) (ob : DObject) (f : SecField)
    : DelState :=
  if open_allowed (ds_policy s) (ds_subject s t) ob
  then {| ds_policy := ds_policy s;
          ds_subject := ds_subject s;
          ds_objects := upd (ds_objects s) o
            (Some {| do_path := do_path ob;
                     do_implicit :=
                       canon (do_implicit ob ++ sj_label (ds_subject s t));
                     do_explicit := do_explicit ob |});
          ds_handles :=
            {| hd_task := t;
               hd_id := ds_next s;
               hd_object := Some o;
               hd_how := HOpened;
               hd_label := stored f (sj_label (ds_subject s t)) |}
              :: ds_handles s;
          ds_next := S (ds_next s);
          ds_opens := (t, o) :: ds_opens s;
          ds_passes := ds_passes s |}
  else s.

Definition pass_records (s : DelState) (t u o : nat) (ob : DObject)
    (r : option HowHeld) : list Pass :=
  let rec_of again :=
    [{| pa_from := t;
        pa_to := u;
        pa_object := o;
        pa_again := again;
        pa_policy := ds_policy s;
        pa_giver := ds_subject s t;
        pa_receiver := ds_subject s u;
        pa_target := ob |}] in
  match r with
  | Some HDelegated => rec_of false
  | Some HRedelegated => rec_of true
  | _ => []
  end.

Definition give_handle (s : DelState) (u : nat) (obj : option nat)
    (how : HowHeld) (l : list ProfileId) (ps : list Pass) : DelState :=
  {| ds_policy := ds_policy s;
     ds_subject := ds_subject s;
     ds_objects := ds_objects s;
     ds_handles :=
       {| hd_task := u;
          hd_id := ds_next s;
          hd_object := obj;
          hd_how := how;
          hd_label := l |} :: ds_handles s;
     ds_next := S (ds_next s);
     ds_opens := ds_opens s;
     ds_passes := ps ++ ds_passes s |}.

(* The handle that the receiver gets: the object, with the label of the open
   file extended to it, or the null device. *)
Definition do_pass (s : DelState) (h : Handle) (u : nat) : DelState :=
  match hd_object h with
  | None => give_handle s u None HRevalidated [] []
  | Some o =>
      match ds_objects s o with
      | None => give_handle s u None HRevalidated [] []
      | Some ob =>
          let r := receive (ds_policy s) (ds_subject s (hd_task h))
                     (ds_subject s u) ob (hd_how h) in
          match r with
          | Some how =>
              give_handle s u (Some o) how
                (canon (hd_label h ++ sj_label (ds_subject s u)))
                (pass_records s (hd_task h) u o ob r)
          | None => give_handle s u None HRevalidated [] []
          end
      end
  end.

(* A handle is allowed to the new label of a task: the object can be opened,
   or the open file is already labelled for all its profiles. *)
Definition keeps_handle (pol : DelPolicy) (objs : nat -> option DObject)
    (sj : Subject) (h : Handle) : bool :=
  match hd_object h with
  | None => true
  | Some o =>
      match objs o with
      | None => false
      | Some ob =>
          open_allowed pol sj ob ||
          forallb (fun p => mem_pid p (hd_label h)) (sj_label sj)
      end
  end.

Definition recheck (pol : DelPolicy) (objs : nat -> option DObject) (t : nat)
    (sj : Subject) (h : Handle) : Handle :=
  if Nat.eqb (hd_task h) t
  then if keeps_handle pol objs sj h then h
       else {| hd_task := hd_task h;
               hd_id := hd_id h;
               hd_object := None;
               hd_how := hd_how h;
               hd_label := [] |}
  else h.

Definition other_handle (t id : nat) (h : Handle) : bool :=
  negb (Nat.eqb (hd_task h) t && Nat.eqb (hd_id h) id).

Inductive del_step : DelState -> DelAction -> DelState -> Prop :=
  | DS_policy (s : DelState) (pol : DelPolicy) :
      del_step s (DPolicy pol)
        {| ds_policy := pol;
           ds_subject := ds_subject s;
           ds_objects := ds_objects s;
           ds_handles := ds_handles s;
           ds_next := ds_next s;
           ds_opens := ds_opens s;
           ds_passes := ds_passes s |}
  | DS_appear (s : DelState) (o : nat) (path : string) (f : SecField) :
      I7 f ->
      sf_struct f = KInode ->
      ds_objects s o = None ->
      del_step s (DAppear o path f)
        (set_object s o
           {| do_path := path; do_implicit := []; do_explicit := None |})
  | DS_open (s : DelState) (t o : nat) (ob : DObject) (f : SecField) :
      I7 f ->
      sf_struct f = KOpenFile ->
      ds_objects s o = Some ob ->
      del_step s (DOpen t o f) (do_open s t o ob f)
  | DS_set_label (s : DelState) (t o : nat) (l : list ProfileId) (ob : DObject) :
      ds_objects s o = Some ob ->
      del_step s (DSetLabel t o l)
        (if agree_on_label (ds_policy s) (ds_subject s t) ob l
         then set_object s o
                {| do_path := do_path ob;
                   do_implicit := do_implicit ob;
                   do_explicit := Some l |}
         else s)
  | DS_pass (s : DelState) (t id u : nat) (h : Handle) :
      In h (ds_handles s) ->
      hd_task h = t ->
      hd_id h = id ->
      del_step s (DPass t id u) (do_pass s h u)
  | DS_exec (s : DelState) (t : nat) (sj : Subject) :
      del_step s (DExec t sj)
        (set_handles s (upd (ds_subject s) t sj)
           (map (recheck (ds_policy s) (ds_objects s) t sj) (ds_handles s)))
  | DS_close (s : DelState) (t id : nat) :
      del_step s (DClose t id)
        (set_handles s (ds_subject s)
           (filter (other_handle t id) (ds_handles s)))
  | DS_rename (s : DelState) (o : nat) (path : string) (ob : DObject) :
      ds_objects s o = Some ob ->
      del_step s (DRename o path)
        (set_object s o
           {| do_path := path; do_implicit := []; do_explicit := do_explicit ob |}).

Definition del_init (s : DelState) : Prop :=
  (forall o, ds_objects s o = None) /\ ds_handles s = [] /\ ds_opens s = [] /\
  ds_passes s = [].

Definition DelegationSystem : System :=
  {| State := DelState;
     Action := DelAction;
     init := del_init;
     step := del_step |}.

(* ------------------------------------------------------------------ *)
(* What a task can do in a state.                                      *)

(* Access through a handle that it holds. *)
Definition has_access (s : DelState) (t o : nat) : Prop :=
  exists h, In h (ds_handles s) /\ hd_task h = t /\ hd_object h = Some o.

(* Whether an open of the object would be granted. *)
Definition can_open (s : DelState) (t o : nat) : bool :=
  match ds_objects s o with
  | Some ob => open_allowed (ds_policy s) (ds_subject s t) ob
  | None => false
  end.

(* ------------------------------------------------------------------ *)
(* The invariants.                                                     *)

(* P51: every delegation is allowed by all the profiles of the giver, of an
   object that the giver opened itself, or, when it passes on what it was
   delegated, that some task opened. *)
Definition delegation_needs_open (s : DelState) : Prop :=
  forall a, In a (ds_passes s) ->
    (forall p, In p (sj_label (pa_giver a)) ->
       dp_pass (pa_policy a) p (do_path (pa_target a)) = true) /\
    (pa_again a = false -> In (pa_from a, pa_object a) (ds_opens s)) /\
    (exists t, In (t, pa_object a) (ds_opens s)).

(* P53. *)
Definition redelegation_bounded (s : DelState) : Prop :=
  forall a, In a (ds_passes s) -> pa_again a = true ->
    forall p, In p (sj_label (pa_receiver a)) ->
      match do_explicit (pa_target a) with
      | Some l => dp_label (pa_policy a) p l (do_path (pa_target a)) = true
      | None => In p (do_implicit (pa_target a))
      end.

(* How a handle is held says where its object was opened. *)
Definition handle_ok (opens : list (nat * nat)) (h : Handle) : Prop :=
  forall o, hd_object h = Some o ->
    (hd_how h = HOpened -> In (hd_task h, o) opens) /\
    exists t, In (t, o) opens.

Definition del_inv (s : DelState) : Prop :=
  (forall h, In h (ds_handles s) -> handle_ok (ds_opens s) h) /\
  delegation_needs_open s /\ redelegation_bounded s.

Lemma receive_spec (pol : DelPolicy) (giver receiver : Subject) (ob : DObject)
    (how r : HowHeld) :
  receive pol giver receiver ob how = Some r ->
  match r with
  | HOpened => False
  | HDelegated => how = HOpened /\ pass_allowed pol giver ob = true
  | HRedelegated => (how = HDelegated \/ how = HRedelegated) /\
      pass_allowed pol giver ob = true /\ labelling_allows pol receiver ob = true
  | HRevalidated => open_allowed pol receiver ob = true
  end.
Proof.
  unfold receive. intros H.
  destruct how, (pass_allowed pol giver ob), (labelling_allows pol receiver ob),
    (open_allowed pol receiver ob); simpl in H; try discriminate;
    injection H as <-; auto.
Qed.

Lemma labelling_allows_spec (pol : DelPolicy) (sj : Subject) (ob : DObject) :
  labelling_allows pol sj ob = true ->
  forall p, In p (sj_label sj) ->
    match do_explicit ob with
    | Some l => dp_label pol p l (do_path ob) = true
    | None => In p (do_implicit ob)
    end.
Proof.
  unfold labelling_allows. intros H p Hp.
  destruct (do_explicit ob); rewrite forallb_forall in H; specialize (H p Hp);
    [exact H|]. apply mem_pid_in. exact H.
Qed.

Lemma recheck_object (pol : DelPolicy) (objs : nat -> option DObject) (t : nat)
    (sj : Subject) (h : Handle) (o : nat) :
  hd_object (recheck pol objs t sj h) = Some o ->
  recheck pol objs t sj h = h.
Proof.
  unfold recheck. destruct (Nat.eqb (hd_task h) t); [|reflexivity].
  destruct (keeps_handle pol objs sj h); [reflexivity|]. discriminate.
Qed.

Lemma give_null_inv (s : DelState) (u : nat) :
  del_inv s -> del_inv (give_handle s u None HRevalidated [] []).
Proof.
  intros [H1 [H2 H3]]. split; [|split; assumption].
  intros h Hh. simpl in Hh. destruct Hh as [<-|Hh]; [|exact (H1 h Hh)].
  intros o Ho. discriminate.
Qed.

Lemma pass_inv (s : DelState) (h : Handle) (u : nat) :
  del_inv s -> In h (ds_handles s) -> del_inv (do_pass s h u).
Proof.
  intros HI Hh. unfold do_pass.
  destruct (hd_object h) as [o|] eqn:Eo; [|apply give_null_inv; exact HI].
  destruct (ds_objects s o) as [ob|] eqn:Eb; [|apply give_null_inv; exact HI].
  destruct (receive (ds_policy s) (ds_subject s (hd_task h)) (ds_subject s u) ob
    (hd_how h)) as [how|] eqn:Er; [|apply give_null_inv; exact HI].
  cbv zeta. pose proof (receive_spec _ _ _ _ _ _ Er) as HR.
  destruct HI as [H1 [H2 H3]]. destruct (H1 h Hh o Eo) as [Hop Hany].
  split; [|split].
  - intros x Hx. simpl in Hx. destruct Hx as [<-|Hx]; [|exact (H1 x Hx)].
    intros o' Ho'. simpl in Ho'. injection Ho' as <-. simpl.
    split; [|exact Hany]. intros ->. destruct HR.
  - intros a Ha. simpl in Ha. apply in_app_or in Ha.
    destruct Ha as [Ha|Ha]; [|exact (H2 a Ha)].
    destruct how; simpl in Ha; try contradiction;
      destruct Ha as [<-|[]]; simpl.
    + destruct HR as [HR Hp]. unfold pass_allowed in Hp.
      rewrite forallb_forall in Hp. auto.
    + destruct HR as [_ [Hp _]]. unfold pass_allowed in Hp.
      rewrite forallb_forall in Hp. split; [exact Hp|].
      split; [discriminate|exact Hany].
  - intros a Ha Hag. simpl in Ha. apply in_app_or in Ha.
    destruct Ha as [Ha|Ha]; [|exact (H3 a Ha Hag)].
    destruct how; simpl in Ha; try contradiction;
      destruct Ha as [<-|[]]; simpl in Hag; [discriminate|]. simpl.
    apply labelling_allows_spec. tauto.
Qed.

Lemma del_inv_holds : Invariant DelegationSystem del_inv.
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [E1 [_ E2]]]. split; [|split].
    + intros h Hh. rewrite E1 in Hh. destruct Hh.
    + intros a Ha. rewrite E2 in Ha. destruct Ha.
    + intros a Ha. rewrite E2 in Ha. destruct Ha.
  - intros s a s' HI Hst. simpl in Hst. destruct Hst; try exact HI.
    + unfold do_open.
      destruct (open_allowed (ds_policy s) (ds_subject s t) ob); [|exact HI].
      destruct HI as [H1' [H2' H3']]. split; [|split].
      * intros h Hh. simpl in Hh. destruct Hh as [<-|Hh].
        -- intros x Hx. simpl in Hx. injection Hx as <-. simpl.
           split; [auto|eauto].
        -- intros x Hx. destruct (H1' h Hh x Hx) as [K1 [t' K2]]. simpl.
           split; [auto|eauto].
      * intros b Hb. simpl in Hb. destruct (H2' b Hb) as [K1 [K2 [t' K3]]]. simpl.
        split; [exact K1|]. split; [auto|eauto].
      * intros b Hb. exact (H3' b Hb).
    + destruct (agree_on_label (ds_policy s) (ds_subject s t) ob l); exact HI.
    + apply pass_inv; assumption.
    + destruct HI as [H1 [H2 H3]]. split; [|split; assumption].
      intros h Hh. simpl in Hh. apply in_map_iff in Hh.
      destruct Hh as [h0 [E Hh0]]. intros o Ho. rewrite <- E in Ho.
      rewrite (recheck_object _ _ _ _ _ _ Ho) in E. subst h0.
      apply (H1 h Hh0). rewrite (recheck_object _ _ _ _ _ _ Ho) in Ho. exact Ho.
    + destruct HI as [H1 [H2 H3]]. split; [|split; assumption].
      intros h Hh. simpl in Hh. apply filter_In in Hh. exact (H1 h (proj1 Hh)).
Qed.

Theorem delegation_needs_open_holds :
  Invariant DelegationSystem delegation_needs_open.
Proof. intros s Hs. apply (del_inv_holds s Hs). Qed.

Theorem redelegation_bounded_holds :
  Invariant DelegationSystem redelegation_bounded.
Proof. intros s Hs. apply (del_inv_holds s Hs). Qed.

(* ------------------------------------------------------------------ *)
(* The laws of the steps.                                              *)

(* P49: an open that is granted on an explicitly labelled object rests on a
   rule for that label in every profile, and the plain path rules have no
   part in the decision. *)
Theorem explicit_label_first (s s' : DelState) (t o : nat) (f : SecField)
    (ob : DObject) (l : list ProfileId) :
  Reachable DelegationSystem s ->
  del_step s (DOpen t o f) s' ->
  ds_objects s o = Some ob -> do_explicit ob = Some l ->
  (forall h, In h (ds_handles s') -> ~ In h (ds_handles s) ->
     forall p, In p (sj_label (ds_subject s t)) ->
       dp_label (ds_policy s) p l (do_path ob) = true) /\
  (forall path_rules,
     open_allowed {| dp_path := path_rules;
                     dp_label := dp_label (ds_policy s);
                     dp_pass := dp_pass (ds_policy s);
                     dp_set_label := dp_set_label (ds_policy s) |}
       (ds_subject s t) ob =
     open_allowed (ds_policy s) (ds_subject s t) ob).
Proof.
  intros _ Hst Ho Hl. split.
  - intros h Hh Hn p Hp.
    inversion Hst as [| |s0 t0 o0 ob0 f0 Hi Hf Hob| | | | |]; subst.
    rewrite Ho in Hob. injection Hob as <-. unfold do_open in Hh.
    destruct (open_allowed (ds_policy s) (ds_subject s t) ob) eqn:E;
      [|contradiction].
    unfold open_allowed in E. rewrite Hl, forallb_forall in E. auto.
  - intros path_rules. unfold open_allowed. rewrite Hl. reflexivity.
Qed.

(* P50. *)
Theorem explicit_label_agreed (s s' : DelState) (a : DelAction) (o : nat)
    (ob ob' : DObject) :
  Reachable DelegationSystem s ->
  del_step s a s' ->
  ds_objects s o = Some ob -> ds_objects s' o = Some ob' ->
  do_explicit ob' <> do_explicit ob ->
  exists t l, a = DSetLabel t o l /\ do_explicit ob' = Some l /\
    forall p, In p (sj_label (ds_subject s t)) ->
      pid_ns p = sj_ns (ds_subject s t) ->
      dp_set_label (ds_policy s) p l (do_path ob) = true.
Proof.
  intros _ Hst Ho Ho' Hd.
  assert (HU : forall x b, upd (ds_objects s) x (Some b) o = Some ob' ->
    (x = o /\ b = ob') \/ ob = ob').
  { intros x b. unfold upd. destruct (Nat.eqb_spec o x) as [->|_]; intros H.
    - injection H as ->. auto.
    - right. congruence. }
  destruct Hst; simpl in Ho'; try (exfalso; apply Hd; congruence).
  - destruct (HU _ _ Ho') as [[-> _]|E]; [congruence|exfalso; apply Hd; congruence].
  - unfold do_open in Ho'.
    destruct (open_allowed (ds_policy s) (ds_subject s t) ob0);
      [|exfalso; apply Hd; congruence].
    destruct (HU _ _ Ho') as [[-> <-]|E]; exfalso; apply Hd; simpl; congruence.
  - destruct (agree_on_label (ds_policy s) (ds_subject s t) ob0 l) eqn:E;
      [|exfalso; apply Hd; congruence].
    destruct (HU _ _ Ho') as [[-> <-]|K]; [|exfalso; apply Hd; congruence].
    assert (ob0 = ob) by congruence. subst ob0.
    exists t, l. split; [reflexivity|]. split; [reflexivity|].
    intros p Hp Hn. unfold agree_on_label in E. rewrite forallb_forall in E.
    apply E. apply filter_In. split; [exact Hp|]. apply ns_eqb_eq. exact Hn.
  - exfalso. apply Hd. unfold do_pass in Ho'.
    destruct (hd_object h) as [x|]; [|simpl in Ho'; congruence].
    destruct (ds_objects s x) as [y|]; [|simpl in Ho'; congruence].
    destruct (receive (ds_policy s) (ds_subject s (hd_task h)) (ds_subject s u) y
      (hd_how h)); simpl in Ho'; congruence.
  - exfalso. apply Hd.
    destruct (HU _ _ Ho') as [[-> <-]|E]; simpl; congruence.
Qed.

Lemma pass_same (s : DelState) (h : Handle) (u : nat) :
  ds_policy (do_pass s h u) = ds_policy s /\
  ds_subject (do_pass s h u) = ds_subject s /\
  ds_objects (do_pass s h u) = ds_objects s.
Proof.
  unfold do_pass. destruct (hd_object h) as [o|]; [|auto].
  destruct (ds_objects s o) as [ob|]; [|auto].
  destruct (receive (ds_policy s) (ds_subject s (hd_task h)) (ds_subject s u) ob
    (hd_how h)); auto.
Qed.

(* P52: to receive a handle changes nothing of what the receiver could open;
   and once it has closed the only handle it had on the object, the access is
   gone, and opening it is allowed exactly if it was. *)
Theorem delegated_access_is_the_handle (s s' : DelState) :
  Reachable DelegationSystem s ->
  (forall t id u, del_step s (DPass t id u) s' ->
     forall o, can_open s' u o = can_open s u o) /\
  (forall t id o, del_step s (DClose t id) s' ->
     (forall h, In h (ds_handles s) -> hd_task h = t -> hd_object h = Some o ->
        hd_id h = id) ->
     ~ has_access s' t o /\ can_open s' t o = can_open s t o).
Proof.
  intros _. split.
  - intros t id u Hst o. inversion Hst; subst. unfold can_open.
    match goal with
    | |- context [do_pass s ?h u] => destruct (pass_same s h u) as [E1 [E2 E3]]
    end.
    rewrite E1, E2, E3. reflexivity.
  - intros t id o Hst Hu. inversion Hst; subst. split; [|reflexivity].
    intros [h [Hh [Ht Ho]]]. simpl in Hh. apply filter_In in Hh.
    destruct Hh as [Hh Hx]. specialize (Hu h Hh Ht Ho).
    unfold other_handle in Hx. rewrite Ht, Hu, !Nat.eqb_refl in Hx. discriminate.
Qed.

(* The number of a handle names one handle, and the next number none. *)
Definition ids_ok (s : DelState) : Prop :=
  (forall h, In h (ds_handles s) -> hd_id h < ds_next s) /\
  (forall h k, In h (ds_handles s) -> In k (ds_handles s) ->
     hd_id h = hd_id k -> h = k).

Lemma ids_add (s s' : DelState) (h : Handle) :
  ids_ok s -> ds_handles s' = h :: ds_handles s -> hd_id h = ds_next s ->
  ds_next s' = S (ds_next s) -> ids_ok s'.
Proof.
  intros [H1 H2] Eh Ei En. split; rewrite Eh.
  - intros k [<-|Hk]; [lia|]. specialize (H1 k Hk). lia.
  - intros k l [<-|Hk] [<-|Hl] E; auto.
    + specialize (H1 l Hl). lia.
    + specialize (H1 k Hk). lia.
Qed.

Lemma recheck_id (pol : DelPolicy) (objs : nat -> option DObject) (t : nat)
    (sj : Subject) (h : Handle) :
  hd_id (recheck pol objs t sj h) = hd_id h.
Proof.
  unfold recheck. destruct (Nat.eqb (hd_task h) t); [|reflexivity].
  destruct (keeps_handle pol objs sj h); reflexivity.
Qed.

Lemma pass_adds (s : DelState) (h : Handle) (u : nat) :
  ds_next (do_pass s h u) = S (ds_next s) /\
  exists k, ds_handles (do_pass s h u) = k :: ds_handles s /\ hd_id k = ds_next s.
Proof.
  unfold do_pass. destruct (hd_object h) as [o|]; [|simpl; eauto].
  destruct (ds_objects s o) as [ob|]; [|simpl; eauto].
  destruct (receive (ds_policy s) (ds_subject s (hd_task h)) (ds_subject s u) ob
    (hd_how h)); simpl; eauto.
Qed.

Lemma ids_ok_holds : Invariant DelegationSystem ids_ok.
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [E _]]. unfold ids_ok. rewrite E.
    split; [intros h H; destruct H|intros h k H; destruct H].
  - intros s a s' HI Hst. simpl in Hst. destruct Hst; try exact HI.
    + unfold do_open.
      destruct (open_allowed (ds_policy s) (ds_subject s t) ob); [|exact HI].
      eapply ids_add; [exact HI|reflexivity|reflexivity|reflexivity].
    + destruct (agree_on_label (ds_policy s) (ds_subject s t) ob l); exact HI.
    + destruct (pass_adds s h u) as [En [k [Eh Ei]]].
      exact (ids_add s _ k HI Eh Ei En).
    + destruct HI as [H1 H2]. split; simpl.
      * intros h Hh. apply in_map_iff in Hh. destruct Hh as [x [<- Hx]].
        rewrite recheck_id. auto.
      * intros h k Hh Hk E. apply in_map_iff in Hh. apply in_map_iff in Hk.
        destruct Hh as [x [<- Hx]]. destruct Hk as [y [<- Hy]].
        rewrite !recheck_id in E. rewrite (H2 x y Hx Hy E). reflexivity.
    + destruct HI as [H1 H2]. split; simpl.
      * intros h Hh. apply filter_In in Hh. apply H1. tauto.
      * intros h k Hh Hk. apply filter_In in Hh. apply filter_In in Hk.
        apply H2; tauto.
Qed.

(* The object is allowed to the receiver of a handle: by delegation, by a
   delegation passed on, or by its own rules. *)
Definition receiver_allowed (s : DelState) (h : Handle) (u : nat) (ob : DObject)
    : Prop :=
  (hd_how h = HOpened /\
   pass_allowed (ds_policy s) (ds_subject s (hd_task h)) ob = true) \/
  ((hd_how h = HDelegated \/ hd_how h = HRedelegated) /\
   pass_allowed (ds_policy s) (ds_subject s (hd_task h)) ob = true /\
   labelling_allows (ds_policy s) (ds_subject s u) ob = true) \/
  open_allowed (ds_policy s) (ds_subject s u) ob = true.

(* P54: at an exec, a handle of the task on an object that its new label is
   not allowed becomes a handle on the null device, under the same number;
   and whatever step passes a handle to a task, the handle received is on the
   object only if it is allowed, and on the null device otherwise. *)
Theorem disallowed_handles_neutralised (s : DelState) :
  Reachable DelegationSystem s ->
  (forall t sj s' h o ob, del_step s (DExec t sj) s' ->
     In h (ds_handles s) -> hd_task h = t -> hd_object h = Some o ->
     ds_objects s o = Some ob ->
     open_allowed (ds_policy s) sj ob = false ->
     ~ incl (sj_label sj) (hd_label h) ->
     exists h', In h' (ds_handles s') /\ hd_task h' = t /\ hd_id h' = hd_id h /\
       hd_object h' = None) /\
  (forall t sj s' h' o, del_step s (DExec t sj) s' ->
     In h' (ds_handles s') -> hd_task h' = t -> hd_object h' = Some o ->
     exists ob, ds_objects s o = Some ob /\
       (open_allowed (ds_policy s) sj ob = true \/
        incl (sj_label sj) (hd_label h'))) /\
  (forall h u s', In h (ds_handles s) ->
     del_step s (DPass (hd_task h) (hd_id h) u) s' ->
     exists h', ds_handles s' = h' :: ds_handles s /\ hd_task h' = u /\
       (forall o ob, hd_object h = Some o -> ds_objects s o = Some ob ->
          ~ receiver_allowed s h u ob -> hd_object h' = None) /\
       (forall o, hd_object h' = Some o -> hd_object h = Some o /\
          exists ob, ds_objects s o = Some ob /\ receiver_allowed s h u ob)).
Proof.
  intros Hr. split; [|split].
  - intros t sj s' h o ob Hst Hh Ht Ho Hob Hopen Hincl.
    inversion Hst; subst. simpl.
    eexists. split; [apply in_map; exact Hh|].
    assert (E : keeps_handle (ds_policy s) (ds_objects s) sj h = false).
    { unfold keeps_handle. rewrite Ho, Hob, Hopen. simpl.
      destruct (forallb (fun p => mem_pid p (hd_label h)) (sj_label sj)) eqn:F;
        [|reflexivity].
      exfalso. apply Hincl. intros p Hp. rewrite forallb_forall in F.
      apply mem_pid_in. auto. }
    unfold recheck. rewrite Nat.eqb_refl, E. simpl. auto.
  - intros t sj s' h' o Hst Hh Ht Ho. inversion Hst; subst. simpl in Hh.
    apply in_map_iff in Hh. destruct Hh as [h0 [E Hh0]].
    pose proof Ho as Ho'. rewrite <- E in Ho'.
    pose proof (recheck_object _ _ _ _ _ _ Ho') as Er. rewrite Er in E. subst h0.
    unfold recheck in Er. rewrite Nat.eqb_refl in Er.
    destruct (keeps_handle (ds_policy s) (ds_objects s) sj h') eqn:K.
    + unfold keeps_handle in K. rewrite Ho in K.
      destruct (ds_objects s o) as [ob|]; [|discriminate]. exists ob.
      split; [reflexivity|]. apply orb_true_iff in K. destruct K as [K|K]; [auto|].
      right. intros p Hp. rewrite forallb_forall in K. apply mem_pid_in. auto.
    + rewrite <- Er in Ho. discriminate.
  - intros h u s' Hh Hst.
    assert (Es : s' = do_pass s h u).
    { inversion Hst as [| | | |s0 t0 id0 u0 k Hk Ht Hi| | |]; subst.
      rewrite (proj2 (ids_ok_holds s Hr) k h Hk Hh Hi). reflexivity. }
    clear Hst. unfold receiver_allowed. unfold do_pass in Es.
    destruct (hd_object h) as [o|] eqn:Eo.
    + destruct (ds_objects s o) as [ob|] eqn:Eb.
      * destruct (receive (ds_policy s) (ds_subject s (hd_task h))
          (ds_subject s u) ob (hd_how h)) as [how|] eqn:Er.
        -- pose proof (receive_spec _ _ _ _ _ _ Er) as HR.
           assert (HA : receiver_allowed s h u ob).
           { unfold receiver_allowed. destruct how; tauto. }
           eexists. split; [rewrite Es; reflexivity|].
           simpl. split; [reflexivity|]. split.
           ++ intros o' ob' H1 H2 H3. injection H1 as <-.
              rewrite Eb in H2. injection H2 as <-. contradiction.
           ++ intros o' H1. injection H1 as <-. split; [reflexivity|].
              exists ob. split; [exact Eb|exact HA].
        -- eexists. split; [rewrite Es; reflexivity|].
           simpl. split; [reflexivity|]. split; [reflexivity|]. discriminate.
      * eexists. split; [rewrite Es; reflexivity|].
        simpl. split; [reflexivity|]. split; [reflexivity|]. discriminate.
    + eexists. split; [rewrite Es; reflexivity|].
      simpl. split; [reflexivity|]. split; [reflexivity|]. discriminate.
Qed.

(* P55: a rename takes no access through a handle away, and whether a task can
   then open the object, explicitly labelled or not, is decided by the rules
   of its profiles for the new path. *)
Theorem rename_does_not_revoke (s s' : DelState) (o : nat) (path : string) :
  Reachable DelegationSystem s ->
  del_step s (DRename o path) s' ->
  (forall t x, has_access s t x -> has_access s' t x) /\
  (forall t ob, ds_objects s o = Some ob ->
     (can_open s' t o = true <->
      forall p, In p (sj_label (ds_subject s t)) ->
        match do_explicit ob with
        | None => dp_path (ds_policy s) p path = true
        | Some l => dp_label (ds_policy s) p l path = true
        end)).
Proof.
  intros _ Hst. inversion Hst as [| | | | | | |s0 o0 path0 ob0 Hob]; subst.
  split; [intros t x H; exact H|]. intros t ob Ho.
  rewrite Ho in Hob. injection Hob as <-. unfold can_open. simpl.
  rewrite upd_same. unfold open_allowed. simpl.
  destruct (do_explicit ob); apply forallb_forall.
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

Definition closed_rules : DelPolicy :=
  {| dp_path := fun _ _ => false;
     dp_label := fun _ _ _ => false;
     dp_pass := fun _ _ => false;
     dp_set_label := fun _ _ _ => false |}.

Definition sample_subject : Subject :=
  {| sj_label := [default_of ns_root]; sj_ns := ns_root |}.

Definition sample_del (ps : list Pass) : DelState :=
  {| ds_policy := closed_rules;
     ds_subject := fun _ => sample_subject;
     ds_objects := fun _ => None;
     ds_handles := [];
     ds_next := 0;
     ds_opens := [];
     ds_passes := ps |}.

Definition sample_pass : Pass :=
  {| pa_from := 0;
     pa_to := 1;
     pa_object := 0;
     pa_again := true;
     pa_policy := closed_rules;
     pa_giver := sample_subject;
     pa_receiver := sample_subject;
     pa_target := {| do_path := "/tmp/x"%string;
                     do_implicit := [];
                     do_explicit := None |} |}.

Theorem delegation_needs_open_excludes : Excludes delegation_needs_open.
Proof.
  exists (sample_del [sample_pass]). intros H.
  destruct (H _ (or_introl eq_refl)) as [_ [_ [t Ht]]]. destruct Ht.
Qed.

Theorem redelegation_bounded_excludes : Excludes redelegation_bounded.
Proof.
  exists (sample_del [sample_pass]). intros H.
  destruct (H _ (or_introl eq_refl) eq_refl _ (or_introl eq_refl)).
Qed.

Theorem I7_moves :
  Moves DelegationSystem
    (fun a => (exists o path f, a = DAppear o path f) \/
              (exists t o f, a = DOpen t o f)).
Proof.
  eexists (sample_del []),
    (DAppear 0 "/tmp/x"%string {| sf_struct := KInode; sf_present := true |}), _.
  split; [apply R_init; repeat split|]. split; [left; eauto|].
  apply DS_appear; [intros _; reflexivity|reflexivity|reflexivity].
Qed.
