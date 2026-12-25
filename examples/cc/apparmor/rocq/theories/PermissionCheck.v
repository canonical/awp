(* C1, the permission check: the decision of one profile on one permission,
   and the check that runs it for each namespace in the labelling of a task. *)
From Stdlib Require Import String List Arith Bool.
From AppArmor Require Import Cleanroom DataModel.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Profiles as the check reads them, and requests.                     *)

(* What a rule lookup is made with. The label permissions of an explicitly
   labelled object, a connected path and a disconnected path are three
   separate lookups. *)
Inductive LookupKind : Type :=
  | KLabel
  | KPath
  | KDisconnected.

(* A key: the class, the lookup, the explicit label of the object if it has
   one, and the names matched one after the other. A plain access path rule
   is a rule whose key has no label. *)
Record RuleKey : Type := {
  rk_class : MedClass;
  rk_kind : LookupKind;
  rk_label : option (list ProfileId);
  rk_names : list string }.

(* The owner set and the other set of a file rule. *)
Record FileRule : Type := {
  fr_owner : PermEntry;
  fr_other : PermEntry }.

Record Profile : Type := {
  pf_id : ProfileId;
  pf_attach : option string;
  pf_is_hat : bool;
  pf_mode : Mode;
  pf_mediates : MedClass -> bool;
  pf_rules : RuleKey -> option FileRule }.

Record Object : Type := {
  ob_uid : nat;
  ob_explicit : option (list ProfileId) }.

(* rq_target is the target name of a link; rq_forced is the flag that forces
   mediation of a class the policy does not mark as mediated. *)
Record Request : Type := {
  rq_class : MedClass;
  rq_name : string;
  rq_target : option string;
  rq_perms : list Perm;
  rq_fsuid : nat;
  rq_object : Object;
  rq_forced : bool }.

(* ------------------------------------------------------------------ *)
(* What the rules of a profile say.                                    *)

Definition cond_holds (rq : Request) (c : Condition) : bool :=
  match c with
  | CondOwner => Nat.eqb (ob_uid (rq_object rq)) (rq_fsuid rq)
  | CondNotOwner => negb (Nat.eqb (ob_uid (rq_object rq)) (rq_fsuid rq))
  | CondObjectUid u => Nat.eqb (ob_uid (rq_object rq)) u
  end.

(* An unconditional entry is used as is; a conditional one is evaluated
   against the object, and gives nothing when a condition fails. *)
Definition eval_entry (rq : Request) (e : PermEntry) : PermEntry :=
  if forallb (cond_holds rq) (pe_cond e) then e else empty_entry.

(* The owner set when the two user identities are equal, else the other. *)
Definition select_perms (rq : Request) (fr : FileRule) : PermEntry :=
  if Nat.eqb (ob_uid (rq_object rq)) (rq_fsuid rq)
  then fr_owner fr else fr_other fr.

Definition key_of (rq : Request) (k : LookupKind) (names : list string)
    : RuleKey :=
  {| rk_class := rq_class rq;
     rk_kind := k;
     rk_label := ob_explicit (rq_object rq);
     rk_names := names |}.

Definition entry_at (p : Profile) (rq : Request) (k : LookupKind)
    (names : list string) : PermEntry :=
  match pf_rules p (key_of rq k names) with
  | None => empty_entry
  | Some fr => eval_entry rq (select_perms rq fr)
  end.

(* The entries that must all give a permission. A link is looked up for the
   link name, then for the target name matched after it; a link without a
   target finds nothing. (What the link subset permission compares is not
   stated, so it is an ordinary permission here.) *)
Definition matched_entries (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) : list PermEntry :=
  entry_at p rq k [rq_name rq] ::
  match perm with
  | PermL =>
      match rq_target rq with
      | Some t => [entry_at p rq k [rq_name rq; t]]
      | None => [empty_entry]
      end
  | _ => []
  end.

Definition rules_allow (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) : bool :=
  forallb (fun e => mem_perm perm (pe_allow e)) (matched_entries p rq k perm).

Definition rules_deny (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) : bool :=
  existsb (fun e => mem_perm perm (pe_deny e)) (matched_entries p rq k perm).

Definition rules_audit (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) : bool :=
  existsb (fun e => mem_perm perm (pe_audit e)) (matched_entries p rq k perm).

Definition rules_quiet (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) : bool :=
  existsb (fun e => mem_perm perm (pe_quiet e)) (matched_entries p rq k perm).

Definition class_mediated (p : Profile) (rq : Request) : bool :=
  pf_mediates p (rq_class rq) || rq_forced rq.

(* An access that the rules neither allow nor explicitly deny. *)
Definition unspecified (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) : Prop :=
  rules_allow p rq k perm = false /\ rules_deny p rq k perm = false.

(* ------------------------------------------------------------------ *)
(* The decision.                                                       *)

(* VIgnored: the class is not mediated by this profile, which then neither
   grants nor denies. *)
Inductive Verdict : Type :=
  | VAllowed
  | VDenied
  | VIgnored.

Record Decision : Type := {
  dc_verdict : Verdict;
  dc_logged : bool;
  dc_silenced : bool;
  dc_kill : bool }.

Definition decision (v : Verdict) (logged silenced kill : bool) : Decision :=
  {| dc_verdict := v;
     dc_logged := logged;
     dc_silenced := silenced;
     dc_kill := kill |}.

Definition unconfined_decision : Decision := decision VAllowed false false false.

(* The decision of a profile whose rules apply. *)
Definition rules_decision (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) : Decision :=
  let all := mode_eqb (pf_mode p) MAudit in
  let quiet := rules_quiet p rq k perm in
  if negb (class_mediated p rq) then decision VIgnored all false false
  else if rules_deny p rq k perm then
    decision VDenied (all || negb quiet) (negb all && quiet) false
  else if rules_allow p rq k perm then
    decision VAllowed (all || rules_audit p rq k perm) false false
  else if mode_eqb (pf_mode p) MComplain then decision VAllowed true false false
  else decision VDenied (all || negb quiet) (negb all && quiet)
         (mode_eqb (pf_mode p) MKill).

Definition perm_decide (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) : Decision :=
  match pf_mode p with
  | MUnconfined => unconfined_decision
  | MNoexec =>
      if transition_perm perm then decision VDenied true false false
      else unconfined_decision
  | _ => rules_decision p rq k perm
  end.

Definition refuses (d : Decision) : bool :=
  match dc_verdict d with
  | VDenied => true
  | _ => false
  end.

Definition profile_passes (rq : Request) (k : LookupKind) (p : Profile) : bool :=
  forallb (fun perm => negb (refuses (perm_decide p rq k perm))) (rq_perms rq).

Definition stack_passes (rq : Request) (k : LookupKind) (ps : list Profile)
    : bool :=
  forallb (profile_passes rq k) ps.

(* The unconfined state of a label: every member is unconfined. *)
Definition label_unconfined (ps : list Profile) : bool :=
  forallb (fun p => mode_eqb (pf_mode p) MUnconfined) ps.

(* ------------------------------------------------------------------ *)
(* The laws of the decision.                                           *)

Lemma denying_rules (p : Profile) (rq : Request) (k : LookupKind) (perm : Perm) :
  denying (pf_mode p) = true ->
  perm_decide p rq k perm = rules_decision p rq k perm /\
  mode_eqb (pf_mode p) MComplain = false.
