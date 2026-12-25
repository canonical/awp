(* C7, the communication cross check: a communication between two subjects is
   checked against the profiles of both ends. *)
From Stdlib Require Import List Arith Bool.
From AppArmor Require Import Cleanroom DataModel.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* The cross check.                                                    *)

Inductive ChanType : Type :=
  | ChUnix
  | ChPipe
  | ChSignal
  | ChNetwork
  | ChMqueue
  | ChDbus.

(* cm_send p c q: profile p allows sending to q on a channel of type c.
   cm_receive q c p: profile q allows receiving from p on such a channel. *)
Record CommPolicy : Type := {
  cm_send : ProfileId -> ChanType -> ProfileId -> bool;
  cm_receive : ProfileId -> ChanType -> ProfileId -> bool }.

(* The label of each end can be a stack: every profile of the sender must
   allow the send, and every profile of the receiver the receive. *)
Definition cross_ok (pol : CommPolicy) (c : ChanType)
    (sender receiver : list ProfileId) : bool :=
  forallb (fun p =>
    forallb (fun q => cm_send pol p c q && cm_receive pol q c p) receiver) sender.

Definition both_ways (pol : CommPolicy) (c : ChanType) (a b : list ProfileId)
    : bool :=
  cross_ok pol c a b && cross_ok pol c b a.

Lemma cross_ok_spec (pol : CommPolicy) (c : ChanType)
    (sender receiver : list ProfileId) :
  cross_ok pol c sender receiver = true <->
  forall p q, In p sender -> In q receiver ->
    cm_send pol p c q = true /\ cm_receive pol q c p = true.
Proof.
  unfold cross_ok. rewrite forallb_forall. split.
  - intros H p q Hp Hq. specialize (H p Hp). rewrite forallb_forall in H.
    apply andb_true_iff. auto.
  - intros H p Hp. apply forallb_forall. intros q Hq. apply andb_true_iff. auto.
Qed.

(* ------------------------------------------------------------------ *)
(* The environment.                                                    *)

(* A label that came with a message over a network, and what is known of the
   way it took. *)
Record NetLabel : Type := {
  nl_label : list ProfileId;
  nl_network_trusted : bool;
  nl_machines_trusted : bool }.

(* A10: such a label can be relied on only if the network and the machines
   on it are trusted. It guards the step that relies on one. *)
Definition I10 (l : NetLabel) : Prop :=
  nl_network_trusted l = true /\ nl_machines_trusted l = true.

Theorem I10_assumes : Assumes I10.
Proof.
  split.
  - exists {| nl_label := [];
              nl_network_trusted := true;
              nl_machines_trusted := true |}.
    split; reflexivity.
  - exists {| nl_label := [];
              nl_network_trusted := false;
              nl_machines_trusted := true |}.
    intros [H _]. discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* Channels and messages, as a state machine.                          *)

(* The label that a channel shares with its handles. *)
Record Channel : Type := {
  ch_type : ChanType;
  ch_label : list ProfileId;
  ch_explicit : bool }.

(* A direct communication that was allowed, and the policy at that time. *)
Record Delivery : Type := {
  dl_policy : CommPolicy;
  dl_type : ChanType;
  dl_from : list ProfileId;
  dl_to : list ProfileId }.

Record CommState : Type := {
  cx_policy : CommPolicy;
  cx_subject : nat -> list ProfileId;
  cx_channel : nat -> option Channel;
  cx_handles : list (nat * nat);
  cx_delivered : list Delivery }.

Inductive CommAction : Type :=
  | XPolicy (pol : CommPolicy)
  | XRelabel (t : nat) (l : list ProfileId)
  | XSend (a b : nat) (c : ChanType)
  | XNetReceive (peer : NetLabel) (b : nat)
  | XCreate (a ch : nat) (c : ChanType)
  | XPass (a ch b : nat)
  | XSetLabel (a ch : nat) (l : list ProfileId).

