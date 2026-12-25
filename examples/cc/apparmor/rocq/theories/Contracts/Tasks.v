(* The confinement of tasks (C6): the label of the current task, exec, profile
   change, hat change and stacking. *)
From Stdlib Require Import String List Arith Bool ZArith NArith Lia Strings.Byte.
From AppArmor Require Import Namespaces MatchEngine Contracts.Hooks.
From AppArmor Require Import Cleanroom DataModel PermissionCheck PolicyLoader Confinement.
From AppArmor Require Import Contracts.Base Contracts.Perms Contracts.Match.
From AppArmor Require Import Contracts.Spaces Contracts.Labels.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* The label of a task.                                                *)

Definition contract_cred_label : Contract :=
  functional 6 "cred_label" (option nat) (option nat) (fun l => l)
    (varies_on _ (Some 1) None is_some eq_refl eq_refl).
Definition contract_aa_current_raw_label : Contract :=
  functional 6 "aa_current_raw_label" (option nat) (option nat) (fun l => l)
    (varies_on _ (Some 1) None is_some eq_refl eq_refl).

(* The slot as it was, and the label: the slot afterwards. *)
Definition contract_set_cred_label : Contract :=
  functional 6 "set_cred_label" (option nat * option nat) (option nat) snd
    (varies_on _ (None, Some 1) (None, None) is_some eq_refl eq_refl).
Definition contract_task_ctx : Contract :=
  functional 6 "task_ctx" (nat * nat) nat (fun x => fst x + snd x)
    (varies_on _ (0, 0) (8, 0) (Nat.eqb 0) eq_refl eq_refl).

(* The newest version of the label that the credentials hold. *)
Definition contract_aa_get_newest_cred_label : Contract :=
  relates 6 "aa_get_newest_cred_label" (LoaderState * nat) nat newest_pre newest_post
    newest_binds.
Definition contract_aa_get_current_label : Contract :=
  relates 6 "aa_get_current_label" (LoaderState * nat) nat newest_pre newest_post
    newest_binds.
Definition contract_aa_get_task_label : Contract :=
  relates 6 "aa_get_task_label" (LoaderState * nat) nat newest_pre newest_post
    newest_binds.
Definition contract_aa_get_newest_cred_label_condref : Contract :=
  relates 6 "aa_get_newest_cred_label_condref" (LoaderState * nat) (nat * bool)
    newest_pre condref_post condref_binds.
Definition contract___begin_cred_crit_section : Contract :=
  relates 6 "__begin_cred_crit_section" (LoaderState * nat) (nat * bool) newest_pre
    condref_post condref_binds.
Definition contract___begin_current_label_crit_section : Contract :=
  relates 6 "__begin_current_label_crit_section" (LoaderState * nat) (nat * bool)
    newest_pre condref_post condref_binds.

(* The third part: the replacement of the stale label is queued. *)
Definition queued_post (x : LoaderState * nat) (r : nat * bool * bool) : Prop :=
  condref_post x (fst r) /\ snd r = is_stale (fst x) (snd x).

Lemma queued_binds : RelatesBinds newest_pre queued_post.
Proof.
  exists (setup_state, 0), (0, false, false), (setup_state, 1), (1, false, false).
  split; [apply setup_newest_pre; lia|]. split; [split; reflexivity|].
  split; [apply setup_newest_pre; lia|]. split; [split; reflexivity|].
  intros [H _]. discriminate.
Qed.

Definition contract_begin_current_label_crit_section : Contract :=
  relates 6 "begin_current_label_crit_section" (LoaderState * nat)
    (nat * bool * bool) newest_pre queued_post queued_binds.

(* The label that the credentials of the task hold afterwards, when they could
   be replaced. *)
Definition replaced_post (x : LoaderState * nat) (r : nat) : Prop :=
  r = newest_of (fst x) (snd x) \/ r = snd x.

Lemma replaced_binds : RelatesBinds newest_pre replaced_post.
Proof.
  exists (setup_state, 0), 0, (setup_state, 1), 1.
  split; [apply setup_newest_pre; lia|]. split; [left; reflexivity|].
  split; [apply setup_newest_pre; lia|]. split; [left; reflexivity|].
  intros [H|H]; discriminate.
Qed.

Definition contract_aa_replace_stale_label_tw_func : Contract :=
  relates 6 "aa_replace_stale_label_tw_func" (LoaderState * nat) nat newest_pre
    replaced_post replaced_binds.

(* P25 for the label that a hook works with: for a profile that was removed it
   is the unconfined one, where the system goes on with the removed profile. *)
Theorem cred_label_differs_p25 : Differs contract_aa_get_newest_cred_label p25_holds.
Proof.
  exists (removed_state, 1), 0.
  split; [exact removed_pre|]. split; [exact removed_newest|exact removed_refuses].
Qed.

Theorem current_label_differs_p25 : Differs contract_aa_get_current_label p25_holds.
Proof.
  exists (removed_state, 1), 0.
  split; [exact removed_pre|]. split; [exact removed_newest|exact removed_refuses].
Qed.

Theorem task_label_differs_p25 : Differs contract_aa_get_task_label p25_holds.
Proof.
  exists (removed_state, 1), 0.
  split; [exact removed_pre|]. split; [exact removed_newest|exact removed_refuses].
Qed.

Theorem replace_stale_differs_p25 :
  Differs contract_aa_replace_stale_label_tw_func p25_holds.
Proof.
  exists (removed_state, 1), 0. split; [exact removed_pre|].
  split; [left; exact removed_newest|exact removed_refuses].
Qed.

Definition p25_condref (x : LoaderState * nat) (r : nat * bool) : Prop :=
  p25_holds x (fst r).

Theorem cred_condref_differs_p25 :
  Differs contract_aa_get_newest_cred_label_condref p25_condref.
Proof.
  exists (removed_state, 1), (0, true).
  split; [exact removed_pre|]. split; [exact removed_condref|exact removed_refuses].
Qed.

Theorem begin_section_differs_p25 : Differs contract___begin_cred_crit_section p25_condref.
Proof.
  exists (removed_state, 1), (0, true).
  split; [exact removed_pre|]. split; [exact removed_condref|exact removed_refuses].
Qed.

Theorem begin_raw_section_differs_p25 :
  Differs contract___begin_current_label_crit_section p25_condref.
Proof.
  exists (removed_state, 1), (0, true).
  split; [exact removed_pre|]. split; [exact removed_condref|exact removed_refuses].
Qed.

Theorem begin_current_differs_p25 :
  Differs contract_begin_current_label_crit_section
    (fun (x : LoaderState * nat) (r : nat * bool * bool) => p25_holds x (fst (fst r))).
Proof.
  exists (removed_state, 1), (0, true, true). split; [exact removed_pre|].
  split; [split; [exact removed_condref|reflexivity]|exact removed_refuses].
Qed.

(* The end of such a section: a reference is dropped when one was taken. *)
Definition contract___end_cred_crit_section : Contract :=
  functional 6 "__end_cred_crit_section" (Ref * bool) nat ref_put_if ref_put_if_varies.
Definition contract___end_current_label_crit_section : Contract :=
  functional 6 "__end_current_label_crit_section" (Ref * bool) nat ref_put_if
    ref_put_if_varies.
Definition contract_aa_put_label_condref : Contract :=
  functional 6 "aa_put_label_condref" (Ref * bool) nat ref_put_if ref_put_if_varies.

(* Here the label is compared with that of the credentials; the flag is not
   read. *)
Definition contract_end_current_label_crit_section : Contract :=
  functional 6 "end_current_label_crit_section" (Ref * nat) nat
    (fun x => if Nat.eqb (fst (fst x)) (snd x) then snd (fst x)
              else pred (snd (fst x)))
    (varies_on _ ((1, 1), 2) ((1, 1), 1) (Nat.eqb 0) eq_refl eq_refl).

(* The namespace of the label of the current task, with the count of its
   references: it comes back with one more. *)
Definition contract_aa_get_current_ns : Contract :=
  functional 6 "aa_get_current_ns" (NsPath * nat) (NsPath * nat)
    (fun x => (fst x, S (snd x)))
    (varies_on _ (ns_root, 1) (["a"], 1) (fun r => is_nil (fst r)) eq_refl eq_refl).

(* The replacement is pending; it could be queued. *)
Definition contract_aa_schedule_stale_label_replacement : Contract :=
  functional 6 "aa_schedule_stale_label_replacement" (bool * bool) bool
    (fun x => fst x || snd x)
    (varies_on _ (true, false) (false, false) (fun b => b) eq_refl eq_refl).

(* Credentials: the slot of the label. *)
Definition contract_apparmor_cred_alloc_blank : Contract :=
  codes 6 "apparmor_cred_alloc_blank" 0 [].
Definition contract_apparmor_cred_free : Contract :=
  functional 6 "apparmor_cred_free" (option Ref) (option nat * bool) ref_put
    ref_put_varies.
Definition contract_apparmor_cred_prepare : Contract :=
  relates 6 "apparmor_cred_prepare" (LoaderState * nat) nat newest_pre newest_post
    newest_binds.
Definition contract_apparmor_cred_transfer : Contract :=
  relates 6 "apparmor_cred_transfer" (LoaderState * nat) nat newest_pre newest_post
    newest_binds.
Definition contract_set_init_ctx : Contract := codes 6 "set_init_ctx" 0 [].

Theorem cred_prepare_differs_p25 : Differs contract_apparmor_cred_prepare p25_holds.
Proof.
  exists (removed_state, 1), 0.
  split; [exact removed_pre|]. split; [exact removed_newest|exact removed_refuses].
Qed.

Theorem cred_transfer_differs_p25 : Differs contract_apparmor_cred_transfer p25_holds.
Proof. exact cred_prepare_differs_p25. Qed.

Definition contract_apparmor_current_getlsmprop_subj : Contract :=
  relates 6 "apparmor_current_getlsmprop_subj" (LoaderState * nat) nat newest_pre
    newest_post newest_binds.
Definition contract_apparmor_task_getlsmprop_obj : Contract :=
  relates 6 "apparmor_task_getlsmprop_obj" (LoaderState * nat) nat newest_pre
    newest_post newest_binds.

Theorem current_prop_differs_p25 :
  Differs contract_apparmor_current_getlsmprop_subj p25_holds.
Proof. exact cred_prepare_differs_p25. Qed.

Theorem task_prop_differs_p25 : Differs contract_apparmor_task_getlsmprop_obj p25_holds.
Proof. exact cred_prepare_differs_p25. Qed.

(* ------------------------------------------------------------------ *)
(* The context of a task.                                              *)

(* The label of the credentials, the saved label, the token, and the label for
   the next exec. The token has one field, whatever it is stored for. *)
Record Ctx : Type := {
  tx_label : list ProfileId;
  tx_prev : option (list ProfileId);
  tx_token : nat;
  tx_onexec : option (list ProfileId) }.

Definition relabel (c : Ctx) (l : list ProfileId) : Ctx :=
  {| tx_label := l;
     tx_prev := tx_prev c;
     tx_token := tx_token c;
     tx_onexec := tx_onexec c |}.

Definition clear_ctx (c : Ctx) : Ctx :=
  {| tx_label := tx_label c;
     tx_prev := None;
     tx_token := 0;
     tx_onexec := None |}.

Definition ctx_clear (c : Ctx) : Prop := tx_prev c = None /\ tx_onexec c = None.

Definition plain_ctx (l : list ProfileId) : Ctx :=
  {| tx_label := l; tx_prev := None; tx_token := 0; tx_onexec := None |}.

(* A task in a hat of the default profile of the root, with the token 7. *)
Definition worker_hat : ProfileId :=
  {| pid_ns := []; pid_name := ["default"; "worker"] |}.

Definition hat_ctx : Ctx :=
  {| tx_label := [worker_hat];
     tx_prev := Some [default_of []];
     tx_token := 7;
     tx_onexec := None |}.

Definition contract_aa_clear_task_ctx_trans : Contract :=
  functional 6 "aa_clear_task_ctx_trans" Ctx Ctx clear_ctx
    (varies_on _ (plain_ctx []) (plain_ctx [default_of []])
       (fun c => is_nil (tx_label c)) eq_refl eq_refl).
Definition contract_apparmor_bprm_committed_creds : Contract :=
  functional 6 "apparmor_bprm_committed_creds" Ctx Ctx clear_ctx
    (varies_on _ (plain_ctx []) (plain_ctx [default_of []])
       (fun c => is_nil (tx_label c)) eq_refl eq_refl).

(* P46: after an exec nothing stored is left. *)
Theorem committed_implies_p46 :
  Implies contract_apparmor_bprm_committed_creds (fun _ y : Ctx => ctx_clear y).
Proof.
  split; [intros x y _ ->; split; reflexivity|].
  exists hat_ctx, hat_ctx. split; [exact I|]. intros [H _]. discriminate.
Qed.

Theorem clear_ctx_implies_p46 :
  Implies contract_aa_clear_task_ctx_trans (fun _ y : Ctx => ctx_clear y).
Proof. exact committed_implies_p46. Qed.

Definition contract_aa_dup_task_ctx : Contract :=
  functional 6 "aa_dup_task_ctx" Ctx (option (list ProfileId) * nat *
    option (list ProfileId))
    (fun c => (tx_prev c, tx_token c, tx_onexec c))
    (varies_on _ hat_ctx (plain_ctx []) (fun r => is_some (fst (fst r)))
       eq_refl eq_refl).
Definition contract_apparmor_task_alloc : Contract :=
  functional 6 "apparmor_task_alloc" Ctx (option (list ProfileId) * nat *
    option (list ProfileId))
    (fun c => (tx_prev c, tx_token c, tx_onexec c))
    (varies_on _ hat_ctx (plain_ctx []) (fun r => is_some (fst (fst r)))
       eq_refl eq_refl).
Definition contract_aa_free_task_ctx : Contract := opaque 6 "aa_free_task_ctx".
Definition contract_apparmor_task_free : Contract := opaque 6 "apparmor_task_free".

(* The replacement of the label of the current task, among all tasks. rp_away:
   the new label is unconfined, or of another namespace. rp_busy: the task runs
   with credentials that are not its own. *)
Record ReplaceLabel : Type := {
  rp_tasks : nat -> Ctx;
  rp_current : nat;
  rp_label : list ProfileId;
  rp_away : bool;
  rp_busy : bool }.

Definition replace_label (x : ReplaceLabel) : Z * (nat -> Ctx) :=
  let c := rp_tasks x (rp_current x) in
  if same_members (tx_label c) (rp_label x) then (0%Z, rp_tasks x)
  else if rp_busy x then (e_busy, rp_tasks x)
  else (0%Z, upd (rp_tasks x) (rp_current x)
         (relabel (if rp_away x then clear_ctx c else c) (rp_label x))).

Definition replace_label_result (x : ReplaceLabel) (r : Z * (nat -> Ctx)) : Prop :=
  r = replace_label x \/ r = (e_nomem, rp_tasks x).

Definition to_label (l : list ProfileId) (busy : bool) : ReplaceLabel :=
  {| rp_tasks := fun _ => hat_ctx;
     rp_current := 0;
     rp_label := l;
     rp_away := false;
     rp_busy := busy |}.

Lemma replace_label_binds : RelatesBinds any_input replace_label_result.
Proof.
  exists (to_label [default_of []] false), (replace_label (to_label [default_of []] false)),
    (to_label [default_of []] true), (e_busy, fun _ => hat_ctx).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|].
  intros [H|H]; apply (f_equal fst) in H; vm_compute in H; discriminate.
Qed.

Definition contract_aa_replace_current_label : Contract :=
  relates 6 "aa_replace_current_label" ReplaceLabel (Z * (nat -> Ctx)) any_input
    replace_label_result replace_label_binds.

(* P40: no other task is given a label. *)
Definition others_kept (x : ReplaceLabel) (r : Z * (nat -> Ctx)) : Prop :=
  forall t, t <> rp_current x -> tx_label (snd r t) = tx_label (rp_tasks x t).

Theorem replace_label_implies_p40 :
  Implies contract_aa_replace_current_label others_kept.
Proof.
  split.
  - intros x r _ Hr t Ht. destruct Hr as [->| ->]; [|reflexivity].
    unfold replace_label.
    destruct (same_members (tx_label (rp_tasks x (rp_current x))) (rp_label x));
      [reflexivity|]. destruct (rp_busy x); [reflexivity|].
    simpl. rewrite upd_other by exact Ht. reflexivity.
  - exists (to_label [] false), (0%Z, fun _ => plain_ctx []). split; [exact I|].
    intros H. discriminate (H 1 ltac:(discriminate)).
Qed.

(* P46: a change to a label of the same namespace keeps the saved label, the
   token and the label for the next exec. *)
Definition clears_after (x : ReplaceLabel) (r : Z * (nat -> Ctx)) : Prop :=
  fst r = 0%Z ->
  tx_label (snd r (rp_current x)) <> tx_label (rp_tasks x (rp_current x)) ->
  ctx_clear (snd r (rp_current x)).