Proof.
  unfold perm_decide. destruct (pf_mode p); simpl; intros H; try discriminate;
    split; reflexivity.
Qed.

(* P1. *)
Theorem default_denial (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) :
  denying (pf_mode p) = true ->
  rules_allow p rq k perm = false ->
  dc_verdict (perm_decide p rq k perm) <> VAllowed /\
  (class_mediated p rq = true ->
   dc_verdict (perm_decide p rq k perm) = VDenied).
Proof.
  intros Hm Ha. destruct (denying_rules p rq k perm Hm) as [-> Hc].
  unfold rules_decision. rewrite Ha, Hc.
  destruct (class_mediated p rq), (rules_deny p rq k perm); simpl;
    split; intros; congruence.
Qed.

(* The part of P2 that is about one decision; denials_logged, below, is P2.
   The class must be one the profile mediates: P12 says that the others are
   ignored rather than denied. *)
Lemma denied_decision (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) :
  denying (pf_mode p) = true ->
  class_mediated p rq = true ->
  unspecified p rq k perm ->
  dc_verdict (perm_decide p rq k perm) = VDenied /\
  (dc_logged (perm_decide p rq k perm) = true \/
   rules_quiet p rq k perm = true).
Proof.
  intros Hm Hc [Ha Hd]. destruct (denying_rules p rq k perm Hm) as [-> Hx].
  unfold rules_decision. rewrite Hc, Ha, Hd, Hx. simpl.
  destruct (mode_eqb (pf_mode p) MAudit), (rules_quiet p rq k perm); simpl; auto.
Qed.

(* The part of P3 that is about one decision; complain_logs, below, is P3. *)
Lemma complain_decision (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) :
  pf_mode p = MComplain ->
  class_mediated p rq = true ->
  unspecified p rq k perm ->
  dc_verdict (perm_decide p rq k perm) = VAllowed /\
  dc_logged (perm_decide p rq k perm) = true.
Proof.
  intros Hm Hc [Ha Hd]. unfold perm_decide, rules_decision.
  rewrite Hm, Hc, Ha, Hd. simpl. split; reflexivity.
Qed.

Lemma passes_not_denied (p : Profile) (rq : Request) (k : LookupKind) :
  profile_passes rq k p = true <->
  forall perm, In perm (rq_perms rq) ->
    dc_verdict (perm_decide p rq k perm) <> VDenied.
Proof.
  unfold profile_passes. rewrite forallb_forall. unfold refuses.
  split; intros H perm Hp; specialize (H perm Hp);
    destruct (dc_verdict (perm_decide p rq k perm)); simpl in *; congruence.
Qed.

(* P6: for a permission, and for a request of a task whose labelling holds
   a member in noexec mode. *)
Theorem noexec_mode (p : Profile) (rq : Request) (k : LookupKind) :
  pf_mode p = MNoexec ->
  (forall perm, transition_perm perm = true ->
     dc_verdict (perm_decide p rq k perm) = VDenied) /\
  (forall perm, transition_perm perm = false ->
     perm_decide p rq k perm = unconfined_decision) /\
  (forall ps perm, In p ps -> In perm (rq_perms rq) ->
     transition_perm perm = true -> stack_passes rq k ps = false).
Proof.
  intros Hm.
  assert (H1 : forall perm, transition_perm perm = true ->
     dc_verdict (perm_decide p rq k perm) = VDenied).
  { intros perm Ht. unfold perm_decide. rewrite Hm, Ht. reflexivity. }
  split; [exact H1|]. split.
  - intros perm Ht. unfold perm_decide. rewrite Hm, Ht. reflexivity.
  - intros ps perm Hp Hq Ht. destruct (stack_passes rq k ps) eqn:E; [|reflexivity].
    unfold stack_passes in E. rewrite forallb_forall in E. specialize (E p Hp).
    rewrite passes_not_denied in E. exfalso. exact (E perm Hq (H1 perm Ht)).
Qed.

(* P10: the entry read is the owner one exactly when the identities are
   equal, so the set that is not selected has no effect on any decision. *)
Definition same_but_rules (p q : Profile) : Prop :=
  pf_mode p = pf_mode q /\ pf_mediates p = pf_mediates q.

Definition same_rules_for (sel : FileRule -> PermEntry) (p q : Profile) : Prop :=
  forall key, option_map sel (pf_rules p key) = option_map sel (pf_rules q key).

Lemma same_entry (sel : FileRule -> PermEntry) (p q : Profile) (rq : Request) :
  (forall fr, select_perms rq fr = sel fr) ->
  same_rules_for sel p q ->
  forall k names, entry_at p rq k names = entry_at q rq k names.
Proof.
  intros Hs Hr k names. unfold entry_at. specialize (Hr (key_of rq k names)).
  destruct (pf_rules p (key_of rq k names)), (pf_rules q (key_of rq k names));
    simpl in Hr; try discriminate; [|reflexivity].
  rewrite !Hs. injection Hr as ->. reflexivity.
Qed.

Lemma same_decision (p q : Profile) (rq : Request) :
  same_but_rules p q ->
  (forall k names, entry_at p rq k names = entry_at q rq k names) ->
  forall k perm, perm_decide p rq k perm = perm_decide q rq k perm.
Proof.
  intros [Hm Hc] He k perm.
  assert (Hx : matched_entries p rq k perm = matched_entries q rq k perm).
  { unfold matched_entries. rewrite He.
    destruct perm; try reflexivity.
    destruct (rq_target rq); [rewrite He|]; reflexivity. }
  unfold perm_decide, rules_decision, class_mediated, rules_allow, rules_deny,
    rules_audit, rules_quiet.
  rewrite Hx, Hm, Hc. reflexivity.
Qed.

Theorem owner_permissions (p q : Profile) (rq : Request) :
  same_but_rules p q ->
  (ob_uid (rq_object rq) = rq_fsuid rq ->
   (forall fr, select_perms rq fr = fr_owner fr) /\
   (same_rules_for fr_owner p q ->
    forall k perm, perm_decide p rq k perm = perm_decide q rq k perm)) /\
  (ob_uid (rq_object rq) <> rq_fsuid rq ->
   (forall fr, select_perms rq fr = fr_other fr) /\
   (same_rules_for fr_other p q ->
    forall k perm, perm_decide p rq k perm = perm_decide q rq k perm)).
Proof.
  intros Hb. split; intros Hu.
  - assert (Hs : forall fr, select_perms rq fr = fr_owner fr).
    { intros fr. unfold select_perms. rewrite Hu, Nat.eqb_refl. reflexivity. }
    split; [exact Hs|]. intros Hr. apply same_decision; [exact Hb|].
    exact (same_entry fr_owner p q rq Hs Hr).
  - assert (Hs : forall fr, select_perms rq fr = fr_other fr).
    { intros fr. unfold select_perms.
      rewrite (proj2 (Nat.eqb_neq _ _) Hu). reflexivity. }
    split; [exact Hs|]. intros Hr. apply same_decision; [exact Hb|].
    exact (same_entry fr_other p q rq Hs Hr).
Qed.