Definition deliver (s : CommState) (c : ChanType) (from to : list ProfileId)
    : CommState :=
  if cross_ok (cx_policy s) c from to
  then {| cx_policy := cx_policy s;
          cx_subject := cx_subject s;
          cx_channel := cx_channel s;
          cx_handles := cx_handles s;
          cx_delivered :=
            {| dl_policy := cx_policy s;
               dl_type := c;
               dl_from := from;
               dl_to := to |} :: cx_delivered s |}
  else s.

Definition with_channel (s : CommState) (ch : nat) (c : Channel)
    (hs : list (nat * nat)) : CommState :=
  {| cx_policy := cx_policy s;
     cx_subject := cx_subject s;
     cx_channel := upd (cx_channel s) ch (Some c);
     cx_handles := hs;
     cx_delivered := cx_delivered s |}.

(* The label of a shared object after a subject has joined it. *)
Definition joined (c : Channel) (l : list ProfileId) : Channel :=
  if ch_explicit c then c
  else {| ch_type := ch_type c;
          ch_label := canon (ch_label c ++ l);
          ch_explicit := false |}.

Definition pass_handle (s : CommState) (ch : nat) (c : Channel) (b : nat)
    : CommState :=
  if both_ways (cx_policy s) (ch_type c) (cx_subject s b) (ch_label c)
  then with_channel s ch (joined c (cx_subject s b)) ((b, ch) :: cx_handles s)
  else s.

Inductive comm_step : CommState -> CommAction -> CommState -> Prop :=
  | XS_policy (s : CommState) (pol : CommPolicy) :
      comm_step s (XPolicy pol)
        {| cx_policy := pol;
           cx_subject := cx_subject s;
           cx_channel := cx_channel s;
           cx_handles := cx_handles s;
           cx_delivered := cx_delivered s |}
  | XS_relabel (s : CommState) (t : nat) (l : list ProfileId) :
      comm_step s (XRelabel t l)
        {| cx_policy := cx_policy s;
           cx_subject := upd (cx_subject s) t l;
           cx_channel := cx_channel s;
           cx_handles := cx_handles s;
           cx_delivered := cx_delivered s |}
  | XS_send (s : CommState) (a b : nat) (c : ChanType) :
      comm_step s (XSend a b c) (deliver s c (cx_subject s a) (cx_subject s b))
  | XS_net_receive (s : CommState) (peer : NetLabel) (b : nat) :
      I10 peer ->
      comm_step s (XNetReceive peer b)
        (deliver s ChNetwork (nl_label peer) (cx_subject s b))
  | XS_create (s : CommState) (a ch : nat) (c : ChanType) :
      cx_channel s ch = None ->
      comm_step s (XCreate a ch c)
        (with_channel s ch
           {| ch_type := c; ch_label := cx_subject s a; ch_explicit := false |}
           ((a, ch) :: cx_handles s))
  | XS_pass (s : CommState) (a ch b : nat) (c : Channel) :
      In (a, ch) (cx_handles s) ->
      cx_channel s ch = Some c ->
      comm_step s (XPass a ch b) (pass_handle s ch c b)
  | XS_set_label (s : CommState) (a ch : nat) (l : list ProfileId) (c : Channel) :
      In (a, ch) (cx_handles s) ->
      cx_channel s ch = Some c ->
      comm_step s (XSetLabel a ch l)
        (with_channel s ch
           {| ch_type := ch_type c; ch_label := canon l; ch_explicit := true |}
           (cx_handles s)).

Definition comm_init (s : CommState) : Prop :=
  (forall ch, cx_channel s ch = None) /\ cx_handles s = [] /\ cx_delivered s = [].

Definition CrossCheckSystem : System :=
  {| State := CommState;
     Action := CommAction;
     init := comm_init;
     step := comm_step |}.

(* ------------------------------------------------------------------ *)
(* The properties.                                                     *)

(* P47: of every communication that took place, under the policy of that
   time. *)
Definition both_ends_allowed (s : CommState) : Prop :=
  forall d, In d (cx_delivered s) ->
    forall p q, In p (dl_from d) -> In q (dl_to d) ->
      cm_send (dl_policy d) p (dl_type d) q = true /\
      cm_receive (dl_policy d) q (dl_type d) p = true.