Theorem replace_label_differs_p46 :
  Differs contract_aa_replace_current_label clears_after.
Proof.
  exists (to_label [default_of []] false), (replace_label (to_label [default_of []] false)).
  split; [exact I|]. split; [left; reflexivity|]. intros H.
  destruct H as [H _]; [reflexivity|discriminate|discriminate].
Qed.

(* ------------------------------------------------------------------ *)
(* Hats.                                                               *)

(* The token given, and the context. *)
Definition return_result (x : nat * Ctx) : Z * Ctx :=
  let c := snd x in
  if negb (Nat.eqb (fst x) (tx_token c)) then (e_acces, c)
  else match tx_prev c with
       | None => (0%Z, c)
       | Some l => (0%Z, relabel (clear_ctx c) l)
       end.

Definition return_post (x : nat * Ctx) (r : Z * Ctx) : Prop :=
  r = return_result x \/ (tx_prev (snd x) <> None /\ r = (e_nomem, snd x)).

Lemma return_binds : RelatesBinds any_input return_post.
Proof.
  exists (7, hat_ctx), (0%Z, relabel (clear_ctx hat_ctx) [default_of []]),
    (8, hat_ctx), (e_acces, hat_ctx).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|[_ H]]; discriminate.
Qed.

Definition contract_aa_restore_previous_label : Contract :=
  relates 6 "aa_restore_previous_label" (nat * Ctx) (Z * Ctx) any_input return_post
    return_binds.

(* P43: in a hat the label changes only for the token that was stored, and the
   return with it gives the label that was saved. *)
Definition p43_return (x : nat * Ctx) (r : Z * Ctx) : Prop :=
  forall orig, tx_prev (snd x) = Some orig ->
    (tx_label (snd r) <> tx_label (snd x) -> fst x = tx_token (snd x)) /\
    (fst r = 0%Z -> tx_label (snd r) = orig).

Theorem restore_implies_p43 : Implies contract_aa_restore_previous_label p43_return.
Proof.
  split.
  - intros [k c] r _ Hr orig Ho. simpl in *. destruct Hr as [->|[_ ->]].
    + unfold return_result. simpl. destruct (Nat.eqb_spec k (tx_token c)) as [E|E].
      * simpl. rewrite Ho. simpl. auto.
      * simpl. split; [intros H; contradiction H; reflexivity|discriminate].
    + simpl. split; [intros H; contradiction H; reflexivity|discriminate].
  - exists (8, hat_ctx), (0%Z, plain_ctx [default_of []]). split; [exact I|].
    intros H. destruct (H _ eq_refl) as [K _]. simpl in K.
    specialize (K ltac:(discriminate)). discriminate.
Qed.

(* The label of the hat, the token, and the context. *)
Definition hat_result (x : list ProfileId * nat * Ctx) : Z * Ctx :=
  let '(hat, k, c) := x in
  match tx_prev c with
  | None => (0%Z, {| tx_label := hat;
                     tx_prev := Some (tx_label c);
                     tx_token := k;
                     tx_onexec := None |})
  | Some l => if Nat.eqb k (tx_token c)
              then (0%Z, {| tx_label := hat;
                            tx_prev := Some l;
                            tx_token := tx_token c;
                            tx_onexec := None |})
              else (e_acces, c)
  end.

Definition hat_post (x : list ProfileId * nat * Ctx) (r : Z * Ctx) : Prop :=
  r = hat_result x \/ r = (e_nomem, snd x).

Lemma hat_binds : RelatesBinds any_input hat_post.
Proof.
  exists ([], 7, hat_ctx), (hat_result ([], 7, hat_ctx)), ([], 8, hat_ctx),
    (e_acces, hat_ctx).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|H]; discriminate.
Qed.

Definition contract_aa_set_current_hat : Contract :=
  relates 6 "aa_set_current_hat" (list ProfileId * nat * Ctx) (Z * Ctx) any_input
    hat_post hat_binds.

Theorem set_hat_implies_p43 :
  Implies contract_aa_set_current_hat
    (fun (x : list ProfileId * nat * Ctx) (r : Z * Ctx) =>
       tx_prev (snd x) <> None -> tx_label (snd r) <> tx_label (snd x) ->
       snd (fst x) = tx_token (snd x)).
Proof.
  split.
  - intros [[h k] c] r _ Hr Hp Hd. simpl in *.
    destruct Hr as [->| ->]; [|contradiction Hd; reflexivity].
    unfold hat_result in Hd. destruct (tx_prev c); [|contradiction Hp; reflexivity].
    destruct (Nat.eqb_spec k (tx_token c)); [assumption|].
    contradiction Hd. reflexivity.
  - exists ([], 8, hat_ctx), (0%Z, plain_ctx []). split; [exact I|]. intros H.
    discriminate (H ltac:(discriminate) ltac:(discriminate)).
Qed.

(* The label for the next exec, and the stacking flag, which is kept in the
   field of the token. *)
Definition set_onexec (x : option (list ProfileId) * bool * Ctx) : Ctx :=
  let '(l, stack, c) := x in
  {| tx_label := tx_label c;
     tx_prev := tx_prev c;
     tx_token := if stack then 1 else 0;
     tx_onexec := l |}.

Definition contract_aa_set_current_onexec : Contract :=
  functional 6 "aa_set_current_onexec" (option (list ProfileId) * bool * Ctx) Ctx
    set_onexec
    (varies_on _ (None, true, hat_ctx) (None, false, hat_ctx)
       (fun c => Nat.eqb (tx_token c) 1) eq_refl eq_refl).

(* P43: a request for the next exec leaves the hat, and the token that leads
   out of it, as they are: what the system does with a delayed request. *)
Definition hat_kept (x : option (list ProfileId) * bool * Ctx) (r : Ctx) : Prop :=
  forall orig, tx_prev (snd x) = Some orig ->
    tx_prev r = Some orig /\ tx_token r = tx_token (snd x).

Theorem set_onexec_differs_p43 : Differs contract_aa_set_current_onexec hat_kept.
Proof.
  exists (None, false, hat_ctx), (set_onexec (None, false, hat_ctx)).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H _ eq_refl) as [_ E]. discriminate.
Qed.

(* A hat change, as a whole. hn_unconfined: the label is unconfined. hn_children: some
   profile of it that is in scope has children; without one an unconfined label fails.
   hn_label: the label that the first name that works leads to, or the error; None when
   no name is given. *)
Record HatIn : Type := {
  hn_ctx : Ctx;
  hn_unconfined : bool;
  hn_children : bool;
  hn_label : option (Z + list ProfileId);
  hn_token : nat;
  hn_test : bool }.

Definition change_hat_post (x : HatIn) (r : Z * Ctx) : Prop :=
  let c := hn_ctx x in
  (hn_unconfined x && negb (hn_children x) = true -> fst r = e_perm) /\
  (fst r <= 0)%Z /\ (fst r <> 0%Z -> snd r = c) /\ (hn_test x = true -> snd r = c) /\
  (fst r = 0%Z -> hn_test x = false ->
     match hn_label x with
     | Some (inr l) => snd r = snd (hat_result (l, hn_token x, c)) /\
         fst (hat_result (l, hn_token x, c)) = 0%Z
     | Some (inl _) => False
     | None => snd r = snd (return_result (hn_token x, c)) \/ snd r = c
     end).

Definition hat_in (l : option (Z + list ProfileId)) (k : nat) : HatIn :=
  {| hn_ctx := hat_ctx; hn_unconfined := false; hn_children := true; hn_label := l;
     hn_token := k; hn_test := false |}.

(* Which profiles of a label are in scope, and the audit mode of each. *)
Definition Audited : Type := ((ProfileId -> bool) * (ProfileId -> AudMode))%type.

(* Some profile of the label is in scope, and every access of each such one is audited. *)
Definition each_audited (l : list ProfileId) (a : Audited) : Prop :=
  (exists p, In p l /\ fst a p = true) /\
  forall p, In p l -> fst a p = true -> snd a p = AmAll.

Definition unaudited : Audited := (fun _ => true, fun _ => AmNormal).

Definition all_audited : Audited := (fun _ => true, fun _ => AmAll).

Definition HatCall : Type := (HatIn * Audited)%type.

(* The last part of the result: a record is written. Without a name nothing is asked of
   change_hat, and only a failure is audited: the return from a hat leaves no record, and
   a token that does not match leaves one where every access is audited. With names the
   records are those of change_hat and of the failures, and are not told here, nor is that
   of a failure with another error. *)
Definition hat_call_post (x : HatCall) (r : Z * Ctx * bool) : Prop :=
  change_hat_post (fst x) (fst r) /\
  (hn_label (fst x) = None ->
     (fst (fst r) = 0%Z -> snd r = false) /\
     (fst (fst r) = e_acces -> each_audited (tx_label (hn_ctx (fst x))) (snd x) ->
        snd r = true)).

Lemma change_hat_binds : RelatesBinds any_input hat_call_post.
Proof.
  exists (hat_in (Some (inr [])) 7, unaudited),
    (0%Z, snd (hat_result ([], 7, hat_ctx)), false),
    (hat_in (Some (inr [])) 8, unaudited), (e_acces, hat_ctx, true).
  split; [exact I|]. split.
  { split; [|discriminate]. split; [discriminate|]. split; [simpl; lia|].
    split; [intros H; contradiction H; reflexivity|].
    split; [discriminate|]. intros _ _. split; reflexivity. }
  split; [exact I|]. split.
  { split; [|discriminate]. split; [discriminate|].
    split; [unfold e_acces; simpl; lia|]. split; [reflexivity|].
    split; [discriminate|]. discriminate. }
  intros [[_ [_ [_ [_ H]]]] _]. destruct (H eq_refl eq_refl) as [_ E]. discriminate.
Qed.

Definition contract_aa_change_hat : Contract :=
  relates 6 "aa_change_hat" HatCall (Z * Ctx * bool) any_input hat_call_post
    change_hat_binds.

Theorem change_hat_implies_p43 :
  Implies contract_aa_change_hat
    (fun (y : HatCall) (q : Z * Ctx * bool) =>
       let x := fst y in
       let r := fst q in
       tx_prev (hn_ctx x) <> None -> tx_label (snd r) <> tx_label (hn_ctx x) ->
       hn_token x = tx_token (hn_ctx x)).
Proof.
  split.
  - intros [x a] [r b] _ [[_ [_ [H1 [H2 H3]]]] _]. cbn [fst snd] in *. cbv zeta.
    intros Hp Hd.
    destruct (Z.eq_dec (fst r) 0) as [E|E]; [|rewrite (H1 E) in Hd; contradiction Hd; reflexivity].
    destruct (hn_test x) eqn:T; [rewrite (H2 eq_refl) in Hd; contradiction Hd; reflexivity|].
    specialize (H3 E eq_refl). destruct (hn_label x) as [[e|l]|].
    + destruct H3.
    + destruct H3 as [_ H3]. unfold hat_result in H3.
      destruct (tx_prev (hn_ctx x)); [|contradiction Hp; reflexivity].
      destruct (Nat.eqb_spec (hn_token x) (tx_token (hn_ctx x)));
        [assumption|discriminate].
    + destruct H3 as [H3|H3]; rewrite H3 in Hd; [|contradiction Hd; reflexivity].
      unfold return_result in Hd. simpl in Hd.
      destruct (Nat.eqb_spec (hn_token x) (tx_token (hn_ctx x))); [assumption|].
      contradiction Hd. reflexivity.
  - exists (hat_in None 8, unaudited), (0%Z, plain_ctx [], false).
    split; [exact I|]. intros H.
    discriminate (H ltac:(discriminate) ltac:(discriminate)).
Qed.

(* P7: an unconfined label is refused nothing. One none of whose profiles in scope has
   children is refused the change. *)
Theorem change_hat_differs_p7 :
  Differs contract_aa_change_hat
    (fun (x : HatCall) (r : Z * Ctx * bool) =>
       label_unconfined [as_profile true
         (known_ask (hn_unconfined (fst x)) false false PermChangeProfile)] = true ->
       fst (fst r) = 0%Z).
Proof.
  exists ({| hn_ctx := plain_ctx [unconfined_of []]; hn_unconfined := true;
             hn_children := false; hn_label := None; hn_token := 7; hn_test := false |},
          unaudited),
    (e_perm, plain_ctx [unconfined_of []], true).
  split; [exact I|]. split.
  - split; [|intros _; split; discriminate].
    split; [reflexivity|]. split; [unfold e_perm; simpl; lia|]. split; [reflexivity|].
    split; [discriminate|]. discriminate.
  - intros H. discriminate (H eq_refl).
Qed.

(* The same request, of a profile with this audit mode. *)
Definition with_audit (a : AudMode) (x : PermIn) : PermIn :=
  {| pi_mode := pi_mode x;
     pi_audit := a;
     pi_perms := pi_perms x;
     pi_request := pi_request x |}.

(* P4: with every access audited, each request is logged. The return from a hat, which the
   token allows, leaves no record: only a failure is audited there. *)
Theorem change_hat_differs_p4 :
  Differs contract_aa_change_hat
    (fun (x : HatCall) (r : Z * Ctx * bool) =>
       forall p, In p (tx_label (hn_ctx (fst x))) -> fst (snd x) p = true ->
         p4_recorded (with_audit (snd (snd x) p)
           (known_ask (hn_unconfined (fst x)) false (Z.eqb (fst (fst r)) 0)
              PermChangeProfile)) (snd r)).
Proof.
  exists (hat_in None 7, all_audited),
    (0%Z, relabel (clear_ctx hat_ctx) [default_of []], false).
  split; [exact I|]. split.
  - split; [|intros _; split; [reflexivity|discriminate]].
    split; [discriminate|]. split; [simpl; lia|].
    split; [intros H; contradiction H; reflexivity|].
    split; [discriminate|]. intros _ _. left. reflexivity.
  - intros H.
    exact (unrecorded_p4 (with_audit AmAll (known_ask false false true PermChangeProfile))
      PermChangeProfile (or_introl eq_refl) eq_refl eq_refl
      (H worker_hat (or_introl eq_refl) eq_refl)).
Qed.

(* For one profile: a sibling is asked for; the profile is a hat; the hat of
   that name exists; the profile is in complain mode. *)
Definition HatBuild : Type := (bool * bool * bool * bool)%type.

Definition hat_built (x : HatBuild) : Z :=
  let '(sibling, hat, found, complain) := x in
  if negb (Bool.eqb sibling hat) then e_perm
  else if found || complain then 0%Z else e_noent.

Lemma hat_built_binds : RelatesBinds any_input (may_fail [e_nomem] hat_built).
Proof.
  exact (may_fail_binds [e_nomem] hat_built (false, false, true, false)
    (true, false, true, false) (Z.eqb 0) eq_refl eq_refl eq_refl).
Qed.

(* The entry always audits the attempt. The audit mode of the profile is the last part of
   the input, whether a record is written that of the result. *)
Definition contract_build_change_hat : Contract :=
  relates 6 "build_change_hat" (HatBuild * AudMode) (Z * bool) any_input
    (with_log (fun _ => true) (may_fail [e_nomem] hat_built))
    (with_log_binds _ _ hat_built_binds).

(* The change to a hat, as one permission that is asked of the rules of the profile: that
   the profile has a hat of the name is taken as its leave. *)
Definition build_ask (x : HatBuild * AudMode) : PermIn :=
  let '(_, _, found, complain) := fst x in
  with_audit (snd x) (known_ask false complain found PermChangeProfile).

(* P4: with every access audited, each attempt is logged. *)
Theorem build_hat_implies_p4 :
  Implies contract_build_change_hat
    (fun (x : HatBuild * AudMode) (r : Z * bool) => p4_recorded (build_ask x) (snd r)).
Proof.
  split.
  - intros [[[[s h] f] c] a] r _ [_ H]. apply recorded_p4. exact H.
  - exists ((false, false, true, false), AmAll), (0%Z, false). split; [exact I|].
    exact (unrecorded_p4 (build_ask ((false, false, true, false), AmAll))
      PermChangeProfile (or_introl eq_refl) eq_refl eq_refl).
Qed.

(* P3: in complain mode a hat that is missing is let through. A learning hat is made for
   it, and the change is refused when that hat can not be made. That it is logged, in a
   mode that does not audit every access, is a matter of the audit in which the entry
   ends. *)
Theorem build_hat_differs_p3 :
  Differs contract_build_change_hat
    (fun (x : HatBuild * AudMode) (r : Z * bool) =>
       pf_mode (as_profile true (build_ask x)) = MComplain ->
       open_access (build_ask x) PermChangeProfile ->
       dc_verdict (decided true (build_ask x) PermChangeProfile) = VAllowed ->
       fst r = 0%Z).
Proof.
  exists ((false, false, false, true), AmNormal), (e_nomem, true).
  split; [exact I|].
  split; [split; [right; left; reflexivity|intros _; reflexivity]|]. intros H.
  assert (E : e_nomem = 0%Z); [|discriminate].
  apply H; [reflexivity| |reflexivity].
  split; [left; reflexivity|split; reflexivity].
Qed.