(* P11, for a profile whose mode makes its rules decide. *)
Theorem link_two_matches (p : Profile) (rq : Request) (k : LookupKind) :
  denying (pf_mode p) = true ->
  class_mediated p rq = true ->
  In PermL (rq_perms rq) ->
  profile_passes rq k p = true ->
  In PermL (pe_allow (entry_at p rq k [rq_name rq])) /\
  exists t, rq_target rq = Some t /\
    In PermL (pe_allow (entry_at p rq k [rq_name rq; t])).
Proof.
  intros Hm Hc Hl Hp. rewrite passes_not_denied in Hp. specialize (Hp _ Hl).
  destruct (rules_allow p rq k PermL) eqn:Ha.
  - unfold rules_allow, matched_entries in Ha. simpl in Ha.
    apply andb_true_iff in Ha. destruct Ha as [H1 H2].
    apply mem_perm_in in H1. split; [exact H1|].
    destruct (rq_target rq) as [t|]; simpl in H2.
    + rewrite andb_true_r in H2. apply mem_perm_in in H2. eauto.
    + discriminate.
  - exfalso. apply Hp. apply (default_denial p rq k PermL Hm Ha). exact Hc.
Qed.

(* P12. The first half is about a class without rules, in the modes that deny
   what is unspecified. The second is about any class that is not marked,
   whatever rules the profile has, in every mode under which rules decide. *)
Theorem mediated_class_without_rules (p : Profile) (rq : Request)
    (k : LookupKind) (perm : Perm) :
  (denying (pf_mode p) = true ->
   (forall key, rk_class key = rq_class rq -> pf_rules p key = None) ->
   pf_mediates p (rq_class rq) = true \/ rq_forced rq = true ->
   dc_verdict (perm_decide p rq k perm) = VDenied) /\
  (pf_mode p <> MUnconfined -> pf_mode p <> MNoexec ->
   pf_mediates p (rq_class rq) = false -> rq_forced rq = false ->
   dc_verdict (perm_decide p rq k perm) = VIgnored).
Proof.
  split.
  - intros Hm Hn Hc. apply default_denial; [exact Hm| |].
    + unfold rules_allow, matched_entries, entry_at.
      rewrite (Hn (key_of rq k [rq_name rq]) eq_refl). reflexivity.
    + unfold class_mediated. apply orb_true_iff. exact Hc.
  - intros U N H1 H2.
    assert (E : perm_decide p rq k perm = rules_decision p rq k perm)
      by (unfold perm_decide; destruct (pf_mode p); congruence).
    rewrite E. unfold rules_decision, class_mediated. rewrite H1, H2. reflexivity.
Qed.

Lemma audit_decision_logged (p : Profile) (rq : Request) (k : LookupKind)
    (perm : Perm) :
  pf_mode p = MAudit -> dc_logged (perm_decide p rq k perm) = true.
Proof.
  intros Hm. unfold perm_decide, rules_decision. rewrite Hm. simpl.
  destruct (class_mediated p rq), (rules_deny p rq k perm),
    (rules_allow p rq k perm); reflexivity.
Qed.

Lemma unconfined_passes (p : Profile) (rq : Request) (k : LookupKind) :
  pf_mode p = MUnconfined -> profile_passes rq k p = true.
Proof.
  intros Hm. apply passes_not_denied. intros perm _.
  unfold perm_decide. rewrite Hm. discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* The security module framework.                                      *)

Inductive LsmModule : Type :=
  | ModAppArmor
  | ModOther (n : nat).

Definition lsm_eqb (a b : LsmModule) : bool :=
  match a, b with
  | ModAppArmor, ModAppArmor => true
  | ModOther n, ModOther m => Nat.eqb n m
  | _, _ => false
  end.

(* A hook of a module, by number. *)
Definition HookEntry : Type := (LsmModule * nat)%type.

Definition hook_eqb (a b : HookEntry) : bool :=
  lsm_eqb (fst a) (fst b) && Nat.eqb (snd a) (snd b).

(* What the framework may do to the table of registered hooks. *)
Inductive FrameworkEvent : Type :=
  | FwRegister (h : HookEntry)
  | FwRemove (h : HookEntry).

Definition framework_apply (e : FrameworkEvent) (t : list HookEntry)
    : list HookEntry :=
  match e with
  | FwRegister h => t ++ [h]
  | FwRemove h => filter (fun x => negb (hook_eqb h x)) t
  end.

(* A3: the framework has no mechanism to remove a registered hook. *)
Definition I3 (e : FrameworkEvent) : Prop := forall h, e <> FwRemove h.

Theorem I3_assumes : Assumes I3.
Proof.
  split.
  - exists (FwRegister (ModAppArmor, 0)). intros h. discriminate.
  - exists (FwRemove (ModAppArmor, 0)). intros H.
    exact (H (ModAppArmor, 0) eq_refl).
Qed.

(* One visit of the framework to a critical point: the configured order of
   the modules, and the modules whose hooks it called, in the order called. *)
Record HookCall : Type := {
  hc_order : list LsmModule;
  hc_calls : list LsmModule }.

Inductive Subsequence {A : Type} : list A -> list A -> Prop :=
  | Sub_nil (m : list A) : Subsequence [] m
  | Sub_take (x : A) (l m : list A) :
      Subsequence l m -> Subsequence (x :: l) (x :: m)
  | Sub_skip (x : A) (l m : list A) :
      Subsequence l m -> Subsequence l (x :: m).

(* A2: the hooks are called in the configured order of the modules. A module
   may have no hook at a point, and the calls may stop before the end. *)
Definition I2 (c : HookCall) : Prop := Subsequence (hc_calls c) (hc_order c).

Theorem I2_assumes : Assumes I2.
Proof.
  split.
  - exists {| hc_order := []; hc_calls := [] |}. constructor.
  - exists {| hc_order := []; hc_calls := [ModAppArmor] |}. intros H.
    unfold I2 in H. simpl in H. inversion H.
Qed.

(* ------------------------------------------------------------------ *)
(* The check, as a state machine.                                      *)

(* How the access was decided within one namespace. *)
Inductive Route : Type :=
  | ByImplicit
  | ByExplicit
  | ByPath
  | ByDisconnected.

Record NsResult : Type := {
  nr_ns : NsPath;
  nr_route : Route;
  nr_ok : bool }.

(* The lookup whose rules decided. The implicit label is derived from the
   access path rules, so behind the short cut it is the path lookup, made by
   the full check that put the profile in that label. *)
Definition route_kind (r : Route) : LookupKind :=
  match r with
  | ByImplicit => KPath
  | ByExplicit => KLabel
  | ByPath => KPath
  | ByDisconnected => KDisconnected
  end.

Inductive Phase : Type :=
  | PhLabel
  | PhExplicit
  | PhPath
  | PhFinished (granted : bool).

Record LogRecord : Type := {
  lg_req : Request;
  lg_profile : Profile;
  lg_perm : Perm;
  lg_verdict : Verdict }.

(* rn_todo: the namespaces of the labelling still to check, the current one
   first. rn_dac: what the standard Linux permissions say of the access.
   rn_log: the log records that this check wrote, not those of earlier ones. *)
Record Run : Type := {
  rn_task : list Profile;
  rn_req : Request;
  rn_dac : bool;
  rn_todo : list NsPath;
  rn_phase : Phase;
  rn_results : list NsResult;
  rn_log : list LogRecord }.