Lemma deliver_allowed (s : CommState) (c : ChanType) (from to : list ProfileId) :
  both_ends_allowed s -> both_ends_allowed (deliver s c from to).
Proof.
  intros H. unfold deliver. destruct (cross_ok (cx_policy s) c from to) eqn:E;
    [|exact H].
  intros d Hd. simpl in Hd. destruct Hd as [<-|Hd]; [|apply H; exact Hd].
  simpl. apply cross_ok_spec. exact E.
Qed.

Theorem both_ends_allowed_holds : Invariant CrossCheckSystem both_ends_allowed.
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [_ H]] d Hd. rewrite H in Hd. destruct Hd.
  - intros s a s' H Hst. simpl in Hst.
    destruct Hst; try exact H; try (apply deliver_allowed; exact H).
    unfold pass_handle.
    destruct (both_ways (cx_policy s) (ch_type c) (cx_subject s b) (ch_label c));
      exact H.
Qed.

(* P48: a subject that comes to hold a handle either creates the channel, or
   can communicate both ways with every profile in the channel's label. *)
Theorem sharing_needs_cross_check (s s' : CommState) (a : CommAction)
    (b ch : nat) :
  Reachable CrossCheckSystem s ->
  comm_step s a s' ->
  In (b, ch) (cx_handles s') -> ~ In (b, ch) (cx_handles s) ->
  (cx_channel s ch = None /\ exists c, a = XCreate b ch c) \/
  exists c, cx_channel s ch = Some c /\
    forall p q, In p (cx_subject s b) -> In q (ch_label c) ->
      (cm_send (cx_policy s) p (ch_type c) q = true /\
       cm_receive (cx_policy s) q (ch_type c) p = true) /\
      (cm_send (cx_policy s) q (ch_type c) p = true /\
       cm_receive (cx_policy s) p (ch_type c) q = true).
Proof.
  intros _ Hst Hin Hn. destruct Hst; try (simpl in Hin; contradiction).
  - unfold deliver in Hin.
    destruct (cross_ok (cx_policy s) c (cx_subject s a) (cx_subject s b0));
      contradiction.
  - unfold deliver in Hin.
    destruct (cross_ok (cx_policy s) ChNetwork (nl_label peer) (cx_subject s b0));
      contradiction.
  - left. simpl in Hin. destruct Hin as [E|Hin]; [|contradiction].
    injection E as -> ->. eauto.
  - right. unfold pass_handle in Hin.
    destruct (both_ways (cx_policy s) (ch_type c) (cx_subject s b0) (ch_label c))
      eqn:E; [|contradiction].
    simpl in Hin. destruct Hin as [Eq|Hin]; [|contradiction].
    injection Eq as -> ->. exists c. split; [assumption|].
    unfold both_ways in E. apply andb_true_iff in E. destruct E as [E1 E2].
    rewrite cross_ok_spec in E1, E2. auto.
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

Definition closed_policy : CommPolicy :=
  {| cm_send := fun _ _ _ => false; cm_receive := fun _ _ _ => false |}.

Definition sample_comm (ds : list Delivery) : CommState :=
  {| cx_policy := closed_policy;
     cx_subject := fun _ => [default_of ns_root];
     cx_channel := fun _ => None;
     cx_handles := [];
     cx_delivered := ds |}.

Theorem both_ends_allowed_excludes : Excludes both_ends_allowed.
Proof.
  exists (sample_comm [{| dl_policy := closed_policy;
                          dl_type := ChSignal;
                          dl_from := [default_of ns_root];
                          dl_to := [default_of ns_root] |}]).
  intros H.
  destruct (H _ (or_introl eq_refl) _ _ (or_introl eq_refl) (or_introl eq_refl))
    as [E _].
  discriminate.
Qed.

Theorem I10_moves :
  Moves CrossCheckSystem (fun a => exists peer b, a = XNetReceive peer b).
Proof.
  eexists (sample_comm []),
    (XNetReceive {| nl_label := [];
                    nl_network_trusted := true;
                    nl_machines_trusted := true |} 0), _.
  split; [apply R_init; repeat split|]. split; [eauto|].
  apply XS_net_receive. split; reflexivity.
Qed.
