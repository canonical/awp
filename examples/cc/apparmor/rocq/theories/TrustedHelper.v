(* C9, the trusted helper: the decisions of a user space service that queries
   and enforces policy. The architecture states no state for it, so there is
   no system here, only its data and its decision functions. *)
From Stdlib Require Import String List Arith Bool.
From AppArmor Require Import Cleanroom DataModel PermissionCheck CrossCheck.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* A request of an application to a trusted backend.                   *)

(* hp_service: the profile may use the service. hp_unit: it may have a unit
   of the data of the service. *)
Record HelperPolicy : Type := {
  hp_service : ProfileId -> bool;
  hp_unit : ProfileId -> nat -> bool }.

(* hr_app_context is the security context of the application as the kernel
   gives it; hr_claimed is what the application says of itself. *)
Record HelperRequest : Type := {
  hr_app_process : nat;
  hr_helper_process : nat;
  hr_app_context : list ProfileId;
  hr_claimed : list ProfileId;
  hr_units : list nat }.

(* An application without a security context is not authorised: there is
   nothing the helper could base its mediation on. *)
Definition authorised (pol : HelperPolicy) (l : list ProfileId) : bool :=
  match l with
  | [] => false
  | _ :: _ => forallb (hp_service pol) l
  end.

Definition unit_allowed (pol : HelperPolicy) (l : list ProfileId) (u : nat) : bool :=
  forallb (fun p => hp_unit pol p u) l.