(* cs_implicit is the implicit label of the objects: the profiles for which
   an access was found by a full check of its path. *)
Record CheckState : Type := {
  cs_order : list LsmModule;
  cs_hooks : list HookEntry;
  cs_implicit : list (Request * Profile);
  cs_run : option Run;
  cs_log : list LogRecord }.

Inductive PathLookup : Type :=
  | Connected
  | Disconnected.

Inductive CheckAction : Type :=
  | AStart (ps : list Profile) (rq : Request) (dac : bool)
           (calls : list LsmModule)
  | ACheckLabel
  | ACheckExplicit
  | ACheckPath (found : PathLookup)
  | AFramework (e : FrameworkEvent).

Definition prof_ns (p : Profile) : NsPath := pid_ns (pf_id p).

Definition members (n : NsPath) (ps : list Profile) : list Profile :=
  filter (fun p => ns_eqb (prof_ns p) n) ps.

Definition path_kind (l : PathLookup) : LookupKind :=
  match l with
  | Connected => KPath
  | Disconnected => KDisconnected
  end.

Definition path_route (l : PathLookup) : Route :=
  match l with
  | Connected => ByPath
  | Disconnected => ByDisconnected
  end.

Definition log_of (rq : Request) (p : Profile) (perm : Perm) (d : Decision)
    : list LogRecord :=
  if dc_logged d
  then [{| lg_req := rq;
           lg_profile := p;
           lg_perm := perm;
           lg_verdict := dc_verdict d |}]
  else [].

(* What a lookup by every profile of a namespace logs. *)
Definition check_log (rq : Request) (k : LookupKind) (ps : list Profile)
    : list LogRecord :=
  flat_map (fun p =>
    flat_map (fun perm => log_of rq p perm (perm_decide p rq k perm))
      (rq_perms rq)) ps.

(* What the short cut logs: it spares the lookup that decides, not the log.
   Each access is logged as the full check that filled the implicit label
   logged it: all of them in audit mode, those the rules leave unspecified in
   complain mode, and those the rules force to be audited. *)
Definition short_log (rq : Request) (ps : list Profile) : list LogRecord :=
  check_log rq (route_kind ByImplicit) ps.

Definition start_run (ps : list Profile) (rq : Request) (dac : bool) : Run :=
  {| rn_task := ps;
     rn_req := rq;
     rn_dac := dac;
     rn_todo := nodup ns_dec (map prof_ns ps);
     rn_phase := PhLabel;
     rn_results := [];
     rn_log := [] |}.

Definition set_phase (r : Run) (ph : Phase) : Run :=
  {| rn_task := rn_task r;
     rn_req := rn_req r;
     rn_dac := rn_dac r;
     rn_todo := rn_todo r;
     rn_phase := ph;
     rn_results := rn_results r;
     rn_log := rn_log r |}.

(* Record the result of a namespace and what was logged for it, and go on
   with the rest. The access is granted if every namespace granted it. *)
Definition conclude (r : Run) (rest : list NsPath) (res : NsResult)
    (log : list LogRecord) : Run :=
  {| rn_task := rn_task r;
     rn_req := rn_req r;
     rn_dac := rn_dac r;
     rn_todo := rest;
     rn_phase :=
       match rest with
       | [] => PhFinished (forallb nr_ok (res :: rn_results r))
       | _ :: _ => PhLabel
       end;
     rn_results := res :: rn_results r;
     rn_log := log ++ rn_log r |}.

Definition with_run (s : CheckState) (r : Run) (grants : list (Request * Profile))
    (log : list LogRecord) : CheckState :=
  {| cs_order := cs_order s;
     cs_hooks := cs_hooks s;
     cs_implicit := grants ++ cs_implicit s;
     cs_run := Some r;
     cs_log := log ++ cs_log s |}.

(* The end of the check of one namespace: its result, what it adds to the
   implicit label of the object, and what it logs. *)
Definition end_namespace (s : CheckState) (r : Run) (rest : list NsPath)
    (res : NsResult) (grants : list (Request * Profile)) (log : list LogRecord)
    : CheckState :=
  with_run s (conclude r rest res log) grants log.

Definition with_hooks (s : CheckState) (t : list HookEntry) : CheckState :=
  {| cs_order := cs_order s;
     cs_hooks := t;
     cs_implicit := cs_implicit s;
     cs_run := cs_run s;
     cs_log := cs_log s |}.

Definition no_check_running (s : CheckState) : Prop :=
  forall r, cs_run s = Some r -> exists g, rn_phase r = PhFinished g.

(* The labelling of the task, within one namespace, is a subset of the
   implicit label of the object. *)
Definition within_implicit (s : CheckState) (r : Run) (n : NsPath) : Prop :=
  forall p, In p (members n (rn_task r)) -> In (rn_req r, p) (cs_implicit s).

Definition path_grants (found : PathLookup) (r : Run) (n : NsPath)
    : list (Request * Profile) :=
  match found with
  | Connected =>
      if stack_passes (rn_req r) KPath (members n (rn_task r))
      then map (fun p => (rn_req r, p)) (members n (rn_task r))
      else []
  | Disconnected => []
  end.

Inductive check_step : CheckState -> CheckAction -> CheckState -> Prop :=
  | CS_start (s : CheckState) (ps : list Profile) (rq : Request) (dac : bool)
        (calls : list LsmModule) (h : nat) :
      I2 {| hc_order := cs_order s; hc_calls := calls |} ->
      In ModAppArmor calls ->
      In (ModAppArmor, h) (cs_hooks s) ->
      ps <> [] ->
      no_check_running s ->
      check_step s (AStart ps rq dac calls)
        (with_run s (start_run ps rq dac) [] [])
  | CS_label_hit (s : CheckState) (r : Run) (n : NsPath) (rest : list NsPath) :
      cs_run s = Some r ->
      rn_phase r = PhLabel ->
      rn_todo r = n :: rest ->
      within_implicit s r n ->
      check_step s ACheckLabel
        (end_namespace s r rest
           {| nr_ns := n; nr_route := ByImplicit; nr_ok := true |}
           [] (short_log (rn_req r) (members n (rn_task r))))
  | CS_label_miss (s : CheckState) (r : Run) (n : NsPath) (rest : list NsPath) :
      cs_run s = Some r ->
      rn_phase r = PhLabel ->
      rn_todo r = n :: rest ->
      ~ within_implicit s r n ->
      check_step s ACheckLabel (with_run s (set_phase r PhExplicit) [] [])
  | CS_explicit_hit (s : CheckState) (r : Run) (n : NsPath)
        (rest : list NsPath) :
      cs_run s = Some r ->
      rn_phase r = PhExplicit ->
      rn_todo r = n :: rest ->
      ob_explicit (rq_object (rn_req r)) <> None ->
      stack_passes (rn_req r) KLabel (members n (rn_task r)) = true ->
      check_step s ACheckExplicit
        (end_namespace s r rest
           {| nr_ns := n; nr_route := ByExplicit; nr_ok := true |}
           [] (check_log (rn_req r) KLabel (members n (rn_task r))))
  | CS_explicit_miss (s : CheckState) (r : Run) (n : NsPath)
        (rest : list NsPath) :
      cs_run s = Some r ->
      rn_phase r = PhExplicit ->
      rn_todo r = n :: rest ->
      ob_explicit (rq_object (rn_req r)) = None \/
      stack_passes (rn_req r) KLabel (members n (rn_task r)) = false ->
      check_step s ACheckExplicit (with_run s (set_phase r PhPath) [] [])
  | CS_path (s : CheckState) (r : Run) (n : NsPath) (rest : list NsPath)
        (found : PathLookup) :
      cs_run s = Some r ->
      rn_phase r = PhPath ->
      rn_todo r = n :: rest ->
      check_step s (ACheckPath found)
        (end_namespace s r rest
           {| nr_ns := n;
              nr_route := path_route found;
              nr_ok := stack_passes (rn_req r) (path_kind found)
                         (members n (rn_task r)) |}
           (path_grants found r n)
           (check_log (rn_req r) (path_kind found) (members n (rn_task r))))
  | CS_framework (s : CheckState) (e : FrameworkEvent) :
      I3 e ->
      check_step s (AFramework e) (with_hooks s (framework_apply e (cs_hooks s))).

