(* The hooks and the checks of a whole label: paths, capabilities, mounts,
   sockets, limits, and what serves them (C1). *)
From Stdlib Require Import String List Arith Bool ZArith Lia.
From AppArmor Require Import Cleanroom DataModel PermissionCheck.
From AppArmor Require Import Contracts.Base Contracts.Perms.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Which classes the rules mediate.                                    *)

(* The start state of each class in a ruleset, 0 for none; the state that the
   machine gives for a class number above the last one. *)
Record StartTable : Type := {
  st_start : nat -> nat;
  st_beyond : nat -> nat }.

Definition class_last : nat := 32.
Definition class_net : nat := 14.
Definition class_netv9 : nat := 15.

Definition rule_mediates (x : StartTable * nat) : nat :=
  if Nat.leb (snd x) class_last then st_start (fst x) (snd x)
  else st_beyond (fst x) (snd x).

Definition net_mediates (t : StartTable) : nat :=
  let s := rule_mediates (t, class_netv9) in
  if Nat.eqb s 0 then rule_mediates (t, class_net) else s.

Definition starts_at (n : nat) : StartTable :=
  {| st_start := fun _ => n; st_beyond := fun _ => n |}.

Definition contract_RULE_MEDIATES : Contract :=
  functional 1 "RULE_MEDIATES" (StartTable * nat) nat rule_mediates
    (varies_on _ (starts_at 0, 1) (starts_at 5, 1) (Nat.eqb 0) eq_refl eq_refl).

Definition contract_RULE_MEDIATES_NET : Contract :=
  functional 1 "RULE_MEDIATES_NET" StartTable nat net_mediates
    (varies_on _ (starts_at 0) (starts_at 5) (Nat.eqb 0) eq_refl eq_refl).

Definition contract_RULE_MEDIATES_SK : Contract :=
  functional 1 "RULE_MEDIATES_SK" StartTable nat net_mediates
    (varies_on _ (starts_at 0) (starts_at 5) (Nat.eqb 0) eq_refl eq_refl).

Definition contract_RULE_MEDIATES_UNIX : Contract :=
  functional 1 "RULE_MEDIATES_UNIX" StartTable nat
    (fun t => rule_mediates (t, class_netv9))
    (varies_on _ (starts_at 0) (starts_at 5) (Nat.eqb 0) eq_refl eq_refl).

Definition contract_RULE_MEDIATES_v9NET : Contract :=
  functional 1 "RULE_MEDIATES_v9NET" StartTable nat
    (fun t => rule_mediates (t, class_netv9))
    (varies_on _ (starts_at 0) (starts_at 5) (Nat.eqb 0) eq_refl eq_refl).

Definition any_mediates (x : list StartTable * nat) : bool :=
  existsb (fun t => negb (Nat.eqb (rule_mediates (t, snd x)) 0)) (fst x).

Definition contract_ANY_RULE_MEDIATES : Contract :=
  functional 1 "ANY_RULE_MEDIATES" (list StartTable * nat) bool any_mediates
    (varies_on _ ([starts_at 5], 1) ([], 1) (fun b => b) eq_refl eq_refl).

(* The classes added to the mask of a label: for an unconfined profile the
   class of namespaces alone, for either of two classes. *)
Definition class_ns : nat := 21.
Definition class_io_uring : nat := 22.

Definition mediated_classes (x : bool * list StartTable) : list nat :=
  if fst x
  then if any_mediates (snd x, class_ns) || any_mediates (snd x, class_io_uring)
       then [class_ns] else []
  else filter (fun c => any_mediates (snd x, c)) (seq 0 (S class_last)).

Definition contract_aa_compute_profile_mediates : Contract :=
  functional 1 "aa_compute_profile_mediates" (bool * list StartTable) (list nat)
    mediated_classes
    (varies_on _ (false, []) (true, [starts_at 1]) is_nil eq_refl eq_refl).

(* The bit of a class in the 64-bit mask of a label. *)
Definition contract_label_mediates : Contract :=
  functional 1 "label_mediates" ((nat -> bool) * nat) bool
    (fun x => fst x (snd x))
    (varies_on _ (fun _ => true, 1) (fun _ => false, 1) (fun b => b)
       eq_refl eq_refl).

Definition contract_label_mediates_safe : Contract :=
  functional 1 "label_mediates_safe" ((nat -> bool) * nat) bool
    (fun x => Nat.leb (snd x) class_last && fst x (snd x))
    (varies_on _ (fun _ => true, 1) (fun _ => true, 40) (fun b => b)
       eq_refl eq_refl).

Definition contract_profile_mediates : Contract :=
  functional 1 "profile_mediates" ((nat -> bool) * nat) bool
    (fun x => fst x (snd x))
    (varies_on _ (fun _ => true, 1) (fun _ => false, 1) (fun b => b)
       eq_refl eq_refl).

Definition contract_profile_mediates_safe : Contract :=
  functional 1 "profile_mediates_safe" ((nat -> bool) * nat) bool
    (fun x => Nat.leb (snd x) class_last && fst x (snd x))
    (varies_on _ (fun _ => true, 1) (fun _ => true, 40) (fun b => b)
       eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* The check of a label.                                               *)

(* What the permissions of a policy hold beside the entries of the system: the
   complain bits and the kill bits, and the quiet mask that the audit mode of the
   profile leaves. *)
Record PolicyBits : Type := {
  bt_complain : PSet;
  bt_kill : PSet;
  bt_quiet : PSet }.

Definition no_bits : PolicyBits :=
  {| bt_complain := no_perm;
     bt_kill := no_perm;
     bt_quiet := no_perm |}.

(* What a check of a label reads: the profiles of the label; for each of them, the
   bits above of the permissions that its rules lead to; whether the
   object is outside mediation, a file of a file system that is not mediated or
   a socket of the kernel; whether it is a unix socket, or the address of one,
   bound to a path; the names, and the owner. *)
Record HookIn : Type := {
  hk_profiles : list Profile;
  hk_bits : ProfileId -> PolicyBits;
  hk_outside : bool;
  hk_bound : bool;
  hk_name : string;
  hk_target : option string;
  hk_subject : nat;
  hk_owner : nat }.

(* What a hook adds. hs_gate: an unconfined label, or an object outside
   mediation, is let through before anything can fail. hs_outside: the hook
   looks whether the object is outside mediation. hs_file: the check is the one
   of files, whose audit turns every refusal of a complain profile that it
   records into a success; the others end in the check of a permission set, where a
   complain bit does it. hs_unix: the socket can be a unix one; the file rules
   decide for one that is bound to a path, and nothing is said of their answer.
   hs_fails: the errors that can come before a decision, None for any error: the
   entry hands on what a lookup of the kernel or a socket answers. *)
Record HookSpec : Type := {
  hs_gate : bool;
  hs_outside : bool;
  hs_file : bool;
  hs_unix : bool;
  hs_class : MedClass;
  hs_perms : list Perm;
  hs_fails : option (list Z) }.

Definition fails_with (l : option (list Z)) (r : Z) : Prop :=
  match l with
  | Some errors => In r errors
  | None => (r < 0)%Z
  end.

Definition hook_request (h : HookSpec) (x : HookIn) : Request :=
  {| rq_class := hs_class h;
     rq_name := hk_name x;
     rq_target := hk_target x;
     rq_perms := hs_perms h;
     rq_fsuid := hk_subject x;
     rq_object := {| ob_uid := hk_owner x; ob_explicit := None |};
     rq_forced := false |}.

(* The rules of the profile give something for the name: where they give nothing the
   permissions are the null ones, which hold no bit. *)
Definition has_rule (h : HookSpec) (x : HookIn) (p : Profile) : bool :=
  is_some (pf_rules p (key_of (hook_request h x) KPath [hk_name x])).

(* The complain bits after the mode is applied: those of the policy, and in complain
   mode what is neither allowed nor denied. *)
Definition complain_bit (h : HookSpec) (x : HookIn) (p : Profile) (q : Perm) : bool :=
  (has_rule h x p && bt_complain (hk_bits x (pf_id p)) q) ||
  (mode_eqb (pf_mode p) MComplain &&
   negb (rules_allow p (hook_request h x) KPath q) &&
   negb (rules_deny p (hook_request h x) KPath q)).

(* The kill bits: those of the policy, and in kill mode what is not allowed. *)
Definition kill_bit (h : HookSpec) (x : HookIn) (p : Profile) (q : Perm) : bool :=
  (has_rule h x p && bt_kill (hk_bits x (pf_id p)) q) ||
  (mode_eqb (pf_mode p) MKill && negb (rules_allow p (hook_request h x) KPath q)).

(* What is denied and not quieted. *)
Definition loud_bits (h : HookSpec) (x : HookIn) (p : Profile) : list Perm :=
  filter (fun q => (negb (rules_allow p (hook_request h x) KPath q) ||
                    rules_deny p (hook_request h x) KPath q) &&
                   negb (bt_quiet (hk_bits x (pf_id p)) q)) (hs_perms h).

(* The end of the check of a permission set: a denial becomes a success when
   something of it is left to log, all of that is a complain bit, and none of it is a
   kill bit. The mode of the profile is not looked at. *)
Definition bits_pass (h : HookSpec) (x : HookIn) (p : Profile) : bool :=
  negb (is_nil (loud_bits h x p)) &&
  forallb (complain_bit h x p) (loud_bits h x p) &&
  negb (existsb (kill_bit h x p) (loud_bits h x p)).

(* All that is asked is in the allow mask of the rules. *)
Definition mask_allows (h : HookSpec) (x : HookIn) (p : Profile) : bool :=
  forallb (rules_allow p (hook_request h x) KPath) (hs_perms h).

(* The profile refuses nothing of the request; or, for the file check, it is a complain
   profile, or its allow mask holds all that is asked: that check does not read the deny
   mask, so that what the rules both allow and deny is let through; or, for the other
   checks, the complain bits let its denial through. *)
Definition lets_through (h : HookSpec) (x : HookIn) (p : Profile) : bool :=
  profile_passes (hook_request h x) KPath p ||
  (hs_file h && (mode_eqb (pf_mode p) MComplain || mask_allows h x p)) ||
  (negb (hs_file h) && bits_pass h x p).

Lemma no_bits_pass (h : HookSpec) (x : HookIn) (p : Profile) :
  (forall q, complain_bit h x p q = false) -> bits_pass h x p = false.
Proof.
  intros H. unfold bits_pass. destruct (loud_bits h x p) as [|q l]; [reflexivity|].
  simpl. rewrite H. reflexivity.
Qed.

(* The profile is unconfined, or its rules give all that is asked; the deny mask counts
   where the check reads it. *)
Definition plainly_allows (h : HookSpec) (x : HookIn) (p : Profile) : bool :=
  mode_eqb (pf_mode p) MUnconfined ||
  forallb (fun q => rules_allow p (hook_request h x) KPath q &&
                    (hs_file h || negb (rules_deny p (hook_request h x) KPath q)))
    (hs_perms h).

Definition is_outside (h : HookSpec) (x : HookIn) : bool :=
  hs_outside h && hk_outside x.

Definition by_path (h : HookSpec) (x : HookIn) : bool := hs_unix h && hk_bound x.

Definition hook_ok (h : HookSpec) (x : HookIn) : bool :=
  is_outside h x || by_path h x || forallb (lets_through h x) (hk_profiles x).

Definition hook_clean (h : HookSpec) (x : HookIn) : bool :=
  is_outside h x ||
  (negb (by_path h x) && forallb (plainly_allows h x) (hk_profiles x)).

(* Success needs every profile; what every profile plainly allows fails only
   by an error that comes before the decision. *)
Definition hook_post (h : HookSpec) (x : HookIn) (r : Z) : Prop :=
  (r <= 0)%Z /\
  (r = 0%Z -> hook_ok h x = true) /\
  (hook_clean h x = true -> r = 0%Z \/ fails_with (hs_fails h) r) /\
  (hs_gate h = true ->
   label_unconfined (hk_profiles x) || is_outside h x = true -> r = 0%Z).

Definition on_profiles (ps : list Profile) : HookIn :=
  {| hk_profiles := ps;
     hk_bits := fun _ => no_bits;
     hk_outside := false;
     hk_bound := false;
     hk_name := "object";
     hk_target := None;
     hk_subject := 0;
     hk_owner := 0 |}.

Lemma enforce_refuses (h : HookSpec) :
  is_nil (hs_perms h) = false ->
  hook_ok h (on_profiles [sample_profile MEnforce]) = false /\
  hook_clean h (on_profiles [sample_profile MEnforce]) = false.
Proof.
  intros H. unfold hook_ok, hook_clean, is_outside, by_path, lets_through,
    plainly_allows, mask_allows, profile_passes. cbn [on_profiles hk_profiles forallb].
  rewrite no_bits_pass by (intros q; reflexivity). simpl.
  destruct (hs_perms h) as [|q l]; [discriminate|].
  rewrite !andb_false_r. simpl. rewrite ?andb_false_r.
  destruct q; simpl; rewrite ?andb_false_r; split; reflexivity.
Qed.

Lemma hook_binds (h : HookSpec) :
  is_nil (hs_perms h) = false -> RelatesBinds any_input (hook_post h).
Proof.
  intros H. exists (on_profiles [sample_profile MUnconfined]), 0%Z,
    (on_profiles [sample_profile MEnforce]), e_acces.
  destruct (enforce_refuses h H) as [E1 E2].
  split; [exact I|]. split.
  - split; [lia|]. split; [|auto]. intros _. unfold hook_ok, lets_through. simpl.
    rewrite unconfined_passes by reflexivity. simpl. apply orb_true_r.
  - split; [exact I|]. split.
    + split; [unfold e_acces; lia|]. split; [discriminate|].
      split; [rewrite E2; discriminate|]. unfold is_outside. simpl.
      rewrite andb_false_r. discriminate.
    + intros [_ [K _]]. rewrite E1 in K. discriminate (K eq_refl).
Qed.

Arguments hook_binds & h _.

(* ------------------------------------------------------------------ *)
(* The rows of these hooks.                                            *)

(* P7: an unconfined label is refused nothing. *)
Definition hook_p7 (x : HookIn) (r : Z) : Prop :=
  label_unconfined (hk_profiles x) = true -> r = 0%Z.

Lemma hook_gives_p7 (h : HookSpec) (x : HookIn) (r : Z) :
  hook_post h x r -> hs_gate h = true -> hook_p7 x r.
Proof.
  intros [_ [_ [_ H]]] G Hu. apply H; [exact G|]. rewrite Hu. reflexivity.
Qed.

Lemma hook_p7_refuses :
  ~ hook_p7 (on_profiles [sample_profile MUnconfined]) e_acces.
Proof. intros H. discriminate (H eq_refl). Qed.

(* P8: success only if every profile of the label allows the request. *)
Definition hook_p8 (h : HookSpec) (x : HookIn) (r : Z) : Prop :=
  r = 0%Z -> hk_outside x = false ->
  forall p, In p (hk_profiles x) -> profile_allows (hook_request h x) KPath p.

(* A profile in enforce mode with a rule that allows nothing and denies nothing, for
   which the policy has every complain bit. *)
Definition silent_profile : Profile :=
  {| pf_id := default_of ns_root;
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := MEnforce;
     pf_mediates := fun _ => true;
     pf_rules := fun _ => Some {| fr_owner := empty_entry; fr_other := empty_entry |} |}.

Definition policy_complains : HookIn :=
  {| hk_profiles := [silent_profile];
     hk_bits := fun _ => {| bt_complain := every_perm; bt_kill := no_perm;
                            bt_quiet := no_perm |};
     hk_outside := false;
     hk_bound := false;
     hk_name := "object";
     hk_target := None;
     hk_subject := 0;
     hk_owner := 0 |}.

(* The check lets it through, and the system says that this profile denies it. *)
Lemma complain_admitted (h : HookSpec) :
  hook_ok h policy_complains = true -> hook_post h policy_complains 0%Z.
Proof. intros H. split; [lia|]. split; [intros _; exact H|]. split; auto. Qed.

Lemma complain_refused (h : HookSpec) :
  is_nil (hs_perms h) = false -> ~ hook_p8 h policy_complains 0%Z.
Proof.
  intros N H.
  destruct (H eq_refl eq_refl silent_profile (or_introl eq_refl)) as [_ K].
  simpl in K. destruct (hs_perms h) as [|q l]; [discriminate|].
  apply (K q (or_introl eq_refl)). destruct q; reflexivity.
Qed.

Lemma hook_p8_refuses (h : HookSpec) :
  is_nil (hs_perms h) = false -> hs_class h <> ClLabel ->
  ~ hook_p8 h (on_profiles [sample_profile MEnforce]) 0%Z.
Proof.
  intros Hn _ H.
  destruct (H eq_refl eq_refl (sample_profile MEnforce) (or_introl eq_refl)) as [_ K].
  simpl in K. destruct (hs_perms h) as [|q l] eqn:E; [discriminate|].
  apply (K q (or_introl eq_refl)). destruct q; reflexivity.
Qed.

(* P8 where the socket can be bound to a path: for one that is not. The rules for
   the path are then asked of every profile too, and nothing is said of their
   answer. *)
Definition unbound_p8 (h : HookSpec) (x : HookIn) (r : Z) : Prop :=
  hk_bound x = false -> hook_p8 h x r.

(* ------------------------------------------------------------------ *)
(* Paths.                                                              *)

Definition path_fails : list Z := [e_nomem; e_acces; e_noent; e_nametoolong].

Definition path_hook (outside : bool) (perms : list Perm) : HookSpec :=
  {| hs_gate := true;
     hs_outside := outside;
     hs_file := true;
     hs_unix := false;
     hs_class := ClFile;
     hs_perms := perms;
     hs_fails := Some path_fails |}.

(* The check itself, called for a confined label or not: it takes a buffer
   first. Its mask is an argument. *)
Definition bare_path_hook (perms : list Perm) : HookSpec :=
  {| hs_gate := false;
     hs_outside := false;
     hs_file := true;
     hs_unix := false;
     hs_class := ClFile;
     hs_perms := perms;
     hs_fails := Some path_fails |}.

Definition masked_post (f : list Perm -> HookSpec) (x : HookIn * list Perm) (r : Z)
    : Prop :=
  hook_post (f (snd x)) (fst x) r.

Lemma masked_binds (f : list Perm -> HookSpec) :
  hs_perms (f [PermR]) = [PermR] -> RelatesBinds any_input (masked_post f).