(* The answer of the helper, from the data it holds, unit by unit. None: the
   application gets no access to the service. The helper serves no
   application from the application's own process. *)
Definition helper_answer (pol : HelperPolicy) (data : nat -> string)
    (rq : HelperRequest) : option (list (nat * string)) :=
  if negb (Nat.eqb (hr_app_process rq) (hr_helper_process rq)) &&
     authorised pol (hr_app_context rq)
  then Some (map (fun u => (u, data u))
               (filter (unit_allowed pol (hr_app_context rq)) (hr_units rq)))
  else None.

Lemma answer_conditions (pol : HelperPolicy) (data : nat -> string)
    (rq : HelperRequest) (ans : list (nat * string)) :
  helper_answer pol data rq = Some ans ->
  hr_app_process rq <> hr_helper_process rq /\
  (hr_app_context rq <> [] /\
   forall p, In p (hr_app_context rq) -> hp_service pol p = true) /\
  ans = map (fun u => (u, data u))
          (filter (unit_allowed pol (hr_app_context rq)) (hr_units rq)).
Proof.
  unfold helper_answer.
  destruct (Nat.eqb_spec (hr_app_process rq) (hr_helper_process rq)) as [E|E];
    simpl; [discriminate|].
  destruct (authorised pol (hr_app_context rq)) eqn:A; [|discriminate].
  intros H. injection H as <-. split; [exact E|]. split; [|reflexivity].
  unfold authorised in A. destruct (hr_app_context rq) as [|p l];
    [discriminate|].
  rewrite forallb_forall in A. split; [discriminate|exact A].
Qed.

(* P56. *)
Theorem helper_is_separate (pol : HelperPolicy) (data : nat -> string)
    (rq : HelperRequest) :
  helper_answer pol data rq <> None ->
  hr_app_process rq <> hr_helper_process rq.
Proof.
  intros H. destruct (helper_answer pol data rq) as [ans|] eqn:E;
    [|contradiction].
  exact (proj1 (answer_conditions _ _ _ _ E)).
Qed.

(* P57: no context, or one profile of the context that is not authorised, is
   enough to refuse the service, and only the context the kernel gives
   counts. *)
Theorem requests_are_authenticated (pol : HelperPolicy) (data : nat -> string)
    (rq : HelperRequest) :
  (hr_app_context rq = [] -> helper_answer pol data rq = None) /\
  (forall p, In p (hr_app_context rq) -> hp_service pol p = false ->
     helper_answer pol data rq = None) /\
  (forall claimed,
     helper_answer pol data
       {| hr_app_process := hr_app_process rq;
          hr_helper_process := hr_helper_process rq;
          hr_app_context := hr_app_context rq;
          hr_claimed := claimed;
          hr_units := hr_units rq |} = helper_answer pol data rq).
Proof.
  destruct (helper_answer pol data rq) as [ans|] eqn:E.
  - destruct (answer_conditions _ _ _ _ E) as [_ [[Hn H] _]].
    split; [intros Hz; contradiction|]. split.
    + intros p Hp Hf. specialize (H p Hp). congruence.
    + intros claimed. exact E.
  - split; [reflexivity|]. split; [reflexivity|]. intros claimed. exact E.
Qed.

(* P58: each item of an answer is one unit that was asked for, that every
   profile of the application may have, with the data of that unit. *)
Theorem answers_by_unit (pol : HelperPolicy) (data : nat -> string)
    (rq : HelperRequest) (ans : list (nat * string)) (u : nat) (d : string) :
  helper_answer pol data rq = Some ans -> In (u, d) ans ->
  In u (hr_units rq) /\ d = data u /\
  forall p, In p (hr_app_context rq) -> hp_unit pol p u = true.
Proof.
  intros H Hin. destruct (answer_conditions _ _ _ _ H) as [_ [_ ->]].
  apply in_map_iff in Hin. destruct Hin as [v [E Hv]]. injection E as -> <-.
  apply filter_In in Hv. destruct Hv as [Hv Ha]. split; [exact Hv|].
  split; [reflexivity|]. unfold unit_allowed in Ha.
  rewrite forallb_forall in Ha. exact Ha.
Qed.

(* ------------------------------------------------------------------ *)
(* The kernel and the helper.                                          *)

(* A process as the kernel mediates it. *)
Record Process : Type := {
  pr_profiles : list Profile;
  pr_trusted_helper : bool }.

(* The decision of the kernel on an access of a process, a trusted helper or
   not: the permission check on the profiles that confine it. *)
Definition kernel_allows (p : Process) (rq : Request) (k : LookupKind) : bool :=
  stack_passes rq k (pr_profiles p).

(* P59. *)
Theorem helper_is_not_exempted (h : Process) (rq : Request) (k : LookupKind) :
  pr_trusted_helper h = true ->
  (forall p perm, In p (pr_profiles h) -> In perm (rq_perms rq) ->
     dc_verdict (perm_decide p rq k perm) = VDenied ->
     kernel_allows h rq k = false) /\
  kernel_allows h rq k =
    kernel_allows {| pr_profiles := pr_profiles h; pr_trusted_helper := false |}
      rq k.
Proof.
  intros _. split; [|reflexivity]. intros p perm Hp Hq Hd.
  destruct (kernel_allows h rq k) eqn:E; [|reflexivity]. exfalso.
  unfold kernel_allows, stack_passes in E. rewrite forallb_forall in E.
  specialize (E p Hp). rewrite passes_not_denied in E. exact (E perm Hq Hd).
Qed.

(* ------------------------------------------------------------------ *)
(* The three-layer model.                                              *)

(* A message that an intermediary is asked to relay. One of the two ends is
   the application and the other the backend. rl_kernel_legs: the kernel let
   the intermediary communicate directly with each of them. *)
Record Relay : Type := {
  rl_type : ChanType;
  rl_sender_context : list ProfileId;
  rl_receiver_context : list ProfileId;
  rl_kernel_legs : bool }.

(* The decision of an intermediary that enforces the kernel's policy without
   extending it. *)
Definition relays (pol : CommPolicy) (r : Relay) : bool :=
  rl_kernel_legs r &&
  cross_ok pol (rl_type r) (rl_sender_context r) (rl_receiver_context r).

(* P60: a message is relayed only if the kernel would let it go directly. *)
Theorem relay_needs_cross_check (pol : CommPolicy) (r : Relay) :
  relays pol r = true ->
  forall p q, In p (rl_sender_context r) -> In q (rl_receiver_context r) ->
    cm_send pol p (rl_type r) q = true /\
    cm_receive pol q (rl_type r) p = true.
Proof.
  unfold relays. intros H. apply andb_true_iff in H. destruct H as [_ H].
  apply cross_ok_spec. exact H.
Qed.