Definition check_init (s : CheckState) : Prop :=
  cs_hooks s = [] /\ cs_implicit s = [] /\ cs_run s = None /\ cs_log s = [].

Definition PermissionCheckSystem : System :=
  {| State := CheckState;
     Action := CheckAction;
     init := check_init;
     step := check_step |}.

(* The whole access: the standard Linux permissions, and this system. *)
Definition effective_access (r : Run) : bool :=
  match rn_phase r with
  | PhFinished g => rn_dac r && g
  | _ => false
  end.

(* ------------------------------------------------------------------ *)
(* The invariants.                                                     *)

(* Profile p allows the request by the lookup k: that lookup refused no
   requested permission. A class that p does not mediate it ignores, so that
   it raises no objection (P12). The label lookup applies to explicitly
   labelled objects only. *)
Definition profile_allows (rq : Request) (k : LookupKind) (p : Profile) : Prop :=
  (k = KLabel -> ob_explicit (rq_object rq) <> None) /\
  forall perm, In perm (rq_perms rq) ->
    dc_verdict (perm_decide p rq k perm) <> VDenied.

(* The check r itself wrote, in the log, the verdict v of profile p on perm.
   A record of an earlier check of the same request does not count. *)
Definition logged_in (s : CheckState) (r : Run) (p : Profile) (perm : Perm)
    (v : Verdict) : Prop :=
  exists g, In g (rn_log r) /\ In g (cs_log s) /\ lg_req g = rn_req r /\
    lg_profile g = p /\ lg_perm g = perm /\ lg_verdict g = v.

(* P4. *)
Definition audit_logs_all (s : CheckState) : Prop :=
  forall r g p perm, cs_run s = Some r -> rn_phase r = PhFinished g ->
    In p (rn_task r) -> pf_mode p = MAudit -> In perm (rq_perms (rn_req r)) ->
    exists v, logged_in s r p perm v.

(* The part of P2 that is about a whole check. A finished check has a result
   for the namespace of each profile of the task in a mode that denies what is
   unspecified; and each requested permission that the rules of the profile
   leave unspecified, in the lookup by which that result was reached, was
   denied by the profile and logged by this check, unless the entry silences
   it. *)
Definition denied_logged (s : CheckState) : Prop :=
  forall r g p, cs_run s = Some r -> rn_phase r = PhFinished g ->
    In p (rn_task r) -> denying (pf_mode p) = true ->
    class_mediated p (rn_req r) = true ->
    exists res, In res (rn_results r) /\ nr_ns res = prof_ns p /\
      forall perm, In perm (rq_perms (rn_req r)) ->
        unspecified p (rn_req r) (route_kind (nr_route res)) perm ->
        logged_in s r p perm VDenied \/
        rules_quiet p (rn_req r) (route_kind (nr_route res)) perm = true.

(* The part of P3 that is about a whole check. A finished check has a result
   for the namespace of each profile of the task that is in complain mode;
   and each requested permission that the rules of the profile leave
   unspecified, in the lookup by which that result was reached, was allowed
   by the profile and logged by this check, on the short cut too. *)
Definition complain_logged (s : CheckState) : Prop :=
  forall r g p, cs_run s = Some r -> rn_phase r = PhFinished g ->
    In p (rn_task r) -> pf_mode p = MComplain ->
    class_mediated p (rn_req r) = true ->
    exists res, In res (rn_results r) /\ nr_ns res = prof_ns p /\
      forall perm, In perm (rq_perms (rn_req r)) ->
        unspecified p (rn_req r) (route_kind (nr_route res)) perm ->
        logged_in s r p perm VAllowed.

(* P7. *)
Definition unconfined_unrestricted (s : CheckState) : Prop :=
  forall r g, cs_run s = Some r -> label_unconfined (rn_task r) = true ->
    rn_phase r = PhFinished g -> g = true /\ effective_access r = rn_dac r.

(* P8. Every profile allows the request, by the lookup that decided for its
   namespace. *)
Definition stack_intersection (s : CheckState) : Prop :=
  forall r p, cs_run s = Some r -> rn_phase r = PhFinished true ->
    In p (rn_task r) ->
    exists res, In res (rn_results r) /\ nr_ns res = prof_ns p /\
      nr_ok res = true /\
      profile_allows (rn_req r) (route_kind (nr_route res)) p.

(* P9. The implicit label holds a profile only after a full check of the
   path allowed it the access; the comparison is made for the members of one namespace. *)
Definition short_cut_sound (s : CheckState) : Prop :=
  forall r res, cs_run s = Some r -> In res (rn_results r) ->
    nr_route res = ByImplicit ->
    forall p, In p (rn_task r) -> prof_ns p = nr_ns res ->
      In (rn_req r, p) (cs_implicit s) /\ profile_allows (rn_req r) KPath p.

(* The decision of profile p on perm by the lookup that gave the result. *)
Definition route_decision (r : Run) (res : NsResult) (p : Profile) (perm : Perm)
    : Decision :=
  perm_decide p (rn_req r) (route_kind (nr_route res)) perm.

(* What a check knows of a namespace it is done with: among the rest, that it
   logged every decision that is to be logged, with its verdict. *)
Definition result_ok (s : CheckState) (r : Run) (res : NsResult) : Prop :=
  (label_unconfined (rn_task r) = true -> nr_ok res = true) /\
  forall p, In p (rn_task r) -> prof_ns p = nr_ns res ->
    (nr_ok res = true ->
       profile_allows (rn_req r) (route_kind (nr_route res)) p) /\
    (nr_route res = ByImplicit -> In (rn_req r, p) (cs_implicit s)) /\
    (forall perm, In perm (rq_perms (rn_req r)) ->
       dc_logged (route_decision r res p perm) = true ->
       logged_in s r p perm (dc_verdict (route_decision r res p perm))).

Definition run_ok (s : CheckState) (r : Run) : Prop :=
  (forall p, In p (rn_task r) ->
     In (prof_ns p) (rn_todo r) \/
     exists res, In res (rn_results r) /\ nr_ns res = prof_ns p) /\
  (forall g, rn_phase r = PhFinished g ->
     rn_todo r = [] /\ g = forallb nr_ok (rn_results r)) /\
  (forall res, In res (rn_results r) -> result_ok s r res).