Proof.
  intros E. destruct (hook_binds (f [PermR])) as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  - rewrite E. reflexivity.
  - exists (a, [PermR]), b, (a', [PermR]), b'. unfold any_input. auto.
Qed.

(* The socket condition, one of the flags that these checks are given and hand on.
   sc_flag: it is set. sc_unix: the rules of a profile mediate the unix sockets.
   Under the condition a profile that does not mediate them lets the access through,
   once its name is resolved, and its file rules are not asked. *)
Record SockCond : Type := {
  sc_flag : bool;
  sc_unix : ProfileId -> bool }.

Definition no_sock : SockCond := {| sc_flag := false; sc_unix := fun _ => true |}.

Definition sock_skips (c : SockCond) (p : Profile) : bool :=
  sc_flag c && negb (sc_unix c (pf_id p)).

(* The same check with the profiles whose rules are asked. *)
Definition still_asked (c : SockCond) (x : HookIn) : HookIn :=
  {| hk_profiles := filter (fun p => negb (sock_skips c p)) (hk_profiles x);
     hk_bits := hk_bits x;
     hk_outside := hk_outside x;
     hk_bound := hk_bound x;
     hk_name := hk_name x;
     hk_target := hk_target x;
     hk_subject := hk_subject x;
     hk_owner := hk_owner x |}.

(* gate: an unconfined label, or an object outside mediation, is let through before
   a name is resolved. It is a matter of the whole label, not of the profiles that are
   still asked; h has no gate of its own. *)
Definition sock_post (gate : bool) (h : HookSpec) (c : SockCond) (x : HookIn) (r : Z)
    : Prop :=
  hook_post h (still_asked c x) r /\
  (gate = true -> label_unconfined (hk_profiles x) || is_outside h x = true -> r = 0%Z).

Lemma sock_allowed (gate : bool) (h : HookSpec) :
  hs_gate h = false ->
  sock_post gate h no_sock (on_profiles [sample_profile MUnconfined]) 0%Z.
Proof.
  intros G. split; [|reflexivity]. split; [lia|]. split; [|split; [auto|]].
  - intros _. unfold hook_ok. apply orb_true_iff. right. simpl.
    unfold lets_through. rewrite unconfined_passes by reflexivity. reflexivity.
  - rewrite G. discriminate.
Qed.

Lemma sock_refused (gate : bool) (h : HookSpec) :
  hs_gate h = false -> is_nil (hs_perms h) = false ->
  sock_post gate h no_sock (on_profiles [sample_profile MEnforce]) e_acces /\
  ~ sock_post gate h no_sock (on_profiles [sample_profile MEnforce]) 0%Z.
Proof.
  intros G N. destruct (enforce_refuses h N) as [E1 E2]. split.
  - split.
    + change (hook_post h (on_profiles [sample_profile MEnforce]) e_acces).
      split; [unfold e_acces; lia|]. split; [discriminate|].
      split; [rewrite E2; discriminate|rewrite G; discriminate].
    + intros _. unfold is_outside. simpl. rewrite andb_false_r. discriminate.
  - intros [H _].
    change (hook_post h (on_profiles [sample_profile MEnforce]) 0%Z) in H.
    destruct H as [_ [K _]]. rewrite E1 in K. discriminate (K eq_refl).
Qed.

(* The input: the check, its mask, and the socket condition. *)
Definition CondPath : Type := (HookIn * list Perm * SockCond)%type.

Definition cond_path_post (gate : bool) (x : CondPath) (r : Z) : Prop :=
  sock_post gate (bare_path_hook (snd (fst x))) (snd x) (fst (fst x)) r.

Lemma cond_path_binds (gate : bool) : RelatesBinds any_input (cond_path_post gate).
Proof.
  destruct (sock_refused gate (bare_path_hook [PermR]) eq_refl eq_refl) as [H1 H2].
  exists (on_profiles [sample_profile MUnconfined], [PermR], no_sock), 0%Z,
    (on_profiles [sample_profile MEnforce], [PermR], no_sock), e_acces.
  split; [exact I|].
  split; [exact (sock_allowed gate (bare_path_hook [PermR]) eq_refl)|].
  split; [exact I|]. split; [exact H1|exact H2].
Qed.

Definition contract_aa_path_perm : Contract :=
  relates 1 "aa_path_perm" CondPath Z any_input (cond_path_post false)
    (cond_path_binds false).

Definition contract_profile_path_perm : Contract :=
  relates 1 "profile_path_perm" CondPath Z any_input (cond_path_post true)
    (cond_path_binds true).

Definition contract_common_perm : Contract :=
  relates 1 "common_perm" (HookIn * list Perm) Z any_input
    (masked_post (path_hook false)) (masked_binds (path_hook false) eq_refl).

Definition contract_common_perm_cond : Contract :=
  relates 1 "common_perm_cond" (HookIn * list Perm) Z any_input
    (masked_post (path_hook true)) (masked_binds (path_hook true) eq_refl).

Definition contract_common_perm_create : Contract :=
  relates 1 "common_perm_create" (HookIn * list Perm) Z any_input
    (masked_post (path_hook true)) (masked_binds (path_hook true) eq_refl).

Definition contract_common_perm_dir_dentry : Contract :=
  relates 1 "common_perm_dir_dentry" (HookIn * list Perm) Z any_input
    (masked_post (path_hook false)) (masked_binds (path_hook false) eq_refl).

(* A dentry without an inode is outside mediation too. *)
Definition contract_common_perm_rm : Contract :=
  relates 1 "common_perm_rm" (HookIn * list Perm) Z any_input
    (masked_post (path_hook true)) (masked_binds (path_hook true) eq_refl).

Definition contract_apparmor_inode_getattr : Contract :=
  relates 1 "apparmor_inode_getattr" HookIn Z any_input
    (hook_post (path_hook true [p_getattr])) (hook_binds _ eq_refl).

Definition contract_apparmor_path_chmod : Contract :=
  relates 1 "apparmor_path_chmod" HookIn Z any_input
    (hook_post (path_hook true [p_chmod])) (hook_binds _ eq_refl).

Definition contract_apparmor_path_chown : Contract :=
  relates 1 "apparmor_path_chown" HookIn Z any_input
    (hook_post (path_hook true [p_chown])) (hook_binds _ eq_refl).

Definition contract_apparmor_path_mkdir : Contract :=
  relates 1 "apparmor_path_mkdir" HookIn Z any_input
    (hook_post (path_hook true [p_create])) (hook_binds _ eq_refl).

Definition contract_apparmor_path_mknod : Contract :=
  relates 1 "apparmor_path_mknod" HookIn Z any_input
    (hook_post (path_hook true [p_create])) (hook_binds _ eq_refl).

Definition contract_apparmor_path_symlink : Contract :=
  relates 1 "apparmor_path_symlink" HookIn Z any_input
    (hook_post (path_hook true [p_create])) (hook_binds _ eq_refl).

Definition contract_apparmor_path_rmdir : Contract :=
  relates 1 "apparmor_path_rmdir" HookIn Z any_input
    (hook_post (path_hook true [p_delete])) (hook_binds _ eq_refl).

Definition contract_apparmor_path_unlink : Contract :=
  relates 1 "apparmor_path_unlink" HookIn Z any_input
    (hook_post (path_hook true [p_delete])) (hook_binds _ eq_refl).

Definition contract_apparmor_path_truncate : Contract :=
  relates 1 "apparmor_path_truncate" HookIn Z any_input
    (hook_post (path_hook true [PermW; p_setattr])) (hook_binds _ eq_refl).

Definition contract_apparmor_file_truncate : Contract :=
  relates 1 "apparmor_file_truncate" HookIn Z any_input
    (hook_post (path_hook true [PermW; p_setattr])) (hook_binds _ eq_refl).

(* The link name and the target after it: the two lookups of the system. *)
Definition contract_apparmor_path_link : Contract :=
  relates 1 "apparmor_path_link" HookIn Z any_input
    (hook_post (path_hook true [PermL])) (hook_binds _ eq_refl).

Definition contract_aa_path_link : Contract :=
  relates 1 "aa_path_link" HookIn Z any_input
    (hook_post (bare_path_hook [PermL])) (hook_binds _ eq_refl).

(* A rename: the old name as a source and the new one as a destination, both with
   the condition of the old inode; and in an exchange the new name as a source and
   the old one as a destination, both with the condition of the new inode. rn_old:
   the old name, whose owner is that of the old inode. rn_new_owner: the owner of
   the new inode, which is there in an exchange. *)
Definition rename_source : list Perm :=
  [PermR; p_getattr; PermW; p_setattr; p_delete].
Definition rename_dest : list Perm := [PermW; p_setattr; p_create].

Record RenameIn : Type := {
  rn_old : HookIn;
  rn_new_name : string;
  rn_new_owner : nat;
  rn_new_outside : bool;
  rn_exchange : bool }.

Definition rename_exempt (x : RenameIn) : bool :=
  hk_outside (rn_old x) || (rn_exchange x && rn_new_outside x).

(* One of the checks: a name, with the owner of an inode. *)
Definition name_check (x : RenameIn) (name : string) (owner : nat) : HookIn :=
  {| hk_profiles := hk_profiles (rn_old x);
     hk_bits := hk_bits (rn_old x);
     hk_outside := false;
     hk_bound := false;
     hk_name := name;
     hk_target := None;
     hk_subject := hk_subject (rn_old x);
     hk_owner := owner |}.

Definition rename_ok (x : RenameIn) : bool :=
  let src := path_hook false rename_source in
  let dst := path_hook false rename_dest in
  let old_name := hk_name (rn_old x) in
  let old_owner := hk_owner (rn_old x) in
  hook_ok src (name_check x old_name old_owner) &&
  hook_ok dst (name_check x (rn_new_name x) old_owner) &&
  (negb (rn_exchange x) ||
   (hook_ok src (name_check x (rn_new_name x) (rn_new_owner x)) &&
    hook_ok dst (name_check x old_name (rn_new_owner x)))).

Definition rename_post (x : RenameIn) (r : Z) : Prop :=
  (r <= 0)%Z /\
  (r = 0%Z -> rename_exempt x || rename_ok x = true) /\
  (rename_exempt x || label_unconfined (hk_profiles (rn_old x)) = true -> r = 0%Z).

Definition rename_by (m : Mode) : RenameIn :=
  {| rn_old := on_profiles [sample_profile m];
     rn_new_name := "other";
     rn_new_owner := 0;
     rn_new_outside := false;
     rn_exchange := false |}.

Lemma rename_binds : RelatesBinds any_input rename_post.
Proof.
  exists (rename_by MUnconfined), 0%Z, (rename_by MEnforce), e_acces.
  split; [exact I|].
  split; [split; [lia|split; [intros _; vm_compute; reflexivity|reflexivity]]|].
  split; [exact I|].
  split; [split; [unfold e_acces; lia|split; discriminate]|].
  intros [_ [H _]]. specialize (H eq_refl). vm_compute in H. discriminate.
Qed.

Definition contract_apparmor_path_rename : Contract :=
  relates 1 "apparmor_path_rename" RenameIn Z any_input rename_post rename_binds.

(* The file permissions of a socket bound to a path; a path without a dentry
   is outside. The mask is restricted to the permissions of NET_FS_PERMS, which
   the entry does not list: they are the third part of the input. A label of
   which no profile mediates the class of files is let through. The check of the path
   is made with the socket condition: the last part of the input tells which profiles
   mediate the unix sockets, and the others let the access through. *)
Definition no_file_class (x : HookIn) : bool :=
  forallb (fun p => negb (pf_mediates p ClFile)) (hk_profiles x).

Definition fs_hook (perms : list Perm) : HookSpec :=
  {| hs_gate := false;
     hs_outside := true;
     hs_file := true;
     hs_unix := false;
     hs_class := ClFile;
     hs_perms := perms;
     hs_fails := Some path_fails |}.

Definition FsMask : Type := (HookIn * list Perm * (Perm -> bool))%type.

Definition unix_fs_post (x : FsMask * (ProfileId -> bool)) (r : Z) : Prop :=
  let '(h, l, kept) := fst x in
  if no_file_class h then r = 0%Z
  else sock_post true (fs_hook (filter kept l))
         {| sc_flag := true; sc_unix := snd x |} h r.

Definition fs_by (m : Mode) : FsMask * (ProfileId -> bool) :=
  ((on_profiles [sample_profile m], [PermR], fun _ => true), fun _ => true).

Lemma unix_fs_binds : RelatesBinds any_input unix_fs_post.
Proof.
  destruct (sock_refused true (fs_hook [PermR]) eq_refl eq_refl) as [H1 H2].
  exists (fs_by MUnconfined), 0%Z, (fs_by MEnforce), e_acces.
  split; [exact I|]. split; [exact (sock_allowed true (fs_hook [PermR]) eq_refl)|].
  split; [exact I|]. split; [exact H1|exact H2].
Qed.

Definition contract_unix_fs_perm : Contract :=
  relates 1 "unix_fs_perm" (FsMask * (ProfileId -> bool)) Z any_input
    unix_fs_post unix_fs_binds.

(* P12 for a label: a class that every profile ignores is let through, and a
   profile that denies all that is asked, having no rule, makes the request
   fail. A profile that mediates files and not the unix sockets lets it through all the
   same, and so does a path without a dentry. *)
Definition p12_label (x : FsMask) (r : Z) : Prop :=
  let rq := hook_request (path_hook true (snd (fst x))) (fst (fst x)) in
  ((forall p q, In p (hk_profiles (fst (fst x))) -> In q (snd (fst x)) ->
      dc_verdict (perm_decide p rq KPath q) = VIgnored) -> r = 0%Z) /\
  (snd (fst x) <> [] ->
   (exists p, In p (hk_profiles (fst (fst x))) /\ denying (pf_mode p) = true /\
      (forall key, pf_rules p key = None) /\
      forall q, In q (snd (fst x)) -> dc_verdict (perm_decide p rq KPath q) = VDenied) ->
   r <> 0%Z).

Theorem unix_fs_differs_p12 :
  Differs contract_unix_fs_perm
    (fun (x : FsMask * (ProfileId -> bool)) (r : Z) => p12_label (fst x) r).
Proof.
  exists ((on_profiles [sample_profile MEnforce], [PermR], fun _ => true),
          fun _ => false), 0%Z.
  split; [exact I|]. split.
  - split; [|reflexivity]. split; [lia|]. split; [intros _; reflexivity|].
    split; [left; reflexivity|discriminate].
  - intros [_ H]. apply (H ltac:(discriminate)); [|reflexivity].
    exists (sample_profile MEnforce). split; [left; reflexivity|].
    split; [reflexivity|]. split; [reflexivity|].
    intros q [<-|[]]. reflexivity.
Qed.

(* The resolution of a name. *)
Definition contract_aa_path_name : Contract := opaque 1 "aa_path_name".

(* The null device of the system is refused before its name is looked up. The second part
   of the input is what aa_path_name returns, which is handed on. *)
Definition contract_path_name : Contract :=
  functional 1 "path_name" (bool * Z) Z
    (fun x => if fst x then e_acces else snd x)
    (varies_on _ (false, 0%Z) (true, 0%Z) (Z.eqb 0) eq_refl eq_refl).

Definition contract_d_namespace_path : Contract := opaque 1 "d_namespace_path".

(* connect: the connect flag; or the two flags with a mount of the current
   namespace. The name is a list of characters, the room what the buffer has
   left before it. *)
Record DisconnectIn : Type := {
  dn_connect : bool;
  dn_chroot_ns_flags : bool;
  dn_our_mount : bool;
  dn_name : string;
  dn_prefix : option string;
  dn_room : nat }.

Definition prepend_to (room : nat) (s name : string) : Z * string * nat :=
  if Nat.ltb room (String.length s) then (e_nametoolong, name, room)
  else (0%Z, (s ++ name)%string, room - String.length s).

Definition starts_slash (s : string) : bool := String.prefix "/" s.

Definition disconnect_name (x : DisconnectIn) : Z * string :=
  if dn_connect x || (dn_chroot_ns_flags x && dn_our_mount x)
  then
    let '(e1, n1, r1) := if starts_slash (dn_name x) then (0%Z, dn_name x, dn_room x)
                         else prepend_to (dn_room x) "/" (dn_name x) in
    if Z.eqb e1 0
    then match dn_prefix x with
         | Some p => fst (prepend_to r1 p n1)
         | None => (0%Z, n1)
         end
    else (e1, n1)
  else (e_acces, if starts_slash (dn_name x)
                 then substring 1 (String.length (dn_name x) - 1) (dn_name x)
                 else dn_name x).

Definition name_to_disconnect (c : bool) : DisconnectIn :=
  {| dn_connect := c;
     dn_chroot_ns_flags := false;
     dn_our_mount := false;
     dn_name := "/a";
     dn_prefix := None;
     dn_room := 4 |}.

Definition contract_disconnect : Contract :=
  functional 1 "disconnect" DisconnectIn (Z * string) disconnect_name
    (varies_on _ (name_to_disconnect true) (name_to_disconnect false)
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

Definition contract_prepend : Contract :=
  functional 1 "prepend" (nat * string * string) (Z * string * nat)
    (fun x => prepend_to (fst (fst x)) (snd (fst x)) (snd x))
    (varies_on _ (4, "/", "a") (0, "/", "a") (fun r => Z.eqb (fst (fst r)) 0)
       eq_refl eq_refl).

Definition contract_path_mediated_fs : Contract :=
  functional 1 "path_mediated_fs" bool bool negb
    (varies_on _ false true (fun b => b) eq_refl eq_refl).

(* The flags of the profile, with the one for a directory. *)
Definition contract_path_flags : Contract :=
  functional 1 "path_flags" (list nat * bool) (list nat)
    (fun x => if snd x then 0 :: fst x else fst x)
    (varies_on _ ([], false) ([], true) is_nil eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Capabilities, limits, namespaces, rings.                            *)

Definition plain_hook (c : MedClass) (perms : list Perm) (fails : option (list Z))
    : HookSpec :=
  {| hs_gate := true;
     hs_outside := false;
     hs_file := false;
     hs_unix := false;
     hs_class := c;
     hs_perms := perms;
     hs_fails := fails |}.

Definition cap_post (x : HookIn * nat) (r : Z) : Prop :=
  hook_post (plain_hook ClCapability [p_capability (snd x)] (Some [])) (fst x) r.

Lemma cap_binds : RelatesBinds any_input cap_post.
Proof.
  destruct (hook_binds (plain_hook ClCapability [p_capability 0] (Some [])) eq_refl)
    as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists (a, 0), b, (a', 0), b'. unfold any_input. auto.
Qed.

Definition contract_aa_capable : Contract :=
  relates 1 "aa_capable" (HookIn * nat) Z any_input cap_post cap_binds.

Definition contract_apparmor_capable : Contract :=
  relates 1 "apparmor_capable" (HookIn * nat) Z any_input cap_post cap_binds.

(* Each confined profile leaves of a set what aa_profile_capget gives for it; an
   unconfined one takes nothing away. *)
Definition cap_cut (l : list CapGet) (s : N) : N :=
  fold_right (fun c t => if mode_is (cg_mode c) PmUnconfined then t
                         else N.land (capget c) t) s l.

(* The profiles of the label of the target, then the effective set and the permitted
   one. *)
Definition contract_apparmor_capget : Contract :=
  functional 1 "apparmor_capget" (list CapGet * N * N) (N * N)
    (fun x => (cap_cut (fst (fst x)) (snd (fst x)), cap_cut (fst (fst x)) (snd x)))
    (varies_on _ ([old_capget PmEnforce 0], 1%N, 1%N)
       ([old_capget PmUnconfined 0], 1%N, 1%N)
       (fun r => N.eqb (fst r) 0) eq_refl eq_refl).

Definition contract_apparmor_userns_create : Contract :=
  relates 1 "apparmor_userns_create" HookIn Z any_input
    (hook_post (plain_hook ClDomain [p_userns_create] (Some [])))
    (hook_binds _ eq_refl).

(* A check made for every profile of the label, unconfined or not: the class and
   the permissions of each. Success needs that of every profile; which error comes
   back when several fail is not said. *)
Definition every_check (l : list ClassCheck) (r : Z) : Prop :=
  (r <= 0)%Z /\
  (r = 0%Z <-> forallb (fun c => Z.eqb 0 (fst (class_check false c))) l = true).

Lemma every_check_binds : RelatesBinds any_input every_check.
Proof.
  exists [], 0%Z, [mediated_read PmEnforce null_perms], e_acces.
  split; [exact I|]. split; [split; [lia|split; reflexivity]|]. split; [exact I|].
  split; [split; [unfold e_acces; lia|split; discriminate]|].
  intros [_ [H _]]. discriminate (H eq_refl).
Qed.

(* P7 for such a check: a label of unconfined profiles is refused nothing. The
   rules of an unconfined profile are asked all the same. *)
Definition every_p7 (l : list ClassCheck) (r : Z) : Prop :=
  label_unconfined (map (fun c => as_profile (cc_mediated c) (cc_perm c)) l) = true ->
  r = 0%Z.

Lemma unconfined_checked :
  any_input [mediated_read PmUnconfined null_perms] /\
  every_check [mediated_read PmUnconfined null_perms] e_acces /\
  ~ every_p7 [mediated_read PmUnconfined null_perms] e_acces.
Proof.
  split; [exact I|].
  split; [split; [unfold e_acces; lia|split; discriminate]|].
  intros H. discriminate (H eq_refl).
Qed.

(* No check of an unconfined profile comes first; the names are looked up before
   the rules, so that any error is admitted for any label. *)
Definition ungated (c : MedClass) (perms : list Perm) (fails : option (list Z))
    : HookSpec :=
  {| hs_gate := false;
     hs_outside := false;
     hs_file := false;
     hs_unix := false;
     hs_class := c;
     hs_perms := perms;
     hs_fails := fails |}.

Definition contract_apparmor_uring_override_creds : Contract :=
  relates 1 "apparmor_uring_override_creds" (list ClassCheck) Z any_input every_check
    every_check_binds.

Definition contract_apparmor_uring_sqpoll : Contract :=
  relates 1 "apparmor_uring_sqpoll" (list ClassCheck) Z any_input every_check
    every_check_binds.

Theorem uring_override_differs_p7 :
  Differs contract_apparmor_uring_override_creds every_p7.
Proof. eexists _, _. exact unconfined_checked. Qed.

Theorem uring_sqpoll_differs_p7 : Differs contract_apparmor_uring_sqpoll every_p7.
Proof. eexists _, _. exact unconfined_checked. Qed.

(* A limit: the rule of the profile for the resource, the new hard limit, and
   the audit. *)
Record LimitIn : Type := {
  li_rule : option N;
  li_new : N;
  li_mode : PMode;
  li_audit : AudMode }.

Definition limit_error (x : LimitIn) : Z :=
  match li_rule x with
  | Some m => if N.ltb m (li_new x) then e_acces else 0%Z
  | None => 0%Z
  end.

Definition limit_result (x : LimitIn) : Outcome :=
  fst (audit_result (auto_audit (li_mode x) (li_audit x) (limit_error x))).

Definition limit_to (n : N) : LimitIn :=
  {| li_rule := Some 5%N; li_new := n; li_mode := PmEnforce; li_audit := AmNormal |}.

Definition contract_profile_setrlimit : Contract :=
  functional 1 "profile_setrlimit" LimitIn Outcome limit_result
    (varies_on _ (limit_to 5%N) (limit_to 6%N) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl).

Definition contract_audit_resource : Contract :=
  functional 1 "audit_resource" (PMode * AudMode * Z) Outcome
    (fun x => fst (audit_result (auto_audit (fst (fst x)) (snd (fst x)) (snd x))))
    (varies_on _ (PmEnforce, AmNormal, 0%Z) (PmEnforce, AmNormal, e_acces)
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

(* ts_foreign: the target has another label and the subject lacks the
   capability; every profile of the subject then refuses. *)
Record TaskLimit : Type := {
  ts_limits : list LimitIn;
  ts_foreign : bool }.

Definition task_limit_result (x : TaskLimit) : Z :=
  first_error (map (fun l =>
    if ts_foreign x
    then fst (fst (audit_result (auto_audit (li_mode l) (li_audit l) e_acces)))
    else if mode_is (li_mode l) PmUnconfined then 0%Z
    else fst (limit_result l)) (ts_limits x)).

(* Which error comes back when several profiles fail is not said. *)
Definition task_limit_post (gate : bool) (x : TaskLimit) (r : Z) : Prop :=
  if gate && forallb (fun l => mode_is (li_mode l) PmUnconfined) (ts_limits x)
  then r = 0%Z
  else (r <= 0)%Z /\ (r = 0%Z <-> task_limit_result x = 0%Z).

Lemma task_limit_binds (gate : bool) : RelatesBinds any_input (task_limit_post gate).
Proof.
  exists {| ts_limits := [limit_to 5%N]; ts_foreign := false |}, 0%Z,
    {| ts_limits := [limit_to 6%N]; ts_foreign := false |}, e_acces.
  unfold task_limit_post. simpl. rewrite andb_false_r.
  split; [exact I|]. split; [split; [lia|split; reflexivity]|]. split; [exact I|].
  split; [split; [unfold e_acces; lia|split; discriminate]|].
  intros [_ [H _]]. discriminate (H eq_refl).
Qed.

Definition contract_aa_task_setrlimit : Contract :=
  relates 1 "aa_task_setrlimit" TaskLimit Z any_input (task_limit_post false)
    (task_limit_binds false).

Definition contract_apparmor_task_setrlimit : Contract :=
  relates 1 "apparmor_task_setrlimit" TaskLimit Z any_input (task_limit_post true)
    (task_limit_binds true).

Definition contract_aa_map_resource : Contract :=
  functional 1 "aa_map_resource" ((nat -> nat) * nat) nat (fun x => fst x (snd x))
    (varies_on _ (fun n => n, 0) (fun n => n, 1) (Nat.eqb 0) eq_refl eq_refl).

Definition contract_aa_free_rlimit_rules : Contract :=
  opaque 1 "aa_free_rlimit_rules".

(* ------------------------------------------------------------------ *)
(* Mounts.                                                             *)

(* Every profile of the label is asked, the names and the buffers coming
   first. The error of a lookup of a name is handed on, whatever it is. *)
Definition mount_hook (perms : list Perm) : HookSpec := ungated ClMount perms None.

Definition contract_aa_remount : Contract :=
  relates 1 "aa_remount" HookIn Z any_input
    (hook_post (mount_hook [p_mount])) (hook_binds _ eq_refl).

Definition contract_aa_bind_mount : Contract :=
  relates 1 "aa_bind_mount" HookIn Z any_input
    (hook_post (mount_hook [p_mount])) (hook_binds _ eq_refl).

Definition contract_aa_mount_change_type : Contract :=
  relates 1 "aa_mount_change_type" HookIn Z any_input
    (hook_post (mount_hook [p_mount])) (hook_binds _ eq_refl).

Definition contract_aa_move_mount : Contract :=
  relates 1 "aa_move_mount" HookIn Z any_input
    (hook_post (mount_hook [p_mount])) (hook_binds _ eq_refl).

Definition contract_aa_move_mount_old : Contract :=
  relates 1 "aa_move_mount_old" HookIn Z any_input
    (hook_post (mount_hook [p_mount])) (hook_binds _ eq_refl).

Definition contract_aa_new_mount : Contract :=
  relates 1 "aa_new_mount" HookIn Z any_input
    (hook_post (mount_hook [p_mount])) (hook_binds _ eq_refl).

Definition contract_aa_umount : Contract :=
  relates 1 "aa_umount" HookIn Z any_input
    (hook_post (mount_hook [p_umount])) (hook_binds _ eq_refl).

Definition gated_mount (perms : list Perm) : HookSpec := plain_hook ClMount perms None.

Definition contract_apparmor_sb_umount : Contract :=
  relates 1 "apparmor_sb_umount" HookIn Z any_input
    (hook_post (gated_mount [p_umount])) (hook_binds _ eq_refl).

Definition contract_apparmor_move_mount : Contract :=
  relates 1 "apparmor_move_mount" HookIn Z any_input
    (hook_post (gated_mount [p_mount])) (hook_binds _ eq_refl).

Definition contract_apparmor_sb_mount : Contract :=
  relates 1 "apparmor_sb_mount" HookIn Z any_input
    (hook_post (gated_mount [p_mount])) (hook_binds _ eq_refl).

(* ------------------------------------------------------------------ *)
(* Sockets.                                                            *)

(* outside: the hook lets a socket labelled for the kernel through. unix: the
   socket can be a unix one. The error of the resolution of an address is that
   of the socket, whatever it is: None. *)
Definition net_hook (gate outside unix : bool) (perms : list Perm)
    (fails : option (list Z)) : HookSpec :=
  {| hs_gate := gate;
     hs_outside := outside;
     hs_file := false;
     hs_unix := unix;
     hs_class := ClNetwork;
     hs_perms := perms;
     hs_fails := fails |}.

Definition contract_aa_af_perm : Contract :=
  relates 1 "aa_af_perm" (HookIn * list Perm) Z any_input
    (masked_post (fun l => net_hook true false false l (Some [])))
    (masked_binds (fun l => net_hook true false false l (Some [])) eq_refl).

Definition contract_aa_label_sk_perm : Contract :=
  relates 1 "aa_label_sk_perm" (HookIn * list Perm) Z any_input
    (masked_post (fun l => net_hook true true false l (Some [])))
    (masked_binds (fun l => net_hook true true false l (Some [])) eq_refl).

Definition contract_aa_sk_perm : Contract :=
  relates 1 "aa_sk_perm" (HookIn * list Perm) Z any_input
    (masked_post (fun l => net_hook true true false l (Some [])))
    (masked_binds (fun l => net_hook true true false l (Some [])) eq_refl).

(* The label mediates the network class: the bit of the class is in the mask of one
   of its profiles, and the mask of an unconfined profile never has it. A profile in
   noexec mode, which no entry names, is counted as one that mediates, since the
   system refuses its transitions whatever the class is. *)
Definition net_mediated (ps : list Profile) : bool :=
  existsb (fun p => match pf_mode p with
                    | MUnconfined => false
                    | MNoexec => true
                    | _ => pf_mediates p ClNetwork
                    end) ps.

(* The checks of the inet sockets: nothing is asked, and no address is resolved,
   for a socket labelled for the kernel, where kernel says that the entry looks, nor
   for a label that does not mediate the network class. *)
Definition inet_exempt (kernel : bool) (x : HookIn) : bool :=
  (kernel && hk_outside x) || negb (net_mediated (hk_profiles x)).

Definition inet_post (kernel : bool) (perms : list Perm) (x : HookIn) (r : Z) : Prop :=
  if inet_exempt kernel x then r = 0%Z
  else hook_post (net_hook false kernel false perms None) x r.

Lemma inet_asked (kernel : bool) :
  inet_exempt kernel (on_profiles [sample_profile MEnforce]) = false.
Proof. destruct kernel; reflexivity. Qed.

Lemma inet_binds (kernel : bool) (perms : list Perm) :
  is_nil perms = false -> RelatesBinds any_input (inet_post kernel perms).
Proof.
  intros H. destruct (enforce_refuses (net_hook false kernel false perms None) H)
    as [E1 E2].
  exists (on_profiles [sample_profile MUnconfined]), 0%Z,
    (on_profiles [sample_profile MEnforce]), e_acces.
  split; [exact I|].
  split; [unfold inet_post, inet_exempt; simpl; rewrite orb_true_r; reflexivity|].
  split; [exact I|]. unfold inet_post. rewrite inet_asked. split.
  - split; [unfold e_acces; lia|]. split; [discriminate|].
    split; [rewrite E2; discriminate|discriminate].
  - intros [_ [K _]]. rewrite E1 in K. discriminate (K eq_refl).
Qed.

Arguments inet_binds & kernel perms _.

Definition inet_masked (kernel : bool) (x : HookIn * list Perm) (r : Z) : Prop :=
  inet_post kernel (snd x) (fst x) r.

Lemma inet_masked_binds (kernel : bool) : RelatesBinds any_input (inet_masked kernel).
Proof.
  destruct (inet_binds kernel [PermR] eq_refl)
    as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists (a, [PermR]), b, (a', [PermR]), b'. unfold any_input. auto.
Qed.

Definition contract_inet_label_sock_perm : Contract :=
  relates 1 "inet_label_sock_perm" (HookIn * list Perm) Z any_input
    (inet_masked false) (inet_masked_binds false).

Definition contract_aa_inet_sock_perm : Contract :=
  relates 1 "aa_inet_sock_perm" (HookIn * list Perm) Z any_input
    (inet_masked true) (inet_masked_binds true).

(* The mask of a socket file: the third part of the input tells the bits of it
   that are asked of a peer. Without a peer they are asked of nobody, so success
   needs the other bits only; what is plainly allowed has all of them. *)
Definition FileMask : Type := (HookIn * list Perm * (Perm -> bool))%type.

Definition local_bits (x : FileMask) : list Perm :=
  filter (fun q => negb (snd x q)) (snd (fst x)).

Definition file_mask_post (f : list Perm -> HookSpec) (x : FileMask) (r : Z) : Prop :=
  (r <= 0)%Z /\
  (r = 0%Z -> hook_ok (f (local_bits x)) (fst (fst x)) = true) /\
  (hook_clean (f (snd (fst x))) (fst (fst x)) = true ->
   r = 0%Z \/ fails_with (hs_fails (f (snd (fst x)))) r).

Lemma file_mask_binds (f : list Perm -> HookSpec) :
  hs_perms (f [PermR]) = [PermR] -> RelatesBinds any_input (file_mask_post f).
Proof.
  intros E. assert (N : is_nil (hs_perms (f [PermR])) = false) by (rewrite E; reflexivity).
  destruct (enforce_refuses (f [PermR]) N) as [E1 E2].
  exists (on_profiles [sample_profile MUnconfined], [PermR], fun _ => false), 0%Z,
    (on_profiles [sample_profile MEnforce], [PermR], fun _ => false), e_acces.
  split; [exact I|]. split.
  - split; [lia|]. split; [|auto]. intros _.
    change (hook_ok (f [PermR]) (on_profiles [sample_profile MUnconfined]) = true).
    unfold hook_ok, lets_through. simpl.
    rewrite unconfined_passes by reflexivity. simpl. apply orb_true_r.
  - split; [exact I|]. split.
    + split; [unfold e_acces; lia|]. split; [discriminate|].
      change (hook_clean (f [PermR]) (on_profiles [sample_profile MEnforce]) = true ->
        e_acces = 0%Z \/ fails_with (hs_fails (f [PermR])) e_acces).
      rewrite E2. discriminate.
    + intros [_ [K _]].
      change (0%Z = 0%Z ->
        hook_ok (f [PermR]) (on_profiles [sample_profile MEnforce]) = true) in K.
      rewrite E1 in K. discriminate (K eq_refl).
Qed.

(* The second part of the input: the socket has a peer address. The local bits are
   asked first; with a peer address the whole request is asked after them. *)
Definition inet_file_post (x : FileMask * bool) (r : Z) : Prop :=
  let f := fun l => net_hook false false false l None in
  let h := fst (fst (fst x)) in
  if inet_exempt false h then r = 0%Z
  else file_mask_post f (fst x) r /\
    (r = 0%Z -> snd x = true -> hook_ok (f (snd (fst (fst x)))) h = true).

Definition file_of (m : Mode) (peer : bool) : FileMask * bool :=
  ((on_profiles [sample_profile m], [PermR], fun _ => true), peer).

Lemma inet_file_binds : RelatesBinds any_input inet_file_post.
Proof.
  destruct (enforce_refuses (net_hook false false false [PermR] None) eq_refl)
    as [E1 E2].
  exists (file_of MUnconfined true), 0%Z, (file_of MEnforce true), e_acces.
  split; [exact I|]. split; [reflexivity|]. split; [exact I|]. split.
  - split; [|discriminate]. split; [unfold e_acces; lia|]. split; [discriminate|].
    right. reflexivity.
  - intros [_ K]. specialize (K eq_refl eq_refl).
    change (hook_ok (net_hook false false false [PermR] None)
      (on_profiles [sample_profile MEnforce]) = true) in K.
    rewrite E1 in K. discriminate.
Qed.

Definition contract_aa_inet_file_perm : Contract :=
  relates 1 "aa_inet_file_perm" (FileMask * bool) Z any_input inet_file_post
    inet_file_binds.

Definition contract_aa_inet_msg_perm : Contract :=
  relates 1 "aa_inet_msg_perm" (HookIn * list Perm) Z any_input
    (inet_masked true) (inet_masked_binds true).

Definition contract_aa_inet_opt_perm : Contract :=
  relates 1 "aa_inet_opt_perm" (HookIn * list Perm) Z any_input
    (inet_masked true) (inet_masked_binds true).

(* Here the address of the listening socket is mapped before it is looked whether the
   label mediates the class: for a label that does not, nothing is asked, and the
   error of the mapping can still come back. A socket of the kernel is let through
   first. *)
Definition accept_hook : HookSpec := net_hook false true false [p_accept] None.

Definition accept_post (x : HookIn) (r : Z) : Prop :=
  if hk_outside x then r = 0%Z
  else if net_mediated (hk_profiles x) then hook_post accept_hook x r
  else r = 0%Z \/ (r < 0)%Z.

Lemma accept_binds : RelatesBinds any_input accept_post.
Proof.
  destruct (enforce_refuses accept_hook eq_refl) as [E1 E2].
  exists (on_profiles [sample_profile MUnconfined]), 0%Z,
    (on_profiles [sample_profile MEnforce]), e_acces.
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|]. split.
  - change (hook_post accept_hook (on_profiles [sample_profile MEnforce]) e_acces).
    split; [unfold e_acces; lia|]. split; [discriminate|].
    split; [rewrite E2; discriminate|discriminate].
  - intros H. change (hook_post accept_hook (on_profiles [sample_profile MEnforce]) 0%Z) in H.
    destruct H as [_ [K _]]. rewrite E1 in K. discriminate (K eq_refl).
Qed.

Definition contract_aa_inet_accept_perm : Contract :=
  relates 1 "aa_inet_accept_perm" HookIn Z any_input accept_post accept_binds.

Definition contract_aa_inet_bind_perm : Contract :=
  relates 1 "aa_inet_bind_perm" HookIn Z any_input
    (inet_post true [p_bind]) (inet_binds _ _ eq_refl).

(* The length of the destination address, and whether its family is the unspecified
   one. A length shorter than the field of the family is refused before any label is
   read; the unspecified family, which asks to disconnect, has the check of
   aa_sk_perm. *)
Definition family_field : nat := 2.

Definition inet_connect_post (x : HookIn * (nat * bool)) (r : Z) : Prop :=
  if Nat.ltb (fst (snd x)) family_field then r = e_inval
  else if snd (snd x)
  then hook_post (net_hook true true false [p_connect] (Some [])) (fst x) r
  else inet_post true [p_connect] (fst x) r.

Lemma inet_connect_binds : RelatesBinds any_input inet_connect_post.
Proof.
  destruct (inet_binds true [p_connect] eq_refl)
    as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists (a, (16, false)), b, (a', (16, false)), b'. unfold any_input. auto.
Qed.

Definition contract_aa_inet_connect_perm : Contract :=
  relates 1 "aa_inet_connect_perm" (HookIn * (nat * bool)) Z any_input
    inet_connect_post inet_connect_binds.

Definition contract_aa_inet_listen_perm : Contract :=
  relates 1 "aa_inet_listen_perm" HookIn Z any_input
    (inet_post true [p_listen]) (inet_binds _ _ eq_refl).

(* There is no way out for a socket of the kernel here, and the check runs for
   every profile, not only for the confined ones. *)
Definition contract_aa_inet_create_perm : Contract :=
  relates 1 "aa_inet_create_perm" (list ClassCheck) Z any_input every_check
    every_check_binds.

Theorem inet_create_differs_p7 : Differs contract_aa_inet_create_perm every_p7.
Proof. eexists _, _. exact unconfined_checked. Qed.

Definition contract_aa_unix_label_sk_perm : Contract :=
  relates 1 "aa_unix_label_sk_perm" (HookIn * list Perm) Z any_input
    (masked_post (fun l => net_hook true false true l (Some path_fails)))
    (masked_binds (fun l => net_hook true false true l (Some path_fails)) eq_refl).

Definition contract_aa_unix_sock_perm : Contract :=
  relates 1 "aa_unix_sock_perm" (HookIn * list Perm) Z any_input
    (masked_post (fun l => net_hook true false true l (Some path_fails)))
    (masked_binds (fun l => net_hook true false true l (Some path_fails)) eq_refl).

Definition contract_aa_unix_opt_perm : Contract :=
  relates 1 "aa_unix_opt_perm" (HookIn * list Perm) Z any_input
    (masked_post (fun l => net_hook true false true l (Some path_fails)))
    (masked_binds (fun l => net_hook true false true l (Some path_fails)) eq_refl).

Definition contract_aa_unix_accept_perm : Contract :=
  relates 1 "aa_unix_accept_perm" HookIn Z any_input
    (hook_post (net_hook true false true [p_accept] (Some path_fails)))
    (hook_binds _ eq_refl).

Definition contract_aa_unix_listen_perm : Contract :=
  relates 1 "aa_unix_listen_perm" HookIn Z any_input
    (hook_post (net_hook true false true [p_listen] (Some path_fails)))
    (hook_binds _ eq_refl).

Definition contract_aa_unix_create_perm : Contract :=
  relates 1 "aa_unix_create_perm" HookIn Z any_input
    (hook_post (net_hook true false false [p_create] (Some [])))
    (hook_binds _ eq_refl).

(* The second part: the length of the address, which is checked first, for an
   unconfined label too. *)
Definition bad_length (len : nat) : bool := Nat.ltb len 2 || Nat.ltb 110 len.

Definition unix_bind_post (x : HookIn * nat) (r : Z) : Prop :=
  if bad_length (snd x) then r = e_inval
  else hook_post (net_hook true false true [p_bind] (Some [])) (fst x) r.

Lemma unix_bind_binds : RelatesBinds any_input unix_bind_post.
Proof.
  destruct (hook_binds (net_hook true false true [p_bind] (Some [])) eq_refl)
    as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists (a, 2), b, (a', 2), b'. unfold any_input. auto.
Qed.

Definition contract_aa_unix_bind_perm : Contract :=
  relates 1 "aa_unix_bind_perm" (HookIn * nat) Z any_input unix_bind_post
    unix_bind_binds.

(* The hooks dispatch on the family. Of a kernel socket nothing is asked, nor of an
   unconfined label. For the inet families the check of the creation then runs for
   every profile of the label, an unconfined one of a stack too, whose rules are
   asked like those of a confined one; for the others it runs for the confined
   ones. *)
Inductive CreateFamily : Type :=
  | CfUnix
  | CfInet
  | CfOther.

(* An unconfined profile whose rules are asked: they refuse what they leave
   open. *)
Definition asked_profile (p : Profile) : Profile :=
  {| pf_id := pf_id p;
     pf_attach := pf_attach p;
     pf_is_hat := pf_is_hat p;
     pf_mode := if mode_eqb (pf_mode p) MUnconfined then MEnforce else pf_mode p;
     pf_mediates := pf_mediates p;
     pf_rules := pf_rules p |}.

Definition all_asked (x : HookIn) : HookIn :=
  {| hk_profiles := map asked_profile (hk_profiles x);
     hk_bits := hk_bits x;
     hk_outside := hk_outside x;
     hk_bound := hk_bound x;
     hk_name := hk_name x;
     hk_target := hk_target x;
     hk_subject := hk_subject x;
     hk_owner := hk_owner x |}.

Definition create_spec : HookSpec := net_hook true true false [p_create] (Some []).

Definition create_post (x : HookIn * CreateFamily) (r : Z) : Prop :=
  if hk_outside (fst x) || label_unconfined (hk_profiles (fst x)) then r = 0%Z
  else hook_post create_spec match snd x with
                             | CfInet => all_asked (fst x)
                             | _ => fst x
                             end r.

Lemma create_binds : RelatesBinds any_input create_post.
Proof.
  destruct (enforce_refuses create_spec eq_refl) as [E1 E2].
  exists (on_profiles [sample_profile MUnconfined], CfUnix), 0%Z,
    (on_profiles [sample_profile MEnforce], CfUnix), e_acces.
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  change (hook_post create_spec (on_profiles [sample_profile MEnforce]) e_acces /\
    ~ hook_post create_spec (on_profiles [sample_profile MEnforce]) 0%Z).
  split.
  - split; [unfold e_acces; lia|]. split; [discriminate|].
    split; [rewrite E2; discriminate|discriminate].
  - intros [_ [K _]]. rewrite E1 in K. discriminate (K eq_refl).
Qed.

Definition contract_apparmor_socket_create : Contract :=
  relates 1 "apparmor_socket_create" (HookIn * CreateFamily) Z any_input create_post
    create_binds.

(* A socket labelled for the kernel is let through for some families only, so
   the hooks below say nothing of it: outside is false, and success for such a
   socket is kept apart. *)
Definition family_post (perms : list Perm) (x : HookIn) (r : Z) : Prop :=
  if hk_outside x then (r <= 0)%Z
  else hook_post (net_hook false false true perms None) x r.

Lemma family_binds (perms : list Perm) :
  is_nil perms = false -> RelatesBinds any_input (family_post perms).
Proof.
  intros H. set (h := net_hook false false true perms None).
  exists (on_profiles [sample_profile MUnconfined]), 0%Z,
    (on_profiles [sample_profile MEnforce]), e_acces.
  destruct (enforce_refuses h H) as [E1 E2]. unfold family_post. simpl hk_outside.
  cbv iota. split; [exact I|]. split.
  - split; [lia|]. split; [|split; [auto|discriminate]]. intros _.
    unfold hook_ok, lets_through. simpl.
    rewrite unconfined_passes by reflexivity. reflexivity.
  - split; [exact I|]. split.
    + split; [unfold e_acces; lia|]. split; [discriminate|].
      split; [|discriminate]. fold h. rewrite E2. discriminate.
    + intros [_ [K _]]. fold h in K. rewrite E1 in K. discriminate (K eq_refl).
Qed.

Arguments family_binds & perms _.

Definition contract_apparmor_socket_accept : Contract :=
  relates 1 "apparmor_socket_accept" HookIn Z any_input (family_post [p_accept])
    (family_binds _ eq_refl).

Definition contract_apparmor_socket_bind : Contract :=
  relates 1 "apparmor_socket_bind" HookIn Z any_input (family_post [p_bind])
    (family_binds _ eq_refl).

Definition contract_apparmor_socket_listen : Contract :=
  relates 1 "apparmor_socket_listen" HookIn Z any_input (family_post [p_listen])
    (family_binds _ eq_refl).

Definition contract_apparmor_socket_getpeername : Contract :=
  relates 1 "apparmor_socket_getpeername" HookIn Z any_input
    (family_post [p_getattr]) (family_binds _ eq_refl).

Definition contract_apparmor_socket_getsockname : Contract :=
  relates 1 "apparmor_socket_getsockname" HookIn Z any_input
    (family_post [p_getattr]) (family_binds _ eq_refl).

Definition contract_apparmor_socket_getsockopt : Contract :=
  relates 1 "apparmor_socket_getsockopt" HookIn Z any_input
    (family_post [p_getopt]) (family_binds _ eq_refl).

Definition contract_apparmor_socket_setsockopt : Contract :=
  relates 1 "apparmor_socket_setsockopt" HookIn Z any_input
    (family_post [p_setopt]) (family_binds _ eq_refl).

Definition contract_apparmor_socket_shutdown : Contract :=
  relates 1 "apparmor_socket_shutdown" HookIn Z any_input
    (family_post [p_shutdown]) (family_binds _ eq_refl).

(* The checks shared by the hooks above, with their mask. *)
Definition family_mask_post (x : HookIn * list Perm) (r : Z) : Prop :=
  family_post (snd x) (fst x) r.

Lemma family_mask_binds : RelatesBinds any_input family_mask_post.
Proof.
  destruct (family_binds [PermR] eq_refl) as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists (a, [PermR]), b, (a', [PermR]), b'. unfold any_input. auto.
Qed.

Definition contract_aa_sock_perm : Contract :=
  relates 1 "aa_sock_perm" (HookIn * list Perm) Z any_input family_mask_post
    family_mask_binds.

Definition contract_aa_sock_opt_perm : Contract :=
  relates 1 "aa_sock_opt_perm" (HookIn * list Perm) Z any_input family_mask_post
    family_mask_binds.

(* For a unix socket nothing is asked: the flag says that it is one. *)
Definition msg_post (x : HookIn * list Perm * bool) (r : Z) : Prop :=
  if snd x then r = 0%Z else family_mask_post (fst x) r.

Lemma msg_binds : RelatesBinds any_input msg_post.
Proof.
  destruct family_mask_binds as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists (a, false), b, (a', false), b'. unfold any_input. auto.
Qed.

Definition contract_aa_sock_msg_perm : Contract :=
  relates 1 "aa_sock_msg_perm" (HookIn * list Perm * bool) Z any_input msg_post
    msg_binds.

Definition unix_or (perms : list Perm) (x : HookIn * bool) (r : Z) : Prop :=
  if snd x then r = 0%Z else family_post perms (fst x) r.

Lemma unix_or_binds (perms : list Perm) :
  is_nil perms = false -> RelatesBinds any_input (unix_or perms).
Proof.
  intros H. destruct (family_binds perms H) as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists (a, false), b, (a', false), b'. unfold any_input. auto.
Qed.

Arguments unix_or_binds & perms _.

Definition contract_apparmor_socket_connect : Contract :=
  relates 1 "apparmor_socket_connect" (HookIn * bool) Z any_input
    (unix_or [p_connect]) (unix_or_binds _ eq_refl).

Definition contract_apparmor_socket_recvmsg : Contract :=
  relates 1 "apparmor_socket_recvmsg" (HookIn * bool) Z any_input
    (unix_or [PermReceive]) (unix_or_binds _ eq_refl).

(* The third part: the message also opens a connection, which is checked. *)
Definition sendmsg_post (x : HookIn * bool * bool) (r : Z) : Prop :=
  if snd (fst x) then r = 0%Z
  else if hk_outside (fst (fst x)) then (r <= 0)%Z
  else (r <= 0)%Z /\
    (r = 0%Z ->
     hook_ok (net_hook false false false [PermSend] None) (fst (fst x)) = true /\
     (snd x = true ->
      hook_ok (net_hook false false false [p_connect] None) (fst (fst x)) = true)).

Lemma sendmsg_binds : RelatesBinds any_input sendmsg_post.
Proof.
  exists (on_profiles [sample_profile MUnconfined], false, false), 0%Z,
    (on_profiles [sample_profile MEnforce], false, false), e_acces.
  split; [exact I|]. split; [split; [lia|split; [reflexivity|discriminate]]|].
  split; [exact I|]. split; [split; [unfold e_acces; lia|discriminate]|].
  intros [_ H]. destruct (H eq_refl) as [K _]. discriminate.
Qed.

Definition contract_apparmor_socket_sendmsg : Contract :=
  relates 1 "apparmor_socket_sendmsg" (HookIn * bool * bool) Z any_input
    sendmsg_post sendmsg_binds.

(* A socket file: no socket, or the check of its family. *)
Definition sock_file_post (x : FileMask * bool) (r : Z) : Prop :=
  if negb (snd x) then r = 0%Z
  else if hk_outside (fst (fst (fst x))) then (r <= 0)%Z
  else file_mask_post (fun l => net_hook false false true l None) (fst x) r.

Lemma sock_file_binds : RelatesBinds any_input sock_file_post.
Proof.
  destruct (enforce_refuses (net_hook false false true [PermR] None) eq_refl)
    as [E1 E2].
  exists (on_profiles [sample_profile MUnconfined], [PermR], fun _ => false, true), 0%Z,
    (on_profiles [sample_profile MEnforce], [PermR], fun _ => false, true), e_acces.
  split; [exact I|]. split; [split; [lia|split; [intros _; reflexivity|auto]]|].
  split; [exact I|]. split.
  - split; [unfold e_acces; lia|]. split; [discriminate|]. right. reflexivity.
  - intros [_ [K _]]. specialize (K eq_refl).
    change (hook_ok (net_hook false false true [PermR] None)
      (on_profiles [sample_profile MEnforce]) = true) in K.
    rewrite E1 in K. discriminate.
Qed.

Definition contract_aa_sock_file_perm : Contract :=
  relates 1 "aa_sock_file_perm" (FileMask * bool) Z any_input
    sock_file_post sock_file_binds.

Inductive SctpOption : Type :=
  | SoPeerPrimary
  | SoBindxAdd
  | SoConnectx
  | SoSendConnect
  | SoOther.

Definition sctp_mask (o : SctpOption) : list Perm :=
  match o with
  | SoPeerPrimary | SoBindxAdd => [p_bind]
  | SoConnectx | SoSendConnect => [p_connect]
  | SoOther => []
  end.

Definition sctp_post (x : HookIn * SctpOption) (r : Z) : Prop :=
  match snd x with
  | SoOther => r = 0%Z
  | o => hook_post (net_hook true true false (sctp_mask o) (Some [])) (fst x) r
  end.

Lemma sctp_binds : RelatesBinds any_input sctp_post.
Proof.
  destruct (hook_binds (net_hook true true false [p_bind] (Some [])) eq_refl)
    as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists (a, SoBindxAdd), b, (a', SoBindxAdd), b'. unfold any_input. auto.
Qed.

Definition contract_apparmor_sctp_bind_connect : Contract :=
  relates 1 "apparmor_sctp_bind_connect" (HookIn * SctpOption) Z any_input
    sctp_post sctp_binds.

(* The match of a peer by the name of its profile, from a state that the rules
   were matched to, and the check of the state reached. lm_given: permissions
   found before, used as they are when the state is the trap state. *)
Record LabelMatch : Type := {
  lm_match : nat -> string -> nat;
  lm_table : nat -> AaPerms;
  lm_state : nat;
  lm_given : option AaPerms;
  lm_peer : string;
  lm_mode : PMode;
  lm_audit : AudMode;
  lm_request : list Perm }.

Definition label_state (x : LabelMatch) : nat :=
  if negb (Nat.eqb (lm_state x) 0) && negb (is_some (lm_given x))
  then lm_match x (lm_state x) (lm_peer x) else lm_state x.

Definition label_perms (x : LabelMatch) : AaPerms :=
  match lm_given x with
  | Some ps => if Nat.eqb (label_state x) 0 then ps else lm_table x (label_state x)
  | None => lm_table x (label_state x)
  end.

(* The second part: the information that the match of the peer failed. *)
Definition match_label (x : LabelMatch) : Outcome * bool :=
  (do_perms {| pi_mode := lm_mode x;
               pi_audit := lm_audit x;
               pi_perms := label_perms x;
               pi_request := lm_request x |},
   negb (Nat.eqb (lm_state x) 0) && negb (is_some (lm_given x)) &&
   Nat.eqb (label_state x) 0).

(* A machine in which the peer "a" leads to a state that allows everything. *)
Definition match_peer (peer : string) : LabelMatch :=
  {| lm_match := fun _ n => if String.eqb n "a" then 2 else 0;
     lm_table := fun s => if Nat.eqb s 2 then all_perms else null_perms;
     lm_state := 1;
     lm_given := None;
     lm_peer := peer;
     lm_mode := PmEnforce;
     lm_audit := AmNormal;
     lm_request := [PermSend] |}.

Definition contract_match_label : Contract :=
  functional 7 "match_label" LabelMatch (Outcome * bool) match_label
    (varies_on _ (match_peer "a") (match_peer "b")
       (fun r => Z.eqb (fst (fst r)) 0) eq_refl eq_refl).

(* The request, with the permissions that are checked for it. *)
Definition label_ask (x : LabelMatch) : PermIn :=
  {| pi_mode := lm_mode x;
     pi_audit := lm_audit x;
     pi_perms := label_perms x;
     pi_request := lm_request x |}.

(* P7: the entry has no way out for an unconfined profile, whose rules are asked. *)
Theorem match_label_differs_p7 :
  Differs contract_match_label
    (fun (x : LabelMatch) (r : Outcome * bool) =>
       label_unconfined [as_profile true (label_ask x)] = true -> fst (fst r) = 0%Z).
Proof.
  exists {| lm_match := fun _ _ => 0;
            lm_table := fun _ => null_perms;
            lm_state := 1;
            lm_given := None;
            lm_peer := "a";
            lm_mode := PmUnconfined;
            lm_audit := AmNormal;
            lm_request := [PermSend] |}, (e_acces, Some AuDenied, true).
  split; [exact I|]. split; [reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

(* P4: with every access audited, each request is logged. *)
Theorem match_label_implies_p4 :
  Implies contract_match_label
    (fun (x : LabelMatch) (r : Outcome * bool) => p4_holds (label_ask x) (fst r)).
Proof.
  split.
  - intros x r _ Hr. simpl in Hr. subst r.
    exact (proj1 do_perms_implies_p4 (label_ask x) _ I eq_refl).
  - exists {| lm_match := fun _ _ => 0;
              lm_table := fun _ => all_perms;
              lm_state := 1;
              lm_given := None;
              lm_peer := "a";
              lm_mode := PmEnforce;
              lm_audit := AmAll;
              lm_request := [PermSend] |}, (0%Z, None, true).
    split; [exact I|]. intros H.
    assert (E : is_some (@None AuditType) = true)
      by exact (H PermSend (or_introl eq_refl) eq_refl eq_refl).
    discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* Packet marks.                                                       *)

(* An entry of the marks of a ruleset: the identifier, None for the wildcard,
   and what it says. *)
Record Secmark : Type := {
  sm_secid : option nat;
  sm_deny : bool;
  sm_audit : bool }.

Definition sm_matches (id : nat) (m : Secmark) : bool :=
  match sm_secid m with
  | None => true
  | Some i => Nat.eqb i id
  end.

Definition secmark_perms (l : list Secmark) (id : nat) : AaPerms :=
  let hit f := existsb (fun m => sm_matches id m && f m) l in
  {| pb_allow := fun _ => hit (fun m => negb (sm_deny m));
     pb_deny := fun _ => hit sm_deny;
     pb_subtree := no_perm;
     pb_cond := no_perm;
     pb_kill := no_perm;
     pb_complain := no_perm;
     pb_prompt := no_perm;
     pb_audit := fun _ => hit sm_audit;
     pb_quiet := no_perm;
     pb_hide := no_perm;
     pb_xindex := 0;
     pb_tag := 0;
     pb_label := 0 |}.

Record SecmarkIn : Type := {
  si_marks : list Secmark;
  si_id : nat;
  si_mode : PMode;
  si_audit : AudMode;
  si_request : list Perm }.

(* The label of an entry is resolved at its first use, which can fail. *)
Definition secmark_outcome (x : SecmarkIn) : Outcome :=
  if is_nil (si_marks x) then (0%Z, None)
  else do_perms {| pi_mode := si_mode x;
                   pi_audit := si_audit x;
                   pi_perms := secmark_perms (si_marks x) (si_id x);
                   pi_request := si_request x |}.

Definition secmark_check (x : SecmarkIn) : Z := fst (secmark_outcome x).

Definition marked (l : list Secmark) : SecmarkIn :=
  {| si_marks := l;
     si_id := 7;
     si_mode := PmEnforce;
     si_audit := AmNormal;
     si_request := [PermSend] |}.

Definition deny_all_mark : Secmark :=
  {| sm_secid := None; sm_deny := true; sm_audit := false |}.

Definition secmark_errors : list Z := [e_nomem; e_inval; e_noent].

(* Only a profile that has marks can fail so: without one the answer is zero. *)
Definition secmark_post (x : SecmarkIn) (r : Outcome) : Prop :=
  r = secmark_outcome x \/ (si_marks x <> [] /\ In (fst r) secmark_errors).

Lemma secmark_binds : RelatesBinds any_input secmark_post.
Proof.
  exists (marked []), (0%Z, None), (marked [deny_all_mark]), (e_acces, Some AuDenied).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|].
  intros [H|[_ [H|[H|[H|[]]]]]]; discriminate.
Qed.

Definition contract_aa_secmark_perm : Contract :=
  relates 1 "aa_secmark_perm" SecmarkIn Outcome any_input secmark_post secmark_binds.

(* The profiles of the label: only the confined ones are asked. *)
Definition mark_confined (x : SecmarkIn) : bool := negb (mode_is (si_mode x) PmUnconfined).

Definition secmark_walk (l : list SecmarkIn) : Z :=
  first_error (map secmark_check (filter mark_confined l)).

Definition secmark_walk_post (l : list SecmarkIn) (r : Z) : Prop :=
  r = secmark_walk l \/
  ((exists x, In x l /\ mark_confined x = true /\ si_marks x <> []) /\
   In r secmark_errors).

Lemma secmark_walk_binds : RelatesBinds any_input secmark_walk_post.
Proof.
  exists [marked []], 0%Z, [marked [deny_all_mark]], e_acces.
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|].
  intros [H|[_ [H|[H|[H|[]]]]]]; discriminate.
Qed.

Definition contract_apparmor_secmark_check : Contract :=
  relates 1 "apparmor_secmark_check" (list SecmarkIn) Z any_input secmark_walk_post
    secmark_walk_binds.

(* A packet: its mark, None when it has none, and the check of the mark. *)
Definition contract_apparmor_inet_conn_request : Contract :=
  functional 1 "apparmor_inet_conn_request" (option nat * (nat -> Z)) Z
    (fun x => match fst x with
              | Some m => snd x m
              | None => 0%Z
              end)
    (varies_on _ (None, fun _ => e_acces) (Some 1, fun _ => e_acces) (Z.eqb 0)
       eq_refl eq_refl).

(* The second part: the socket has a label. *)
Definition contract_apparmor_socket_sock_rcv_skb : Contract :=
  functional 1 "apparmor_socket_sock_rcv_skb" (option nat * bool * (nat -> Z)) Z
    (fun x => match fst (fst x) with
              | Some m => if snd (fst x) then snd x m else e_acces
              | None => 0%Z
              end)
    (varies_on _ (None, true, fun _ => e_acces) (Some 1, true, fun _ => e_acces)
       (Z.eqb 0) eq_refl eq_refl).

(* None: the packet is accepted; an error: it is dropped with that error. *)
Definition contract_apparmor_ip_postroute : Contract :=
  functional 1 "apparmor_ip_postroute" (option nat * bool * (nat -> Z)) (option Z)
    (fun x => match fst (fst x) with
              | Some m => if snd (fst x)
                          then if Z.eqb (snd x m) 0 then None else Some e_connrefused
                          else None
              | None => None
              end)
    (varies_on _ (Some 1, true, fun _ => e_acces) (None, true, fun _ => e_acces)
       is_some eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Addresses.                                                          *)

Inductive SockFamily : Type :=
  | FamUnspec
  | FamInet
  | FamInet6
  | FamOther.

(* sa_any: the address is the one that stands for any. *)
Record SockAddr : Type := {
  sa_family : SockFamily;
  sa_port : nat;
  sa_any : bool }.

Definition inet_size : nat := 16.
Definition inet6_min : nat := 24.

(* The port and the length of the address that is matched. *)
Definition MatchAddr : Type := option (nat * nat).

Definition map_family (a : SockAddr) (len : nat) : Z * MatchAddr :=
  match sa_family a with
  | FamInet => if Nat.ltb len inet_size then (e_inval, None)
               else (0%Z, Some (sa_port a, 4))
  | FamInet6 => if Nat.ltb len inet6_min then (e_inval, None)
                else (0%Z, Some (sa_port a, 16))
  | _ => (e_afnosupport, None)
  end.

(* The third part: a raw port, 0 for none, that takes the place of the port
   when the address is not the remote one. *)
Record AddrIn : Type := {
  ad_addr : option SockAddr;
  ad_len : nat;
  ad_raw : nat;
  ad_remote : bool }.

Definition map_address (x : AddrIn) : Z * MatchAddr :=
  match ad_addr x with
  | None => (0%Z, None)
  | Some a =>
      if Nat.ltb (ad_len x) family_field then (0%Z, None)
      else match map_family a (ad_len x) with
           | (e, Some (p, n)) =>
               (e, Some (if negb (Nat.eqb (ad_raw x) 0) && negb (ad_remote x)
                         then ad_raw x else p, n))
           | r => r
           end
  end.

Definition inet_addr (len : nat) : AddrIn :=
  {| ad_addr := Some {| sa_family := FamInet; sa_port := 80; sa_any := false |};
     ad_len := len;
     ad_raw := 0;
     ad_remote := false |}.

Definition contract_map_addr : Contract :=
  functional 1 "map_addr" AddrIn (Z * MatchAddr) map_address
    (varies_on _ (inet_addr 16) (inet_addr 8) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl).

(* The answer of the socket: an address, not connected, or another error. *)
Inductive NameAnswer : Type :=
  | NaAddress (x : AddrIn)
  | NaNotConnected
  | NaError (e : Z).

Definition contract_map_sock_addr : Contract :=
  functional 1 "map_sock_addr" NameAnswer (Z * MatchAddr)
    (fun x => match x with
              | NaAddress a => map_address a
              | NaNotConnected => (0%Z, None)
              | NaError e => (e, None)
              end)
    (varies_on _ NaNotConnected (NaError e_inval) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl).

(* The first part: the socket is an IPv6 one. *)
Definition bind_address (x : bool * SockAddr * nat) : Z * MatchAddr :=
  let a := snd (fst x) in
  let len := snd x in
  if Nat.ltb len family_field then (e_inval, None)
  else match sa_family a with
       | FamUnspec =>
           if fst (fst x)
           then (if Nat.ltb len inet6_min then e_inval else e_afnosupport, None)
           else if Nat.ltb len inet_size then (e_inval, None)
           else if sa_any a then (0%Z, Some (sa_port a, 4)) else (e_afnosupport, None)
       | _ => map_family a len
       end.

Definition contract_bind_map_addr : Contract :=
  functional 1 "bind_map_addr" (bool * SockAddr * nat) (Z * MatchAddr) bind_address
    (varies_on _
       (false, {| sa_family := FamUnspec; sa_port := 0; sa_any := true |}, 16)
       (false, {| sa_family := FamUnspec; sa_port := 0; sa_any := false |}, 16)
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

(* What is written of an address in the audit data. *)
Definition contract_set_ad_addr : Contract :=
  functional 1 "set_ad_addr" (bool * MatchAddr) (MatchAddr * MatchAddr)
    (fun x => if fst x then (snd x, None) else (None, snd x))
    (varies_on _ (true, Some (80, 4)) (false, Some (80, 4))
       (fun r => is_some (fst r)) eq_refl eq_refl).

Definition contract_set_ad_create : Contract :=
  functional 1 "set_ad_create" (nat * nat * nat) (nat * nat * nat) (fun x => x)
    (varies_on _ (0, 0, 0) (1, 0, 0) (fun r => Nat.eqb (fst (fst r)) 0)
       eq_refl eq_refl).

(* The offset of the path in a unix address, and the size of one. *)
Definition contract_valid_addr : Contract :=
  functional 1 "valid_addr" nat Z
    (fun len => if Nat.ltb len 2 || Nat.ltb 110 len then e_inval else 0%Z)
    (varies_on _ 2 1 (Z.eqb 0) eq_refl eq_refl).

Definition contract_aa_sunaddr : Contract :=
  functional 1 "aa_sunaddr" (option (nat * nat)) (option nat * nat)
    (fun x => match x with
              | Some (a, len) => (Some a, len)
              | None => (None, 0)
              end)
    (varies_on _ (Some (1, 3)) None (fun r => is_some (fst r)) eq_refl eq_refl).

(* The address of a part within the storage that holds it. *)
Definition contract_aa_sock : Contract :=
  functional 1 "aa_sock" (nat * nat) nat (fun x => fst x + snd x)
    (varies_on _ (0, 0) (8, 0) (Nat.eqb 0) eq_refl eq_refl).

Definition contract_aa_unix_sk : Contract := opaque 1 "aa_unix_sk".

(* ------------------------------------------------------------------ *)
(* Audit rules, and the text of a record.                              *)

Inductive RuleOp : Type :=
  | RoEqual
  | RoNotEqual
  | RoOther.

(* The field is the one of the subject's role; then the answer of the parser:
   the label, or its error, which is handed on. *)
Definition contract_aa_audit_rule_init : Contract :=
  relates 1 "aa_audit_rule_init" (bool * RuleOp * (Z + list ProfileId))
    (Z * option (list ProfileId)) any_input
    (may_fail [(e_nomem, None)]
       (fun x => match fst x, snd x with
                 | (true, RoEqual), inr l | (true, RoNotEqual), inr l => (0%Z, Some l)
                 | (true, RoEqual), inl e | (true, RoNotEqual), inl e => (e, None)
                 | _, _ => (e_inval, None)
                 end))
    (may_fail_binds _ _ (true, RoEqual, inr []) (false, RoEqual, inr [])
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl eq_refl).

Definition contract_aa_audit_rule_known : Contract :=
  functional 1 "aa_audit_rule_known" (list bool) Z
    (fun l => if existsb (fun b => b) l then 1%Z else 0%Z)
    (varies_on _ [] [true] (Z.eqb 0) eq_refl eq_refl).

Definition contract_aa_audit_rule_free : Contract :=
  functional 1 "aa_audit_rule_free" (option nat) (list nat) frees frees_varies.

(* The label asked about, the field, the operator, and the rule's label. *)
Definition rule_match (x : option (list ProfileId) * bool * RuleOp * list ProfileId)
    : Z :=
  match fst (fst (fst x)) with
  | None => e_noent
  | Some l =>
      let sub := forallb (fun p => mem_pid p (snd x)) l in
      match snd (fst (fst x)), snd (fst x) with
      | true, RoEqual => if sub then 1%Z else 0%Z
      | true, RoNotEqual => if sub then 0%Z else 1%Z
      | _, _ => 0%Z
      end
  end.

Definition contract_aa_audit_rule_match : Contract :=
  functional 1 "aa_audit_rule_match"
    (option (list ProfileId) * bool * RuleOp * list ProfileId) Z rule_match
    (varies_on _ (Some [], true, RoEqual, []) (None, true, RoEqual, []) (Z.eqb 1)
       eq_refl eq_refl).

Definition contract_audit_ptrace_mask : Contract :=
  functional 1 "audit_ptrace_mask" (list Perm) string
    (fun m => match m with
              | [PermR] => "read"
              | [PermW] => "trace"
              | [PermClass 19] => "readby"
              | [PermClass 20] => "tracedby"
              | _ => ""
              end)
    (varies_on _ [PermR] [] (String.eqb "read") eq_refl eq_refl).

Definition contract_audit_signal_mask : Contract :=
  functional 1 "audit_signal_mask" (bool * bool) string
    (fun m => if fst m then "receive" else if snd m then "send" else "")
    (varies_on _ (true, true) (false, true) (String.eqb "receive") eq_refl eq_refl).

Definition contract_audit_uring_mask : Contract :=
  functional 1 "audit_uring_mask" (bool * bool) string
    (fun m => if fst m then "sqpoll" else if snd m then "override_creds" else "")
    (varies_on _ (true, true) (false, true) (String.eqb "sqpoll") eq_refl eq_refl).

Inductive AddrText : Type :=
  | AtNone
  | AtPath (s : string)
  | AtAbstract (s : string)
  | AtAbstractHex (s : string).

(* An address: its first byte is null, its other bytes, and whether they hold
   a control character. *)
Definition contract_audit_unix_addr : Contract :=
  functional 1 "audit_unix_addr" (option (bool * string * bool)) AddrText
    (fun x => match x with
              | None => AtNone
              | Some (false, s, _) => AtPath s
              | Some (true, s, false) => AtAbstract s
              | Some (true, s, true) => AtAbstractHex s
              end)
    (varies_on _ None (Some (false, "a", false))
       (fun t => match t with
                 | AtNone => true
                 | _ => false
                 end) eq_refl eq_refl).

Definition contract_audit_unix_sk_addr : Contract :=
  opaque 1 "audit_unix_sk_addr".
Definition contract_audit_mnt_flags : Contract := opaque 1 "audit_mnt_flags".
Definition contract_audit_ns_cb : Contract := opaque 1 "audit_ns_cb".

(* The common fields of a record, but the info string and the error. The type is
   written when a flag asks for it; a class above the last known one is unknown;
   a subject that is a single profile is written as its namespace, unless that is
   the root, and its name. *)
Inductive AuditField : Type :=
  | AfType (s : string)
  | AfOperation (s : string)
  | AfClass (s : string)
  | AfNamespace (n : NsPath)
  | AfProfile (n : PName)
  | AfLabel (l : list ProfileId)
  | AfName (s : string).

Record AuditEvent : Type := {
  ae_type : option string;
  ae_operation : string;
  ae_class : option string;
  ae_subject : option (list ProfileId);
  ae_name : option string }.

Definition subject_fields (l : list ProfileId) : list AuditField :=
  match l with
  | [p] => (if ns_eqb (pid_ns p) ns_root then [] else [AfNamespace (pid_ns p)]) ++
           [AfProfile (pid_name p)]
  | _ => [AfLabel l]
  end.

Definition common_fields (x : AuditEvent) : list AuditField :=
  match ae_type x with
  | Some s => [AfType s]
  | None => []
  end ++
  [AfOperation (ae_operation x);
   AfClass match ae_class x with
           | Some s => s
           | None => "unknown"
           end] ++
  match ae_subject x with
  | Some l => subject_fields l
  | None => []
  end ++
  match ae_name x with
  | Some s => [AfName s]
  | None => []
  end.

Definition event_of (l : option (list ProfileId)) : AuditEvent :=
  {| ae_type := None; ae_operation := "open"; ae_class := Some "file";
     ae_subject := l; ae_name := None |}.

Definition contract_audit_pre : Contract :=
  functional 1 "audit_pre" AuditEvent (list AuditField) common_fields
    (varies_on _ (event_of None) (event_of (Some [])) (fun l => Nat.eqb (length l) 2)
       eq_refl eq_refl).

(* P32: a record names the namespace of its subject whoever reads the log. *)
Theorem audit_pre_differs_p32 :
  Differs contract_audit_pre
    (fun (x : AuditEvent) (r : list AuditField) =>
       forall viewer n, In (AfNamespace n) r -> ns_child viewer n = true).
Proof.
  exists (event_of (Some [default_of ["a"]])),
    (common_fields (event_of (Some [default_of ["a"]]))).
  split; [exact I|]. split; [reflexivity|]. intros H.
  discriminate (H ["b"] ["a"] (or_intror (or_intror (or_introl eq_refl)))).
Qed.

(* The data that each of the five callbacks of this name reads: that of the unpacking of
   policy, of the management of policy, of the mounts, of the limits and of the
   capabilities. A namespace is given by its path, as for the common fields. The flags of a
   mount are given by the text that audit_mnt_flags makes of them, None when none is set.
   The names of the limits and of the capabilities are read in a table, by an index. *)
Inductive CallbackData : Type :=
  | CdUnpack (space : option NsPath) (profile : option string) (offset : nat)
  | CdPolicy (space : option NsPath)
  | CdMount (fstype source transition flags options : option string)
  | CdLimit (table : list string) (index : nat) (value : nat)
            (peer : option (list ProfileId))
  | CdCapability (table : list string) (index : nat).

Inductive CallbackField : Type :=
  | CbNamespace (n : NsPath)
  | CbProfile (s : string)
  | CbOffset (n : nat)
  | CbFsType (s : string)
  | CbSource (s : string)
  | CbTransition (s : string)
  | CbFlags (s : string)
  | CbOptions (s : string)
  | CbLimit (s : string)
  | CbValue (n : nat)
  | CbPeer (l : list ProfileId)
  | CbCapability (s : string).

Definition when_set {A : Type} (f : A -> CallbackField) (o : option A)
    : list CallbackField :=
  match o with
  | Some a => [f a]
  | None => []
  end.

Definition callback_fields (x : CallbackData) : list CallbackField :=
  match x with
  | CdUnpack n p k =>
      when_set CbNamespace n ++ when_set CbProfile p ++
      (if Nat.eqb k 0 then [] else [CbOffset k])
  | CdPolicy n => when_set CbNamespace n
  | CdMount t s r f o =>
      when_set CbFsType t ++ when_set CbSource s ++ when_set CbTransition r ++
      when_set CbFlags f ++ when_set CbOptions o
  | CdLimit t i v p => CbLimit (nth i t "") :: CbValue v :: when_set CbPeer p
  | CdCapability t i => [CbCapability (nth i t "")]
  end.

(* The index is within the table of the names. *)
Definition callback_pre (x : CallbackData) : Prop :=
  match x with
  | CdLimit t i _ _ => i < length t
  | CdCapability t i => i < length t
  | _ => True
  end.

Definition callback_post (x : CallbackData) (r : list CallbackField) : Prop :=
  r = callback_fields x.

Lemma callback_binds : RelatesBinds callback_pre callback_post.
Proof.
  exists (CdPolicy (Some ["a"])), [CbNamespace ["a"]], (CdPolicy None), [].
  split; [exact I|]. split; [reflexivity|]. split; [exact I|]. split; [reflexivity|].
  discriminate.
Qed.

Definition contract_audit_cb : Contract :=
  relates 1 "audit_cb" CallbackData (list CallbackField) callback_pre callback_post
    callback_binds.

(* P32 for what a callback writes: a namespace is named only to a viewer above it,
   whoever the viewer is. *)
Definition callback_hidden (r : list CallbackField) : Prop :=
  forall viewer n, In (CbNamespace n) r -> ns_child viewer n = true.

Lemma callback_shows (r : list CallbackField) :
  In (CbNamespace ["a"]) r -> ~ callback_hidden r.
Proof. intros Hr H. discriminate (H ["b"] ["a"] Hr). Qed.

(* The callbacks of the unpacking and of the management of policy write the name of the
   namespace, whoever reads the log. *)
Theorem audit_cb_differs_p32 :
  Differs contract_audit_cb
    (fun (x : CallbackData) (r : list CallbackField) => callback_hidden r).
Proof.
  exists (CdPolicy (Some ["a"])), [CbNamespace ["a"]].
  split; [exact I|]. split; [reflexivity|]. apply callback_shows. left. reflexivity.
Qed.

Definition contract_audit_signal_cb : Contract := opaque 1 "audit_signal_cb".

(* The second part: auditing is enabled. The records, and the line of the
   log. *)
Definition contract_aa_info_message : Contract :=
  functional 1 "aa_info_message" (string * bool) (list string * string)
    (fun x => (if snd x then [fst x] else [], fst x))
    (varies_on _ ("a", false) ("a", true) (fun r => is_nil (fst r)) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Path buffers.                                                       *)

Definition max_hold : nat := 64.

Definition contract_cache_hold_inc : Contract :=
  functional 1 "cache_hold_inc" nat nat
    (fun n => if Nat.ltb n max_hold then S n else n)
    (varies_on _ 0 1 (Nat.eqb 1) eq_refl eq_refl).

(* The buffers of the processor, those of the global list, and the counts. *)
Record Buffers : Type := {
  bf_cache : list nat;
  bf_hold : nat;
  bf_global : list nat;
  bf_count : nat;
  bf_reserve : nat }.

(* A buffer that is given is one of the lists, or a new one. *)
Definition get_buffer_post (x : Buffers * bool) (r : option nat * Buffers) : Prop :=
  let s := fst x in
  let t := snd r in
  match bf_cache s with
  | b :: rest => fst r = Some b /\ bf_cache t = rest /\ bf_global t = bf_global s
  | [] => bf_cache t = [] /\
      ((fst r = hd_error (bf_global s) /\ bf_global t = tl (bf_global s)) \/
       (bf_global t = bf_global s /\
        forall b, fst r = Some b -> ~ In b (bf_global s)))
  end.

Definition buffers (l : list nat) : Buffers :=
  {| bf_cache := l; bf_hold := 0; bf_global := []; bf_count := 0; bf_reserve := 2 |}.

Lemma get_buffer_binds : RelatesBinds any_input get_buffer_post.
Proof.
  exists (buffers [1], false), (Some 1, buffers []),
    (buffers [2], false), (Some 2, buffers []).
  split; [exact I|]. split; [repeat split|]. split; [exact I|].
  split; [repeat split|]. intros [H _]. discriminate.
Qed.

Definition contract_aa_get_buffer : Contract :=
  relates 1 "aa_get_buffer" (Buffers * bool) (option nat * Buffers) any_input
    get_buffer_post get_buffer_binds.

(* The third part: the global lock is held by another. *)
Definition put_buffer (x : Buffers * option nat * bool) : list nat * list nat :=
  let s := fst (fst x) in
  match snd (fst x) with
  | None => (bf_cache s, bf_global s)
  | Some b => if Nat.eqb (bf_hold s) 0 && negb (snd x)
              then (bf_cache s, b :: bf_global s)
              else (b :: bf_cache s, bf_global s)
  end.

Definition contract_aa_put_buffer : Contract :=
  functional 1 "aa_put_buffer" (Buffers * option nat * bool) (list nat * list nat)
    put_buffer
    (varies_on _ (buffers [], None, false) (buffers [], Some 1, false)
       (fun r => is_nil (snd r)) eq_refl eq_refl).

Definition contract_alloc_buffers : Contract := codes 1 "alloc_buffers" 0 [-12]%Z.

(* The global list is emptied; the count and the caches stay. *)
Definition contract_destroy_buffers : Contract :=
  functional 1 "destroy_buffers" Buffers (list nat * list nat * nat)
    (fun s => (bf_cache s, [], bf_count s))
    (varies_on _ (buffers []) (buffers [1]) (fun r => is_nil (fst (fst r)))
       eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Initialization.                                                     *)

Definition framework_action (a : CheckAction) : Prop := exists e, a = AFramework e.

Definition own_hooks (l : list nat) : list HookEntry :=
  map (fun n => (ModAppArmor, n)) l.

(* The input is the table of hooks. *)
Definition init_rel (table : list nat) (s s' : CheckState) (r : Z) : Prop :=
  (r = 0%Z /\ s' = with_hooks s (cs_hooks s ++ own_hooks table)) \/
  ((r < 0)%Z /\ s' = s).

Lemma register_steps (table : list nat) (s : CheckState) :
  Steps PermissionCheckSystem framework_action s
    (with_hooks s (cs_hooks s ++ own_hooks table)).
Proof.
  induction table as [|n l IH] using rev_ind.
  - simpl. rewrite app_nil_r. destruct s. apply S_refl.
  - unfold own_hooks in *. rewrite map_app, app_assoc. simpl.
    eapply S_tail; [exact IH|eexists; reflexivity|].
    apply (CS_framework (with_hooks s (cs_hooks s ++ map (fun k => (ModAppArmor, k)) l))
      (FwRegister (ModAppArmor, n))).
    intros h. discriminate.
Qed.

Lemma init_sound (i : list nat) (s s' : CheckState) (r : Z) :
  Reachable PermissionCheckSystem s -> True -> init_rel i s s' r ->
  Steps PermissionCheckSystem framework_action s s'.
Proof.
  intros _ _ [[_ ->]|[_ ->]]; [apply register_steps|apply S_refl].
Qed.

Lemma framework_narrows : exists a, ~ framework_action a.
Proof. exists ACheckLabel. intros [e H]. discriminate. Qed.

Lemma init_sat : exists i s s' r, Reachable PermissionCheckSystem s /\ True /\
  init_rel i s s' r.
Proof.
  exists [], (boot_state []), (boot_state []), e_nomem.
  split; [exact boot_reachable|]. split; [exact I|]. right.
  split; [reflexivity|reflexivity].
Qed.

Lemma init_performs_binds :
  PerformsBinds PermissionCheckSystem framework_action
    (fun (_ : list nat) (_ : CheckState) => True) init_rel.
Proof.
  right. exists [1], (boot_state []), (boot_state [(ModAppArmor, 1)]), 0%Z,
    [1], (boot_state []), (boot_state []), e_nomem.
  split; [exact boot_reachable|]. split; [exact I|]. split; [left; auto|].
  split; [exact boot_reachable|]. split; [exact I|]. split.
  - right. split; reflexivity.
  - intros [[_ H]|[H _]]; discriminate.
Qed.

Definition contract_apparmor_init : Contract :=
  performs 1 "apparmor_init" PermissionCheckSystem (list nat) Z framework_action
    (fun _ _ => True) init_rel init_sound framework_narrows init_sat
    init_performs_binds.

(* P13: what is registered stays. *)
Definition p13_holds (x : list nat * CheckState) (y : CheckState * Z) : Prop :=
  forall h, In (ModAppArmor, h) (cs_hooks (snd x)) ->
    In (ModAppArmor, h) (cs_hooks (fst y)).

Theorem init_implies_p13 : Implies contract_apparmor_init p13_holds.
Proof.
  split.
  - intros [i s] [s' r] _ [_ H] h Hin. simpl in *.
    destruct H as [[_ ->]|[_ ->]]; [|exact Hin]. simpl. apply in_or_app. auto.
  - exists ([], boot_state [(ModAppArmor, 0)]), (boot_state [], 0%Z).
    split; [split; [exact hooked_reachable|exact I]|]. intros H.
    destruct (H 0 (or_introl eq_refl)).
Qed.

Definition contract_apparmor_init_sysctl : Contract :=
  codes 1 "apparmor_init_sysctl" 0 [-12]%Z.

Definition contract_apparmor_nf_ip_init : Contract :=
  codes 1 "apparmor_nf_ip_init" 0 [].

Definition contract_apparmor_nf_register : Contract :=
  opaque 1 "apparmor_nf_register".

Definition contract_apparmor_nf_unregister : Contract :=
  opaque 1 "apparmor_nf_unregister".

(* The text of a number is parsed; the flag stays when it is not one. *)
Definition contract_apparmor_enabled_setup : Contract :=
  functional 1 "apparmor_enabled_setup" (option nat * bool) bool
    (fun x => match fst x with
              | Some n => negb (Nat.eqb n 0)
              | None => snd x
              end)
    (varies_on _ (Some 1, false) (Some 0, false) (fun b => b) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* The rows.                                                           *)

Definition masked_p7 (x : HookIn * list Perm) (r : Z) : Prop := hook_p7 (fst x) r.

Theorem common_perm_implies_p7 : Implies contract_common_perm masked_p7.
Proof.
  split; [intros x r _ H; exact (hook_gives_p7 _ (fst x) r H eq_refl)|].
  exists (on_profiles [sample_profile MUnconfined], [PermR]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

Theorem label_sk_perm_implies_p7 : Implies contract_aa_label_sk_perm masked_p7.
Proof.
  split; [intros x r _ H; exact (hook_gives_p7 _ (fst x) r H eq_refl)|].
  exists (on_profiles [sample_profile MUnconfined], [PermR]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

Theorem capable_implies_p7 :
  Implies contract_apparmor_capable (fun (x : HookIn * nat) (r : Z) => hook_p7 (fst x) r).
Proof.
  split; [intros x r _ H; exact (hook_gives_p7 _ (fst x) r H eq_refl)|].
  exists (on_profiles [sample_profile MUnconfined], 0), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

Theorem sb_mount_implies_p7 : Implies contract_apparmor_sb_mount hook_p7.
Proof.
  split; [intros x r _ H; exact (hook_gives_p7 _ x r H eq_refl)|].
  exists (on_profiles [sample_profile MUnconfined]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

Theorem path_link_hook_implies_p7 : Implies contract_apparmor_path_link hook_p7.
Proof.
  split; [intros x r _ H; exact (hook_gives_p7 _ x r H eq_refl)|].
  exists (on_profiles [sample_profile MUnconfined]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

Theorem userns_implies_p7 : Implies contract_apparmor_userns_create hook_p7.
Proof.
  split; [intros x r _ H; exact (hook_gives_p7 _ x r H eq_refl)|].
  exists (on_profiles [sample_profile MUnconfined]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

(* The label is that of the task: one of which every profile is unconfined. A stack
   that holds a confined profile is no such label. *)
Theorem socket_create_implies_p7 :
  Implies contract_apparmor_socket_create
    (fun (x : HookIn * CreateFamily) (r : Z) => hook_p7 (fst x) r).
Proof.
  split.
  - intros x r _ H Hu. simpl in H. unfold create_post in H.
    rewrite Hu, orb_true_r in H. exact H.
  - exists (on_profiles [sample_profile MUnconfined], CfInet), e_acces.
    split; [exact I|exact hook_p7_refuses].
Qed.

(* The other checks that let an unconfined label through before anything else. *)
Lemma gated_p7 (h : HookSpec) :
  hs_gate h = true ->
  (forall x r, any_input x -> hook_post h x r -> hook_p7 x r) /\
  exists x r, any_input x /\ ~ hook_p7 x r.
Proof.
  intros G. split; [intros x r _ H; exact (hook_gives_p7 h x r H G)|].
  exists (on_profiles [sample_profile MUnconfined]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

Lemma masked_gated (f : list Perm -> HookSpec) :
  (forall l, hs_gate (f l) = true) ->
  (forall x r, any_input x -> masked_post f x r -> masked_p7 x r) /\
  exists x r, any_input x /\ ~ masked_p7 x r.
Proof.
  intros G. split; [intros x r _ H; exact (hook_gives_p7 _ (fst x) r H (G (snd x)))|].
  exists (on_profiles [sample_profile MUnconfined], [PermR]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

Definition cond_p7 (x : CondPath) (r : Z) : Prop := hook_p7 (fst (fst x)) r.

Theorem profile_path_implies_p7 : Implies contract_profile_path_perm cond_p7.
Proof.
  split.
  - intros x r _ [_ H] Hu. apply H; [reflexivity|]. rewrite Hu. reflexivity.
  - exists (on_profiles [sample_profile MUnconfined], [PermR], no_sock), e_acces.
    split; [exact I|exact hook_p7_refuses].
Qed.

Theorem af_perm_implies_p7 : Implies contract_aa_af_perm masked_p7.
Proof.
  exact (masked_gated (fun l => net_hook true false false l (Some []))
    (fun _ => eq_refl)).
Qed.

Theorem sk_perm_implies_p7 : Implies contract_aa_sk_perm masked_p7.
Proof. exact label_sk_perm_implies_p7. Qed.

Theorem unix_label_sk_implies_p7 : Implies contract_aa_unix_label_sk_perm masked_p7.
Proof.
  exact (masked_gated (fun l => net_hook true false true l (Some path_fails))
    (fun _ => eq_refl)).
Qed.

Theorem unix_sock_implies_p7 : Implies contract_aa_unix_sock_perm masked_p7.
Proof. exact unix_label_sk_implies_p7. Qed.

Theorem unix_opt_implies_p7 : Implies contract_aa_unix_opt_perm masked_p7.
Proof. exact unix_label_sk_implies_p7. Qed.

Theorem unix_accept_implies_p7 : Implies contract_aa_unix_accept_perm hook_p7.
Proof.
  exact (gated_p7 (net_hook true false true [p_accept] (Some path_fails)) eq_refl).
Qed.

Theorem unix_listen_implies_p7 : Implies contract_aa_unix_listen_perm hook_p7.
Proof.
  exact (gated_p7 (net_hook true false true [p_listen] (Some path_fails)) eq_refl).
Qed.

Theorem unix_create_implies_p7 : Implies contract_aa_unix_create_perm hook_p7.
Proof. exact (gated_p7 (net_hook true false false [p_create] (Some [])) eq_refl). Qed.

Theorem unix_fs_implies_p7 :
  Implies contract_unix_fs_perm
    (fun (x : FsMask * (ProfileId -> bool)) (r : Z) => hook_p7 (fst (fst (fst x))) r).
Proof.
  split.
  - intros [[[h l] kept] m] r _ H Hu. simpl in H, Hu. unfold unix_fs_post in H.
    simpl in H. destruct (no_file_class h); [exact H|].
    apply (proj2 H); [reflexivity|]. rewrite Hu. reflexivity.
  - exists (fs_by MUnconfined), e_acces. split; [exact I|exact hook_p7_refuses].
Qed.

(* The checks of the inet sockets do not look whether the label is unconfined: such a
   label does not mediate the network class, so that no address is resolved for it
   and nothing is asked. *)
Lemma unconfined_unmediated (ps : list Profile) :
  label_unconfined ps = true -> net_mediated ps = false.
Proof.
  induction ps as [|p l IH]; [reflexivity|]. simpl. intros H.
  apply andb_true_iff in H. destruct H as [H1 H2]. apply mode_eqb_eq in H1.
  rewrite H1, (IH H2). reflexivity.
Qed.

Lemma unconfined_exempt (kernel : bool) (x : HookIn) :
  label_unconfined (hk_profiles x) = true -> inet_exempt kernel x = true.
Proof.
  intros H. unfold inet_exempt. rewrite (unconfined_unmediated _ H). apply orb_true_r.
Qed.

Lemma inet_p7 (kernel : bool) (perms : list Perm) :
  (forall x r, any_input x -> inet_post kernel perms x r -> hook_p7 x r) /\
  exists x r, any_input x /\ ~ hook_p7 x r.
Proof.
  split.
  - intros x r _ H Hu. unfold inet_post in H. rewrite (unconfined_exempt kernel x Hu) in H.
    exact H.
  - exists (on_profiles [sample_profile MUnconfined]), e_acces.
    split; [exact I|exact hook_p7_refuses].
Qed.

Lemma inet_masked_p7 (kernel : bool) :
  (forall x r, any_input x -> inet_masked kernel x r -> masked_p7 x r) /\
  exists x r, any_input x /\ ~ masked_p7 x r.
Proof.
  split; [intros x r _ H; exact (proj1 (inet_p7 kernel (snd x)) (fst x) r I H)|].
  exists (on_profiles [sample_profile MUnconfined], [PermR]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

Theorem inet_label_sock_implies_p7 : Implies contract_inet_label_sock_perm masked_p7.
Proof. exact (inet_masked_p7 false). Qed.

Theorem inet_sock_implies_p7 : Implies contract_aa_inet_sock_perm masked_p7.
Proof. exact (inet_masked_p7 true). Qed.

Theorem inet_msg_implies_p7 : Implies contract_aa_inet_msg_perm masked_p7.
Proof. exact (inet_masked_p7 true). Qed.

Theorem inet_opt_implies_p7 : Implies contract_aa_inet_opt_perm masked_p7.
Proof. exact (inet_masked_p7 true). Qed.

(* The address of a listening socket is mapped for an unconfined label too, which gets
   the error when that fails. *)
Theorem inet_accept_differs_p7 : Differs contract_aa_inet_accept_perm hook_p7.
Proof.
  exists (on_profiles [sample_profile MUnconfined]), e_inval.
  split; [exact I|]. split; [right; reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

Theorem inet_bind_implies_p7 : Implies contract_aa_inet_bind_perm hook_p7.
Proof. exact (inet_p7 true [p_bind]). Qed.

Theorem inet_listen_implies_p7 : Implies contract_aa_inet_listen_perm hook_p7.
Proof. exact (inet_p7 true [p_listen]). Qed.

Theorem inet_file_implies_p7 :
  Implies contract_aa_inet_file_perm
    (fun (x : FileMask * bool) (r : Z) => hook_p7 (fst (fst (fst x))) r).
Proof.
  split.
  - intros x r _ H Hu. simpl in H. unfold inet_file_post in H.
    rewrite (unconfined_exempt false _ Hu) in H. exact H.
  - exists (file_of MUnconfined true), e_acces. split; [exact I|exact hook_p7_refuses].
Qed.

(* An address that is too short is refused before the label is read. *)
Theorem inet_connect_differs_p7 :
  Differs contract_aa_inet_connect_perm
    (fun (x : HookIn * (nat * bool)) (r : Z) => hook_p7 (fst x) r).
Proof.
  exists (on_profiles [sample_profile MUnconfined], (0, false)), e_inval.
  split; [exact I|]. split; [reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

(* The check of a capability asks the confined profiles only. *)
Theorem aa_capable_implies_p7 :
  Implies contract_aa_capable (fun (x : HookIn * nat) (r : Z) => hook_p7 (fst x) r).
Proof. exact capable_implies_p7. Qed.

(* The check of a path and that of a link take their buffers first, which can fail
   before it is seen that no profile of the label is confined. *)
Lemma no_buffer (perms : list Perm) :
  hook_post (bare_path_hook perms) (on_profiles [sample_profile MUnconfined]) e_nomem /\
  ~ hook_p7 (on_profiles [sample_profile MUnconfined]) e_nomem.
Proof.
  split; [|intros H; discriminate (H eq_refl)].
  split; [unfold e_nomem; lia|]. split; [discriminate|].
  split; [intros _; right; simpl; auto|discriminate].
Qed.

Theorem aa_path_perm_differs_p7 : Differs contract_aa_path_perm cond_p7.
Proof.
  destruct (no_buffer [PermR]) as [H1 H2].
  exists (on_profiles [sample_profile MUnconfined], [PermR], no_sock), e_nomem.
  split; [exact I|]. split; [split; [exact H1|discriminate]|exact H2].
Qed.

Theorem aa_path_link_differs_p7 : Differs contract_aa_path_link hook_p7.
Proof.
  exists (on_profiles [sample_profile MUnconfined]), e_nomem.
  split; [exact I|exact (no_buffer [PermL])].
Qed.

(* The checks of the mounts take their buffers and look up their names first too, and
   ask every profile of the label, an unconfined one like the others. *)
Lemma mount_unlucky (perms : list Perm) :
  hook_post (mount_hook perms) (on_profiles [sample_profile MUnconfined]) e_nomem /\
  ~ hook_p7 (on_profiles [sample_profile MUnconfined]) e_nomem.
Proof.
  split; [|intros H; discriminate (H eq_refl)].
  split; [unfold e_nomem; lia|]. split; [discriminate|].
  split; [intros _; right; reflexivity|discriminate].
Qed.

Theorem new_mount_differs_p7 : Differs contract_aa_new_mount hook_p7.
Proof.
  exists (on_profiles [sample_profile MUnconfined]), e_nomem.
  split; [exact I|exact (mount_unlucky [p_mount])].
Qed.

Theorem bind_mount_differs_p7 : Differs contract_aa_bind_mount hook_p7.
Proof. exact new_mount_differs_p7. Qed.

Theorem change_type_differs_p7 : Differs contract_aa_mount_change_type hook_p7.
Proof. exact new_mount_differs_p7. Qed.

Theorem move_mount_differs_p7 : Differs contract_aa_move_mount hook_p7.
Proof. exact new_mount_differs_p7. Qed.

(* Here the source is a name: an empty one and the error of its lookup come before a
   label is read too. *)
Theorem move_mount_old_differs_p7 : Differs contract_aa_move_mount_old hook_p7.
Proof. exact new_mount_differs_p7. Qed.

Theorem remount_differs_p7 : Differs contract_aa_remount hook_p7.
Proof. exact new_mount_differs_p7. Qed.

Theorem aa_umount_differs_p7 : Differs contract_aa_umount hook_p7.
Proof.
  exists (on_profiles [sample_profile MUnconfined]), e_nomem.
  split; [exact I|exact (mount_unlucky [p_umount])].
Qed.

Theorem sb_umount_implies_p7 : Implies contract_apparmor_sb_umount hook_p7.
Proof.
  split; [intros x r _ H; exact (hook_gives_p7 _ x r H eq_refl)|].
  exists (on_profiles [sample_profile MUnconfined]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

Theorem move_mount_hook_implies_p7 : Implies contract_apparmor_move_mount hook_p7.
Proof.
  split; [intros x r _ H; exact (hook_gives_p7 _ x r H eq_refl)|].
  exists (on_profiles [sample_profile MUnconfined]), e_acces.
  split; [exact I|exact hook_p7_refuses].
Qed.

(* A rename: the label is that of the task, for both names. *)
Theorem path_rename_implies_p7 :
  Implies contract_apparmor_path_rename
    (fun (x : RenameIn) (r : Z) => hook_p7 (rn_old x) r).
Proof.
  split.
  - intros x r _ [_ [_ H]] Hu. apply H. rewrite Hu. apply orb_true_r.
  - exists (rename_by MUnconfined), e_acces. split; [exact I|exact hook_p7_refuses].
Qed.

(* Here the profiles of the label are given by their limits and modes. *)
Theorem task_setrlimit_implies_p7 :
  Implies contract_apparmor_task_setrlimit
    (fun (x : TaskLimit) (r : Z) =>
       forallb (fun l => mode_is (li_mode l) PmUnconfined) (ts_limits x) = true ->
       r = 0%Z).
Proof.
  split.
  - intros x r _ H Hu. simpl in H. unfold task_limit_post in H. rewrite Hu in H.
    exact H.
  - exists {| ts_limits := []; ts_foreign := false |}, e_acces. split; [exact I|].
    intros H. discriminate (H eq_refl).
Qed.

(* The check itself: a target with another label is refused to a subject that lacks the
   capability, for each profile of its label, an unconfined one too. *)
Theorem task_limits_differs_p7 :
  Differs contract_aa_task_setrlimit
    (fun (x : TaskLimit) (r : Z) =>
       forallb (fun l => mode_is (li_mode l) PmUnconfined) (ts_limits x) = true ->
       r = 0%Z).
Proof.
  exists {| ts_limits := [{| li_rule := None; li_new := 5%N; li_mode := PmUnconfined;
                             li_audit := AmNormal |}]; ts_foreign := true |}, e_acces.
  split; [exact I|].
  split; [split; [unfold e_acces; lia|split; discriminate]|].
  intros H. discriminate (H eq_refl).
Qed.

(* The length of the address is refused to an unconfined label too. *)
Theorem unix_bind_differs_p7 :
  Differs contract_aa_unix_bind_perm (fun (x : HookIn * nat) (r : Z) => hook_p7 (fst x) r).
Proof.
  exists (on_profiles [sample_profile MUnconfined], 0), e_inval.
  split; [exact I|]. split; [reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

(* P8 for the walks over the profiles of a label. The check of each profile ends in
   that of a permission set, where a complain bit of the policy lets through what the
   system denies, in enforce mode too. *)
Lemma complain_p8 (h : HookSpec) :
  hook_ok h policy_complains = true -> is_nil (hs_perms h) = false ->
  exists x r, any_input x /\ hook_post h x r /\ ~ hook_p8 h x r.
Proof.
  intros O N. exists policy_complains, 0%Z.
  split; [exact I|]. split; [exact (complain_admitted h O)|exact (complain_refused h N)].
Qed.

Lemma complain_unbound_p8 (h : HookSpec) :
  hook_ok h policy_complains = true -> is_nil (hs_perms h) = false ->
  exists x r, any_input x /\ hook_post h x r /\ ~ unbound_p8 h x r.
Proof.
  intros O N. exists policy_complains, 0%Z.
  split; [exact I|]. split; [exact (complain_admitted h O)|].
  intros H. exact (complain_refused h N (H eq_refl)).
Qed.

Definition masked_p8 (f : list Perm -> HookSpec) (x : HookIn * list Perm) (r : Z)
    : Prop :=
  unbound_p8 (f (snd x)) (fst x) r.

Lemma complain_masked_p8 (f : list Perm -> HookSpec) :
  hook_ok (f [PermR]) policy_complains = true ->
  is_nil (hs_perms (f [PermR])) = false ->
  exists x r, any_input x /\ masked_post f x r /\ ~ masked_p8 f x r.
Proof.
  intros O N. exists (policy_complains, [PermR]), 0%Z.
  split; [exact I|]. split; [exact (complain_admitted (f [PermR]) O)|].
  intros H. exact (complain_refused (f [PermR]) N (H eq_refl)).
Qed.

Theorem capable_differs_p8 :
  Differs contract_aa_capable
    (fun (x : HookIn * nat) (r : Z) =>
       hook_p8 (plain_hook ClCapability [p_capability (snd x)] (Some [])) (fst x) r).
Proof.
  set (h := plain_hook ClCapability [p_capability 0] (Some [])).
  exists (policy_complains, 0), 0%Z. split; [exact I|].
  split; [exact (complain_admitted h eq_refl)|exact (complain_refused h eq_refl)].
Qed.

Theorem af_perm_differs_p8 :
  Differs contract_aa_af_perm
    (fun (x : HookIn * list Perm) (r : Z) =>
       hook_p8 (net_hook true false false (snd x) (Some [])) (fst x) r).
Proof.
  set (h := net_hook true false false [PermR] (Some [])).
  exists (policy_complains, [PermR]), 0%Z. split; [exact I|].
  split; [exact (complain_admitted h eq_refl)|exact (complain_refused h eq_refl)].
Qed.

Theorem label_sk_perm_differs_p8 :
  Differs contract_aa_label_sk_perm
    (fun (x : HookIn * list Perm) (r : Z) =>
       hook_p8 (net_hook true true false (snd x) (Some [])) (fst x) r).
Proof.
  set (h := net_hook true true false [PermR] (Some [])).
  exists (policy_complains, [PermR]), 0%Z. split; [exact I|].
  split; [exact (complain_admitted h eq_refl)|exact (complain_refused h eq_refl)].
Qed.

Theorem new_mount_differs_p8 :
  Differs contract_aa_new_mount (hook_p8 (mount_hook [p_mount])).
Proof. exact (complain_p8 (mount_hook [p_mount]) eq_refl eq_refl). Qed.

Theorem bind_mount_differs_p8 :
  Differs contract_aa_bind_mount (hook_p8 (mount_hook [p_mount])).
Proof. exact new_mount_differs_p8. Qed.

Theorem change_type_differs_p8 :
  Differs contract_aa_mount_change_type (hook_p8 (mount_hook [p_mount])).
Proof. exact new_mount_differs_p8. Qed.

Theorem move_mount_differs_p8 :
  Differs contract_aa_move_mount (hook_p8 (mount_hook [p_mount])).
Proof. exact new_mount_differs_p8. Qed.

Theorem move_mount_old_differs_p8 :
  Differs contract_aa_move_mount_old (hook_p8 (mount_hook [p_mount])).
Proof. exact new_mount_differs_p8. Qed.

Theorem remount_differs_p8 :
  Differs contract_aa_remount (hook_p8 (mount_hook [p_mount])).
Proof. exact new_mount_differs_p8. Qed.

Theorem umount_differs_p8 :
  Differs contract_aa_umount (hook_p8 (mount_hook [p_umount])).
Proof. exact (complain_p8 (mount_hook [p_umount]) eq_refl eq_refl). Qed.

Theorem userns_differs_p8 :
  Differs contract_apparmor_userns_create
    (hook_p8 (plain_hook ClDomain [p_userns_create] (Some []))).
Proof.
  exact (complain_p8 (plain_hook ClDomain [p_userns_create] (Some [])) eq_refl eq_refl).
Qed.

(* For a unix socket, where it is not bound to a path. *)
Theorem unix_label_sk_differs_p8 :
  Differs contract_aa_unix_label_sk_perm
    (masked_p8 (fun l => net_hook true false true l (Some path_fails))).
Proof.
  exact (complain_masked_p8 (fun l => net_hook true false true l (Some path_fails))
    eq_refl eq_refl).
Qed.

Theorem unix_opt_differs_p8 :
  Differs contract_aa_unix_opt_perm
    (masked_p8 (fun l => net_hook true false true l (Some path_fails))).
Proof. exact unix_label_sk_differs_p8. Qed.

Theorem unix_accept_differs_p8 :
  Differs contract_aa_unix_accept_perm
    (unbound_p8 (net_hook true false true [p_accept] (Some path_fails))).
Proof.
  exact (complain_unbound_p8 (net_hook true false true [p_accept] (Some path_fails))
    eq_refl eq_refl).
Qed.

Theorem unix_listen_differs_p8 :
  Differs contract_aa_unix_listen_perm
    (unbound_p8 (net_hook true false true [p_listen] (Some path_fails))).
Proof.
  exact (complain_unbound_p8 (net_hook true false true [p_listen] (Some path_fails))
    eq_refl eq_refl).
Qed.

Theorem unix_create_differs_p8 :
  Differs contract_aa_unix_create_perm
    (hook_p8 (net_hook true false false [p_create] (Some []))).
Proof.
  exact (complain_p8 (net_hook true false false [p_create] (Some [])) eq_refl eq_refl).
Qed.

(* A label that does not mediate the network class: each of its profiles ignores the
   request, or is unconfined, so that none of them denies it. *)
Lemma unmediated_allows (h : HookSpec) (x : HookIn) (p : Profile) :
  hs_class h = ClNetwork -> net_mediated (hk_profiles x) = false ->
  In p (hk_profiles x) -> profile_allows (hook_request h x) KPath p.
Proof.
  intros C M Hp. split; [discriminate|]. intros q _.
  assert (E : match pf_mode p with
              | MUnconfined => false
              | MNoexec => true
              | _ => pf_mediates p ClNetwork
              end = false).
  { destruct (match pf_mode p with
              | MUnconfined => false
              | MNoexec => true
              | _ => pf_mediates p ClNetwork
              end) eqn:F; [|reflexivity].
    assert (K : net_mediated (hk_profiles x) = true); [|congruence].
    apply existsb_exists. exists p. split; [exact Hp|exact F]. }
  unfold perm_decide, rules_decision, class_mediated. simpl. rewrite C.
  destruct (pf_mode p); try discriminate E; try rewrite E; discriminate.
Qed.

(* The inet sockets, for a label that mediates the class. *)
Lemma inet_p8 (kernel : bool) (perms : list Perm) :
  hook_ok (net_hook false kernel false perms None) policy_complains = true ->
  is_nil perms = false ->
  inet_post kernel perms policy_complains 0%Z /\
  ~ hook_p8 (net_hook false kernel false perms None) policy_complains 0%Z.
Proof.
  intros O N. split; [|exact (complain_refused (net_hook false kernel false perms None) N)].
  unfold inet_post. replace (inet_exempt kernel policy_complains) with false
    by (destruct kernel; reflexivity).
  exact (complain_admitted _ O).
Qed.

Definition inet_p8_masked (kernel : bool) (x : HookIn * list Perm) (r : Z) : Prop :=
  hook_p8 (net_hook false kernel false (snd x) None) (fst x) r.

Theorem inet_label_sock_differs_p8 :
  Differs contract_inet_label_sock_perm (inet_p8_masked false).
Proof.
  exists (policy_complains, [PermR]), 0%Z.
  split; [exact I|exact (inet_p8 false [PermR] eq_refl eq_refl)].
Qed.

Theorem inet_msg_differs_p8 : Differs contract_aa_inet_msg_perm (inet_p8_masked true).
Proof.
  exists (policy_complains, [PermR]), 0%Z.
  split; [exact I|exact (inet_p8 true [PermR] eq_refl eq_refl)].
Qed.

Theorem inet_opt_differs_p8 : Differs contract_aa_inet_opt_perm (inet_p8_masked true).
Proof. exact inet_msg_differs_p8. Qed.

Theorem inet_accept_differs_p8 :
  Differs contract_aa_inet_accept_perm (hook_p8 accept_hook).
Proof.
  exists policy_complains, 0%Z. split; [exact I|].
  split; [|exact (complain_refused accept_hook eq_refl)].
  change (hook_post accept_hook policy_complains 0%Z).
  exact (complain_admitted accept_hook eq_refl).
Qed.

Theorem inet_bind_differs_p8 :
  Differs contract_aa_inet_bind_perm
    (hook_p8 (net_hook false true false [p_bind] None)).
Proof.
  exists policy_complains, 0%Z.
  split; [exact I|exact (inet_p8 true [p_bind] eq_refl eq_refl)].
Qed.

Theorem inet_connect_differs_p8 :
  Differs contract_aa_inet_connect_perm
    (fun (x : HookIn * (nat * bool)) (r : Z) =>
       hook_p8 (net_hook false true false [p_connect] None) (fst x) r).
Proof.
  exists (policy_complains, (16, false)), 0%Z.
  split; [exact I|exact (inet_p8 true [p_connect] eq_refl eq_refl)].
Qed.

Theorem inet_listen_differs_p8 :
  Differs contract_aa_inet_listen_perm
    (hook_p8 (net_hook false true false [p_listen] None)).
Proof.
  exists policy_complains, 0%Z.
  split; [exact I|exact (inet_p8 true [p_listen] eq_refl eq_refl)].
Qed.

(* A connection or a message of a unix socket: these entries return 0 for one, and ask no
   profile of the label. *)
Theorem sock_msg_differs_p8 :
  Differs contract_aa_sock_msg_perm
    (fun (x : HookIn * list Perm * bool) (r : Z) =>
       unbound_p8 (net_hook false false true (snd (fst x)) None) (fst (fst x)) r).
Proof.
  exists (on_profiles [sample_profile MEnforce], [PermSend], true), 0%Z.
  split; [exact I|]. split; [reflexivity|]. intros H.
  apply (hook_p8_refuses (net_hook false false true [PermSend] None) eq_refl);
    [discriminate|exact (H eq_refl)].
Qed.

Theorem socket_connect_differs_p8 :
  Differs contract_apparmor_socket_connect
    (fun (x : HookIn * bool) (r : Z) =>
       unbound_p8 (net_hook false false true [p_connect] None) (fst x) r).
Proof.
  exists (on_profiles [sample_profile MEnforce], true), 0%Z.
  split; [exact I|]. split; [reflexivity|]. intros H.
  apply (hook_p8_refuses (net_hook false false true [p_connect] None) eq_refl);
    [discriminate|exact (H eq_refl)].
Qed.

Theorem socket_recvmsg_differs_p8 :
  Differs contract_apparmor_socket_recvmsg
    (fun (x : HookIn * bool) (r : Z) =>
       unbound_p8 (net_hook false false true [PermReceive] None) (fst x) r).
Proof.
  exists (on_profiles [sample_profile MEnforce], true), 0%Z.
  split; [exact I|]. split; [reflexivity|]. intros H.
  apply (hook_p8_refuses (net_hook false false true [PermReceive] None) eq_refl);
    [discriminate|exact (H eq_refl)].
Qed.

Theorem socket_sendmsg_differs_p8 :
  Differs contract_apparmor_socket_sendmsg
    (fun (x : HookIn * bool * bool) (r : Z) =>
       unbound_p8 (net_hook false false true [PermSend] None) (fst (fst x)) r).
Proof.
  exists (on_profiles [sample_profile MEnforce], true, false), 0%Z.
  split; [exact I|]. split; [reflexivity|]. intros H.
  apply (hook_p8_refuses (net_hook false false true [PermSend] None) eq_refl);
    [discriminate|exact (H eq_refl)].
Qed.

(* The bits that are asked of a peer are left out of the first check, and there is no
   second one for a socket without a peer address: such a bit is let through without
   asking any profile for it. *)
Theorem inet_file_differs_p8 :
  Differs contract_aa_inet_file_perm
    (fun (x : FileMask * bool) (r : Z) =>
       hook_p8 (net_hook false false false (snd (fst (fst x))) None)
         (fst (fst (fst x))) r).
Proof.
  exists (file_of MEnforce false), 0%Z. split; [exact I|]. split.
  - split; [|discriminate]. split; [lia|]. split; [reflexivity|left; reflexivity].
  - apply (hook_p8_refuses (net_hook false false false [PermR] None));
      [reflexivity|discriminate].
Qed.

(* P12 for a label: a class that every profile ignores is let through; a profile that
   denies all that is asked, having no rule, makes the request fail. *)
Definition p12_inet (x : HookIn * list Perm) (r : Z) : Prop :=
  let rq := hook_request (net_hook false false false (snd x) None) (fst x) in
  snd x <> [] ->
  ((forall p q, In p (hk_profiles (fst x)) -> In q (snd x) ->
      dc_verdict (perm_decide p rq KPath q) = VIgnored) -> r = 0%Z) /\
  (hk_outside (fst x) = false ->
   (exists p, In p (hk_profiles (fst x)) /\ denying (pf_mode p) = true /\
      (forall key, pf_rules p key = None) /\
      forall q, In q (snd x) -> dc_verdict (perm_decide p rq KPath q) = VDenied) ->
   r <> 0%Z).

Lemma ignored_unmediated (x : HookIn) (perms : list Perm) (q : Perm) :
  In q perms ->
  (forall p, In p (hk_profiles x) ->
     dc_verdict (perm_decide p (hook_request (net_hook false false false perms None) x)
       KPath q) = VIgnored) ->
  net_mediated (hk_profiles x) = false.
Proof.
  intros Hq H. destruct (net_mediated (hk_profiles x)) eqn:E; [|reflexivity].
  apply existsb_exists in E. destruct E as [p [Hp F]]. specialize (H p Hp).
  unfold perm_decide, rules_decision, class_mediated in H. simpl in H.
  destruct (pf_mode p); try discriminate F; try rewrite F in H; simpl in H;
    try (destruct (transition_perm q); discriminate H);
    repeat match type of H with
           | context [if ?b then _ else _] => destruct b; simpl in H
           end; discriminate H.
Qed.

(* A profile without rules has the null permissions: no complain bit lets its denial
   through in a mode that denies. *)
Lemma unruled_passes (h : HookSpec) (x : HookIn) (p : Profile) :
  hs_file h = false -> denying (pf_mode p) = true ->
  (forall key, pf_rules p key = None) -> lets_through h x p = true ->
  profile_passes (hook_request h x) KPath p = true.
Proof.
  intros F D N H. unfold lets_through in H. rewrite F, no_bits_pass in H.
  - simpl in H. rewrite !orb_false_r in H. exact H.
  - intros q. unfold complain_bit, has_rule. rewrite N.
    destruct (pf_mode p); try discriminate D; reflexivity.
Qed.

Lemma inet_gives_p12 (kernel : bool) (x : HookIn) (perms : list Perm) (r : Z) :
  inet_post kernel perms x r -> p12_inet (x, perms) r.
Proof.
  intros H Hn. simpl in Hn |- *. split.
  - intros G. destruct perms as [|q l]; [contradiction|].
    assert (M : net_mediated (hk_profiles x) = false).
    { apply (ignored_unmediated x (q :: l) q); [left; reflexivity|].
      intros p Hp. exact (G p q Hp (or_introl eq_refl)). }
    unfold inet_post, inet_exempt in H. rewrite M in H. cbn [negb] in H.
    rewrite orb_true_r in H. exact H.
  - intros O [p [Hp [M [N D]]]] Hr. destruct perms as [|q l]; [contradiction|].
    apply (fun K => K (D q (or_introl eq_refl))).
    unfold inet_post in H. destruct (inet_exempt kernel x) eqn:E.
    + unfold inet_exempt in E. rewrite O, andb_false_r in E. simpl in E.
      apply negb_true_iff in E.
      exact (proj2 (unmediated_allows (net_hook false false false (q :: l) None) x p
        eq_refl E Hp) q (or_introl eq_refl)).
    + destruct H as [_ [H _]]. specialize (H Hr).
      unfold hook_ok, is_outside in H. cbn [hs_outside net_hook] in H.
      rewrite O, andb_false_r in H. simpl in H.
      rewrite forallb_forall in H. specialize (H p Hp).
      apply unruled_passes in H; [|reflexivity|exact M|exact N].
      rewrite passes_not_denied in H. exact (H q (or_introl eq_refl)).
Qed.

Lemma p12_inet_refuses (q : Perm) :
  ~ p12_inet (on_profiles [sample_profile MEnforce], [q]) 0%Z.
Proof.
  intros H. destruct (H ltac:(discriminate)) as [_ K].
  apply (K eq_refl); [|reflexivity].
  exists (sample_profile MEnforce). split; [left; reflexivity|].
  split; [reflexivity|]. split; [reflexivity|].
  intros p [<-|[]]. destruct q; reflexivity.
Qed.

Lemma inet_masked_p12 (kernel : bool) :
  (forall x r, any_input x -> inet_masked kernel x r -> p12_inet x r) /\
  exists x r, any_input x /\ ~ p12_inet x r.
Proof.
  split; [intros [x perms] r _ H; exact (inet_gives_p12 kernel x perms r H)|].
  exists (on_profiles [sample_profile MEnforce], [PermR]), 0%Z.
  split; [exact I|exact (p12_inet_refuses PermR)].
Qed.

Lemma inet_plain_p12 (q : Perm) :
  (forall x r, any_input x -> inet_post true [q] x r -> p12_inet (x, [q]) r) /\
  exists x r, any_input x /\ ~ p12_inet (x, [q]) r.
Proof.
  split; [intros x r _ H; exact (inet_gives_p12 true x [q] r H)|].
  exists (on_profiles [sample_profile MEnforce]), 0%Z.
  split; [exact I|exact (p12_inet_refuses q)].
Qed.

Theorem inet_label_sock_implies_p12 : Implies contract_inet_label_sock_perm p12_inet.
Proof. exact (inet_masked_p12 false). Qed.

Theorem inet_sock_implies_p12 : Implies contract_aa_inet_sock_perm p12_inet.
Proof. exact (inet_masked_p12 true). Qed.

Theorem inet_msg_implies_p12 : Implies contract_aa_inet_msg_perm p12_inet.
Proof. exact (inet_masked_p12 true). Qed.

Theorem inet_opt_implies_p12 : Implies contract_aa_inet_opt_perm p12_inet.
Proof. exact (inet_masked_p12 true). Qed.

Theorem inet_bind_implies_p12 :
  Implies contract_aa_inet_bind_perm
    (fun (x : HookIn) (r : Z) => p12_inet (x, [p_bind]) r).
Proof. exact (inet_plain_p12 p_bind). Qed.

Theorem inet_listen_implies_p12 :
  Implies contract_aa_inet_listen_perm
    (fun (x : HookIn) (r : Z) => p12_inet (x, [p_listen]) r).
Proof. exact (inet_plain_p12 p_listen). Qed.

(* A profile whose policy does not mark any class as mediated. *)
Definition ignoring_profile : Profile :=
  {| pf_id := default_of ns_root;
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := MEnforce;
     pf_mediates := fun _ => false;
     pf_rules := fun _ => None |}.

(* An address that is too short is refused for a class that no profile mediates. *)
Theorem inet_connect_differs_p12 :
  Differs contract_aa_inet_connect_perm
    (fun (x : HookIn * (nat * bool)) (r : Z) => p12_inet (fst x, [p_connect]) r).
Proof.
  exists (on_profiles [ignoring_profile], (0, false)), e_inval.
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H ltac:(discriminate)) as [K _].
  assert (E : e_inval = 0%Z); [|discriminate].
  apply K. intros p q [<-|[]] _. reflexivity.
Qed.

(* So is the address of a listening socket that can not be mapped. *)
Theorem inet_accept_differs_p12 :
  Differs contract_aa_inet_accept_perm
    (fun (x : HookIn) (r : Z) => p12_inet (x, [p_accept]) r).
Proof.
  exists (on_profiles [ignoring_profile]), e_inval.
  split; [exact I|]. split; [right; reflexivity|]. intros H.
  destruct (H ltac:(discriminate)) as [K _].
  assert (E : e_inval = 0%Z); [|discriminate].
  apply K. intros p q [<-|[]] _. reflexivity.
Qed.

(* Without a peer address the bits that are asked of a peer are let through, the class
   being mediated without rules. *)
Theorem inet_file_differs_p12 :
  Differs contract_aa_inet_file_perm
    (fun (x : FileMask * bool) (r : Z) => p12_inet (fst (fst x)) r).
Proof.
  exists (file_of MEnforce false), 0%Z. split; [exact I|].
  split; [|exact (p12_inet_refuses PermR)].
  split; [|discriminate]. split; [lia|]. split; [reflexivity|left; reflexivity].
Qed.

(* The bind of a unix socket, once the length of the address is good. The property is
   asked of an address of a file system too, which the entry of the check of one
   profile lets through without its rules when the unix class is mediated. *)
Theorem unix_bind_differs_p8 :
  Differs contract_aa_unix_bind_perm
    (fun (x : HookIn * nat) (r : Z) =>
       hook_p8 (net_hook true false true [p_bind] (Some [])) (fst x) r).
Proof.
  set (h := net_hook true false true [p_bind] (Some [])).
  exists (policy_complains, 2), 0%Z. split; [exact I|].
  split; [exact (complain_admitted h eq_refl)|exact (complain_refused h eq_refl)].
Qed.

(* The checks made for every profile, given by their classes and permissions. A
   complain bit of the policy itself lets through what the system denies. *)
Definition every_p8 (l : list ClassCheck) (r : Z) : Prop :=
  r = 0%Z -> forall c p, In c l -> In p (pi_request (cc_perm c)) ->
    dc_verdict (decided (cc_mediated c) (cc_perm c) p) <> VDenied.

Definition complain_bit_check : ClassCheck :=
  mediated_read PmEnforce (perms_of no_perm no_perm every_perm no_perm).

Theorem inet_create_differs_p8 : Differs contract_aa_inet_create_perm every_p8.
Proof.
  exists [complain_bit_check], 0%Z. split; [exact I|].
  split; [split; [lia|split; reflexivity]|]. intros H.
  apply (H eq_refl complain_bit_check PermR (or_introl eq_refl) (or_introl eq_refl)).
  reflexivity.
Qed.

Theorem uring_override_differs_p8 :
  Differs contract_apparmor_uring_override_creds every_p8.
Proof. exact inet_create_differs_p8. Qed.

Theorem uring_sqpoll_differs_p8 : Differs contract_apparmor_uring_sqpoll every_p8.
Proof. exact inet_create_differs_p8. Qed.

Lemma first_error_none (l : list Z) : first_error l = 0%Z -> forall r, In r l -> r = 0%Z.
Proof.
  induction l as [|x l IH]; simpl; intros H r Hr; [destruct Hr|].
  destruct (Z.eqb_spec x 0) as [->|E]; [|contradiction].
  destruct Hr as [<-|Hr]; [reflexivity|exact (IH H r Hr)].
Qed.

(* A limit as one permission of a profile: its rules allow it when one is for the
   resource and the new limit is no more than the one of the rule. A resource that no
   rule names is one that the rules leave unspecified. *)
Definition limit_perm (l : LimitIn) : PermIn :=
  {| pi_mode := li_mode l;
     pi_audit := li_audit l;
     pi_perms := match li_rule l with
                 | Some m => if N.ltb m (li_new l) then null_perms else all_perms
                 | None => null_perms
                 end;
     pi_request := [PermW] |}.

(* The limit of a resource that no rule names, in enforce mode. *)
Definition unnamed_limit : LimitIn :=
  {| li_rule := None; li_new := 0%N; li_mode := PmEnforce; li_audit := AmNormal |}.

(* P1: the check of a limit refuses only what a rule names, so that a resource that the
   rules leave unspecified is let through in enforce mode. *)
Theorem setrlimit_differs_p1 :
  Differs contract_profile_setrlimit
    (fun (x : LimitIn) (r : Outcome) => p1_holds (limit_perm x) r).
Proof.
  exists unnamed_limit, (0%Z, None). split; [exact I|]. split; [reflexivity|].
  intros H. refine (H PermW _ eq_refl eq_refl eq_refl).
  split; [left; reflexivity|split; reflexivity].
Qed.

Definition limits_p8 (x : TaskLimit) (r : Z) : Prop :=
  r = 0%Z -> forall l, In l (ts_limits x) ->
    dc_verdict (decided true (limit_perm l) PermW) <> VDenied.

(* Every profile is asked: success needs each of them, for a resource that its rules
   name. *)
Lemma named_limits_asked (x : TaskLimit) (r : Z) :
  task_limit_post false x r -> r = 0%Z -> forall l, In l (ts_limits x) ->
    li_rule l <> None -> dc_verdict (decided true (limit_perm l) PermW) <> VDenied.
Proof.
  intros [_ H] Hr l Hl N K. apply H in Hr. unfold task_limit_result in Hr.
  pose proof (first_error_none _ Hr _ (in_map _ _ l Hl)) as E. cbv beta in E.
  destruct (denied_why (limit_perm l) PermW (or_introl eq_refl) K) as [U W].
  unfold limit_perm in U, W. simpl in U, W. unfold limit_result, limit_error in E.
  destruct (li_rule l) as [m|]; [|contradiction N; reflexivity].
  destruct (N.ltb m (li_new l)); simpl in W; [|destruct W as [W|[W _]]; discriminate].
  destruct W as [W|[_ W]]; [discriminate|].
  destruct (ts_foreign x), (li_mode l), (li_audit l); simpl in E; try discriminate E;
    first [apply U; reflexivity|apply W; reflexivity].
Qed.

(* A resource that the rules of a profile do not name is let through by that profile. *)
Theorem task_limits_differs_p8 : Differs contract_aa_task_setrlimit limits_p8.
Proof.
  exists {| ts_limits := [unnamed_limit]; ts_foreign := false |}, 0%Z.
  split; [exact I|]. split; [split; [lia|split; reflexivity]|]. intros H.
  apply (H eq_refl unnamed_limit (or_introl eq_refl)). reflexivity.
Qed.

(* The marks of the rules, as the permissions of the packet's mark. Without any
   mark nothing is mediated. *)
Definition secmark_ask (x : SecmarkIn) : PermIn :=
  {| pi_mode := si_mode x;
     pi_audit := si_audit x;
     pi_perms := secmark_perms (si_marks x) (si_id x);
     pi_request := si_request x |}.

Definition secmark_p8 (l : list SecmarkIn) (r : Z) : Prop :=
  r = 0%Z -> forall x p, In x l -> In p (si_request x) ->
    dc_verdict (decided (negb (is_nil (si_marks x))) (secmark_ask x) p) <> VDenied.

Theorem secmark_implies_p8 : Implies contract_apparmor_secmark_check secmark_p8.
Proof.
  split.
  - intros l r _ Hr E x p Hx Hp K. subst r.
    destruct Hr as [Hr|[_ [Hr|[Hr|[Hr|[]]]]]]; try discriminate.
    assert (C : In x (filter mark_confined l)).
    { apply filter_In. split; [exact Hx|]. unfold mark_confined.
      destruct (is_nil (si_marks x));
        [exfalso; exact (decided_unmediated _ _ K)|].
      destruct (denied_why (secmark_ask x) p Hp K) as [U _]. simpl in U.
      destruct (si_mode x); [reflexivity|reflexivity|reflexivity| |reflexivity].
      contradiction U. reflexivity. }
    pose proof (first_error_none _ (eq_sym Hr) _ (in_map secmark_check _ x C)) as E.
    unfold secmark_check, secmark_outcome in E. destruct (is_nil (si_marks x)).
    + exact (decided_unmediated _ _ K).
    + refine (uniform_denies (secmark_ask x) p _ _ Hp K E); reflexivity.
  - exists [marked [deny_all_mark]], 0%Z. split; [exact I|]. intros H.
    apply (H eq_refl (marked [deny_all_mark]) PermSend (or_introl eq_refl)
      (or_introl eq_refl)). reflexivity.
Qed.

(* P7: a label whose profiles are all unconfined is refused no packet. *)
Definition secmark_p7 (l : list SecmarkIn) (r : Z) : Prop :=
  label_unconfined (map (fun x => as_profile true (secmark_ask x)) l) = true -> r = 0%Z.

Definition unconfined_mark : SecmarkIn :=
  {| si_marks := [deny_all_mark];
     si_id := 7;
     si_mode := PmUnconfined;
     si_audit := AmNormal;
     si_request := [PermSend] |}.

Lemma unconfined_marks (l : list SecmarkIn) :
  label_unconfined (map (fun x => as_profile true (secmark_ask x)) l) = true ->
  forall x, In x l -> mark_confined x = false.
Proof.
  intros H x Hx. unfold label_unconfined in H. rewrite forallb_forall in H.
  specialize (H _ (in_map (fun y => as_profile true (secmark_ask y)) l x Hx)).
  assert (U : label_unconfined [as_profile true (secmark_ask x)] = true)
    by (unfold label_unconfined; cbn [forallb]; rewrite H; reflexivity).
  apply unconfined_mode in U. simpl in U. unfold mark_confined. rewrite U. reflexivity.
Qed.

(* Only the confined profiles are asked. *)
Theorem secmark_implies_p7 : Implies contract_apparmor_secmark_check secmark_p7.
Proof.
  split.
  - intros l r _ Hr Hu. pose proof (unconfined_marks l Hu) as N.
    destruct Hr as [Hr|[[x [Hx [Hc _]]] _]]; [|rewrite (N x Hx) in Hc; discriminate].
    rewrite Hr. unfold secmark_walk.
    assert (F : filter mark_confined l = []); [|rewrite F; reflexivity].
    clear Hr Hu. induction l as [|y l IH]; [reflexivity|]. simpl.
    rewrite (N y (or_introl eq_refl)). apply IH. intros x Hx. apply N. right. exact Hx.
  - exists [unconfined_mark], e_acces. split; [exact I|]. intros H.
    discriminate (H eq_refl).
Qed.

(* The check of one profile has no way out for an unconfined one, whose marks are
   asked. *)
Theorem secmark_perm_differs_p7 :
  Differs contract_aa_secmark_perm
    (fun (x : SecmarkIn) (r : Outcome) => secmark_p7 [x] (fst r)).
Proof.
  exists unconfined_mark, (e_acces, Some AuDenied). split; [exact I|].
  split; [left; reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

(* P4: without a mark in the rules the entry returns zero before any audit, with every
   access audited too. *)
Theorem secmark_perm_differs_p4 :
  Differs contract_aa_secmark_perm
    (fun (x : SecmarkIn) (r : Outcome) =>
       p4_class {| cc_mediated := negb (is_nil (si_marks x)); cc_perm := secmark_ask x |} r).
Proof.
  exists {| si_marks := [];
            si_id := 7;
            si_mode := PmEnforce;
            si_audit := AmAll;
            si_request := [PermSend] |}, (0%Z, None).
  split; [exact I|]. split; [left; reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true)
    by exact (H PermSend (or_introl eq_refl) eq_refl eq_refl).
  discriminate.
Qed.

(* P4 for a limit: with every access audited, each check is logged, whether a rule is
   for the resource or not. *)
Theorem setrlimit_implies_p4 :
  Implies contract_profile_setrlimit
    (fun (x : LimitIn) (r : Outcome) => p4_holds (limit_perm x) r).
Proof.
  split.
  - intros x r _ Hr p _ Hm _. simpl in Hr. subst r.
    exact (proj1 audit_implies_p4 (auto_audit (li_mode x) (li_audit x) (limit_error x)) _ I
      eq_refl Hm).
  - exists {| li_rule := None; li_new := 0%N; li_mode := PmEnforce; li_audit := AmAll |},
      (0%Z, None).
    split; [exact I|]. intros H.
    assert (E : is_some (@None AuditType) = true)
      by exact (H PermW (or_introl eq_refl) eq_refl eq_refl).
    discriminate.
Qed.

Theorem audit_resource_implies_p4 :
  Implies contract_audit_resource
    (fun (x : PMode * AudMode * Z) (r : Outcome) =>
       arch_mode (fst (fst x)) (snd (fst x)) = MAudit -> is_some (snd r) = true).
Proof.
  split.
  - intros x r _ Hr Hm. simpl in Hr. subst r.
    exact (proj1 audit_implies_p4 (auto_audit (fst (fst x)) (snd (fst x)) (snd x)) _ I
      eq_refl Hm).
  - exists (PmEnforce, AmAll, 0%Z), (0%Z, None). split; [exact I|]. intros H.
    assert (E : is_some (@None AuditType) = true) by exact (H eq_refl).
    discriminate.
Qed.

(* Nor has the check of a limit. *)
Theorem setrlimit_differs_p7 :
  Differs contract_profile_setrlimit
    (fun (x : LimitIn) (r : Outcome) =>
       label_unconfined [as_profile true (limit_perm x)] = true -> fst r = 0%Z).
Proof.
  exists {| li_rule := Some 5%N; li_new := 6%N; li_mode := PmUnconfined;
            li_audit := AmNormal |}, (e_acces, Some AuDenied).
  split; [exact I|]. split; [reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

(* P7 for the capabilities of a task: a label without a confined profile leaves the two
   sets as they are. *)
Definition caps_unconfined (l : list CapGet) : bool :=
  label_unconfined (map (fun c => as_profile (cg_mediated c) (capget_ask c 0)) l).

Lemma unconfined_cut (l : list CapGet) (s : N) :
  caps_unconfined l = true -> cap_cut l s = s.
Proof.
  unfold caps_unconfined, label_unconfined.
  induction l as [|c l IH]; [reflexivity|]. cbn [map forallb]. intros H.
  apply andb_true_iff in H. destruct H as [H1 H2].
  assert (U : cg_mode c = PmUnconfined).
  { apply (unconfined_mode (cg_mediated c) (capget_ask c 0)).
    unfold label_unconfined. cbn [forallb]. rewrite H1. reflexivity. }
  simpl. rewrite U. exact (IH H2).
Qed.

Theorem capget_hook_implies_p7 :
  Implies contract_apparmor_capget
    (fun (x : list CapGet * N * N) (r : N * N) =>
       caps_unconfined (fst (fst x)) = true -> r = (snd (fst x), snd x)).
Proof.
  split.
  - intros [[l e] p] r _ Hr H. simpl in Hr, H. subst r. simpl.
    rewrite !unconfined_cut by exact H. reflexivity.
  - exists ([old_capget PmUnconfined 0], 1%N, 1%N), (0%N, 0%N). split; [exact I|].
    intros H. discriminate (H eq_refl).
Qed.

(* The rules of the profile allow the capability: its bit is among the allow bits. *)
Definition cap_allows (c : CapGet) (n : nat) : bool :=
  N.testbit (cap_chunks 0 (map (fun k => (fst k, 0%N)) (cg_chunks c))) (N.of_nat n).

Definition cap_ask (c : CapGet) (n : nat) : PermIn :=
  {| pi_mode := cg_mode c;
     pi_audit := AmNormal;
     pi_perms := if cap_allows c n then all_perms else null_perms;
     pi_request := [p_capability n] |}.

(* P8: a capability stays in a set only if every profile of the label allows it. *)
Definition capget_p8 (x : list CapGet * N * N) (r : N * N) : Prop :=
  forall n, cap_left (fst r) n \/ cap_left (snd r) n ->
    forall c, In c (fst (fst x)) ->
      dc_verdict (decided (cg_mediated c) (cap_ask c n) (p_capability n)) <> VDenied.

(* An enforce profile whose rules allow no capability, and whose policy has the complain
   bit of the first one. *)
Definition complain_capget : CapGet :=
  {| cg_mediated := true; cg_mode := PmEnforce; cg_chunks := [(0%N, 1%N)]; cg_old := 0 |}.

(* Every confined profile cuts the sets, and what one leaves holds the complain bits of
   the policy with the allow bits, in enforce mode too. *)
Theorem capget_hook_differs_p8 : Differs contract_apparmor_capget capget_p8.
Proof.
  exists ([complain_capget], 1%N, 1%N), (1%N, 1%N).
  split; [exact I|]. split; [reflexivity|]. intros H.
  apply (H 0 (or_introl eq_refl) complain_capget (or_introl eq_refl)). reflexivity.
Qed.

(* A complain profile whose rules deny the access: the file check answers
   success, where the system says that this profile denies it. *)
Definition deny_read_entry : PermEntry :=
  {| pe_allow := [];
     pe_deny := [PermR; PermL];
     pe_audit := [];
     pe_quiet := [];
     pe_cond := [];
     pe_exec := None |}.

Definition denying_complainer : Profile :=
  {| pf_id := default_of ns_root;
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := MComplain;
     pf_mediates := fun _ => true;
     pf_rules := fun _ => Some {| fr_owner := deny_read_entry;
                                  fr_other := deny_read_entry |} |}.

(* So it does for an enforce profile whose rules both allow and deny the access: the
   allow mask alone is read. The check of one profile, __aa_path_perm, says the same. *)
Definition both_masks : PermEntry :=
  {| pe_allow := [PermR; PermL];
     pe_deny := [PermR; PermL];
     pe_audit := [];
     pe_quiet := [];
     pe_cond := [];
     pe_exec := None |}.

Definition overlapping_profile : Profile :=
  {| pf_id := default_of ns_root;
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := MEnforce;
     pf_mediates := fun _ => true;
     pf_rules := fun _ => Some {| fr_owner := both_masks; fr_other := both_masks |} |}.

Lemma overlap_let_through :
  hook_post (bare_path_hook [PermR]) (on_profiles [overlapping_profile]) 0%Z /\
  ~ hook_p8 (bare_path_hook [PermR]) (on_profiles [overlapping_profile]) 0%Z.
Proof.
  split.
  - split; [lia|]. split; [reflexivity|]. split; [auto|discriminate].
  - intros H.
    destruct (H eq_refl eq_refl overlapping_profile (or_introl eq_refl)) as [_ K].
    apply (K PermR (or_introl eq_refl)). reflexivity.
Qed.

Theorem path_perm_differs_p8 :
  Differs contract_aa_path_perm
    (fun (x : CondPath) (r : Z) =>
       hook_p8 (bare_path_hook (snd (fst x))) (fst (fst x)) r).
Proof.
  exists (on_profiles [denying_complainer], [PermR], no_sock), 0%Z.
  split; [exact I|]. split.
  - split; [|discriminate].
    split; [lia|]. split; [reflexivity|]. split; [auto|discriminate].
  - intros H.
    destruct (H eq_refl eq_refl denying_complainer (or_introl eq_refl)) as [_ K].
    apply (K PermR (or_introl eq_refl)). reflexivity.
Qed.

(* The same for the check of a link, which ends in the audit of files too. *)
Theorem path_link_differs_p8 :
  Differs contract_aa_path_link (hook_p8 (bare_path_hook [PermL])).
Proof.
  exists (on_profiles [denying_complainer]), 0%Z.
  split; [exact I|]. split.
  - split; [lia|]. split; [reflexivity|]. split; [auto|discriminate].
  - intros H.
    destruct (H eq_refl eq_refl denying_complainer (or_introl eq_refl)) as [_ K].
    apply (K PermL (or_introl eq_refl)). reflexivity.
Qed.