(* The number read, whether a caret follows it, and what follows the caret. *)
Definition text_or_none (s : string) : option string :=
  if String.eqb s "" then None else Some s.

Definition token_split (x : option nat * bool * string)
    : Z * option (nat * option string) :=
  match fst (fst x), snd (fst x) with
  | Some n, true => (0%Z, Some (n, text_or_none (snd x)))
  | _, _ => (e_inval, None)
  end.

Definition contract_split_token_from_name : Contract :=
  functional 6 "split_token_from_name" (option nat * bool * string)
    (Z * option (nat * option string)) token_split
    (varies_on _ (Some 1, true, "a") (None, true, "a") (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl).

(* What was read, and the result of the hat change. *)
Definition contract_aa_setprocattr_changehat : Contract :=
  functional 6 "aa_setprocattr_changehat" (option nat * bool * string * Z) Z
    (fun x => match token_split (fst x) with
              | (_, Some (O, None)) => e_inval
              | (_, Some _) => snd x
              | (e, None) => e
              end)
    (varies_on _ (Some 1, true, "a", 0%Z) (Some 0, true, "", 0%Z) (Z.eqb 0)
       eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* A new label, made from the part that each profile gives.            *)

(* ex_policy: the part of each profile of the label, None when it is an error.
   ex_bounded: no new privileges are allowed, and every confined
   member of the new label must be in the label saved for that. *)
Record ExecIn : Type := {
  ex_label : list ProfileId;
  ex_policy : ProfileId -> option Transition;
  ex_bounded : option (list ProfileId);
  ex_unconfined : ProfileId -> bool }.

Definition within_bound (x : ExecIn) (l : list ProfileId) : bool :=
  match ex_bounded x with
  | Some b => confined_subset (b, map (fun p => (p, ex_unconfined x p)) l)
  | None => true
  end.

Definition exec_post (x : ExecIn) (r : Z + list ProfileId) : Prop :=
  match r with
  | inr l => exists trs, all_transitions (ex_policy x) (ex_label x) = Some trs /\
      l = vector_of (flat_map tr_to trs) /\ within_bound x l = true
  | inl e => (e < 0)%Z
  end.

(* The profiles that take the place of one profile. *)
Definition goes_to (l : list ProfileId) : option Transition :=
  Some {| tr_to := l; tr_ns := None |}.

Definition stays (p : ProfileId) : option Transition := goes_to [p].

(* P44: every profile has its own transition, and the new label is made of
   their results. *)
Definition p44_holds (x : ExecIn) (r : Z + list ProfileId) : Prop :=
  forall l, r = inr l ->
    (forall p, In p (ex_label x) -> exists tr, ex_policy x p = Some tr) /\
    (forall q, In q l <-> exists p tr, In p (ex_label x) /\ ex_policy x p = Some tr /\
       In q (tr_to tr)).

Lemma exec_gives_p44 (x : ExecIn) (r : Z + list ProfileId) :
  exec_post x r -> p44_holds x r.
Proof.
  intros Hr l E. subst r. destruct Hr as [trs [Ht [-> _]]].
  destruct (all_transitions_spec _ _ _ Ht) as [H1 H2]. split; [exact H1|].
  intros q. rewrite vector_in. apply H2.
Qed.

(* ------------------------------------------------------------------ *)
(* The label of a hat.                                                 *)

(* The choice of a hat among the names. ht_label: the newest version of the label.
   ht_scope: which of its profiles are in scope. ht_sibling: the profile of the label is
   a hat, so that a hat of the parent is asked for. ht_is_hat: which profiles are hats.
   ht_found: for a profile and a name, the child of that name of the profile, or of its
   parent for a sibling, None when there is none; and whether that child is a hat.
   ht_learnt: the hat for learning that is made in complain mode where there is none, None
   when it can not be made. ht_children: which profiles have children. *)
Record HatChoice : Type := {
  ht_label : list ProfileId;
  ht_scope : ProfileId -> bool;
  ht_names : list string;
  ht_sibling : bool;
  ht_is_hat : ProfileId -> bool;
  ht_complain : ProfileId -> bool;
  ht_children : ProfileId -> bool;
  ht_found : ProfileId -> string -> option bool;
  ht_learnt : ProfileId -> string -> option ProfileId }.

(* A name for one profile: it works, the next name is tried, or the whole fails. *)
Inductive HatTry : Type :=
  | HtWorks
  | HtNext
  | HtFails.

Definition hat_try (x : HatChoice) (h : string) (p : ProfileId) : HatTry :=
  if negb (Bool.eqb (ht_sibling x) (ht_is_hat x p)) then HtFails
  else match ht_found x p h with
       | Some true => HtWorks
       | Some false => HtFails
       | None => if ht_complain x p then HtWorks else HtNext
       end.

(* A name for the profiles in scope: the first for which it does not work decides. *)
Fixpoint hat_try_all (x : HatChoice) (h : string) (l : list ProfileId) : HatTry :=
  match l with
  | [] => HtWorks
  | p :: r =>
      if ht_scope x p
      then match hat_try x h p with
           | HtWorks => hat_try_all x h r
           | t => t
           end
      else hat_try_all x h r
  end.

(* The first name that works, or the error. *)
Fixpoint pick_hat (x : HatChoice) (names : list string) : Z + string :=
  match names with
  | [] => inl (if existsb (fun p => ht_scope x p && ht_children x p) (ht_label x)
               then e_noent else e_child)
  | h :: r =>
      match hat_try_all x h (ht_label x) with
      | HtWorks => inr h
      | HtNext => pick_hat x r
      | HtFails => inl e_perm
      end
  end.

(* The profile whose children are looked at. *)
Definition hat_root (x : HatChoice) (p : ProfileId) : ProfileId :=
  if ht_sibling x
  then {| pid_ns := pid_ns p; pid_name := ancestors (pid_name p) |} else p.

(* What each profile gives: one in scope its hat of the name, one out of scope stays. *)
Definition hat_part (x : HatChoice) (h : string) (p : ProfileId) : option Transition :=
  if negb (ht_scope x p) then stays p
  else match ht_found x p h with
       | Some _ => goes_to [hat_of h (hat_root x p)]
       | None => match ht_learnt x p h with
                 | Some q => goes_to [q]
                 | None => None
                 end
       end.

Definition hat_as_exec (x : HatChoice) (h : string) : ExecIn :=
  {| ex_label := ht_label x;
     ex_policy := hat_part x h;
     ex_bounded := None;
     ex_unconfined := fun _ => false |}.

(* The label made for the name, or an error when a part of it can not be made. *)
Definition hat_label_post (x : HatChoice) (r : Z + list ProfileId) : Prop :=
  match pick_hat x (ht_names x) with
  | inl e => r = inl e
  | inr h => exec_post (hat_as_exec x h) r
  end.

(* A task of two profiles, the second out of scope. The hat is there or not. *)
Definition hat_choice (found : bool) : HatChoice :=
  {| ht_label := [default_of []; default_of ["b"]];
     ht_scope := fun p => ns_eqb (pid_ns p) [];
     ht_names := ["worker"];
     ht_sibling := false;
     ht_is_hat := fun _ => false;
     ht_complain := fun _ => false;
     ht_children := fun _ => true;
     ht_found := fun _ _ => if found then Some true else None;
     ht_learnt := fun _ _ => None |}.

Lemma hat_label_binds : RelatesBinds any_input hat_label_post.
Proof.
  exists (hat_choice true), (inr [worker_hat; default_of ["b"]]), (hat_choice false),
    (inl e_noent).
  split; [exact I|]. split.
  { eexists. split; [reflexivity|]. split; [vm_compute; reflexivity|reflexivity]. }
  split; [exact I|]. split; [reflexivity|]. intros H. discriminate H.
Qed.

(* The choice, and the audit mode of each profile. *)
Definition HatRequest : Type := (HatChoice * (ProfileId -> AudMode))%type.

(* The condition under which the entry audits that no name works: more than one name was
   given, or a profile in scope is in complain mode. *)
Definition failure_audited (x : HatChoice) : bool :=
  Nat.ltb 1 (length (ht_names x)) ||
  existsb (fun p => ht_scope x p && ht_complain x p) (ht_label x).

(* Some profile is in scope, and every access of each such profile is audited. *)
Definition scope_audited (x : HatRequest) : Prop :=
  (exists p, In p (ht_label (fst x)) /\ ht_scope (fst x) p = true) /\
  forall p, In p (ht_label (fst x)) -> ht_scope (fst x) p = true -> snd x p = AmAll.

(* The label or the error, and whether a record is written. A label is made by
   build_change_hat, which audits each profile in scope. The failure to find a hat leaves
   no record but under the condition above. Of the audit modes that do not audit every
   access nothing more is said, nor of an error in the making of the label. *)
Definition change_hat_logged (x : HatRequest) (r : (Z + list ProfileId) * bool) : Prop :=
  hat_label_post (fst x) (fst r) /\
  (is_value (fst r) = true -> scope_audited x -> snd r = true) /\
  (forall e, pick_hat (fst x) (ht_names (fst x)) = inl e ->
     if failure_audited (fst x) then scope_audited x -> snd r = true
     else snd r = false).

Lemma missing_hat (a : ProfileId -> AudMode) :
  change_hat_logged (hat_choice false, a) (inl e_noent, false).
Proof.
  split; [reflexivity|]. split; [discriminate|]. intros e _. reflexivity.
Qed.

Lemma change_hat_logged_binds : RelatesBinds any_input change_hat_logged.
Proof.
  exists (hat_choice true, fun _ => AmNormal), (inr [worker_hat; default_of ["b"]], true),
    (hat_choice false, fun _ => AmNormal), (inl e_noent, false).
  split; [exact I|]. split.
  { split; [|split; [reflexivity|]].
    - eexists. split; [reflexivity|]. split; [vm_compute; reflexivity|reflexivity].
    - intros e E. vm_compute in E. discriminate E. }
  split; [exact I|]. split; [apply missing_hat|]. intros [H _]. discriminate H.
Qed.

Definition contract_change_hat : Contract :=
  relates 6 "change_hat" HatRequest ((Z + list ProfileId) * bool) any_input
    change_hat_logged change_hat_logged_binds.

(* P44: the label is made, for one of the names, of the hat of each profile in scope and
   of the profiles out of scope, which stay. *)
Theorem hat_label_implies_p44 :
  Implies contract_change_hat
    (fun (x : HatRequest) (r : (Z + list ProfileId) * bool) =>
       is_value (fst r) = true ->
       exists h, In h (ht_names (fst x)) /\ p44_holds (hat_as_exec (fst x) h) (fst r)).
Proof.
  assert (P : forall x names h, pick_hat x names = inr h -> In h names).
  { intros x names h. induction names as [|n l IH]; simpl; [discriminate|].
    destruct (hat_try_all x n (ht_label x)); intros H; [|right; auto|discriminate].
    injection H as <-. left. reflexivity. }
  split.
  - intros [x a] [r b] _ [Hr _] E. simpl in Hr, E. unfold hat_label_post in Hr. simpl.
    destruct (pick_hat x (ht_names x)) as [e|h] eqn:F; [rewrite Hr in E; discriminate|].
    exists h. split; [exact (P _ _ _ F)|]. exact (exec_gives_p44 _ r Hr).
  - exists (hat_choice false, fun _ => AmNormal), (inr [], true).
    split; [exact I|]. intros H.
    destruct (H eq_refl) as [h [_ K]]. destruct (K [] eq_refl) as [K1 _].
    destruct (K1 (default_of []) (or_introl eq_refl)) as [tr E]. discriminate.
Qed.

(* P8: a hat is given only if every profile of the label lets the task change to it. That
   a profile has a hat of the name is taken as its leave for the change, one permission of
   its rules, asked in the mode of the profile. *)
Definition has_hat (x : HatChoice) (h : string) (p : ProfileId) : bool :=
  match ht_found x p h with
  | Some b => b
  | None => false
  end.

Definition hat_ask (x : HatRequest) (h : string) (p : ProfileId) : PermIn :=
  with_audit (snd x p)
    (known_ask false (ht_complain (fst x) p) (has_hat (fst x) h p) PermChangeProfile).

(* A stack of two profiles, the second out of scope and without the hat. It is not asked,
   and stays. *)
Definition unasked_hat : HatChoice :=
  {| ht_label := [default_of []; default_of ["b"]];
     ht_scope := fun p => ns_eqb (pid_ns p) [];
     ht_names := ["worker"];
     ht_sibling := false;
     ht_is_hat := fun _ => false;
     ht_complain := fun _ => false;
     ht_children := fun p => ns_eqb (pid_ns p) [];
     ht_found := fun p _ => if ns_eqb (pid_ns p) [] then Some true else None;
     ht_learnt := fun _ _ => None |}.

Theorem hat_label_differs_p8 :
  Differs contract_change_hat
    (fun (x : HatRequest) (r : (Z + list ProfileId) * bool) =>
       is_value (fst r) = true -> exists h, In h (ht_names (fst x)) /\
         forall p, In p (ht_label (fst x)) ->
           dc_verdict (decided true (hat_ask x h p) PermChangeProfile) <> VDenied).
Proof.
  exists (unasked_hat, fun _ => AmNormal), (inr [worker_hat; default_of ["b"]], true).
  split; [exact I|]. split.
  - split; [|split; [reflexivity|]].
    + eexists. split; [reflexivity|]. split; [vm_compute; reflexivity|reflexivity].
    + intros e E. vm_compute in E. discriminate E.
  - intros H. destruct (H eq_refl) as [h [_ K]].
    apply (K (default_of ["b"]) (or_intror (or_introl eq_refl))). reflexivity.
Qed.

(* P2 and P4: a change to a hat that a profile in scope does not have is refused, and the
   refusal is logged; with every access audited each change that is asked is. A hat that
   is asked by one name, of a label without a profile in complain mode, is refused without
   a record. *)
Theorem hat_label_differs_p2 :
  Differs contract_change_hat
    (fun (x : HatRequest) (r : (Z + list ProfileId) * bool) =>
       is_value (fst r) = false ->
       forall h p, In h (ht_names (fst x)) -> In p (ht_label (fst x)) ->
         ht_scope (fst x) p = true ->
         p2_holds (hat_ask x h p) (e_acces, if snd r then Some AuDenied else None)).
Proof.
  exists (hat_choice false, fun _ => AmNormal), (inl e_noent, false).
  split; [exact I|]. split; [apply missing_hat|]. intros H.
  assert (E : is_some (@None AuditType) = true); [|discriminate].
  refine (H eq_refl "worker" (default_of []) (or_introl eq_refl) (or_introl eq_refl)
    eq_refl PermChangeProfile _ eq_refl eq_refl).
  split; [left; reflexivity|split; reflexivity].
Qed.

Theorem hat_label_differs_p4 :
  Differs contract_change_hat
    (fun (x : HatRequest) (r : (Z + list ProfileId) * bool) =>
       forall h p, In h (ht_names (fst x)) -> In p (ht_label (fst x)) ->
         ht_scope (fst x) p = true -> p4_recorded (hat_ask x h p) (snd r)).
Proof.
  exists (hat_choice false, fun _ => AmAll), (inl e_noent, false).
  split; [exact I|]. split; [apply missing_hat|]. intros H.
  exact (unrecorded_p4 (hat_ask (hat_choice false, fun _ => AmAll) "worker" (default_of []))
    PermChangeProfile (or_introl eq_refl) eq_refl eq_refl
    (H "worker" (default_of []) (or_introl eq_refl) (or_introl eq_refl) eq_refl)).
Qed.

(* P3: a change that every profile in scope lets through, by its hat or by complain mode,
   succeeds. A profile in complain mode without the hat gets a learning one, and the
   change is refused when that one can not be made. *)
Definition unlearnt_hat : HatChoice :=
  {| ht_label := [default_of []];
     ht_scope := fun _ => true;
     ht_names := ["worker"];
     ht_sibling := false;
     ht_is_hat := fun _ => false;
     ht_complain := fun _ => true;
     ht_children := fun _ => true;
     ht_found := fun _ _ => None;
     ht_learnt := fun _ _ => None |}.

Theorem hat_label_differs_p3 :
  Differs contract_change_hat
    (fun (x : HatRequest) (r : (Z + list ProfileId) * bool) =>
       forall h, In h (ht_names (fst x)) ->
         (forall p, In p (ht_label (fst x)) -> ht_scope (fst x) p = true ->
            dc_verdict (decided true (hat_ask x h p) PermChangeProfile) = VAllowed) ->
         is_value (fst r) = true).
Proof.
  exists (unlearnt_hat, fun _ => AmNormal), (inl e_nomem, true).
  split; [exact I|]. split.
  - split; [reflexivity|]. split; [discriminate|].
    intros e E. vm_compute in E. discriminate E.
  - intros H. discriminate (H "worker" (or_introl eq_refl)
      ltac:(intros p _ _; reflexivity)).
Qed.

(* ------------------------------------------------------------------ *)
(* Exec.                                                               *)

(* A request for this exec: the label asked for; for a profile in scope it is
   stacked on the profile, or takes its place, but where an unconfined profile
   may only stack. oe_exec: the transition of a profile for the executable,
   which one out of scope goes through. *)
Record OnexecIn : Type := {
  oe_label : list ProfileId;
  oe_scope : ProfileId -> bool;
  oe_exec : ProfileId -> option Transition;
  oe_allowed : ProfileId -> bool;
  oe_target : list ProfileId;
  oe_stack : bool;
  oe_restricted : ProfileId -> bool }.

Definition onexec_policy (x : OnexecIn) (p : ProfileId) : option Transition :=
  if negb (oe_scope x p) then oe_exec x p
  else if oe_allowed x p
  then Some {| tr_to := if oe_stack x || oe_restricted x p then p :: oe_target x
                        else oe_target x;
               tr_ns := None |}
  else None.

Definition onexec_as_exec (x : OnexecIn) : ExecIn :=
  {| ex_label := oe_label x;
     ex_policy := onexec_policy x;
     ex_bounded := None;
     ex_unconfined := fun _ => false |}.

Definition onexec_post (x : OnexecIn) (r : Z + list ProfileId) : Prop :=
  exec_post (onexec_as_exec x) r.

Definition onexec_in (allowed stack : bool) : OnexecIn :=
  {| oe_label := [default_of []];
     oe_scope := fun _ => true;
     oe_exec := stays;
     oe_allowed := fun _ => allowed;
     oe_target := [default_of ["a"]];
     oe_stack := stack;
     oe_restricted := fun _ => false |}.

Lemma onexec_binds : RelatesBinds any_input onexec_post.
Proof.
  exists (onexec_in true false), (inr [default_of ["a"]]), (onexec_in false false),
    (inl e_acces).
  split; [exact I|]. split; [eexists; split; [reflexivity|split; reflexivity]|]. split; [exact I|].
  split; [reflexivity|]. intros [trs [H _]]. discriminate.
Qed.

Definition contract_handle_onexec : Contract :=
  relates 6 "handle_onexec" OnexecIn (Z + list ProfileId) any_input onexec_post
    onexec_binds.

(* P44 here: every profile has its transition, in scope or not, and the label is
   made of the results. *)
Theorem handle_onexec_implies_p44 :
  Implies contract_handle_onexec
    (fun (x : OnexecIn) (r : Z + list ProfileId) => p44_holds (onexec_as_exec x) r).
Proof.
  split.
  - intros x r _ Hr. exact (exec_gives_p44 (onexec_as_exec x) r Hr).
  - exists (onexec_in false true), (inr []). split; [exact I|]. intros H.
    destruct (H [] eq_refl) as [K _].
    destruct (K (default_of []) (or_introl eq_refl)) as [tr E]. discriminate.
Qed.

(* P39: a stacking request for the next exec keeps every profile. One that is
   out of scope goes through its own transition, and can leave. *)
Definition out_of_scope : OnexecIn :=
  {| oe_label := [default_of []; default_of ["b"]];
     oe_scope := fun p => ns_eqb (pid_ns p) [];
     oe_exec := fun _ => Some {| tr_to := [default_of ["c"]]; tr_ns := None |};
     oe_allowed := fun _ => true;
     oe_target := [default_of ["a"]];
     oe_stack := true;
     oe_restricted := fun _ => false |}.

Theorem handle_onexec_differs_p39 :
  Differs contract_handle_onexec
    (fun (x : OnexecIn) (r : Z + list ProfileId) =>
       forall l, oe_stack x = true -> r = inr l -> incl (oe_label x) l).
Proof.
  exists out_of_scope, (inr [default_of []; default_of ["a"]; default_of ["c"]]).
  split; [exact I|]. split.
  - eexists. split; [reflexivity|]. split; [vm_compute; reflexivity|reflexivity].
  - intros H.
    destruct (H _ eq_refl eq_refl (default_of ["b"]) (or_intror (or_introl eq_refl)))
      as [K|[K|[K|[]]]]; discriminate.
Qed.

(* P8: the request succeeds only if every profile of the label lets it through. What a
   profile answers to it is taken as one permission of its rules. A profile that is out
   of scope is not asked for the request, and one that would refuse it does not stand in
   its way. *)
Definition unasked_onexec : OnexecIn :=
  {| oe_label := [default_of []; default_of ["b"]];
     oe_scope := fun p => ns_eqb (pid_ns p) [];
     oe_exec := stays;
     oe_allowed := fun p => ns_eqb (pid_ns p) [];
     oe_target := [default_of ["a"]];
     oe_stack := false;
     oe_restricted := fun _ => false |}.

Theorem handle_onexec_differs_p8 :
  Differs contract_handle_onexec
    (fun (x : OnexecIn) (r : Z + list ProfileId) =>
       is_value r = true -> forall p, In p (oe_label x) ->
         dc_verdict (decided true (known_ask false false (oe_allowed x p) PermChangeOnexec)
           PermChangeOnexec) <> VDenied).
Proof.
  exists unasked_onexec, (inr [default_of ["a"]; default_of ["b"]]).
  split; [exact I|]. split.
  - eexists. split; [reflexivity|]. split; [vm_compute; reflexivity|reflexivity].
  - intros H.
    apply (H eq_refl (default_of ["b"]) (or_intror (or_introl eq_refl))). reflexivity.
Qed.

(* The answer of the file rules for the executable, and of the change to the
   label for this exec. po_name: the name of the executable. po_name_failed: it could
   not be made, and po_ix_on_error: the profile stays in itself in that case. *)
Record ProfileOnexec : Type := {
  po_unconfined : bool;
  po_name : string;
  po_name_failed : bool;
  po_ix_on_error : bool;
  po_exe_allowed : bool;
  po_change_allowed : bool;
  po_complain : bool }.

Definition onexec_code (x : ProfileOnexec) (r : Z) : Prop :=
  if po_unconfined x || (po_name_failed x && po_ix_on_error x) then r = 0%Z
  else (r <= 0)%Z /\
    (r = 0%Z -> po_complain x = true \/
       (po_name_failed x = false /\ po_exe_allowed x = true /\
        po_change_allowed x = true)).

(* What was matched before the null transition after which the label is matched. There
   is no such transition for a profile whose rules are not asked, without a name, nor
   for an executable that the rules do not allow. *)
Definition onexec_before (x : ProfileOnexec) : option (list nat) :=
  if po_unconfined x || po_name_failed x || negb (po_exe_allowed x) then None
  else Some (name_codes (po_name x)).

Definition profile_onexec_post (x : ProfileOnexec) (r : Z * option (list nat)) : Prop :=
  onexec_code x (fst r) /\ snd r = onexec_before x.

Definition onexec_of (allowed : bool) : ProfileOnexec :=
  {| po_unconfined := false; po_name := "/a"; po_name_failed := false;
     po_ix_on_error := false; po_exe_allowed := allowed; po_change_allowed := true;
     po_complain := false |}.

Lemma profile_onexec_binds : RelatesBinds any_input profile_onexec_post.
Proof.
  exists (onexec_of true), (0%Z, onexec_before (onexec_of true)), (onexec_of false),
    (e_acces, None).
  split; [exact I|]. split; [split; [split; [simpl; lia|auto]|reflexivity]|].
  split; [exact I|].
  split; [split; [split; [unfold e_acces; simpl; lia|discriminate]|reflexivity]|].
  intros [_ H]. discriminate.
Qed.

(* The check ends in the audit of files, but for an unconfined profile, which is let
   through at once. *)
Definition contract_profile_onexec : Contract :=
  relates 6 "profile_onexec" (ProfileOnexec * AudMode) (Z * option (list nat) * bool)
    any_input (with_log (fun x => negb (po_unconfined x)) profile_onexec_post)
    (with_log_binds _ _ profile_onexec_binds).

(* P4: with every access audited, each request for the next exec is logged. *)
Definition onexec_ask (x : ProfileOnexec) : PermIn :=
  known_ask (po_unconfined x) (po_complain x) (po_exe_allowed x && po_change_allowed x)
    PermChangeOnexec.

Theorem profile_onexec_implies_p4 :
  Implies contract_profile_onexec
    (fun (x : ProfileOnexec * AudMode) (r : Z * option (list nat) * bool) =>
       p4_recorded (with_audit (snd x) (onexec_ask (fst x))) (snd r)).
Proof.
  split.
  - intros [x a] [r b] _ [_ H]. simpl in H. cbn [fst snd].
    destruct (po_unconfined x) eqn:U; simpl in H.
    + intros p _ Hm _. simpl in Hm. rewrite U in Hm. discriminate.
    + apply recorded_p4. exact H.
  - exists (onexec_of true, AmAll), (0%Z, None, false). split; [exact I|].
    exact (unrecorded_p4 (with_audit AmAll (onexec_ask (onexec_of true))) PermChangeOnexec
      (or_introl eq_refl) eq_refl eq_refl).
Qed.

(* P18: the name of the executable holds no null code, which separates it from the
   label that is matched after it. *)
Theorem profile_onexec_implies_p18 :
  Implies contract_profile_onexec
    (fun (x : ProfileOnexec * AudMode) (r : Z * option (list nat) * bool) =>
       forall l, snd (fst r) = Some l -> ~ In (separator KindString) l).
Proof.
  split.
  - intros x r _ [[_ H] _] l E. rewrite H in E. unfold onexec_before in E.
    destruct (_ || _ || _); [discriminate|]. injection E as <-. apply name_codes_fresh.
  - exists (onexec_of true, AmNormal), (0%Z, Some [separator KindString], true).
    split; [exact I|].
    intros H. apply (H _ eq_refl). left. reflexivity.
Qed.

(* P41: the change is let through only with the permission of the rules, for the
   executable and for the label. Complain mode lets it through without. *)
Theorem profile_onexec_differs_p41 :
  Differs contract_profile_onexec
    (fun (x : ProfileOnexec * AudMode) (r : Z * option (list nat) * bool) =>
       fst (fst r) = 0%Z -> po_unconfined (fst x) = true \/
         (po_exe_allowed (fst x) = true /\ po_change_allowed (fst x) = true)).
Proof.
  exists ({| po_unconfined := false; po_name := "/a"; po_name_failed := false;
             po_ix_on_error := false; po_exe_allowed := false;
             po_change_allowed := false; po_complain := true |}, AmNormal),
    (0%Z, None, true).
  split; [exact I|].
  split; [split; [split; [split; [simpl; lia|auto]|reflexivity]|intros _; reflexivity]|].
  intros H. destruct (H eq_refl) as [K|[K _]]; discriminate.
Qed.

(* P1: a change that the rules leave open is an error in a mode that denies it. Without
   a name for the executable, a profile with the flag for it lets the change through,
   in enforce mode too, and no rule is asked. *)
Theorem profile_onexec_differs_p1 :
  Differs contract_profile_onexec
    (fun (x : ProfileOnexec * AudMode) (r : Z * option (list nat) * bool) =>
       p1_holds (onexec_ask (fst x)) (fst (fst r), None)).
Proof.
  exists ({| po_unconfined := false; po_name := "/a"; po_name_failed := true;
             po_ix_on_error := true; po_exe_allowed := false;
             po_change_allowed := false; po_complain := false |}, AmNormal),
    (0%Z, None, true).
  split; [exact I|]. split; [split; [split; reflexivity|intros _; reflexivity]|]. intros H.
  refine (H PermChangeOnexec _ eq_refl eq_refl eq_refl).
  split; [left; reflexivity|split; reflexivity].
Qed.

(* P7: an unconfined profile refuses nothing. *)
Theorem profile_onexec_implies_p7 :
  Implies contract_profile_onexec
    (fun (x : ProfileOnexec * AudMode) (r : Z * option (list nat) * bool) =>
       label_unconfined [as_profile true (onexec_ask (fst x))] = true ->
       fst (fst r) = 0%Z).
Proof.
  split.
  - intros x r _ [[H _] _] Hu. apply known_unconfined in Hu.
    unfold onexec_code in H. rewrite Hu in H. exact H.
  - exists ({| po_unconfined := true; po_name := "/a"; po_name_failed := false;
               po_ix_on_error := false; po_exe_allowed := false;
               po_change_allowed := false; po_complain := false |}, AmNormal),
      (e_acces, None, false).
    split; [exact I|]. intros H. discriminate (H eq_refl).
Qed.

(* The transition of one profile. pt_attach: what an unconfined profile finds
   for the executable; pt_exec: the rules allow it, and what the transition
   leads to. *)
Record TransitionIn : Type := {
  pt_self : ProfileId;
  pt_unconfined : bool;
  pt_complain : bool;
  pt_name_failed : bool;
  pt_ix_on_error : bool;
  pt_attach : option (list ProfileId);
  pt_allowed : bool;
  pt_target : option (list ProfileId) }.

Inductive TransitionOut : Type :=
  | ToLabel (l : list ProfileId)
  | ToLearning
  | ToError.

Definition transition_post (x : TransitionIn) (r : TransitionOut) : Prop :=
  if pt_name_failed x
  then (pt_unconfined x || pt_ix_on_error x = true -> r = ToLabel [pt_self x]) /\
       (pt_unconfined x || pt_ix_on_error x = false -> r = ToError)
  else if pt_unconfined x
  then r = ToLabel match pt_attach x with
                   | Some l => l
                   | None => [pt_self x]
                   end
  else if pt_allowed x
  then match pt_target x with
       | Some l => r = ToLabel l
       | None => if pt_complain x then r = ToLearning \/ r = ToError else r = ToError
       end
  else if pt_complain x then r = ToLearning \/ r = ToError else r = ToError.

Definition transition_of (allowed : bool) : TransitionIn :=
  {| pt_self := default_of [];
     pt_unconfined := false;
     pt_complain := false;
     pt_name_failed := false;
     pt_ix_on_error := false;
     pt_attach := None;
     pt_allowed := allowed;
     pt_target := Some [default_of ["a"]] |}.

Lemma transition_binds : RelatesBinds any_input transition_post.
Proof.
  exists (transition_of true), (ToLabel [default_of ["a"]]), (transition_of false),
    ToError.
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  split; [reflexivity|]. discriminate.
Qed.

(* The entry always audits, for an unconfined profile and without a name too. *)
Definition contract_profile_transition : Contract :=
  relates 6 "profile_transition" (TransitionIn * AudMode) (TransitionOut * bool) any_input
    (with_log (fun _ => true) transition_post) (with_log_binds _ _ transition_binds).

(* The exec, as one permission that is asked of the rules of the profile. *)
Definition exec_ask (x : TransitionIn) : PermIn :=
  known_ask (pt_unconfined x) (pt_complain x) (pt_allowed x) PermX.

(* P4: with every access audited, each exec is logged. *)
Theorem transition_implies_p4 :
  Implies contract_profile_transition
    (fun (x : TransitionIn * AudMode) (r : TransitionOut * bool) =>
       p4_recorded (with_audit (snd x) (exec_ask (fst x))) (snd r)).
Proof.
  split.
  - intros x r _ [_ H]. exact (recorded_p4 (with_audit (snd x) (exec_ask (fst x))) _ H).
  - exists (transition_of true, AmAll), (ToError, false). split; [exact I|].
    exact (unrecorded_p4 (with_audit AmAll (exec_ask (transition_of true))) PermX
      (or_introl eq_refl) eq_refl eq_refl).
Qed.

(* P1: an exec that the rules leave open gives no label in a mode that denies it. *)
Definition p1_exec (x : TransitionIn) (r : TransitionOut) : Prop :=
  open_access (exec_ask x) PermX ->
  denying (pf_mode (as_profile true (exec_ask x))) = true ->
  dc_verdict (decided true (exec_ask x) PermX) = VDenied -> r = ToError.

(* It is so when the name of the executable could be made: the rules are asked. *)
Lemma named_exec_refused (x : TransitionIn) (r : TransitionOut) :
  pt_name_failed x = false -> transition_post x r -> p1_exec x r.
Proof.
  intros N H [_ [Ha _]] Hd _. unfold transition_post in H. rewrite N in H.
  unfold exec_ask in *.
  destruct (pt_unconfined x); [discriminate Hd|].
  destruct (pt_allowed x); [destruct (pt_complain x); discriminate Ha|].
  destruct (pt_complain x); [discriminate Hd|exact H].
Qed.

(* Without a name no rule is asked, and a profile with the flag for it goes on in its
   own label. *)
Theorem transition_differs_p1 :
  Differs contract_profile_transition
    (fun (x : TransitionIn * AudMode) (r : TransitionOut * bool) =>
       p1_exec (fst x) (fst r)).
Proof.
  exists ({| pt_self := default_of []; pt_unconfined := false; pt_complain := false;
             pt_name_failed := true; pt_ix_on_error := true; pt_attach := None;
             pt_allowed := false; pt_target := None |}, AmNormal),
    (ToLabel [default_of []], true).
  split; [exact I|].
  split; [split; [split; [reflexivity|discriminate]|intros _; reflexivity]|]. intros H.
  assert (E : ToLabel [default_of []] = ToError); [|discriminate].
  apply H; [|reflexivity|reflexivity].
  split; [left; reflexivity|split; reflexivity].
Qed.

(* P3: in complain mode such an exec is let through. It gets a learning profile, and is
   refused when that profile can not be made. That it is logged, in a mode that does not
   audit every access, is a matter of the audit of files, in which the entry ends. *)
Definition p3_exec (x : TransitionIn) (r : TransitionOut) : Prop :=
  pf_mode (as_profile true (exec_ask x)) = MComplain ->
  open_access (exec_ask x) PermX ->
  dc_verdict (decided true (exec_ask x) PermX) = VAllowed -> r <> ToError.

Theorem transition_differs_p3 :
  Differs contract_profile_transition
    (fun (x : TransitionIn * AudMode) (r : TransitionOut * bool) =>
       p3_exec (fst x) (fst r)).
Proof.
  exists ({| pt_self := default_of []; pt_unconfined := false; pt_complain := true;
             pt_name_failed := false; pt_ix_on_error := false; pt_attach := None;
             pt_allowed := false; pt_target := None |}, AmNormal), (ToError, true).
  split; [exact I|]. split; [split; [right; reflexivity|intros _; reflexivity]|].
  intros H.
  apply H; [reflexivity| |reflexivity|reflexivity].
  split; [left; reflexivity|split; reflexivity].
Qed.

(* P7: an unconfined profile refuses no exec. It gives the label that is attached to the
   executable or its own, with a name for the executable or without. *)
Theorem transition_implies_p7 :
  Implies contract_profile_transition
    (fun (x : TransitionIn * AudMode) (r : TransitionOut * bool) =>
       label_unconfined [as_profile true (exec_ask (fst x))] = true -> fst r <> ToError).
Proof.
  split.
  - intros [x a] [r b] _ [H _] Hu. apply known_unconfined in Hu. simpl in H, Hu. simpl.
    unfold transition_post in H. rewrite Hu in H. simpl in H.
    destruct (pt_name_failed x).
    + rewrite (proj1 H eq_refl). discriminate.
    + rewrite H. discriminate.
  - exists ({| pt_self := default_of []; pt_unconfined := true; pt_complain := false;
               pt_name_failed := false; pt_ix_on_error := false; pt_attach := None;
               pt_allowed := false; pt_target := None |}, AmNormal), (ToError, true).
    split; [exact I|]. intros H. exact (H eq_refl eq_refl).
Qed.

(* The same result as a function, given whether a learning profile could be made. *)
Definition transition_out (x : TransitionIn) (made : bool) : TransitionOut :=
  if pt_name_failed x
  then if pt_unconfined x || pt_ix_on_error x then ToLabel [pt_self x] else ToError
  else if pt_unconfined x
  then ToLabel match pt_attach x with
               | Some l => l
               | None => [pt_self x]
               end
  else match pt_allowed x, pt_target x with
       | true, Some l => ToLabel l
       | _, _ => if pt_complain x && made then ToLearning else ToError
       end.

Lemma transition_out_post (x : TransitionIn) (r : TransitionOut) :
  transition_post x r <-> exists made, r = transition_out x made.
Proof.
  unfold transition_post, transition_out. split.
  - destruct (pt_name_failed x), (pt_unconfined x), (pt_ix_on_error x), (pt_allowed x),
      (pt_target x), (pt_complain x); simpl; intros H;
      match type of H with
      | _ /\ _ => exists true; apply H; reflexivity
      | _ \/ _ => destruct H as [H|H]; [exists true|exists false]; exact H
      | _ => exists true; exact H
      end.
  - intros [made ->].
    destruct (pt_name_failed x), (pt_unconfined x), (pt_ix_on_error x), (pt_allowed x),
      (pt_target x), (pt_complain x), made; simpl; auto; split; intros K;
      first [reflexivity|discriminate K].
Qed.

(* An exec, as a whole. cr_reads: what the transition of each profile of the label reads.
   cr_learnt: the learning profile that complain mode makes for a profile, None when it
   can not be made. cr_onexec: for a task that has a label for its next exec, the part that
   each profile gives to the label made for it in the place of its transition:
   handle_onexec says how. cr_bounded: as above. *)
Record CredsIn : Type := {
  cr_label : list ProfileId;
  cr_reads : ProfileId -> TransitionIn;
  cr_learnt : ProfileId -> option ProfileId;
  cr_onexec : option (ProfileId -> option Transition);
  cr_bounded : option (list ProfileId) }.

(* What is read for a profile is its own. *)
Definition creds_pre (x : CredsIn) : Prop := forall p, pt_self (cr_reads x p) = p.

Definition exec_part (x : CredsIn) (p : ProfileId) : option Transition :=
  match cr_onexec x with
  | Some f => f p
  | None =>
      match transition_out (cr_reads x p) (is_some (cr_learnt x p)), cr_learnt x p with
      | ToLabel l, _ => goes_to l
      | ToLearning, Some q => goes_to [q]
      | _, _ => None
      end
  end.

Definition creds_as_exec (x : CredsIn) : ExecIn :=
  {| ex_label := cr_label x;
     ex_policy := exec_part x;
     ex_bounded := cr_bounded x;
     ex_unconfined := fun p => pt_unconfined (cr_reads x p) |}.

Definition creds_post (x : CredsIn) (r : Z + list ProfileId) : Prop :=
  exec_post (creds_as_exec x) r.

(* A profile in enforce mode whose rules allow the exec or not, or for which the
   executable has no name and which has the flag for that. *)
Definition creds_with (unnamed allowed : bool) : CredsIn :=
  {| cr_label := [default_of []];
     cr_reads := fun p =>
       {| pt_self := p; pt_unconfined := false; pt_complain := false;
          pt_name_failed := unnamed; pt_ix_on_error := unnamed; pt_attach := None;
          pt_allowed := allowed; pt_target := Some [p] |};
     cr_learnt := fun _ => None;
     cr_onexec := None;
     cr_bounded := None |}.

Lemma creds_binds : RelatesBinds creds_pre creds_post.
Proof.
  exists (creds_with false true), (inr [default_of []]), (creds_with false false),
    (inl e_acces).
  split; [intros p; reflexivity|].
  split; [eexists; split; [reflexivity|split; reflexivity]|].
  split; [intros p; reflexivity|]. split; [reflexivity|].
  intros [trs [H _]]. discriminate.
Qed.

Definition contract_apparmor_bprm_creds_for_exec : Contract :=
  relates 6 "apparmor_bprm_creds_for_exec" CredsIn (Z + list ProfileId) creds_pre
    creds_post creds_binds.

Theorem creds_for_exec_implies_p44 :
  Implies contract_apparmor_bprm_creds_for_exec
    (fun (x : CredsIn) (r : Z + list ProfileId) => p44_holds (creds_as_exec x) r).
Proof.
  split.
  - intros x r _ Hr. exact (exec_gives_p44 (creds_as_exec x) r Hr).
  - exists (creds_with false false), (inr []). split; [intros p; reflexivity|]. intros H.
    destruct (H [] eq_refl) as [K _].
    destruct (K (default_of []) (or_introl eq_refl)) as [tr E]. discriminate.
Qed.

(* P7: a label whose profiles are all unconfined is refused no exec. The name buffer is
   taken before a profile is looked at, and its absence is an error for such a label
   too. *)
Definition creds_unconfined : CredsIn :=
  {| cr_label := [default_of []];
     cr_reads := fun p =>
       {| pt_self := p; pt_unconfined := true; pt_complain := false;
          pt_name_failed := false; pt_ix_on_error := false; pt_attach := None;
          pt_allowed := false; pt_target := None |};
     cr_learnt := fun _ => None;
     cr_onexec := None;
     cr_bounded := None |}.

Theorem creds_for_exec_differs_p7 :
  Differs contract_apparmor_bprm_creds_for_exec
    (fun (x : CredsIn) (r : Z + list ProfileId) =>
       label_unconfined (map (fun p => as_profile true (exec_ask (cr_reads x p)))
                           (cr_label x)) = true ->
       is_value r = true).
Proof.
  exists creds_unconfined, (inl e_nomem). split; [intros p; reflexivity|].
  split; [reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

(* P8: the exec succeeds only if every profile of the label allows it, where no label
   waits for it. A profile with the flag for it goes on in its own label when the
   executable has no name, in enforce mode too, and its rules are not asked. *)
Theorem creds_for_exec_differs_p8 :
  Differs contract_apparmor_bprm_creds_for_exec
    (fun (x : CredsIn) (r : Z + list ProfileId) =>
       is_value r = true -> cr_onexec x = None -> forall p, In p (cr_label x) ->
         dc_verdict (decided true (exec_ask (cr_reads x p)) PermX) <> VDenied).
Proof.
  exists (creds_with true false), (inr [default_of []]).
  split; [intros p; reflexivity|].
  split; [eexists; split; [reflexivity|split; reflexivity]|]. intros H.
  apply (H eq_refl eq_refl (default_of []) (or_introl eq_refl)). reflexivity.
Qed.

(* A profile of the list: its attachment machine takes the name, over how many
   characters, with how many attributes, -1 for a mismatch; or its name is the
   one asked for. *)
Record AttachItem : Type := {
  at_id : ProfileId;
  at_length : option nat;
  at_attrs : Z;
  at_same_name : bool }.

(* What is found is on the list and takes the name; nothing longer does, but
   for one whose attributes do not match, unless the name itself ended the
   search. *)
Definition attach_post (l : list AttachItem) (r : option ProfileId) : Prop :=
  forall p, r = Some p ->
    exists i, In i l /\ at_id i = p /\
      (at_same_name i = true \/
       exists n, at_length i = Some n /\ (0 <= at_attrs i)%Z).

Definition attach_item (ok : bool) : AttachItem :=
  {| at_id := default_of [];
     at_length := if ok then Some 3 else None;
     at_attrs := 0;
     at_same_name := false |}.

Lemma attach_binds : RelatesBinds any_input attach_post.
Proof.
  exists [attach_item true], (Some (default_of [])), [attach_item false], None.
  split; [exact I|]. split.
  { intros p H. injection H as <-. exists (attach_item true).
    split; [left; reflexivity|]. split; [reflexivity|]. right. exists 3.
    split; [reflexivity|simpl; lia]. }
  split; [exact I|]. split; [intros p H; discriminate|]. intros H.
  destruct (H _ eq_refl) as [i [[<-|[]] [_ [K|[n [K _]]]]]]; discriminate.
Qed.

Definition contract_find_attach : Contract :=
  relates 6 "find_attach" (list AttachItem) (option ProfileId) any_input attach_post
    attach_binds.

(* The names of an entry of the transition table: only the first is tried. *)
Definition contract_next_name : Contract := codes 6 "next_name" 0 [].

Definition contract_x_table_lookup : Contract :=
  functional 6 "x_table_lookup" (list (option (list ProfileId)))
    (option (list ProfileId))
    (fun l => match l with
              | r :: _ => r
              | [] => None
              end)
    (varies_on _ [Some []] [None] is_some eq_refl eq_refl).

(* The label found by the type of the index, that of a stack found with it, and
   the two fallbacks. *)
Record XLabelIn : Type := {
  xl_found : option (list ProfileId);
  xl_stack : option (list ProfileId);
  xl_inherit : option (list ProfileId);
  xl_unconfined : option (list ProfileId) }.

Definition x_label (x : XLabelIn) : option (list ProfileId) :=
  let base := match xl_found x with
              | Some l => Some l
              | None => match xl_inherit x with
                        | Some l => Some l
                        | None => xl_unconfined x
                        end
              end in
  match base, xl_stack x with
  | Some l, Some s => Some (vector_of (l ++ s))
  | b, _ => b
  end.

Definition xlabel (l : option (list ProfileId)) : XLabelIn :=
  {| xl_found := l; xl_stack := None; xl_inherit := None; xl_unconfined := None |}.

(* The merge of the two can fail. *)
Definition contract_x_to_label : Contract :=
  relates 6 "x_to_label" XLabelIn (option (list ProfileId)) any_input
    (may_fail [None] x_label)
    (may_fail_binds _ _ (xlabel (Some [])) (xlabel None) is_some
       eq_refl eq_refl eq_refl).

(* The profile is unconfined, the one of its namespace; the restriction is on;
   the task has the capability. *)
Definition contract_is_profile_priv_restricted_to_stack : Contract :=
  functional 6 "is_profile_priv_restricted_to_stack" (bool * bool * bool * bool) bool
    (fun x => let '(unconf, own, on, cap) := x in unconf && own && on && negb cap)
    (varies_on _ (true, true, true, false) (true, true, true, true) (fun b => b)
       eq_refl eq_refl).

(* The profile's label, the label of the transition, and the restriction. *)
Definition contract_priv_restricted_transition : Contract :=
  relates 6 "priv_restricted_transition" (list ProfileId * list ProfileId * bool)
    (Z + list ProfileId) any_input
    (may_fail [inl e_nomem]
       (fun x => inr (if snd x then vector_of (fst (fst x) ++ snd (fst x))
                      else snd (fst x))))
    (may_fail_binds _ _ ([default_of []], [], false) ([default_of []], [], true)
       (fun r => match r with
                 | inr [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* No tracer; or one, with the modes of the profiles of its label, and what the tracing
   check answers for it. *)
Inductive TracerIn : Type :=
  | TrNone
  | TrTracer (modes : list PMode) (answer : Z).

Definition ptraced_result (x : TracerIn) : Z :=
  match x with
  | TrNone => 0%Z
  | TrTracer modes answer =>
      if forallb (fun m => mode_is m PmUnconfined) modes then 0%Z else answer
  end.

Definition contract_may_change_ptraced_domain : Contract :=
  functional 6 "may_change_ptraced_domain" TracerIn Z ptraced_result
    (varies_on _ TrNone (TrTracer [PmEnforce] e_acces) (Z.eqb 0) eq_refl eq_refl).

(* P7: an unconfined tracer is refused nothing. *)
Definition tracer_label (modes : list PMode) : list Profile :=
  map (fun m => as_profile true (ask_read m AmNormal null_perms)) modes.

Theorem ptraced_implies_p7 :
  Implies contract_may_change_ptraced_domain
    (fun (x : TracerIn) (r : Z) =>
       forall modes answer, x = TrTracer modes answer ->
         label_unconfined (tracer_label modes) = true -> r = 0%Z).
Proof.
  split.
  - intros x r _ Hr modes answer E H. simpl in Hr. subst x r. simpl.
    assert (F : forallb (fun m => mode_is m PmUnconfined) modes = true);
      [|rewrite F; reflexivity].
    induction modes as [|m l IH]; [reflexivity|]. simpl in H.
    apply andb_true_iff in H. destruct H as [H1 H2]. simpl. rewrite (IH H2).
    destruct m; try discriminate H1. reflexivity.
  - exists (TrTracer [PmUnconfined] 0), e_acces. split; [exact I|]. intros H.
    discriminate (H _ _ eq_refl eq_refl).
Qed.

(* One resource: the limits of the task and the soft limit of the first task;
   whether a profile of the old label had a rule for it; the hard limits of the
   rules of the new label. *)
Record LimitChange : Type := {
  lx_soft : N;
  lx_hard : N;
  lx_init_soft : N;
  lx_was_ruled : bool;
  lx_rules : list N }.

Definition limits_after (x : LimitChange) : N * N :=
  let soft := if lx_was_ruled x then N.min (lx_hard x) (lx_init_soft x)
              else lx_soft x in
  match lx_rules x with
  | [] => (soft, lx_hard x)
  | l => let hard := fold_right N.min (lx_hard x) l in (N.min soft hard, hard)
  end.

Definition contract___aa_transition_rlimits : Contract :=
  functional 1 "__aa_transition_rlimits" LimitChange (N * N) limits_after
    (varies_on _
       {| lx_soft := 5; lx_hard := 9; lx_init_soft := 7; lx_was_ruled := false;
          lx_rules := [] |}
       {| lx_soft := 5; lx_hard := 9; lx_init_soft := 7; lx_was_ruled := false;
          lx_rules := [3%N] |}
       (fun r => N.eqb (fst r) 5) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Profile change.                                                     *)

(* An unconfined profile may change; otherwise the result is that of the match of the
   target. When the whole label does not match, the members' permissions are accumulated
   and the request is asked of the sum, so that it can be refused though each member
   gives it. *)
Definition change_perms_post (x : bool * LabelMatch) (r : Z) : Prop :=
  if fst x then r = 0%Z else label_match_post (snd x) r.

Lemma change_unmatched : change_perms_post (false, label_of None) e_acces.
Proof. split; [right; reflexivity|]. split; discriminate. Qed.

Lemma change_perms_binds : RelatesBinds any_input change_perms_post.
Proof.
  exists (true, label_of None), 0%Z, (false, label_of None), e_acces.
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  split; [exact change_unmatched|]. intros [_ [H _]]. discriminate (H eq_refl).
Qed.

Definition contract_change_profile_perms : Contract :=
  relates 6 "change_profile_perms" (bool * LabelMatch) Z any_input change_perms_post
    change_perms_binds.

(* P7 for the change of an unconfined profile. *)
Definition change_p7 (x : bool * LabelMatch) (r : Z) : Prop :=
  label_unconfined [as_profile true
    (known_ask (fst x) false (whole_ok (snd x) || parts_ok (snd x))
       PermChangeProfile)] = true -> r = 0%Z.

Lemma change_p7_refuses : ~ change_p7 (true, label_of None) e_acces.
Proof. intros H. discriminate (H eq_refl). Qed.

Theorem change_perms_implies_p7 : Implies contract_change_profile_perms change_p7.
Proof.
  split.
  - intros x r _ Hr Hu. apply known_unconfined in Hu. simpl in Hr.
    unfold change_perms_post in Hr. rewrite Hu in Hr. exact Hr.
  - exists (true, label_of None), e_acces. split; [exact I|exact change_p7_refuses].
Qed.

(* The profile, whether it is in complain mode, and its audit mode, with the target. *)
Record WrapperIn : Type := {
  wr_change : bool * LabelMatch;
  wr_complain : bool;
  wr_audit : AudMode }.

(* The result of the function above, and whether a record is written. Its error is
   audited, and can be let through by the mode of the profile; a success comes back
   without an audit. *)
Definition wrapper_post (x : WrapperIn) (r : Z * bool) : Prop :=
  exists e, change_perms_post (wr_change x) e /\
    (e = 0%Z -> r = (0%Z, false)) /\
    (e <> 0%Z -> (fst r <= 0)%Z /\ (wr_complain x = false -> (fst r < 0)%Z) /\
       (wr_audit x = AmAll -> snd r = true)).

Definition wrapper_of (change : bool * LabelMatch) (complain : bool) (a : AudMode)
    : WrapperIn :=
  {| wr_change := change; wr_complain := complain; wr_audit := a |}.

Lemma wrapper_binds : RelatesBinds any_input wrapper_post.
Proof.
  exists (wrapper_of (true, label_of None) false AmNormal), (0%Z, false),
    (wrapper_of (false, label_of None) false AmNormal), (e_acces, true).
  split; [exact I|].
  split; [exists 0%Z; split; [reflexivity|split; [reflexivity|intros H; contradiction]]|].
  split; [exact I|]. split.
  - exists e_acces. split; [exact change_unmatched|]. split; [discriminate|].
    intros _. unfold e_acces. simpl. split; [lia|]. split; [intros _; lia|discriminate].
  - intros [e [[_ [H _]] [_ K]]]. destruct (Z.eq_dec e 0) as [E|E].
    + discriminate (H E).
    + destruct (K E) as [_ [L _]]. specialize (L eq_refl). simpl in L. lia.
Qed.

Definition contract_change_profile_perms_wrapper : Contract :=
  relates 6 "change_profile_perms_wrapper" WrapperIn (Z * bool) any_input
    wrapper_post wrapper_binds.

(* P41: no success without the permission of the rules. *)
Theorem wrapper_differs_p41 :
  Differs contract_change_profile_perms_wrapper
    (fun (x : WrapperIn) (r : Z * bool) =>
       fst r = 0%Z -> fst (wr_change x) || whole_ok (snd (wr_change x)) ||
         parts_ok (snd (wr_change x)) = true).
Proof.
  exists (wrapper_of (false, label_of None) true AmNormal), (0%Z, true).
  split; [exact I|]. split; [|intros H; discriminate (H eq_refl)].
  exists e_acces. split; [exact change_unmatched|]. split; [discriminate|].
  intros _. simpl. split; [lia|split; discriminate].
Qed.

(* P4: a change that the rules allow leaves no record, with every access audited too. *)
Definition change_ask (x : WrapperIn) : PermIn :=
  with_audit (wr_audit x)
    (known_ask (fst (wr_change x)) (wr_complain x)
       (whole_ok (snd (wr_change x)) || parts_ok (snd (wr_change x))) PermChangeProfile).

Theorem wrapper_differs_p4 :
  Differs contract_change_profile_perms_wrapper
    (fun (x : WrapperIn) (r : Z * bool) => p4_recorded (change_ask x) (snd r)).
Proof.
  exists (wrapper_of (false, label_of (Some all_perms)) false AmAll), (0%Z, false).
  split; [exact I|]. split.
  - exists 0%Z. split; [repeat split; auto|]. split; [reflexivity|].
    intros H. contradiction.
  - exact (unrecorded_p4
      (change_ask (wrapper_of (false, label_of (Some all_perms)) false AmAll))
      PermChangeProfile (or_introl eq_refl) eq_refl eq_refl).
Qed.

Theorem wrapper_implies_p7 :
  Implies contract_change_profile_perms_wrapper
    (fun (x : WrapperIn) (r : Z * bool) => change_p7 (wr_change x) (fst r)).
Proof.
  split.
  - intros x r _ [e [He [H _]]] Hu. apply known_unconfined in Hu. rewrite H; [reflexivity|].
    unfold change_perms_post in He. rewrite Hu in He. exact He.
  - exists (wrapper_of (true, label_of None) false AmNormal), (e_acces, true).
    split; [exact I|exact change_p7_refuses].
Qed.

(* A request to change profile. ch_target: the label that the name gives, or
   nothing. ch_scope: which profiles of the label are in scope; ch_allows: which ones let
   the task change to it. ch_traced: the check of a tracer refuses the change.
   ch_complains: which profiles are in complain mode. *)
Record ChangeIn : Type := {
  ch_ctx : Ctx;
  ch_named : bool;
  ch_target : option (list ProfileId);
  ch_scope : ProfileId -> bool;
  ch_allows : ProfileId -> bool;
  ch_traced : bool;
  ch_complains : ProfileId -> bool;
  ch_stack : bool;
  ch_onexec : bool;
  ch_test : bool }.

(* Only the profiles in scope are asked. *)
Definition ch_allowed (x : ChangeIn) : bool :=
  forallb (fun p => negb (ch_scope x p) || ch_allows x p) (tx_label (ch_ctx x)).

(* The check of each profile in scope ends in an audit, by which the refusal of one that
   is in complain mode becomes a success. *)
Definition ch_passes (x : ChangeIn) : bool :=
  forallb (fun p => negb (ch_scope x p) || ch_allows x p || ch_complains x p)
    (tx_label (ch_ctx x)).

(* Some profile in scope is in complain mode. *)
Definition ch_complain (x : ChangeIn) : bool :=
  existsb (fun p => ch_scope x p && ch_complains x p) (tx_label (ch_ctx x)).

(* What the context can be after success: untouched in a test; else the label
   for the next exec is set, with the flag; or the label is the target, stacked
   on the current one or not. When a name leads to no label, a new profile for
   learning takes the place of the target, in complain mode and outside a
   test. *)
Definition change_done (x : ChangeIn) (t : list ProfileId) (c : Ctx) : Prop :=
  if ch_test x then c = ch_ctx x
  else if ch_onexec x then c = set_onexec (Some t, ch_stack x, ch_ctx x)
  else if ch_stack x
  then c = relabel (ch_ctx x) (vector_of (tx_label (ch_ctx x) ++ t)) \/
       c = relabel (clear_ctx (ch_ctx x)) (vector_of (tx_label (ch_ctx x) ++ t))
  else exists l, incl t l /\ incl l (tx_label (ch_ctx x) ++ t) /\
       (c = relabel (ch_ctx x) l \/ c = relabel (clear_ctx (ch_ctx x)) l).

(* The one error after which the context can have changed: a tracer refuses the
   change, a profile in scope is in complain mode, and the request is for the next
   exec. The entry goes on, sets the label for that exec, and still returns the
   audit of the refusal. *)
Definition set_with_error (x : ChangeIn) (c : Ctx) : Prop :=
  ch_named x = true /\ ch_traced x = true /\ ch_complain x = true /\
  ch_onexec x = true /\ ch_test x = false /\
  exists t, (forall u, ch_target x = Some u -> t = u) /\
    c = set_onexec (Some t, ch_stack x, ch_ctx x).

Definition change_post (x : ChangeIn) (r : Z * Ctx) : Prop :=
  (fst r <= 0)%Z /\ (ch_named x = false -> fst r = e_inval) /\
  (ch_traced x = true -> ch_complain x = false -> snd r = ch_ctx x) /\
  (fst r <> 0%Z -> snd r = ch_ctx x \/ set_with_error x (snd r)) /\
  (fst r = 0%Z ->
     match ch_target x with
     | Some t => ch_passes x = true /\ change_done x t (snd r)
     | None => ch_complain x = true /\ ch_test x = false /\
         exists t, change_done x t (snd r)
     end).

Definition change_in (named stack : bool) : ChangeIn :=
  {| ch_ctx := hat_ctx;
     ch_named := named;
     ch_target := Some [default_of ["a"]];
     ch_scope := fun _ => true;
     ch_allows := fun _ => true;
     ch_traced := false;
     ch_complains := fun _ => false;
     ch_stack := stack;
     ch_onexec := false;
     ch_test := false |}.

Lemma plain_change :
  change_post (change_in true false) (0%Z, relabel hat_ctx [default_of ["a"]]).
Proof.
  split; [simpl; lia|]. split; [discriminate|]. split; [discriminate|].
  split; [intros H; contradiction H; reflexivity|]. intros _.
  split; [reflexivity|]. exists [default_of ["a"]].
  split; [apply incl_refl|]. split; [right; assumption|left; reflexivity].
Qed.

(* The request, and the audit mode of each profile. *)
Definition ChangeRequest : Type := (ChangeIn * (ProfileId -> AudMode))%type.

Definition change_audited (x : ChangeRequest) : Prop :=
  each_audited (tx_label (ch_ctx (fst x))) (ch_scope (fst x), snd x).

(* The last part of the result: a record is written. None is for a request without a name,
   which is refused before anything is asked, nor for a test of a change that the rules of
   every profile in scope allow: the wrapper audits an error only, and the entry stops
   there in a test. Where every access is audited, a refusal by the rules of a profile
   leaves a record, and so does a change that is done, by the audit at the end. Of the
   other errors, and of the other audit modes, nothing is said. *)
Definition change_logged (x : ChangeRequest) (r : Z * Ctx * bool) : Prop :=
  let c := fst x in
  change_post c (fst r) /\
  (ch_named c = false -> snd r = false) /\
  (ch_named c = true -> ch_target c <> None -> ch_passes c = false ->
     change_audited x -> snd r = true) /\
  (fst (fst r) = 0%Z ->
     if ch_test c then ch_allowed c = true -> snd r = false
     else change_audited x -> snd r = true).

(* A named request that is no test, with a record. *)
Lemma with_record (x : ChangeIn) (r : Z * Ctx) :
  ch_named x = true -> ch_test x = false -> change_post x r ->
  change_logged (x, fun _ => AmNormal) (r, true).
Proof.
  intros N T H. split; [exact H|]. cbn [fst snd]. rewrite N, T.
  split; [discriminate|]. split; intros; reflexivity.
Qed.

Lemma change_binds : RelatesBinds any_input change_logged.
Proof.
  exists (change_in true false, fun _ => AmNormal),
    (0%Z, relabel hat_ctx [default_of ["a"]], true),
    (change_in false false, fun _ => AmNormal), (e_inval, hat_ctx, false).
  split; [exact I|].
  split; [apply with_record; [reflexivity|reflexivity|exact plain_change]|].
  split; [exact I|]. split.
  { split; [|split; [reflexivity|split; discriminate]].
    split; [unfold e_inval; simpl; lia|]. split; [reflexivity|].
    split; [reflexivity|]. split; [left; reflexivity|discriminate]. }
  intros [[_ [H _]] _]. discriminate (H eq_refl).
Qed.

Definition contract_aa_change_profile : Contract :=
  relates 6 "aa_change_profile" ChangeRequest (Z * Ctx * bool) any_input change_logged
    change_binds.

(* The first half of P39 holds: a stacking request keeps every profile of the label. *)
Lemma stacking_keeps (x : ChangeIn) (r : Z * Ctx) :
  change_post x r -> ch_stack x = true ->
  incl (tx_label (ch_ctx x)) (tx_label (snd r)).
Proof.
  intros [_ [_ [_ [H1 H2]]]] Hs.
  destruct (Z.eq_dec (fst r) 0) as [E|E].
  2:{ destruct (H1 E) as [K|[_ [_ [_ [_ [_ [t [_ K]]]]]]]]; rewrite K;
        apply incl_refl. }
  specialize (H2 E).
  assert (HT : exists t, change_done x t (snd r)).
  { destruct (ch_target x) as [t|]; [exists t; exact (proj2 H2)|].
    exact (proj2 (proj2 H2)). }
  destruct HT as [t HT]. unfold change_done in HT.
  destruct (ch_test x); [rewrite HT; apply incl_refl|].
  destruct (ch_onexec x); [rewrite HT; apply incl_refl|]. rewrite Hs in HT.
  intros p Hp. destruct HT as [HT|HT]; rewrite HT; simpl; apply vector_in;
    apply in_or_app; left; exact Hp.
Qed.

(* A label of another namespace took the place of the label: it holds a profile of a
   namespace that no profile of the label before is of. *)
Definition switches (before after : list ProfileId) : Prop :=
  exists p, In p after /\ forall q, In q before -> pid_ns q <> pid_ns p.

(* P41: the label is switched to another namespace only when the name gives a label
   that is there, and with the leave of the profiles. In complain mode the entry goes
   on after the leave was refused, or with a new profile for a name that gives
   none. *)
Definition complaining : ChangeIn :=
  {| ch_ctx := hat_ctx;
     ch_named := true;
     ch_target := Some [default_of ["a"]];
     ch_scope := fun _ => true;
     ch_allows := fun _ => false;
     ch_traced := false;
     ch_complains := fun _ => true;
     ch_stack := false;
     ch_onexec := false;
     ch_test := false |}.

Theorem change_profile_differs_p41 :
  Differs contract_aa_change_profile
    (fun (x : ChangeRequest) (r : Z * Ctx * bool) =>
       switches (tx_label (ch_ctx (fst x))) (tx_label (snd (fst r))) ->
       ch_target (fst x) <> None /\ ch_allowed (fst x) = true).
Proof.
  exists (complaining, fun _ => AmNormal), (0%Z, relabel hat_ctx [default_of ["a"]], true).
  split; [exact I|]. split.
  - apply with_record; [reflexivity|reflexivity|].
    split; [simpl; lia|]. split; [discriminate|]. split; [discriminate|].
    split; [intros H; contradiction H; reflexivity|]. intros _.
    split; [reflexivity|]. exists [default_of ["a"]].
    split; [apply incl_refl|]. split; [right; assumption|left; reflexivity].
  - intros H. destruct H as [_ K]; [|discriminate].
    exists (default_of ["a"]). split; [left; reflexivity|].
    intros q [<-|[]]. discriminate.
Qed.

(* P8: the change succeeds only if every profile of the label lets it through, where no
   profile in scope is in complain mode. One that is out of scope is not asked. *)
Definition change_perm (x : ChangeIn) : Perm :=
  if ch_onexec x then PermChangeOnexec else PermChangeProfile.

Definition unasked_change : ChangeIn :=
  {| ch_ctx := plain_ctx [default_of []; default_of ["b"]];
     ch_named := true;
     ch_target := Some [default_of ["a"]];
     ch_scope := fun p => ns_eqb (pid_ns p) [];
     ch_allows := fun p => ns_eqb (pid_ns p) [];
     ch_traced := false;
     ch_complains := fun _ => false;
     ch_stack := false;
     ch_onexec := false;
     ch_test := false |}.

Lemma unasked_done : change_post unasked_change (0%Z, plain_ctx [default_of ["a"]]).
Proof.
  split; [simpl; lia|]. split; [discriminate|]. split; [discriminate|].
  split; [intros H; contradiction H; reflexivity|]. intros _.
  split; [reflexivity|]. exists [default_of ["a"]].
  split; [apply incl_refl|]. split; [|left; reflexivity].
  intros p Hp. apply in_or_app. right. exact Hp.
Qed.

Theorem change_profile_differs_p8 :
  Differs contract_aa_change_profile
    (fun (y : ChangeRequest) (r : Z * Ctx * bool) =>
       let x := fst y in
       fst (fst r) = 0%Z -> ch_complain x = false ->
       forall p, In p (tx_label (ch_ctx x)) ->
         dc_verdict (decided true (known_ask false false (ch_allows x p) (change_perm x))
           (change_perm x)) <> VDenied).
Proof.
  exists (unasked_change, fun _ => AmNormal), (0%Z, plain_ctx [default_of ["a"]], true).
  split; [exact I|].
  split; [apply with_record; [reflexivity|reflexivity|exact unasked_done]|]. intros H.
  apply (H eq_refl eq_refl (default_of ["b"]) (or_intror (or_introl eq_refl))).
  reflexivity.
Qed.

(* The rules of the profiles for this change, as a policy of the confinement system: a
   profile that lets the task change gives way to the label that is made. *)
Definition change_policy (x : ChangeIn) (after : list ProfileId) : ConfPolicy :=
  {| cp_exec := fun _ _ => None;
     cp_change := fun p _ => if ch_allows x p
                             then Some {| tr_to := after; tr_ns := None |} else None;
     cp_change_onexec := fun _ _ => None;
     cp_hat := fun _ _ => false;
     cp_stack := fun p _ _ => ch_allows x p;
     cp_body := fun _ => sample_profile MEnforce |}.

Definition change_task (x : ChangeIn) : TaskCtx :=
  {| tc_current := tx_label (ch_ctx x);
     tc_ns := ns_root;
     tc_onexec := None;
     tc_previous := None;
     tc_left := [] |}.

(* P39, with both halves of the law of the system: a stacking request keeps every
   profile, and otherwise a profile goes only when policy lets it leave. A profile that is
   out of scope is not asked, and what it gives to the new label the entry does not say:
   it can be gone though its rules do not let the task change. *)
Theorem change_profile_differs_p39 :
  Differs contract_aa_change_profile
    (fun (y : ChangeRequest) (r : Z * Ctx * bool) =>
       let x := fst y in
       let before := tx_label (ch_ctx x) in
       let after := tx_label (snd (fst r)) in
       (ch_stack x = true -> incl before after) /\
       (forall p, In p before -> ~ In p after ->
          leave_allowed (change_policy x after) (change_task x) (OpChange after) p)).
Proof.
  exists (unasked_change, fun _ => AmNormal), (0%Z, plain_ctx [default_of ["a"]], true).
  split; [exact I|].
  split; [apply with_record; [reflexivity|reflexivity|exact unasked_done]|]. intros [_ H].
  destruct (H (default_of ["b"]) (or_intror (or_introl eq_refl))) as [tr [E _]].
  - intros [K|[]]. discriminate.
  - discriminate.
Qed.

(* A change from the hat back to its profile, within the namespace. *)
Definition change_within : ChangeIn :=
  {| ch_ctx := hat_ctx;
     ch_named := true;
     ch_target := Some [default_of []];
     ch_scope := fun _ => true;
     ch_allows := fun _ => true;
     ch_traced := false;
     ch_complains := fun _ => false;
     ch_stack := false;
     ch_onexec := false;
     ch_test := false |}.

Lemma within_change :
  change_post change_within (0%Z, relabel hat_ctx [default_of []]).
Proof.
  split; [simpl; lia|]. split; [discriminate|]. split; [discriminate|].
  split; [intros H; contradiction H; reflexivity|]. intros _.
  split; [reflexivity|]. exists [default_of []].
  split; [apply incl_refl|]. split; [right; assumption|left; reflexivity].
Qed.

(* P46: a change of profile that is done leaves nothing stored. One within a
   namespace keeps the saved label and the token. *)
Theorem change_profile_differs_p46 :
  Differs contract_aa_change_profile
    (fun (x : ChangeRequest) (r : Z * Ctx * bool) =>
       fst (fst r) = 0%Z -> ch_test (fst x) = false -> ch_onexec (fst x) = false ->
       ctx_clear (snd (fst r))).
Proof.
  exists (change_within, fun _ => AmNormal), (0%Z, relabel hat_ctx [default_of []], true).
  split; [exact I|].
  split; [apply with_record; [reflexivity|reflexivity|exact within_change]|]. intros H.
  destruct (H eq_refl eq_refl eq_refl) as [K _]. discriminate.
Qed.

(* P4: with every access audited, each request of a profile in scope is logged. A test of
   a change that the rules allow leaves no record. *)
Definition tested_change : ChangeIn :=
  {| ch_ctx := hat_ctx;
     ch_named := true;
     ch_target := Some [default_of ["a"]];
     ch_scope := fun _ => true;
     ch_allows := fun _ => true;
     ch_traced := false;
     ch_complains := fun _ => false;
     ch_stack := false;
     ch_onexec := false;
     ch_test := true |}.

Theorem change_profile_differs_p4 :
  Differs contract_aa_change_profile
    (fun (y : ChangeRequest) (r : Z * Ctx * bool) =>
       let x := fst y in
       forall p, In p (tx_label (ch_ctx x)) -> ch_scope x p = true ->
         p4_recorded (with_audit (snd y p)
           (known_ask false (ch_complains x p) (ch_allows x p) (change_perm x))) (snd r)).
Proof.
  exists (tested_change, fun _ => AmAll), (0%Z, hat_ctx, false). split; [exact I|]. split.
  - split.
    + split; [simpl; lia|]. split; [discriminate|]. split; [discriminate|].
      split; [left; reflexivity|]. intros _. split; reflexivity.
    + split; [reflexivity|]. split; [discriminate|]. intros _ _. reflexivity.
  - intros H.
    exact (unrecorded_p4 (with_audit AmAll (known_ask false false true PermChangeProfile))
      PermChangeProfile (or_introl eq_refl) eq_refl eq_refl
      (H worker_hat (or_introl eq_refl) eq_refl)).
Qed.

(* ------------------------------------------------------------------ *)
(* The tasks of a namespace that is removed.                           *)

(* A task whose label was outdated goes on with the one that the label leads to, and is
   then in the namespace of that one. f: for a label, the profile whose own label it leads
   to, None when it leads to no other. A task whose label is not all of its current
   namespace is left as it is. *)
Definition follows (f : list ProfileId -> option ProfileId) (c : TaskCtx) : TaskCtx :=
  match f (tc_current c) with
  | Some q =>
      if forallb (fun p => ns_eqb (pid_ns p) (tc_ns c)) (tc_current c)
      then {| tc_current := [q];
              tc_ns := pid_ns q;
              tc_onexec := tc_onexec c;
              tc_previous := tc_previous c;
              tc_left := tc_left c |}
      else c
  | None => c
  end.

Definition led_tasks (f : list ProfileId -> option ProfileId) (s : ConfState)
    : ConfState :=
  {| cf_policy := cf_policy s;
     cf_spaces := cf_spaces s;
     cf_task := fun t => follows f (cf_task s t);
     cf_last := cf_last s |}.

(* P42, the invariant of the system, after the tasks went where their labels lead: none is
   in a namespace that it had left. *)
Definition p42_after (f : list ProfileId -> option ProfileId) : Prop :=
  forall s, Reachable ConfinementSystem s -> never_returns (led_tasks f s).

(* P40, read of a change that one task makes to the labels: no other task is in another
   namespace after the tasks went where their labels lead. *)
Definition p40_after (f : list ProfileId -> option ProfileId) : Prop :=
  forall s actor t, Reachable ConfinementSystem s -> t <> actor ->
    tc_ns (cf_task (led_tasks f s) t) = tc_ns (cf_task s t).

(* The task went from the root into the namespace a, and has the unconfined label there. *)
Definition entering : ConfPolicy :=
  {| cp_exec := fun _ _ => None;
     cp_change := fun _ l => Some {| tr_to := l; tr_ns := Some ["a"] |};
     cp_change_onexec := fun _ _ => None;
     cp_hat := fun _ _ => false;
     cp_stack := fun _ _ _ => false;
     cp_body := fun _ => sample_profile MEnforce |}.

Definition before_entry : ConfState :=
  {| cf_policy := entering;
     cf_spaces := [["a"]; ns_root];
     cf_task := fun _ => unconfined_ctx;
     cf_last := None |}.

Definition entered_ctx : TaskCtx :=
  {| tc_current := [unconfined_of ["a"]];
     tc_ns := ["a"];
     tc_onexec := None;
     tc_previous := None;
     tc_left := [ns_root] |}.

Lemma entered_reachable :
  Reachable ConfinementSystem (set_ctx before_entry 0 entered_ctx).
Proof.
  apply (R_step ConfinementSystem before_entry
    (CTask {| cu_actor := 0; cu_subject := 0 |} (OpChange [unconfined_of ["a"]]))).
  - apply (R_step ConfinementSystem
      {| cf_policy := entering; cf_spaces := [ns_root];
         cf_task := fun _ => unconfined_ctx; cf_last := None |} (CDefine ["a"]));
      [|apply CF_define].
    apply R_init. repeat split.
  - apply (CF_done before_entry {| cu_actor := 0; cu_subject := 0 |}); reflexivity.
Qed.

(* A label that leads to that of the parent takes the task back to the root. *)
Lemma led_back (f : list ProfileId -> option ProfileId) :
  f [unconfined_of ["a"]] = Some (unconfined_of ns_root) -> ~ p42_after f.
Proof.
  intros E H. apply (H _ entered_reachable 0). simpl. unfold follows. simpl.
  rewrite E. simpl. left. reflexivity.
Qed.

(* It is the task 0 that goes back, the namespace being removed by the task 1. *)
Lemma led_by_another (f : list ProfileId -> option ProfileId) :
  f [unconfined_of ["a"]] = Some (unconfined_of ns_root) -> ~ p40_after f.
Proof.
  intros E H. specialize (H _ 1 0 entered_reachable ltac:(discriminate)).
  simpl in H. unfold follows in H. simpl in H. rewrite E in H. simpl in H. discriminate.
Qed.

(* Where a label of one profile leads. *)
Definition own_leads (f : ProfileId -> option ProfileId) (l : list ProfileId)
    : option ProfileId :=
  match l with
  | [p] => f p
  | _ => None
  end.

Theorem destroy_ns_differs_p42 :
  Differs contract_destroy_ns
    (fun (_ : option NsPath * list ProfileId) (r : DestroyedOut) =>
       p42_after (own_leads (snd r))).
Proof.
  exists (Some ["a"], []), ([], led_up ["a"]). split; [exact I|].
  split; [reflexivity|]. apply led_back. reflexivity.
Qed.

Theorem remove_ns_differs_p42 :
  Differs contract___aa_remove_ns
    (fun (_ : NsState * NsPath) (r : RemovedOut) => p42_after (own_leads (snd r))).
Proof.
  exists (two_levels, ["a"]), (ns_wiped two_levels ["a"], led_up ["a"]).
  split.
  { split; [exact two_levels_reachable|].
    split; [right; left; reflexivity|discriminate]. }
  split; [apply two_levels_out; discriminate|]. apply led_back. reflexivity.
Qed.

(* Where a label of a set that was destroyed leads. *)
Definition set_leads (r : list (SetLabel * option ProfileId)) (l : list ProfileId)
    : option ProfileId :=
  match find (fun e => same_members (snd (fst e)) l) r with
  | Some e => snd e
  | None => None
  end.

Theorem labelset_destroy_differs_p42 :
  Differs contract_aa_labelset_destroy
    (fun (_ : list SetLabel) (r : list SetLabel * list (SetLabel * option ProfileId)) =>
       p42_after (set_leads (snd r))).
Proof.
  exists [(["a"], [unconfined_of ["a"]])],
    (set_destroyed [(["a"], [unconfined_of ["a"]])]).
  split; [exact I|]. split; [reflexivity|]. apply led_back. vm_compute. reflexivity.
Qed.

(* P40 for the same three: a task whose namespace another task removes goes on in the
   parent namespace. *)
Theorem destroy_ns_differs_p40 :
  Differs contract_destroy_ns
    (fun (_ : option NsPath * list ProfileId) (r : DestroyedOut) =>
       p40_after (own_leads (snd r))).
Proof.
  exists (Some ["a"], []), ([], led_up ["a"]). split; [exact I|].
  split; [reflexivity|]. apply led_by_another. reflexivity.
Qed.

Theorem remove_ns_differs_p40 :
  Differs contract___aa_remove_ns
    (fun (_ : NsState * NsPath) (r : RemovedOut) => p40_after (own_leads (snd r))).
Proof.
  exists (two_levels, ["a"]), (ns_wiped two_levels ["a"], led_up ["a"]).
  split.
  { split; [exact two_levels_reachable|].
    split; [right; left; reflexivity|discriminate]. }
  split; [apply two_levels_out; discriminate|]. apply led_by_another. reflexivity.
Qed.

Theorem labelset_destroy_differs_p40 :
  Differs contract_aa_labelset_destroy
    (fun (_ : list SetLabel) (r : list SetLabel * list (SetLabel * option ProfileId)) =>
       p40_after (set_leads (snd r))).
Proof.
  exists [(["a"], [unconfined_of ["a"]])],
    (set_destroyed [(["a"], [unconfined_of ["a"]])]).
  split; [exact I|]. split; [reflexivity|]. apply led_by_another. vm_compute. reflexivity.
Qed.

(* The root of the file system. Every profile of the label is asked, as for a mount,
   and gives its label or an error; then the label made of them takes the place of that of
   the task. pn_newest: the newest version of each profile. pn_replaced: the result of that
   replacement. *)
Definition pivot_hook : HookSpec := mount_hook [p_pivotroot].

Record PivotIn : Type := {
  pn_hook : HookIn;
  pn_newest : ProfileId -> ProfileId;
  pn_replaced : Z }.

Definition pivot_label (x : PivotIn) : list ProfileId := map pf_id (hk_profiles (pn_hook x)).

(* The result, and the label that the task is given, None when it keeps its own.
   Success needs every profile and the replacement. The names are looked up for a
   profile whose rules are asked only, so that for an unconfined label the buffers and
   the replacement alone can fail. *)
Definition pivot_post (x : PivotIn) (r : Z * option (list ProfileId)) : Prop :=
  (fst r <= 0)%Z /\
  (fst r = 0%Z -> hook_ok pivot_hook (pn_hook x) = true /\ pn_replaced x = 0%Z) /\
  (label_unconfined (hk_profiles (pn_hook x)) = true -> pn_replaced x = 0%Z ->
   fst r = 0%Z \/ fst r = e_nomem) /\
  snd r = if Z.eqb (fst r) 0
          then Some (vector_of (map (pn_newest x) (pivot_label x))) else None.

Definition pivot_of (h : HookIn) : PivotIn :=
  {| pn_hook := h; pn_newest := fun p => p; pn_replaced := 0 |}.

Definition pivot_by (m : Mode) : PivotIn := pivot_of (on_profiles [sample_profile m]).

Lemma pivot_done : pivot_post (pivot_by MUnconfined) (0%Z, Some [default_of []]).
Proof.
  split; [simpl; lia|]. split; [intros _; split; reflexivity|].
  split; [left; reflexivity|reflexivity].
Qed.

Lemma pivot_refused : pivot_post (pivot_by MEnforce) (e_acces, None).
Proof.
  split; [unfold e_acces; simpl; lia|]. split; [discriminate|].
  split; [discriminate|reflexivity].
Qed.

Lemma pivot_not_done (l : option (list ProfileId)) :
  ~ pivot_post (pivot_by MEnforce) (0%Z, l).
Proof. intros [_ [H _]]. destruct (H eq_refl) as [K _]. discriminate. Qed.

Lemma pivot_binds : RelatesBinds any_input pivot_post.
Proof.
  exists (pivot_by MUnconfined), (0%Z, Some [default_of []]), (pivot_by MEnforce),
    (e_acces, None).
  split; [exact I|]. split; [exact pivot_done|]. split; [exact I|].
  split; [exact pivot_refused|apply pivot_not_done].
Qed.

Definition contract_aa_pivotroot : Contract :=
  relates 6 "aa_pivotroot" PivotIn (Z * option (list ProfileId)) any_input pivot_post
    pivot_binds.

(* What each profile gives, as build_pivotroot has it: the newest version of its own
   label, or an error when its check fails. *)
Definition pivot_part (x : PivotIn) (q : ProfileId) : option Transition :=
  if forallb (fun p => negb (pid_eqb (pf_id p) q) ||
                       lets_through pivot_hook (pn_hook x) p) (hk_profiles (pn_hook x))
  then goes_to [pn_newest x q] else None.

(* P44: the label that the task is given is made of what each profile gives. *)
Definition pivot_p44 (x : PivotIn) (r : Z * option (list ProfileId)) : Prop :=
  forall l, snd r = Some l ->
    p44_holds {| ex_label := pivot_label x;
                 ex_policy := pivot_part x;
                 ex_bounded := None;
                 ex_unconfined := fun _ => false |} (inr l).

Lemma pivot_gives_p44 (x : PivotIn) (r : Z * option (list ProfileId)) :
  pivot_post x r -> pivot_p44 x r.
Proof.
  intros [_ [Hok [_ Hl]]] l E m F. injection F as <-. rewrite E in Hl.
  destruct (Z.eqb_spec (fst r) 0) as [Z0|_]; [|discriminate]. injection Hl as ->.
  destruct (Hok Z0) as [K _]. unfold hook_ok in K. simpl in K.
  assert (G : forall q, pivot_part x q = goes_to [pn_newest x q]).
  { intros q. unfold pivot_part. rewrite forallb_forall in K.
    rewrite (proj2 (forallb_forall _ _)); [reflexivity|]. intros p Hp.
    rewrite (K p Hp). apply orb_true_r. }
  simpl. split; [intros p _; rewrite G; eexists; reflexivity|].
  intros q. rewrite vector_in, in_map_iff. split.
  - intros [p [<- Hp]]. exists p. eexists. split; [exact Hp|]. rewrite G.
    split; [reflexivity|left; reflexivity].
  - intros [p [tr [Hp [H Hq]]]]. rewrite G in H. injection H as <-.
    destruct Hq as [<-|[]]. exists p. auto.
Qed.

Lemma pivot_p44_refuses : ~ pivot_p44 (pivot_by MEnforce) (0%Z, Some []).
Proof.
  intros H. destruct (H [] eq_refl [] eq_refl) as [K _].
  destruct (K (default_of []) (or_introl eq_refl)) as [tr E]. discriminate.
Qed.

Theorem pivotroot_implies_p44 : Implies contract_aa_pivotroot pivot_p44.
Proof.
  split; [intros x r _ H; exact (pivot_gives_p44 x r H)|].
  eexists _, _. split; [exact I|exact pivot_p44_refuses].
Qed.

(* P8: success only if every profile of the label allows the request. The check of each
   profile is that of a permission set, where a complain bit of the policy lets through
   what the system denies. *)
Theorem pivotroot_differs_p8 :
  Differs contract_aa_pivotroot
    (fun (x : PivotIn) (r : Z * option (list ProfileId)) =>
       hook_p8 pivot_hook (pn_hook x) (fst r)).
Proof.
  exists (pivot_of policy_complains), (0%Z, Some [default_of []]). split; [exact I|].
  split; [|exact (complain_refused pivot_hook eq_refl)].
  split; [simpl; lia|]. split; [intros _; split; reflexivity|].
  split; [left; reflexivity|reflexivity].
Qed.

(* P7: the two buffers are taken before any profile of the label is looked at, so that an
   unconfined label gets the error when one is missing. *)
Theorem pivotroot_differs_p7 :
  Differs contract_aa_pivotroot
    (fun (x : PivotIn) (r : Z * option (list ProfileId)) => hook_p7 (pn_hook x) (fst r)).
Proof.
  exists (pivot_by MUnconfined), (e_nomem, None). split; [exact I|].
  split; [|intros H; discriminate (H eq_refl)].
  split; [unfold e_nomem; simpl; lia|]. split; [discriminate|].
  split; [right; reflexivity|reflexivity].
Qed.

(* The hook: nothing is asked, nor can anything fail, for an unconfined label, which the
   task keeps. *)
Definition sb_pivot_post (x : PivotIn) (r : Z * option (list ProfileId)) : Prop :=
  if label_unconfined (hk_profiles (pn_hook x)) then r = (0%Z, None) else pivot_post x r.

Lemma sb_pivot_binds : RelatesBinds any_input sb_pivot_post.
Proof.
  exists (pivot_by MUnconfined), (0%Z, None), (pivot_by MEnforce), (e_acces, None).
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  split; [exact pivot_refused|apply pivot_not_done].
Qed.

Definition contract_apparmor_sb_pivotroot : Contract :=
  relates 6 "apparmor_sb_pivotroot" PivotIn (Z * option (list ProfileId)) any_input
    sb_pivot_post sb_pivot_binds.

Theorem sb_pivotroot_implies_p44 : Implies contract_apparmor_sb_pivotroot pivot_p44.
Proof.
  split.
  - intros x r _ H. simpl in H. unfold sb_pivot_post in H.
    destruct (label_unconfined (hk_profiles (pn_hook x))).
    + intros l E. rewrite H in E. discriminate.
    + exact (pivot_gives_p44 x r H).
  - eexists _, _. split; [exact I|exact pivot_p44_refuses].
Qed.

(* P7: an unconfined label is refused nothing. *)
Theorem sb_pivotroot_implies_p7 :
  Implies contract_apparmor_sb_pivotroot
    (fun (x : PivotIn) (r : Z * option (list ProfileId)) => hook_p7 (pn_hook x) (fst r)).
Proof.
  split.
  - intros x r _ H Hu. simpl in H. unfold sb_pivot_post in H. rewrite Hu in H.
    rewrite H. reflexivity.
  - exists (pivot_by MUnconfined), (e_acces, None). split; [exact I|exact hook_p7_refuses].
Qed.

(* The check of one profile: that of the class of mounts, success giving the profile's
   own label. pv_check: the class, and the permissions of the state that the two names
   lead to. pv_new and pv_old: the names that the two paths are resolved to. *)
Record PivotBuild : Type := {
  pv_check : ClassCheck;
  pv_new : list byte;
  pv_old : list byte }.

Definition pivot_asks (c : ClassCheck) : bool :=
  cc_mediated c && negb (mode_is (pi_mode (cc_perm c)) PmUnconfined).

(* The second part of the result: the names matched, the new one and then the old one,
   with the null transition between them. There is none for a profile whose rules are not
   asked, nor when a name could not be resolved. *)
Definition build_pivot_post (x : PivotBuild) (r : Outcome * list (list nat)) : Prop :=
  let c := pv_check x in
  (fst r = class_check true c /\
   snd r = if pivot_asks c then [text_codes (pv_new x); text_codes (pv_old x)] else []) \/
  (pivot_asks c = true /\ (fst (fst r) < 0)%Z /\ snd r = []).

Definition pivot_with (ps : AaPerms) : PivotBuild :=
  {| pv_check := mediated_read PmEnforce ps; pv_new := []; pv_old := [] |}.

Lemma build_pivot_binds : RelatesBinds any_input build_pivot_post.
Proof.
  exists (pivot_with all_perms), ((0%Z, None), [[]; []]),
    (pivot_with null_perms), ((e_acces, Some AuDenied), [[]; []]).
  split; [exact I|]. split; [left; split; reflexivity|]. split; [exact I|].
  split; [left; split; reflexivity|].
  intros [[E _]|[_ [_ E]]]; discriminate.
Qed.

Definition contract_build_pivotroot : Contract :=
  relates 1 "build_pivotroot" PivotBuild (Outcome * list (list nat)) any_input
    build_pivot_post build_pivot_binds.

Lemma build_pivot_gated (x : PivotBuild) (r : Outcome * list (list nat)) :
  build_pivot_post x r -> gated_check_post (pv_check x) (fst r).
Proof.
  intros [[H _]|[A [H _]]]; [left; exact H|]. right. unfold pivot_asks in A.
  apply andb_true_iff in A. destruct A as [A1 A2]. split; [exact A1|].
  split; [|exact H]. intros E. rewrite E in A2. discriminate.
Qed.

Definition class_input (c : ClassCheck) : PivotBuild :=
  {| pv_check := c; pv_new := []; pv_old := [] |}.

Theorem pivotroot_implies_p12 :
  Implies contract_build_pivotroot
    (fun (x : PivotBuild) (r : Outcome * list (list nat)) =>
       p12_holds (pv_check x) (fst r)).
Proof.
  split; [intros x y _ H; exact (gated_check_p12 _ _ (build_pivot_gated x y H))|].
  exists (class_input {| cc_mediated := false;
                         cc_perm := ask_read PmEnforce AmNormal null_perms |}),
    ((e_acces, None), []).
  split; [exact I|exact p12_refuses].
Qed.

(* P4: a profile whose rules do not mediate the class gives its label back before any
   audit, with every access audited too. *)
Theorem build_pivotroot_differs_p4 :
  Differs contract_build_pivotroot
    (fun (x : PivotBuild) (r : Outcome * list (list nat)) =>
       p4_class (pv_check x) (fst r)).
Proof.
  exists (class_input unmediated_read), ((0%Z, None), []).
  split; [exact I|]. split; [left; split; reflexivity|exact unmediated_unlogged].
Qed.

(* P7: an unconfined profile gives its label back. *)
Theorem build_pivotroot_implies_p7 :
  Implies contract_build_pivotroot
    (fun (x : PivotBuild) (r : Outcome * list (list nat)) =>
       p7_class (pv_check x) (fst r)).
Proof.
  split; [intros x y _ H; exact (gated_post_p7 _ _ (build_pivot_gated x y H))|].
  exists (class_input (mediated_read PmUnconfined null_perms)), ((e_acces, None), []).
  split; [exact I|exact class_p7_refuses].
Qed.

(* P18: neither name holds the null code that separates the two. *)
Theorem build_pivotroot_implies_p18 :
  Implies contract_build_pivotroot
    (fun (x : PivotBuild) (r : Outcome * list (list nat)) => names_separated (snd r)).
Proof.
  split.
  - intros x r _ [[_ H]|[_ [_ H]]]; rewrite H; [|constructor].
    destruct (pivot_asks (pv_check x)); repeat constructor;
      apply (separator_fresh KindString).
  - exists (pivot_with null_perms), ((e_acces, None), [[separator KindString]]).
    split; [exact I|exact null_part_refused].
Qed.

(* ------------------------------------------------------------------ *)
(* The attributes of a task.                                           *)

(* A label as text for its task: the current namespace; the label, as its namespace and
   its members; and whether a newline is asked for at the end. *)
Record AttrIn : Type := {
  aq_current : NsPath;
  aq_own : NsPath;
  aq_members : list ProfileId;
  aq_newline : bool }.

(* The label is printed relative to the current namespace, with the namespaces below it;
   the view of the root is not among the flags that the entry names. *)
Definition attr_print (x : AttrIn) : LabelPrint :=
  {| ll_view := Some (aq_current x);
     ll_own := aq_own x;
     ll_root := false;
     ll_sub := true;
     ll_hide := true;
     ll_members := aq_members x |}.

Definition attr_visible (x : AttrIn) : bool := visible (aq_current x, aq_own x, true).

(* The text, and whether the newline was added; or the error. For a label that is
   visible the allocation or the printing can fail, with any error of the printing. The
   mode of the text and its length are not told here. *)
Definition procattr_post (x : AttrIn) (r : Z + LabelText * bool) : Prop :=
  if attr_visible x
  then match r with
       | inl e => (e < 0)%Z
       | inr (t, line) => label_print_post (attr_print x) t /\ line = aq_newline x
       end
  else r = inl e_acces.

(* A task inside a, and the label of the default profile of a namespace. *)
Definition attr_of (n : NsPath) : AttrIn :=
  {| aq_current := ["a"]; aq_own := n; aq_members := [default_of n];
     aq_newline := false |}.

Definition attr_shown (n rel : NsPath) : Z + LabelText * bool :=
  inr (inr (false, [(default_of n, ShownAs rel)]), false).

Lemma attr_given : procattr_post (attr_of ["a"; "b"]) (attr_shown ["a"; "b"] ["b"]).
Proof.
  split; [|reflexivity]. split; [discriminate|]. split; [reflexivity|].
  split; [reflexivity|]. intros p n [H|[]]. injection H as <- <-. right. reflexivity.
Qed.

Lemma procattr_binds : RelatesBinds any_input procattr_post.
Proof.
  exists (attr_of ["a"; "b"]), (attr_shown ["a"; "b"] ["b"]), (attr_of []), (inl e_acces).
  split; [exact I|]. split; [exact attr_given|]. split; [exact I|].
  split; [reflexivity|]. intros H. discriminate.
Qed.

Definition contract_aa_getprocattr : Contract :=
  relates 6 "aa_getprocattr" AttrIn (Z + LabelText * bool) any_input procattr_post
    procattr_binds.

(* P28: no text of a label of a namespace above the task's. *)
Theorem getprocattr_implies_p28 :
  Implies contract_aa_getprocattr
    (fun (x : AttrIn) (r : Z + LabelText * bool) =>
       is_value r = true -> ns_below (aq_current x) (aq_own x) = true).
Proof.
  split.
  - intros x r _ Hr E. simpl in Hr. unfold procattr_post in Hr.
    destruct (attr_visible x) eqn:F; [|rewrite Hr in E; discriminate].
    exact (proj1 ns_visible_implies_p28 (aq_current x, aq_own x, true) true I
      (eq_sym F) eq_refl).
  - exists (attr_of []), (attr_shown [] []). split; [exact I|]. intros H.
    discriminate (H eq_refl).
Qed.

(* P32: a name is shown only of a namespace below the current one. *)
Theorem getprocattr_implies_p32 :
  Implies contract_aa_getprocattr
    (fun (x : AttrIn) (r : Z + LabelText * bool) =>
       forall mark items line p rel, r = inr (inr (mark, items), line) ->
         In (p, ShownAs rel) items -> ns_child (aq_current x) (pid_ns p) = true).
Proof.
  split.
  - intros x r _ Hr mark items line p rel E Hin. simpl in Hr. subst r.
    unfold procattr_post in Hr. destruct (attr_visible x); [|discriminate].
    destruct Hr as [[_ [_ [_ Ht]]] _]. destruct (Ht p _ Hin) as [N|N]; [discriminate|].
    exact (proj1 ns_name_implies_p32 (aq_current x, pid_ns p, true) _ I eq_refl rel
      (eq_sym N)).
  - exists (attr_of ["b"]), (attr_shown ["b"] ["b"]). split; [exact I|]. intros H.
    discriminate (H _ _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.

Inductive AttrName : Type :=
  | AnCurrent
  | AnPrev
  | AnExec
  | AnOther.

Definition attr_label (x : AttrName * Ctx) : option (option (list ProfileId)) :=
  match fst x with
  | AnCurrent => Some (Some (tx_label (snd x)))
  | AnPrev => Some (tx_prev (snd x))
  | AnExec => Some (tx_onexec (snd x))
  | AnOther => None
  end.

(* The label that is formatted, or the error. *)
Definition contract_apparmor_getprocattr : Contract :=
  functional 6 "apparmor_getprocattr" (AttrName * Ctx) (Z + list ProfileId)
    (fun x => match attr_label x with
              | Some (Some l) => inr l
              | Some None => inl e_noent
              | None => inl e_inval
              end)
    (varies_on _ (AnCurrent, hat_ctx) (AnExec, hat_ctx) is_value eq_refl eq_refl).
Definition contract_apparmor_getselfattr : Contract :=
  functional 6 "apparmor_getselfattr" (AttrName * Ctx) (Z + list ProfileId)
    (fun x => match attr_label x with
              | Some (Some l) => inr l
              | Some None => inl e_noent
              | None => inl e_opnotsupp
              end)
    (varies_on _ (AnCurrent, hat_ctx) (AnExec, hat_ctx) is_value eq_refl eq_refl).

(* A command: which change is asked for, with its flags. *)
Inductive AttrAction : Type :=
  | AaHat (test : bool)
  | AaProfile (onexec stack test : bool).

Definition attr_action (a : AttrName) (word : string) : option AttrAction :=
  match a with
  | AnCurrent =>
      if String.eqb word "changehat" then Some (AaHat false)
      else if String.eqb word "permhat" then Some (AaHat true)
      else if String.eqb word "changeprofile" then Some (AaProfile false false false)
      else if String.eqb word "permprofile" then Some (AaProfile false false true)
      else if String.eqb word "stack" then Some (AaProfile false true false)
      else None
  | AnExec =>
      if String.eqb word "exec" then Some (AaProfile true false false)
      else if String.eqb word "stack" then Some (AaProfile true true false)
      else None
  | _ => None
  end.

(* The attribute, the word, the argument, the size of the text, and the result
   of each change. *)
Record SetAttr : Type := {
  sa_name : AttrName;
  sa_word : string;
  sa_argument : string;
  sa_size : nat;
  sa_result : AttrAction -> Z }.

Definition set_attr (x : SetAttr) : Z :=
  if Nat.eqb (sa_size x) 0 || String.eqb (sa_argument x) "" then e_inval
  else match attr_action (sa_name x) (sa_word x) with
       | Some a => if Z.eqb (sa_result x a) 0 then Z.of_nat (sa_size x)
                   else sa_result x a
       | None => e_inval
       end.

Definition attr_in (word : string) : SetAttr :=
  {| sa_name := AnExec; sa_word := word; sa_argument := "a"; sa_size := 6;
     sa_result := fun _ => 0%Z |}.

Definition contract_do_setattr : Contract :=
  relates 6 "do_setattr" SetAttr Z any_input (may_fail [e_nomem] set_attr)
    (may_fail_binds _ _ (attr_in "exec") (attr_in "other") (Z.eqb 6)
       eq_refl eq_refl eq_refl).

(* The name is known, and what the change returns. *)
Definition contract_apparmor_setprocattr : Contract :=
  functional 6 "apparmor_setprocattr" (bool * Z) Z
    (fun x => if fst x then snd x else e_inval)
    (varies_on _ (true, 6%Z) (false, 6%Z) (Z.eqb 6) eq_refl eq_refl).
Definition contract_apparmor_setselfattr : Contract :=
  functional 6 "apparmor_setselfattr" (AttrName * Z) Z
    (fun x => match fst x with
              | AnCurrent | AnExec => if Z.ltb 0 (snd x) then 0%Z else snd x
              | _ => e_opnotsupp
              end)
    (varies_on _ (AnCurrent, 6%Z) (AnPrev, 6%Z) (Z.eqb 0) eq_refl eq_refl).

(* The task has an executable, and its name can be made. *)
Definition contract_get_current_exe_path : Contract :=
  functional 6 "get_current_exe_path" (option (option string)) (Z + string)
    (fun x => match x with
              | None => inl e_noent
              | Some None => inl e_nomem
              | Some (Some s) => inr s
              end)
    (varies_on _ (Some (Some "/a")) None is_value eq_refl eq_refl).