Definition check_inv (s : CheckState) : Prop :=
  (forall rq p, In (rq, p) (cs_implicit s) -> profile_allows rq KPath p) /\
  (forall r, cs_run s = Some r -> run_ok s r).

Lemma members_in (n : NsPath) (ps : list Profile) (p : Profile) :
  In p (members n ps) <-> In p ps /\ prof_ns p = n.
Proof. unfold members. rewrite filter_In, ns_eqb_eq. reflexivity. Qed.

Lemma stack_passes_allows (rq : Request) (k : LookupKind) (ps : list Profile)
    (p : Profile) :
  (k = KLabel -> ob_explicit (rq_object rq) <> None) ->
  stack_passes rq k ps = true -> In p ps -> profile_allows rq k p.
Proof.
  intros Hk Hs Hp. unfold stack_passes in Hs. rewrite forallb_forall in Hs.
  split; [exact Hk|]. apply passes_not_denied. apply Hs. exact Hp.
Qed.

Lemma unconfined_stack_passes (rq : Request) (k : LookupKind) (n : NsPath)
    (ps : list Profile) :
  label_unconfined ps = true -> stack_passes rq k (members n ps) = true.
Proof.
  intros H. unfold label_unconfined in H. rewrite forallb_forall in H.
  unfold stack_passes. apply forallb_forall. intros p Hp.
  apply members_in in Hp. destruct Hp as [Hp _].
  apply unconfined_passes. apply mode_eqb_eq. exact (H p Hp).
Qed.

Lemma check_log_all (rq : Request) (k : LookupKind) (ps : list Profile)
    (p : Profile) (perm : Perm) :
  In p ps -> In perm (rq_perms rq) ->
  dc_logged (perm_decide p rq k perm) = true ->
  exists g, In g (check_log rq k ps) /\ lg_req g = rq /\ lg_profile g = p /\
    lg_perm g = perm /\ lg_verdict g = dc_verdict (perm_decide p rq k perm).
Proof.
  intros Hp Hq Hd.
  exists {| lg_req := rq;
            lg_profile := p;
            lg_perm := perm;
            lg_verdict := dc_verdict (perm_decide p rq k perm) |}.
  split; [|auto]. apply in_flat_map. exists p. split; [exact Hp|].
  apply in_flat_map. exists perm. split; [exact Hq|].
  unfold log_of. rewrite Hd. left. reflexivity.
Qed.

Lemma route_kind_path (found : PathLookup) :
  route_kind (path_route found) = path_kind found.
Proof. destruct found; reflexivity. Qed.

Lemma result_ok_mono (s : CheckState) (r r' r'' : Run) (gr : list (Request * Profile))
    (lg : list LogRecord) (res : NsResult) :
  rn_task r' = rn_task r -> rn_req r' = rn_req r ->
  incl (rn_log r) (rn_log r') ->
  result_ok s r res -> result_ok (with_run s r'' gr lg) r' res.
Proof.
  intros Ht Hq Hi [Hu H]. unfold result_ok, logged_in, route_decision.
  rewrite Ht, Hq.
  split; [exact Hu|]. intros p Hp Hn. destruct (H p Hp Hn) as [H1 [H2 H3]].
  split; [exact H1|]. split.
  - intros Hr. simpl. apply in_or_app. right. exact (H2 Hr).
  - intros perm Hx Hd. destruct (H3 perm Hx Hd) as [g [Hg [Hs Hrest]]].
    exists g. split; [exact (Hi g Hg)|]. split; [|exact Hrest].
    simpl. apply in_or_app. right. exact Hs.
Qed.

Lemma run_ok_phase (s : CheckState) (r : Run) (ph : Phase) :
  (forall g, ph <> PhFinished g) -> run_ok s r ->
  run_ok (with_run s (set_phase r ph) [] []) (set_phase r ph).
Proof.
  intros Hph [H1 [H2 H3]]. split; [exact H1|]. split.
  - intros g Hg. simpl in Hg. exfalso. exact (Hph g Hg).
  - intros res Hres. apply result_ok_mono with (r := r); try reflexivity.
    + apply incl_refl.
    + apply H3. exact Hres.
Qed.

Lemma run_ok_conclude (s : CheckState) (r : Run) (n : NsPath)
    (rest : list NsPath) (res : NsResult) (gr : list (Request * Profile))
    (lg : list LogRecord) :
  run_ok s r -> rn_todo r = n :: rest -> nr_ns res = n ->
  (label_unconfined (rn_task r) = true -> nr_ok res = true) ->
  (nr_ok res = true -> forall p, In p (members n (rn_task r)) ->
     profile_allows (rn_req r) (route_kind (nr_route res)) p) ->
  (nr_route res = ByImplicit -> within_implicit s r n) ->
  lg = check_log (rn_req r) (route_kind (nr_route res))
         (members n (rn_task r)) ->
  run_ok (end_namespace s r rest res gr lg) (conclude r rest res lg).
Proof.
  unfold end_namespace. intros [H1 [H2 H3]] Ht Hn Hu Ha Hi Hl. split; [|split].
  - intros p Hp. simpl in Hp. destruct (H1 p Hp) as [Hin|[x [Hx Hxn]]].
    + rewrite Ht in Hin. destruct Hin as [E|Hin].
      * right. exists res. split; [left; reflexivity|]. rewrite Hn. exact E.
      * left. exact Hin.
    + right. exists x. split; [right; exact Hx|exact Hxn].
  - intros g Hg. simpl in Hg. simpl. destruct rest as [|m rest'].
    + injection Hg as <-. split; reflexivity.
    + discriminate.
  - intros x Hx. simpl in Hx. destruct Hx as [<-|Hx].
    + split; [exact Hu|]. intros p Hp Hpn. simpl in Hp.
      assert (Hm : In p (members n (rn_task r))).
      { apply members_in. split; [exact Hp|]. rewrite Hpn. exact Hn. }
      split; [intros Hok; exact (Ha Hok p Hm)|]. split.
      * intros Hr. simpl. apply in_or_app. right. exact (Hi Hr p Hm).
      * intros perm Hperm Hd.
        destruct (check_log_all (rn_req r) (route_kind (nr_route res)) _
          p perm Hm Hperm Hd) as [g [Hg Hr]].
        rewrite <- Hl in Hg. exists g.
        split; [simpl; apply in_or_app; left; exact Hg|].
        split; [simpl; apply in_or_app; left; exact Hg|exact Hr].
    + apply result_ok_mono with (r := r); try reflexivity.
      * simpl. apply incl_appr. apply incl_refl.
      * apply H3. exact Hx.
Qed.

Lemma check_inv_inductive : InductiveInv PermissionCheckSystem check_inv.
Proof.
  split.
  - intros s [_ [Hi [Hr _]]]. split.
    + intros rq p H. rewrite Hi in H. destruct H.
    + intros r H. rewrite Hr in H. discriminate.
  - intros s a s' [HI HR] Hst. simpl in Hst.
    destruct Hst as
      [ s ps rq dac calls h HA HB HC HD HE
      | s r n rest Hr Hph Ht Hw
      | s r n rest Hr Hph Ht Hw
      | s r n rest Hr Hph Ht Hx Hp
      | s r n rest Hr Hph Ht Hx
      | s r n rest found Hr Hph Ht
      | s e He ].
    + split; [exact HI|]. intros r Hr. simpl in Hr. injection Hr as <-.
      split; [|split].
      * intros p Hp. left. simpl. apply nodup_In. apply in_map. exact Hp.
      * intros g Hg. discriminate.
      * intros res Hres. destruct Hres.
    + split; [exact HI|]. intros r' Hr'. simpl in Hr'. injection Hr' as <-.
      apply run_ok_conclude with (n := n); auto.
    + split; [exact HI|]. intros r' Hr'. simpl in Hr'. injection Hr' as <-.
      apply run_ok_phase; [discriminate|]. apply HR. exact Hr.
    + split; [exact HI|]. intros r' Hr'. simpl in Hr'. injection Hr' as <-.
      apply run_ok_conclude with (n := n); auto.
      * intros _ p Hpm. simpl. eapply stack_passes_allows; eauto.
      * intros H. discriminate.
    + split; [exact HI|]. intros r' Hr'. simpl in Hr'. injection Hr' as <-.
      apply run_ok_phase; [discriminate|]. apply HR. exact Hr.
    + assert (Hk : path_kind found = KLabel ->
                   ob_explicit (rq_object (rn_req r)) <> None)
        by (destruct found; discriminate).
      split.
      * intros rq p Hin. simpl in Hin. apply in_app_or in Hin.
        destruct Hin as [Hin|Hin]; [|apply HI; exact Hin].
        unfold path_grants in Hin. destruct found; [|destruct Hin].
        destruct (stack_passes (rn_req r) KPath (members n (rn_task r))) eqn:E;
          [|destruct Hin].
        apply in_map_iff in Hin. destruct Hin as [q [Eq Hq]].
        injection Eq as <- <-. eapply stack_passes_allows; eauto.
      * intros r' Hr'. simpl in Hr'. injection Hr' as <-.
        apply run_ok_conclude with (n := n); auto.
        -- intros Hu. apply unconfined_stack_passes. exact Hu.
        -- intros Hok p Hpm. simpl in Hok. cbn [nr_route].
           rewrite route_kind_path. eapply stack_passes_allows; eauto.
        -- intros H. destruct found; discriminate.
        -- cbn [nr_route]. rewrite route_kind_path. reflexivity.
    + split; [exact HI|]. exact HR.
Qed.

Lemma check_inv_holds : Invariant PermissionCheckSystem check_inv.
Proof. apply invariant_of_inductive. exact check_inv_inductive. Qed.

Lemma finished_member (s : CheckState) (r : Run) (g : bool) (p : Profile) :
  run_ok s r -> rn_phase r = PhFinished g -> In p (rn_task r) ->
  exists res, In res (rn_results r) /\ nr_ns res = prof_ns p.
Proof.
  intros [H1 [H2 _]] Hg Hp. destruct (H2 g Hg) as [Ht _].
  destruct (H1 p Hp) as [H|H]; [|exact H]. rewrite Ht in H. destruct H.
Qed.

Theorem audit_logs_all_holds : Invariant PermissionCheckSystem audit_logs_all.
Proof.
  intros s Hs r g p perm Hr Hg Hp Hm Hq.
  destruct (check_inv_holds s Hs) as [_ HR]. specialize (HR r Hr).
  destruct (finished_member s r g p HR Hg Hp) as [res [Hres Hn]].
  destruct HR as [_ [_ H3]]. destruct (H3 res Hres) as [_ H].
  destruct (H p Hp (eq_sym Hn)) as [_ [_ Hl]]. eexists. apply (Hl perm Hq).
  apply audit_decision_logged. exact Hm.
Qed.

Theorem denied_logged_holds : Invariant PermissionCheckSystem denied_logged.
Proof.
  intros s Hs r g p Hr Hg Hp Hm Hc.
  destruct (check_inv_holds s Hs) as [_ HR]. specialize (HR r Hr).
  destruct (finished_member s r g p HR Hg Hp) as [res [Hres Hn]].
  exists res. split; [exact Hres|]. split; [exact Hn|]. intros perm Hq Hx.
  destruct HR as [_ [_ H3]]. destruct (H3 res Hres) as [_ H].
  destruct (H p Hp (eq_sym Hn)) as [_ [_ Hl]].
  destruct (denied_decision p _ _ perm Hm Hc Hx) as [Hv [Hd|Hd]];
    [left|right; exact Hd].
  specialize (Hl perm Hq Hd). unfold route_decision in Hl. rewrite Hv in Hl.
  exact Hl.
Qed.

(* P2: of a decision, and of every check that finished, on every route. *)
Theorem denials_logged :
  (forall p rq k perm, denying (pf_mode p) = true ->
     class_mediated p rq = true ->
     unspecified p rq k perm ->
     dc_verdict (perm_decide p rq k perm) = VDenied /\
     (dc_logged (perm_decide p rq k perm) = true \/
      rules_quiet p rq k perm = true)) /\
  Invariant PermissionCheckSystem denied_logged.
Proof. split; [exact denied_decision|exact denied_logged_holds]. Qed.

Theorem complain_logged_holds : Invariant PermissionCheckSystem complain_logged.
Proof.
  intros s Hs r g p Hr Hg Hp Hm Hc.
  destruct (check_inv_holds s Hs) as [_ HR]. specialize (HR r Hr).
  destruct (finished_member s r g p HR Hg Hp) as [res [Hres Hn]].
  exists res. split; [exact Hres|]. split; [exact Hn|]. intros perm Hq Hx.
  destruct HR as [_ [_ H3]]. destruct (H3 res Hres) as [_ H].
  destruct (H p Hp (eq_sym Hn)) as [_ [_ Hl]].
  destruct (complain_decision p _ _ perm Hm Hc Hx) as [Hv Hd].
  specialize (Hl perm Hq Hd). unfold route_decision in Hl. rewrite Hv in Hl.
  exact Hl.
Qed.

(* P3: of a decision, and of every check that finished, on every route. *)
Theorem complain_logs :
  (forall p rq k perm, pf_mode p = MComplain ->
     class_mediated p rq = true ->
     unspecified p rq k perm ->
     dc_verdict (perm_decide p rq k perm) = VAllowed /\
     dc_logged (perm_decide p rq k perm) = true) /\
  Invariant PermissionCheckSystem complain_logged.
Proof. split; [exact complain_decision|exact complain_logged_holds]. Qed.

Theorem unconfined_unrestricted_holds :
  Invariant PermissionCheckSystem unconfined_unrestricted.
Proof.
  intros s Hs r g Hr Hu Hg.
  destruct (check_inv_holds s Hs) as [_ HR].
  destruct (HR r Hr) as [_ [H2 H3]]. destruct (H2 g Hg) as [_ E].
  assert (Hgt : g = true).
  { rewrite E. apply forallb_forall. intros res Hres.
    exact (proj1 (H3 res Hres) Hu). }
  split; [exact Hgt|]. unfold effective_access. rewrite Hg, Hgt.
  apply andb_true_r.
Qed.

Theorem stack_intersection_holds :
  Invariant PermissionCheckSystem stack_intersection.
Proof.
  intros s Hs r p Hr Hg Hp.
  destruct (check_inv_holds s Hs) as [_ HR]. specialize (HR r Hr).
  destruct (finished_member s r true p HR Hg Hp) as [res [Hres Hn]].
  destruct HR as [_ [H2 H3]]. destruct (H2 true Hg) as [_ E].
  symmetry in E. rewrite forallb_forall in E.
  destruct (H3 res Hres) as [_ H]. exists res. split; [exact Hres|].
  split; [exact Hn|]. split; [exact (E res Hres)|].
  apply (H p Hp (eq_sym Hn)). exact (E res Hres).
Qed.

Theorem short_cut_sound_holds : Invariant PermissionCheckSystem short_cut_sound.
Proof.
  intros s Hs r res Hr Hres Hroute p Hp Hn.
  destruct (check_inv_holds s Hs) as [HI HR].
  destruct (HR r Hr) as [_ [_ H3]]. destruct (H3 res Hres) as [_ H].
  destruct (H p Hp Hn) as [_ [Hin _]]. specialize (Hin Hroute).
  split; [exact Hin|]. apply HI. exact Hin.
Qed.

(* P13. *)
Theorem hooks_stay_registered (s s' : CheckState) (h : nat) :
  Reachable PermissionCheckSystem s ->
  Steps PermissionCheckSystem (fun _ => True) s s' ->
  In (ModAppArmor, h) (cs_hooks s) -> In (ModAppArmor, h) (cs_hooks s').
Proof.
  intros _ Hs Hin. induction Hs as [|s t u a _ IH _ Hst]; [exact Hin|].
  specialize (IH Hin). simpl in Hst. destruct Hst; simpl; try exact IH.
  destruct e as [x|x].
  - simpl. apply in_or_app. left. exact IH.
  - exfalso. match goal with
      | H : I3 _ |- _ => exact (H x eq_refl)
    end.
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

Definition sample_profile (m : Mode) : Profile :=
  {| pf_id := default_of ns_root;
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := m;
     pf_mediates := fun _ => true;
     pf_rules := fun _ => None |}.

Definition sample_request : Request :=
  {| rq_class := ClFile;
     rq_name := "/etc/passwd"%string;
     rq_target := None;
     rq_perms := [PermR];
     rq_fsuid := 0;
     rq_object := {| ob_uid := 0; ob_explicit := None |};
     rq_forced := false |}.

Definition sample_finished (m : Mode) (g : bool) (route : Route) : CheckState :=
  {| cs_order := [ModAppArmor];
     cs_hooks := [];
     cs_implicit := [];
     cs_run := Some
       {| rn_task := [sample_profile m];
          rn_req := sample_request;
          rn_dac := true;
          rn_todo := [];
          rn_phase := PhFinished g;
          rn_results :=
            [{| nr_ns := ns_root; nr_route := route; nr_ok := g |}];
          rn_log := [] |};
     cs_log := [] |}.

Theorem audit_logs_all_excludes : Excludes audit_logs_all.
Proof.
  exists (sample_finished MAudit false ByPath). intros H.
  destruct (H _ false (sample_profile MAudit) PermR eq_refl eq_refl
    (or_introl eq_refl) eq_refl (or_introl eq_refl)) as [v [g [Hg _]]].
  destruct Hg.
Qed.

(* A check that ends refused and logs nothing is refused. *)
Theorem denied_logged_excludes : Excludes denied_logged.
Proof.
  exists (sample_finished MEnforce false ByPath). intros H.
  destruct (H _ false (sample_profile MEnforce) eq_refl eq_refl
    (or_introl eq_refl) eq_refl eq_refl) as [res [_ [_ K]]].
  destruct (K PermR (or_introl eq_refl) (conj eq_refl eq_refl))
    as [[g [Hg _]]|Hq]; [destruct Hg|discriminate].
Qed.

(* A check granted by the short cut that logs nothing is refused. *)
Theorem complain_logged_excludes : Excludes complain_logged.
Proof.
  exists (sample_finished MComplain true ByImplicit). intros H.
  destruct (H _ true (sample_profile MComplain) eq_refl eq_refl
    (or_introl eq_refl) eq_refl eq_refl) as [res [_ [_ K]]].
  destruct (K PermR (or_introl eq_refl) (conj eq_refl eq_refl)) as [g [Hg _]].
  destruct Hg.
Qed.

Theorem unconfined_unrestricted_excludes : Excludes unconfined_unrestricted.
Proof.
  exists (sample_finished MUnconfined false ByPath). intros H.
  destruct (H _ false eq_refl eq_refl eq_refl) as [E _]. discriminate.
Qed.

Theorem stack_intersection_excludes : Excludes stack_intersection.
Proof.
  exists (sample_finished MEnforce true ByPath). intros H.
  destruct (H _ (sample_profile MEnforce) eq_refl eq_refl (or_introl eq_refl))
    as [res [Hin [_ [_ [_ Hk]]]]].
  destruct Hin as [<-|[]].
  exact (Hk PermR (or_introl eq_refl) eq_refl).
Qed.

Theorem short_cut_sound_excludes : Excludes short_cut_sound.
Proof.
  exists (sample_finished MEnforce true ByImplicit). intros H.
  destruct (H _ _ eq_refl (or_introl eq_refl) eq_refl (sample_profile MEnforce)
    (or_introl eq_refl) eq_refl) as [Hin _].
  destruct Hin.
Qed.

Definition boot_state (t : list HookEntry) : CheckState :=
  {| cs_order := [ModAppArmor];
     cs_hooks := t;
     cs_implicit := [];
     cs_run := None;
     cs_log := [] |}.

Lemma boot_reachable : Reachable PermissionCheckSystem (boot_state []).
Proof. apply R_init. repeat split. Qed.

Lemma hooked_reachable :
  Reachable PermissionCheckSystem (boot_state [(ModAppArmor, 0)]).
Proof.
  apply (R_step PermissionCheckSystem (boot_state [])
    (AFramework (FwRegister (ModAppArmor, 0)))); [exact boot_reachable|].
  apply (CS_framework (boot_state []) (FwRegister (ModAppArmor, 0))).
  intros h. discriminate.
Qed.

Theorem I3_moves :
  Moves PermissionCheckSystem (fun a => exists e, a = AFramework e).
Proof.
  exists (boot_state []), (AFramework (FwRegister (ModAppArmor, 0))),
    (boot_state [(ModAppArmor, 0)]).
  split; [exact boot_reachable|]. split; [eexists; reflexivity|].
  apply (CS_framework (boot_state []) (FwRegister (ModAppArmor, 0))).
  intros h. discriminate.
Qed.

Theorem I2_moves :
  Moves PermissionCheckSystem
    (fun a => exists ps rq dac calls, a = AStart ps rq dac calls).
Proof.
  eexists (boot_state [(ModAppArmor, 0)]),
    (AStart [sample_profile MEnforce] sample_request true [ModAppArmor]), _.
  split; [exact hooked_reachable|]. split; [repeat eexists|].
  apply CS_start with (h := 0).
  - unfold I2. simpl. apply Sub_take. apply Sub_nil.
  - left. reflexivity.
  - left. reflexivity.
  - discriminate.
  - intros r H. discriminate.
Qed.
