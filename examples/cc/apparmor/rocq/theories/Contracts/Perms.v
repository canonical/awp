(* Permission sets, the profile mode, and the audit of a decision: the core
   of the permission check (C1). *)
From Stdlib Require Import String List Arith Bool ZArith NArith Lia.
From AppArmor Require Import Cleanroom DataModel PermissionCheck MatchEngine.
From AppArmor Require Import Contracts.Base.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Permission sets.                                                    *)

(* A mask is the set of the permissions whose bit is set. *)
Definition PSet : Type := Perm -> bool.

Definition no_perm : PSet := fun _ => false.
Definition every_perm : PSet := fun _ => true.
Definition por (a b : PSet) : PSet := fun p => a p || b p.
Definition pand (a b : PSet) : PSet := fun p => a p && b p.
Definition pminus (a b : PSet) : PSet := fun p => a p && negb (b p).

(* The modes and the audit modes that the entries name. Beside those of a profile there
   is one of each for the whole module. An input of a check that names one mode, or one
   audit mode, names the one in effect, as mode_in_effect and audit_in_effect below give
   it. *)
Inductive PMode : Type :=
  | PmEnforce
  | PmComplain
  | PmKill
  | PmUnconfined
  | PmUser.

Inductive AudMode : Type :=
  | AmNormal
  | AmQuietAllowed
  | AmQuietDenied
  | AmQuiet
  | AmNoquiet
  | AmAll.

Record AaPerms : Type := {
  pb_allow : PSet;
  pb_deny : PSet;
  pb_subtree : PSet;
  pb_cond : PSet;
  pb_kill : PSet;
  pb_complain : PSet;
  pb_prompt : PSet;
  pb_audit : PSet;
  pb_quiet : PSet;
  pb_hide : PSet;
  pb_xindex : nat;
  pb_tag : nat;
  pb_label : nat }.

Definition null_perms : AaPerms :=
  {| pb_allow := no_perm;
     pb_deny := no_perm;
     pb_subtree := no_perm;
     pb_cond := no_perm;
     pb_kill := no_perm;
     pb_complain := no_perm;
     pb_prompt := no_perm;
     pb_audit := no_perm;
     pb_quiet := no_perm;
     pb_hide := no_perm;
     pb_xindex := 0;
     pb_tag := 0;
     pb_label := 0 |}.

(* The null permissions with other allow, deny, complain and quiet masks. *)
Definition perms_of (allow deny complain quiet : PSet) : AaPerms :=
  {| pb_allow := allow;
     pb_deny := deny;
     pb_subtree := no_perm;
     pb_cond := no_perm;
     pb_kill := no_perm;
     pb_complain := complain;
     pb_prompt := no_perm;
     pb_audit := no_perm;
     pb_quiet := quiet;
     pb_hide := no_perm;
     pb_xindex := 0;
     pb_tag := 0;
     pb_label := 0 |}.

Definition all_perms : AaPerms := perms_of every_perm no_perm no_perm no_perm.

Definition mode_is (a b : PMode) : bool :=
  match a, b with
  | PmEnforce, PmEnforce | PmComplain, PmComplain | PmKill, PmKill
  | PmUnconfined, PmUnconfined | PmUser, PmUser => true
  | _, _ => false
  end.

Definition aud_is (a b : AudMode) : bool :=
  match a, b with
  | AmNormal, AmNormal | AmQuietAllowed, AmQuietAllowed
  | AmQuietDenied, AmQuietDenied | AmQuiet, AmQuiet | AmNoquiet, AmNoquiet
  | AmAll, AmAll => true
  | _, _ => false
  end.

(* What is neither allowed nor denied. *)
Definition left_open (ps : AaPerms) : PSet :=
  fun p => negb (pb_allow ps p) && negb (pb_deny ps p).

Definition not_allowed (ps : AaPerms) : PSet := fun p => negb (pb_allow ps p).

(* The mode in effect: that of the module, then that of the profile. A test for a mode
   holds when either is that mode, and the tests are made in the order kill, complain,
   user. *)
Definition mode_in_effect (module own : PMode) : PMode :=
  if mode_is module PmKill || mode_is own PmKill then PmKill
  else if mode_is module PmComplain || mode_is own PmComplain then PmComplain
  else if mode_is module PmUser || mode_is own PmUser then PmUser
  else own.

(* The audit mode in effect: that of the module when it is not the normal one. *)
Definition audit_in_effect (module own : AudMode) : AudMode :=
  if aud_is module AmNormal then own else module.

(* The adjustment of a permission set to the mode and to the audit mode in effect. *)
Definition apply_modes (m : PMode) (a : AudMode) (ps : AaPerms) : AaPerms :=
  let complain := if mode_is m PmComplain
                  then por (pb_complain ps) (left_open ps) else pb_complain ps in
  {| pb_allow := pb_allow ps;
     pb_deny := pb_deny ps;
     pb_subtree := pb_subtree ps;
     pb_cond := pb_cond ps;
     pb_kill := if mode_is m PmKill then not_allowed ps else pb_kill ps;
     pb_complain := complain;
     pb_prompt := if mode_is m PmUser
                  then por (pb_prompt ps) (left_open ps) else pb_prompt ps;
     pb_audit :=
       match a with
       | AmAll => every_perm
       | AmQuiet => no_perm
       | _ => pb_audit ps
       end;
     pb_quiet :=
       match a with
       | AmAll | AmNoquiet => no_perm
       | AmQuiet | AmQuietDenied => por (pb_quiet ps) (not_allowed ps)
       | AmQuietAllowed => por (pb_quiet ps) (por complain (pb_allow ps))
       | AmNormal => pb_quiet ps
       end;
     pb_hide := pb_hide ps;
     pb_xindex := pb_xindex ps;
     pb_tag := pb_tag ps;
     pb_label := pb_label ps |}.

(* ------------------------------------------------------------------ *)
(* The choice of a record, and the check.                              *)

Inductive AuditType : Type :=
  | AuAudit
  | AuAllowed
  | AuDenied
  | AuKill
  | AuStatus
  | AuAuto.

Definition au_is (a b : AuditType) : bool :=
  match a, b with
  | AuAudit, AuAudit | AuAllowed, AuAllowed | AuDenied, AuDenied
  | AuKill, AuKill | AuStatus, AuStatus | AuAuto, AuAuto => true
  | _, _ => false
  end.

Definition select_type (denied : list Perm) (ps : AaPerms) : AuditType :=
  if is_nil denied then AuAudit
  else if existsb (pb_kill ps) denied then AuKill
  else if forallb (pb_complain ps) denied then AuAllowed
  else AuDenied.

(* The result of a check, and the type of the record it logs, if any. *)
Definition Outcome : Type := (Z * option AuditType)%type.

Record CheckIn : Type := {
  ci_perms : AaPerms;
  ci_request : list Perm;
  ci_event : bool }.

Definition check_perms (x : CheckIn) : Outcome :=
  let ps := ci_perms x in
  let denied := filter (fun p => negb (pb_allow ps p) || pb_deny ps p)
                  (ci_request x) in
  if is_nil denied
  then (0%Z, if ci_event x && negb (is_nil (filter (pb_audit ps) (ci_request x)))
             then Some AuAudit else None)
  else
    let err := if forallb (pb_hide ps) denied then e_noent else e_acces in
    let loud := filter (fun p => negb (pb_quiet ps p)) denied in
    if negb (ci_event x) || is_nil loud then (err, None)
    else let t := select_type loud ps in
         (if au_is t AuAllowed then 0%Z else err, Some t).

(* The modes in effect for a profile, the permissions its policy gives, and the
   request. *)
Record PermIn : Type := {
  pi_mode : PMode;
  pi_audit : AudMode;
  pi_perms : AaPerms;
  pi_request : list Perm }.

(* The modes are applied to the permissions, which are then checked. *)
Definition do_perms (x : PermIn) : Outcome :=
  check_perms {| ci_perms := apply_modes (pi_mode x) (pi_audit x) (pi_perms x);
                 ci_request := pi_request x;
                 ci_event := true |}.

Definition ask_read (m : PMode) (a : AudMode) (ps : AaPerms) : PermIn :=
  {| pi_mode := m; pi_audit := a; pi_perms := ps; pi_request := [PermR] |}.

(* What the adjustment reads: the two fields of the profile, the permission set, and the
   two settings of the module. Each setting is one value here; the entry reads it as it
   is at each test. *)
Record ModesIn : Type := {
  mi_mode : PMode;
  mi_audit : AudMode;
  mi_perms : AaPerms;
  mi_module_mode : PMode;
  mi_module_audit : AudMode }.

Definition modes_applied (x : ModesIn) : AaPerms :=
  apply_modes (mode_in_effect (mi_module_mode x) (mi_mode x))
    (audit_in_effect (mi_module_audit x) (mi_audit x)) (mi_perms x).

(* The null permissions, the modes of a profile, and the settings of the module. *)
Definition null_under (m : PMode) (a : AudMode) (gm : PMode) (ga : AudMode) : ModesIn :=
  {| mi_mode := m;
     mi_audit := a;
     mi_perms := null_perms;
     mi_module_mode := gm;
     mi_module_audit := ga |}.

Definition contract_aa_apply_modes_to_perms : Contract :=
  functional 1 "aa_apply_modes_to_perms" ModesIn AaPerms modes_applied
    (varies_on _ (null_under PmKill AmNormal PmEnforce AmNormal)
       (null_under PmEnforce AmNormal PmEnforce AmNormal)
       (fun ps => pb_kill ps PermR) eq_refl eq_refl).

Definition contract_aa_select_audit_type : Contract :=
  functional 1 "aa_select_audit_type" (list Perm * AaPerms) AuditType
    (fun x => select_type (fst x) (snd x))
    (varies_on _ ([], null_perms) ([PermR], null_perms) (au_is AuAudit)
       eq_refl eq_refl).

Definition contract_aa_check_perms : Contract :=
  functional 1 "aa_check_perms" CheckIn Outcome check_perms
    (varies_on _
       {| ci_perms := all_perms; ci_request := [PermR]; ci_event := true |}
       {| ci_perms := null_perms; ci_request := [PermR]; ci_event := true |}
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

(* The permissions of the state reached, the null ones for a state that grants
   nothing, are adjusted and checked. *)
Definition contract_aa_do_perms : Contract :=
  functional 1 "aa_do_perms" PermIn Outcome do_perms
    (varies_on _ (ask_read PmEnforce AmNormal all_perms)
       (ask_read PmEnforce AmNormal null_perms)
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* The audit of a decision.                                            *)

Definition complain_result (err : Z) : Z :=
  if Z.eqb err e_perm || Z.eqb err e_acces then 0%Z else err.

Record AuditIn : Type := {
  ai_type : AuditType;
  ai_mode : PMode;
  ai_audit : AudMode;
  ai_error : Z }.

(* The type that the automatic one stands for; None: nothing is logged. *)
Definition auto_type (x : AuditIn) : option AuditType :=
  match ai_type x with
  | AuAuto =>
      if Z.eqb (ai_error x) 0
      then if aud_is (ai_audit x) AmAll then Some AuAudit else None
      else if mode_is (ai_mode x) PmComplain then Some AuAllowed
      else Some AuDenied
  | t => Some t
  end.

(* The third part: a signal is sent to the task. *)
Definition audit_result (x : AuditIn) : Z * option AuditType * bool :=
  match auto_type x with
  | None => (0%Z, None, false)
  | Some t =>
      if aud_is (ai_audit x) AmQuiet ||
         (aud_is (ai_audit x) AmQuietDenied && au_is t AuDenied)
      then (ai_error x, None, false)
      else
        let t' := if mode_is (ai_mode x) PmKill && au_is t AuDenied
                  then AuKill else t in
        (if au_is t' AuAllowed then complain_result (ai_error x) else ai_error x,
         Some t', au_is t' AuKill)
  end.

Definition auto_audit (m : PMode) (a : AudMode) (err : Z) : AuditIn :=
  {| ai_type := AuAuto; ai_mode := m; ai_audit := a; ai_error := err |}.

Definition contract_aa_audit : Contract :=
  functional 1 "aa_audit" AuditIn (Z * option AuditType * bool) audit_result
    (varies_on _ (auto_audit PmKill AmNormal e_acces)
       (auto_audit PmEnforce AmNormal e_acces) snd eq_refl eq_refl).

Definition contract_complain_error : Contract :=
  functional 1 "complain_error" Z Z complain_result
    (varies_on _ e_acces e_inval (Z.eqb 0) eq_refl eq_refl).

(* One record for each confined profile of the label; the error comes back. *)
Definition contract_aa_audit_perm_error : Contract :=
  functional 1 "aa_audit_perm_error" (list PMode * Z * bool) (Z * nat)
    (fun x => (snd (fst x),
       if snd x then length (filter (fun m => negb (mode_is m PmUnconfined))
                               (fst (fst x))) else 0))
    (varies_on _ ([PmEnforce], e_acces, true) ([PmEnforce], e_acces, false)
       (fun r => Nat.eqb (snd r) 1) eq_refl eq_refl).

Definition contract_aa_audit_msg : Contract := opaque 1 "aa_audit_msg".

Definition contract_AUDIT_MODE : Contract :=
  functional 1 "AUDIT_MODE" (AudMode * AudMode) AudMode
    (fun x => audit_in_effect (fst x) (snd x))
    (varies_on _ (AmAll, AmNormal) (AmNormal, AmNormal) (aud_is AmAll)
       eq_refl eq_refl).

(* The audit of a file access. What the quiet mask is widened with in the
   quiet-allowed mode is not said, so nothing is said of that mode's log. *)
Record FileAudit : Type := {
  fa_perm : PermIn;
  fa_error : Z }.

Definition file_missing (x : FileAudit) : list Perm :=
  filter (not_allowed (pi_perms (fa_perm x))) (pi_request (fa_perm x)).

Definition file_audit_result (x : FileAudit) : Outcome :=
  let i := fa_perm x in
  let ps := pi_perms i in
  if Z.eqb (fa_error x) 0
  then
    let kept := if aud_is (pi_audit i) AmAll then pi_request i
                else filter (pb_audit ps) (pi_request i) in
    if is_nil kept then (0%Z, None)
    else fst (audit_result {| ai_type := AuAudit;
                              ai_mode := pi_mode i;
                              ai_audit := pi_audit i;
                              ai_error := 0%Z |})
  else
    let loud := if aud_is (pi_audit i) AmNoquiet || aud_is (pi_audit i) AmAll
                then file_missing x
                else filter (fun p => negb (pb_quiet ps p)) (file_missing x) in
    if is_nil loud then (fa_error x, None)
    else fst (audit_result
           {| ai_type := if existsb (pb_kill ps) (file_missing x)
                         then AuKill else AuAuto;
              ai_mode := pi_mode i;
              ai_audit := pi_audit i;
              ai_error := fa_error x |}).

Definition file_audit_post (x : FileAudit) (r : Outcome) : Prop :=
  r = file_audit_result x \/
  (pi_audit (fa_perm x) = AmQuietAllowed /\ r = (fa_error x, None)).

(* An error is passed only when a requested permission is not allowed. *)
Definition file_audit_pre (x : FileAudit) : Prop :=
  fa_error x <> 0%Z -> file_missing x <> [].

Definition denied_read (m : PMode) (a : AudMode) (ps : AaPerms) : FileAudit :=
  {| fa_perm := ask_read m a ps; fa_error := e_acces |}.

Lemma file_audit_binds : RelatesBinds file_audit_pre file_audit_post.
Proof.
  exists (denied_read PmEnforce AmNormal null_perms), (e_acces, Some AuDenied),
    (denied_read PmComplain AmNormal null_perms), (0%Z, Some AuAllowed).
  split; [intros _; discriminate|]. split; [left; reflexivity|].
  split; [intros _; discriminate|]. split; [left; reflexivity|].
  intros [E|[E _]]; discriminate.
Qed.

Definition contract_aa_audit_file : Contract :=
  relates 1 "aa_audit_file" FileAudit Outcome file_audit_pre file_audit_post
    file_audit_binds.

(* The check of a name against the file rules of one profile. The second part
   of the input: only unix sockets are looked at, and the profile does not
   mediate them. *)
Definition path_error (x : PermIn) : Z :=
  if forallb (pb_allow (pi_perms x)) (pi_request x) then 0%Z else e_acces.

Definition path_perm_post (x : PermIn * bool) (r : Outcome) : Prop :=
  if mode_is (pi_mode (fst x)) PmUnconfined || snd x then r = (0%Z, None)
  else file_audit_post {| fa_perm := fst x; fa_error := path_error (fst x) |} r.

Lemma path_perm_binds : RelatesBinds any_input path_perm_post.
Proof.
  exists (ask_read PmEnforce AmNormal all_perms, false), (0%Z, None),
    (ask_read PmEnforce AmNormal null_perms, false), (e_acces, Some AuDenied).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [E|[E _]]; discriminate.
Qed.

Definition contract___aa_path_perm : Contract :=
  relates 1 "__aa_path_perm" (PermIn * bool) Outcome any_input path_perm_post
    path_perm_binds.

(* ------------------------------------------------------------------ *)
(* A class that policy may not mediate.                                *)

(* cc_skip: an unconfined profile is let through before anything is looked
   up. cc_perm: the permissions of the state that the rules lead to. *)
Record ClassCheck : Type := {
  cc_mediated : bool;
  cc_perm : PermIn }.

Definition class_check (skip : bool) (x : ClassCheck) : Outcome :=
  if skip && mode_is (pi_mode (cc_perm x)) PmUnconfined then (0%Z, None)
  else if cc_mediated x then do_perms (cc_perm x) else (0%Z, None).

(* The same where the name of the object is resolved first, which can fail. *)
Definition named_check_post (x : ClassCheck) (r : Outcome) : Prop :=
  r = class_check false x \/ (cc_mediated x = true /\ (fst r < 0)%Z).

(* The same where an unconfined profile is let through before the names. *)
Definition gated_check_post (x : ClassCheck) (r : Outcome) : Prop :=
  r = class_check true x \/
  (cc_mediated x = true /\ pi_mode (cc_perm x) <> PmUnconfined /\ (fst r < 0)%Z).

Definition mediated_read (m : PMode) (ps : AaPerms) : ClassCheck :=
  {| cc_mediated := true; cc_perm := ask_read m AmNormal ps |}.

Lemma class_check_varies (skip : bool) :
  exists x y, class_check skip x <> class_check skip y.
Proof.
  exists (mediated_read PmEnforce all_perms), (mediated_read PmEnforce null_perms).
  destruct skip; discriminate.
Qed.

Lemma named_check_binds : RelatesBinds any_input named_check_post.
Proof.
  exists (mediated_read PmEnforce all_perms), (0%Z, None),
    (mediated_read PmEnforce null_perms), (e_acces, Some AuDenied).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|].
  intros [E|[_ E]]; [discriminate|simpl in E; lia].
Qed.

Lemma gated_check_binds : RelatesBinds any_input gated_check_post.
Proof.
  exists (mediated_read PmEnforce all_perms), (0%Z, None),
    (mediated_read PmEnforce null_perms), (e_acces, Some AuDenied).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|].
  intros [E|[_ [_ E]]]; [discriminate|simpl in E; lia].
Qed.

Definition contract_aa_profile_af_perm : Contract :=
  functional 1 "aa_profile_af_perm" ClassCheck Outcome (class_check false)
    (class_check_varies false).

Definition contract_aa_profile_af_sk_perm : Contract :=
  functional 1 "aa_profile_af_sk_perm" ClassCheck Outcome (class_check false)
    (class_check_varies false).

Definition contract_aa_profile_ns_perm : Contract :=
  functional 1 "aa_profile_ns_perm" ClassCheck Outcome (class_check true)
    (class_check_varies true).

Definition contract_profile_uring : Contract :=
  functional 1 "profile_uring" ClassCheck Outcome (class_check false)
    (class_check_varies false).

Definition contract_profile_signal_perm : Contract :=
  functional 7 "profile_signal_perm" ClassCheck Outcome (class_check true)
    (class_check_varies true).

Definition contract_profile_umount : Contract :=
  relates 1 "profile_umount" ClassCheck Outcome any_input named_check_post
    named_check_binds.

Definition contract_match_mnt : Contract :=
  relates 1 "match_mnt" ClassCheck Outcome any_input named_check_post
    named_check_binds.

Definition contract_match_mnt_path_str : Contract :=
  relates 1 "match_mnt_path_str" ClassCheck Outcome any_input named_check_post
    named_check_binds.

(* The address handed on is not used: the check is that of the family. *)
Definition contract_profile_remote_perm : Contract :=
  functional 1 "profile_remote_perm" ClassCheck Outcome (class_check false)
    (class_check_varies false).

(* The checks of a socket, which look at two classes. un_unix: the permissions of
   the state that the unix rules lead to, None when the unix class is not
   mediated; it is None too for the function of the same name for inet sockets,
   which does not look at that class. un_fs: the socket is bound to a file, or the
   address is one of a file system; for a mediated unix class the file
   permissions then decide, un_path being the outcome of that check. un_net: the check
   of the older network class, made when the unix class is not mediated, whatever the
   socket is bound to. *)
Record UnixCheck : Type := {
  un_unix : option PermIn;
  un_fs : bool;
  un_path : Outcome;
  un_net : ClassCheck }.

(* The outcome for a socket bound to a file, for a mediated unix class. *)
Definition unix_check_with (path : Outcome) (x : UnixCheck) : Outcome :=
  match un_unix x with
  | Some i => if un_fs x then path else do_perms i
  | None => class_check false (un_net x)
  end.

Definition unix_check (x : UnixCheck) : Outcome := unix_check_with (un_path x) x.

Definition unix_read (ps : AaPerms) : UnixCheck :=
  {| un_unix := Some (ask_read PmEnforce AmNormal ps);
     un_fs := false;
     un_path := (0%Z, None);
     un_net := mediated_read PmEnforce null_perms |}.

Lemma unix_check_varies : exists x y, unix_check x <> unix_check y.
Proof.
  apply (varies_on unix_check (unix_read all_perms) (unix_read null_perms)
    (fun r => Z.eqb 0 (fst r))); reflexivity.
Qed.

Definition contract_profile_accept_perm : Contract :=
  functional 1 "profile_accept_perm" UnixCheck Outcome unix_check unix_check_varies.

Definition contract_profile_listen_perm : Contract :=
  functional 1 "profile_listen_perm" UnixCheck Outcome unix_check unix_check_varies.

Definition contract_profile_opt_perm : Contract :=
  functional 1 "profile_opt_perm" UnixCheck Outcome unix_check unix_check_varies.

Definition contract_profile_sk_perm : Contract :=
  functional 1 "profile_sk_perm" UnixCheck Outcome unix_check unix_check_varies.

(* A bind to a file-system address is let through here, when the unix class is
   mediated. *)
Definition contract_profile_bind_perm : Contract :=
  functional 1 "profile_bind_perm" UnixCheck Outcome (unix_check_with (0%Z, None))
    (varies_on _ (unix_read all_perms) (unix_read null_perms)
       (fun r => Z.eqb 0 (fst r)) eq_refl eq_refl).

(* A socket that is made is bound to nothing yet: un_fs and un_path are not read. The
   unix rules decide when they mediate the class, and the older network class when they
   do not; the function of the same name for inet sockets asks that class only. *)
Definition unix_create (x : UnixCheck) : Outcome :=
  match un_unix x with
  | Some i => do_perms i
  | None => class_check false (un_net x)
  end.

Definition contract_profile_create_perm : Contract :=
  functional 1 "profile_create_perm" UnixCheck Outcome unix_create
    (varies_on _ (unix_read all_perms) (unix_read null_perms)
       (fun r => Z.eqb 0 (fst r)) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Capabilities.                                                       *)

(* The audit of a capability by the older sets. ca_recent: the cache of the
   processor holds this subject, and the time of this capability has not
   passed. *)
Record CapAudit : Type := {
  ca_mode : PMode;
  ca_audit : AudMode;
  ca_error : Z;
  ca_in_audit : bool;
  ca_in_kill : bool;
  ca_in_quiet : bool;
  ca_recent : bool }.

Definition audit_caps_result (x : CapAudit) : Outcome :=
  if Z.eqb (ca_error x) 0 &&
     negb (aud_is (ca_audit x) AmAll || ca_in_audit x) then (0%Z, None)
  else if negb (Z.eqb (ca_error x) 0) &&
     negb (mode_is (ca_mode x) PmKill || ca_in_kill x) && ca_in_quiet x &&
     negb (aud_is (ca_audit x) AmNoquiet || aud_is (ca_audit x) AmAll)
  then (ca_error x, None)
  else if ca_recent x
  then (if mode_is (ca_mode x) PmComplain then complain_result (ca_error x)
        else ca_error x, None)
  else fst (audit_result
         {| ai_type := if Z.eqb (ca_error x) 0 then AuAudit
                       else if mode_is (ca_mode x) PmKill || ca_in_kill x
                       then AuKill else AuAuto;
            ai_mode := ca_mode x;
            ai_audit := ca_audit x;
            ai_error := ca_error x |}).

Definition cap_audit (m : PMode) (a : AudMode) (err : Z) (recent : bool)
    : CapAudit :=
  {| ca_mode := m;
     ca_audit := a;
     ca_error := err;
     ca_in_audit := false;
     ca_in_kill := false;
     ca_in_quiet := false;
     ca_recent := recent |}.

Definition contract_audit_caps : Contract :=
  functional 1 "audit_caps" CapAudit Outcome audit_caps_result
    (varies_on _ (cap_audit PmEnforce AmNormal e_perm false)
       (cap_audit PmEnforce AmNormal e_perm true) (fun r => is_some (snd r))
       eq_refl eq_refl).

(* The check of one capability. cp_class: whether the state machine mediates the
   class, and the permissions of the state that the number of the capability leads
   to. cp_allowed and cp_denied: the older capability sets of the rules, used when
   it does not; the four last fields are what the audit above reads of the rules
   and of its cache then. cp_noaudit: the option that asks for no audit. *)
Record CapIn : Type := {
  cp_class : ClassCheck;
  cp_noaudit : bool;
  cp_allowed : bool;
  cp_denied : bool;
  cp_in_audit : bool;
  cp_in_kill : bool;
  cp_in_quiet : bool;
  cp_recent : bool }.

Definition old_cap_error (x : CapIn) : Z :=
  if cp_allowed x && negb (cp_denied x) then 0%Z else e_perm.

(* For a mediated class: with the option, the audit data is dropped unless what is
   asked is a complain bit of the permissions, the modes being applied to them. *)
Definition capable_class (x : CapIn) : Outcome :=
  let i := cc_perm (cp_class x) in
  let ps := apply_modes (pi_mode i) (pi_audit i) (pi_perms i) in
  check_perms {| ci_perms := ps;
                 ci_request := pi_request i;
                 ci_event := negb (cp_noaudit x) ||
                             existsb (pb_complain ps) (pi_request i) |}.

(* By the older sets: with the option, the error comes back without an audit, but
   in complain mode. *)
Definition capable_old (x : CapIn) : Outcome :=
  let i := cc_perm (cp_class x) in
  if cp_noaudit x && negb (mode_is (pi_mode i) PmComplain)
  then (old_cap_error x, None)
  else audit_caps_result {| ca_mode := pi_mode i;
                            ca_audit := pi_audit i;
                            ca_error := old_cap_error x;
                            ca_in_audit := cp_in_audit x;
                            ca_in_kill := cp_in_kill x;
                            ca_in_quiet := cp_in_quiet x;
                            ca_recent := cp_recent x |}.

Definition capable_result (x : CapIn) : Outcome :=
  if cc_mediated (cp_class x) then capable_class x else capable_old x.

Definition cap_check (c : ClassCheck) (noaudit allowed : bool) : CapIn :=
  {| cp_class := c;
     cp_noaudit := noaudit;
     cp_allowed := allowed;
     cp_denied := false;
     cp_in_audit := false;
     cp_in_kill := false;
     cp_in_quiet := false;
     cp_recent := false |}.

Definition old_caps (m : PMode) (allowed : bool) : CapIn :=
  cap_check {| cc_mediated := false; cc_perm := ask_read m AmNormal null_perms |}
    false allowed.

Definition contract_profile_capable : Contract :=
  functional 1 "profile_capable" CapIn Outcome capable_result
    (varies_on _ (old_caps PmEnforce true) (old_caps PmEnforce false)
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

(* The capabilities a profile leaves, for a mediated class: the bits of the
   chunk k are put at 5 times k. *)
Record CapGet : Type := {
  cg_mediated : bool;
  cg_mode : PMode;
  cg_chunks : list (N * N);
  cg_old : N }.

Fixpoint cap_chunks (k : nat) (l : list (N * N)) : N :=
  match l with
  | [] => 0%N
  | (allow, complain) :: r =>
      N.lor (N.shiftl (N.lor allow complain) (N.of_nat (5 * k)))
        (cap_chunks (S k) r)
  end.

Definition full_caps : N := (2 ^ 41 - 1)%N.

Definition capget (x : CapGet) : N :=
  if cg_mediated x then cap_chunks 0 (cg_chunks x)
  else if mode_is (cg_mode x) PmComplain then full_caps else cg_old x.

(* A profile whose rules do not mediate the class. *)
Definition old_capget (m : PMode) (allowed : N) : CapGet :=
  {| cg_mediated := false; cg_mode := m; cg_chunks := []; cg_old := allowed |}.

Definition contract_aa_profile_capget : Contract :=
  functional 1 "aa_profile_capget" CapGet N capget
    (varies_on _ (old_capget PmEnforce 0) (old_capget PmEnforce 1) (N.eqb 0)
       eq_refl eq_refl).

Definition contract_aa_free_cap_rules : Contract := opaque 1 "aa_free_cap_rules".

(* ------------------------------------------------------------------ *)
(* The owner and the link.                                             *)

(* cd_table: the permission table, None when the policy has none. *)
Record CondLookup : Type := {
  cd_subject : nat;
  cd_owner : nat;
  cd_index : nat;
  cd_owner_flag : bool;
  cd_table : option (nat -> PermEntry) }.

Definition cond_entry (x : CondLookup) : PermEntry :=
  match cd_table x with
  | None => empty_entry
  | Some t =>
      if cd_owner_flag x
      then if Nat.eqb (cd_subject x) (cd_owner x) then t (cd_index x)
           else t (S (cd_index x))
      else t (cd_index x)
  end.

Definition allow_entry (l : list Perm) : PermEntry :=
  {| pe_allow := l;
     pe_deny := [];
     pe_audit := [];
     pe_quiet := [];
     pe_cond := [];
     pe_exec := None |}.

Definition owner_reads (uid : nat) : CondLookup :=
  {| cd_subject := uid;
     cd_owner := 0;
     cd_index := 0;
     cd_owner_flag := true;
     cd_table := Some (fun i => if Nat.eqb i 0 then allow_entry [PermR]
                                else empty_entry) |}.

Definition contract_aa_lookup_condperms : Contract :=
  functional 1 "aa_lookup_condperms" CondLookup PermEntry cond_entry
    (varies_on _ (owner_reads 0) (owner_reads 1)
       (fun e => negb (is_nil (pe_allow e))) eq_refl eq_refl).

Definition contract_aa_lookup_perms : Contract :=
  functional 2 "aa_lookup_perms" (option (nat -> PermEntry) * nat) PermEntry
    (fun x => match fst x with
              | Some t => t (snd x)
              | None => empty_entry
              end)
    (varies_on _ (Some (fun _ => allow_entry [PermR]), 0) (None, 0)
       (fun e => negb (is_nil (pe_allow e))) eq_refl eq_refl).

(* The state of the match is that of the string; the lookup is the one above. *)
Definition contract_aa_str_perms : Contract :=
  functional 1 "aa_str_perms" ((nat -> string -> nat) * nat * string * (nat -> CondLookup))
    (nat * PermEntry)
    (fun x => let s := fst (fst (fst x)) (snd (fst (fst x))) (snd (fst x)) in
              (s, cond_entry (snd x s)))
    (varies_on _ (fun _ _ => 1, 1, "a", fun _ => owner_reads 0)
       (fun _ _ => 0, 1, "a", fun _ => owner_reads 0)
       (fun r => Nat.eqb (fst r) 1) eq_refl eq_refl).

(* A check of a profile that ends in the audit of files, with the audit mode of the
   profile. The second part of the result: a record is written. When every access is
   audited there is one, as the audit of files says, and there is none where the check
   ends before the audit. Of the other modes nothing is said here. *)
Definition with_log {A B : Type} (audited : A -> bool) (post : A -> B -> Prop)
    (x : A * AudMode) (r : B * bool) : Prop :=
  post (fst x) (fst r) /\
  (if audited (fst x) then snd x = AmAll -> snd r = true else snd r = false).

Lemma with_log_binds {A B : Type} (audited : A -> bool) (post : A -> B -> Prop) :
  RelatesBinds any_input post -> RelatesBinds any_input (with_log audited post).
Proof.
  intros [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  assert (L : forall c d, post c d -> with_log audited post (c, AmNormal) (d, false)).
  { intros c d H. split; [exact H|]. simpl.
    destruct (audited c); [discriminate|reflexivity]. }
  exists (a, AmNormal), (b, false), (a', AmNormal), (b', false).
  split; [exact I|]. split; [exact (L _ _ H1)|]. split; [exact I|].
  split; [exact (L _ _ H2)|]. intros [H _]. exact (H3 H).
Qed.

(* Two exec indexes, each with its unsafe flag kept apart: the first is a
   subset of the second. *)
Definition index_subset (x : (nat * bool) * (nat * bool)) : bool :=
  Nat.eqb (fst (fst x)) (fst (snd x)) && (negb (snd (fst x)) || snd (snd x)).

(* pl_rules: the permissions of the state reached by the names matched one
   after the other. pl_index: the exec index of these permissions, with its
   unsafe flag. *)
Record PathLink : Type := {
  pl_mode : PMode;
  pl_rules : list string -> AaPerms;
  pl_index : list string -> nat * bool;
  pl_link : string;
  pl_target : string }.

Definition link_granted (x : PathLink) : bool :=
  pb_allow (pl_rules x [pl_link x]) PermL &&
  pb_allow (pl_rules x [pl_link x; pl_target x]) PermL.

(* When the pair carries the link-subset bit, a link that allows exec beside a
   target that allows it needs an exec index within that of the target. Of the
   other permissions the entry says both that they are cut down to those of the
   target and that a link that exceeds them is denied, so nothing is said of
   them here. *)
Definition link_within (x : PathLink) : bool :=
  negb (pb_allow (pl_rules x [pl_link x; pl_target x]) PermLinkSubset &&
        pb_allow (pl_rules x [pl_link x]) PermX &&
        pb_allow (pl_rules x [pl_target x]) PermX) ||
  index_subset (pl_index x [pl_link x], pl_index x [pl_target x]).

(* The codes that a name feeds to the machine: its bytes up to the null one. *)
Definition name_codes (s : string) : list nat :=
  expr_codes KindString (list_byte_of_string s).

(* The second part of the result: the names that were matched one after the other from
   the first state, the null transition between them, as far as the check went. None
   when a name could not be resolved; the link name alone when it has no link
   permission; both for a success that the rules give. *)
Definition link_post (x : PathLink) (r : Z * list (list nat)) : Prop :=
  let one := [name_codes (pl_link x)] in
  let both := [name_codes (pl_link x); name_codes (pl_target x)] in
  (fst r <= 0)%Z /\ (snd r = [] \/ snd r = one \/ snd r = both) /\
  (fst r = 0%Z -> pl_mode x = PmComplain \/
     (link_granted x = true /\ link_within x = true /\ snd r = both)).

Definition link_rules (allow : PSet) : PathLink :=
  {| pl_mode := PmEnforce;
     pl_rules := fun _ => perms_of allow no_perm no_perm no_perm;
     pl_index := fun _ => (0, false);
     pl_link := "/a";
     pl_target := "/b" |}.

Lemma link_binds : RelatesBinds any_input link_post.
Proof.
  exists (link_rules every_perm), (0%Z, [name_codes "/a"; name_codes "/b"]),
    (link_rules no_perm), (e_acces, [name_codes "/a"]).
  split; [exact I|].
  split; [split; [simpl; lia|split; [auto|right; repeat split]]|]. split; [exact I|].
  split; [split; [unfold e_acces; simpl; lia|split; [auto|discriminate]]|].
  intros [_ [_ H]]. destruct (H eq_refl) as [K|[K _]]; discriminate.
Qed.

(* Every way through the check ends in the audit, that of a name that could not be
   resolved too. *)
Definition contract_profile_path_link : Contract :=
  relates 1 "profile_path_link" (PathLink * AudMode) (Z * list (list nat) * bool) any_input
    (with_log (fun _ => true) link_post) (with_log_binds _ _ link_binds).

(* P18: no name that was matched holds the null code that separates it from the next
   one. *)
Definition names_separated (parts : list (list nat)) : Prop :=
  Forall (fun part => ~ In (separator KindString) part) parts.

Lemma name_codes_fresh (s : string) : ~ In (separator KindString) (name_codes s).
Proof. exact (separator_fresh KindString (list_byte_of_string s)). Qed.

Lemma null_part_refused : ~ names_separated [[separator KindString]].
Proof. intros H. inversion H as [|a l Ha _]. apply Ha. left. reflexivity. Qed.

Theorem path_link_implies_p18 :
  Implies contract_profile_path_link
    (fun (x : PathLink * AudMode) (r : Z * list (list nat) * bool) =>
       names_separated (snd (fst r))).
Proof.
  split.
  - intros x r _ [[_ [[H|[H|H]] _]] _]; rewrite H; repeat constructor;
      apply name_codes_fresh.
  - exists (link_rules no_perm, AmNormal), (e_acces, [[separator KindString]], true).
    split; [exact I|exact null_part_refused].
Qed.

(* ------------------------------------------------------------------ *)
(* The merge of permission sets, and the check of one.                 *)

Definition accum (raw : bool) (x : AaPerms * AaPerms) : AaPerms :=
  let a := fst x in
  let b := snd x in
  let deny := por (pb_deny a) (pb_deny b) in
  let allow := pand (pb_allow a) (pminus (pb_allow b) deny) in
  let keep m := if raw then pminus m (fun p => pb_deny b p && negb (pb_allow b p))
                else m in
  let xpick f := if Nat.eqb (f a) 0 then f b else f a in
  {| pb_allow := allow;
     pb_deny := deny;
     pb_subtree := if raw then por (pb_subtree a) (pb_subtree b)
                   else pand (pb_subtree a) (pb_subtree b);
     pb_cond := por (pb_cond a) (keep (pb_cond b));
     pb_kill := por (pb_kill a) (keep (pb_kill b));
     pb_complain := por (pb_complain a) (keep (pb_complain b));
     pb_prompt := por (pb_prompt a) (keep (pb_prompt b));
     pb_audit := por (pb_audit a) (keep (pb_audit b));
     pb_quiet := pand (pb_quiet a) (pb_quiet b);
     pb_hide := pand (pb_hide a) (pb_hide b);
     pb_xindex := xpick pb_xindex;
     pb_tag := xpick pb_tag;
     pb_label := xpick pb_label |}.

(* The entry gives the masks deny and allow in full, and the three indexes; the
   filter of the other masks is given in words only, so of them the relation
   says that nothing appears that neither set has. *)
Definition accum_post (x : AaPerms * AaPerms) (r : AaPerms) : Prop :=
  let s := accum false x in
  (forall p, pb_deny r p = pb_deny s p) /\
  (forall p, pb_allow r p = pb_allow s p) /\
  (forall p, pb_audit r p = true -> pb_audit (fst x) p || pb_audit (snd x) p = true) /\
  (forall p, pb_kill r p = true -> pb_kill (fst x) p || pb_kill (snd x) p = true) /\
  (forall p, pb_complain r p = true ->
     pb_complain (fst x) p || pb_complain (snd x) p = true) /\
  (forall p, pb_quiet r p = true -> pb_quiet (fst x) p = true) /\
  pb_xindex r = pb_xindex s /\ pb_tag r = pb_tag s /\ pb_label r = pb_label s.

Lemma accum_binds : RelatesBinds any_input accum_post.
Proof.
  exists (all_perms, all_perms), all_perms, (all_perms, null_perms),
    (accum false (all_perms, null_perms)).
  split; [exact I|]. split.
  - repeat split; auto.
  - split; [exact I|]. split.
    + repeat split; simpl; intros p H; auto.
    + intros [_ [H _]]. specialize (H PermR). discriminate.
Qed.

Definition contract_aa_perms_accum : Contract :=
  relates 1 "aa_perms_accum" (AaPerms * AaPerms) AaPerms any_input accum_post
    accum_binds.

(* As above, with the addend's bits filtered by the addend's own masks: the
   entry gives no mask in full but deny. *)
Definition accum_raw_post (x : AaPerms * AaPerms) (r : AaPerms) : Prop :=
  (forall p, pb_deny r p = pb_deny (fst x) p || pb_deny (snd x) p) /\
  (forall p, pb_subtree r p = pb_subtree (fst x) p || pb_subtree (snd x) p) /\
  (forall p, pb_allow r p = true -> pb_allow (fst x) p && pb_allow (snd x) p = true).

Lemma accum_raw_binds : RelatesBinds any_input accum_raw_post.
Proof.
  exists (all_perms, all_perms), all_perms, (all_perms, null_perms), null_perms.
  split; [exact I|]. split; [repeat split; auto|]. split; [exact I|].
  split; [repeat split; simpl; intros p H; discriminate|].
  intros [_ [_ H]]. specialize (H PermR eq_refl). discriminate.
Qed.

Definition contract_aa_perms_accum_raw : Contract :=
  relates 1 "aa_perms_accum_raw" (AaPerms * AaPerms) AaPerms any_input
    accum_raw_post accum_raw_binds.

(* Two exec indexes; the unsafe flag is kept apart from the rest. *)
Definition contract_xindex_is_subset : Contract :=
  functional 1 "xindex_is_subset" ((nat * bool) * (nat * bool)) bool
    index_subset
    (varies_on _ ((1, false), (1, true)) ((1, true), (1, false)) (fun b => b)
       eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Masks of the entries, by number.                                    *)

Definition p_create : Perm := PermClass 1.
Definition p_delete : Perm := PermClass 2.
Definition p_open : Perm := PermClass 3.
Definition p_setattr : Perm := PermClass 4.
Definition p_getattr : Perm := PermClass 5.
Definition p_chmod : Perm := PermClass 6.
Definition p_chown : Perm := PermClass 7.
Definition p_bind : Perm := PermClass 8.
Definition p_listen : Perm := PermClass 9.
Definition p_accept : Perm := PermClass 10.
Definition p_connect : Perm := PermClass 11.
Definition p_getopt : Perm := PermClass 12.
Definition p_setopt : Perm := PermClass 13.
Definition p_shutdown : Perm := PermClass 14.
Definition p_mount : Perm := PermClass 15.
Definition p_umount : Perm := PermClass 16.
Definition p_pivotroot : Perm := PermClass 17.
Definition p_trace : Perm := PermClass 18.
Definition p_be_read : Perm := PermClass 19.
Definition p_be_traced : Perm := PermClass 20.
Definition p_override_cred : Perm := PermClass 21.
Definition p_sqpoll : Perm := PermClass 22.
Definition p_userns_create : Perm := PermClass 23.
Definition p_capability (n : nat) : Perm := PermClass (100 + n).

(* The mask asked of an open file by its mode and flags. *)
Record OpenMode : Type := {
  om_read : bool;
  om_write : bool;
  om_append : bool;
  om_trunc : bool;
  om_create : bool }.

Definition file_perms (m : OpenMode) : list Perm :=
  (if om_read m then [PermR] else []) ++
  (if om_write m && negb (om_append m) || om_trunc m then [PermW] else []) ++
  (if om_write m && om_append m then [PermA] else []) ++
  (if om_create m then [p_create] else []).

Definition read_mode : OpenMode :=
  {| om_read := true;
     om_write := false;
     om_append := false;
     om_trunc := false;
     om_create := false |}.

Definition no_mode : OpenMode :=
  {| om_read := false;
     om_write := false;
     om_append := false;
     om_trunc := false;
     om_create := false |}.

Definition contract_aa_map_file_to_perms : Contract :=
  functional 1 "aa_map_file_to_perms" OpenMode (list Perm) file_perms
    (varies_on _ no_mode read_mode is_nil eq_refl eq_refl).

(* Read is shown for get-attribute, write for the changes of attributes. *)
Definition printable_mask (m : PSet) : PSet :=
  fun p => match p with
           | PermR => m PermR || m p_getattr
           | PermW => m PermW || m p_setattr || m p_chmod || m p_chown
           | PermX | PermL | PermA | PermK | PermM => m p
           | _ => m p && match p with
                         | PermClass 1 | PermClass 2 => true
                         | _ => false
                         end
           end.

(* Which other permissions have a character is not said, so only the letters
   are related. *)
Definition chr_mask_post (m r : PSet) : Prop :=
  r PermR = printable_mask m PermR /\ r PermW = printable_mask m PermW /\
  forall p, r p = true -> p <> PermR -> p <> PermW -> m p = true.

Lemma chr_mask_binds : RelatesBinds any_input chr_mask_post.
Proof.
  exists every_perm, (printable_mask every_perm), no_perm, no_perm.
  split; [exact I|]. split; [repeat split; auto|]. split; [exact I|].
  split; [repeat split; intros p H; discriminate|].
  intros [H _]. discriminate.
Qed.

Definition contract_map_mask_to_chr_mask : Contract :=
  relates 1 "map_mask_to_chr_mask" PSet PSet any_input chr_mask_post
    chr_mask_binds.

(* The characters of the bits that are set, as far as the buffer goes. *)
Fixpoint mask_chars (room : nat) (chars : list string) (mask : nat -> bool)
    (i : nat) : list string :=
  match chars with
  | [] => []
  | c :: r =>
      if mask i
      then match room with
           | S (S n) => c :: mask_chars (S n) r mask (S i)
           | _ => []
           end
      else mask_chars room r mask (S i)
  end.

Definition contract_aa_perm_mask_to_str : Contract :=
  functional 1 "aa_perm_mask_to_str" (nat * list string * (nat -> bool)) (list string)
    (fun x => mask_chars (fst (fst x)) (snd (fst x)) (snd x) 0)
    (varies_on _ (8, ["r"], fun _ => false) (8, ["r"], fun _ => true) is_nil
       eq_refl eq_refl).

Definition mask_names (names : list string) (mask : nat -> bool) : list string :=
  map snd (filter (fun x => mask (fst x)) (combine (seq 0 32) names)).

Definition contract_aa_audit_perm_names : Contract :=
  functional 1 "aa_audit_perm_names" (list string * (nat -> bool)) string
    (fun x => String.concat " " (mask_names (fst x) (snd x)))
    (varies_on _ (["read"], fun _ => true) (["read"], fun _ => false)
       (String.eqb "read") eq_refl eq_refl).

(* A mask with its two tables, each with the bits it is used for. *)
Record MaskText : Type := {
  mt_mask : nat -> bool;
  mt_chars : option (list string);
  mt_chars_mask : nat -> bool;
  mt_names : option (list string);
  mt_names_mask : nat -> bool }.

Definition some_bit (m : nat -> bool) : bool := existsb m (seq 0 32).

Definition quote_mark : string := """".

(* Between quotes: the characters, in a buffer of 33 bytes, then the names of
   the bits that are left, with a space before them when there are both. *)
Definition perm_mask_text (x : MaskText) : string :=
  let shared i := mt_mask x i && mt_chars_mask x i in
  let all_names i := mt_mask x i && mt_names_mask x i in
  let left_names i := all_names i && negb (mt_chars_mask x i) in
  let '(chars, rest) :=
    match mt_chars x with
    | Some t =>
        if some_bit shared
        then (String.concat "" (mask_chars 33 t shared 0) ++
              (if some_bit left_names then " " else ""), left_names)%string
        else ("", all_names)
    | None => ("", all_names)
    end in
  let names :=
    match mt_names x with
    | Some t => if some_bit rest then String.concat " " (mask_names t rest) else ""
    | None => ""
    end in
  (quote_mark ++ chars ++ names ++ quote_mark)%string.

Definition mask_text (bits : nat -> bool) : MaskText :=
  {| mt_mask := bits;
     mt_chars := Some ["r"];
     mt_chars_mask := Nat.eqb 0;
     mt_names := Some ["read"; "send"];
     mt_names_mask := fun _ => true |}.

Definition contract_aa_audit_perm_mask : Contract :=
  functional 1 "aa_audit_perm_mask" MaskText string perm_mask_text
    (varies_on _ (mask_text (fun i => Nat.ltb i 2)) (mask_text (Nat.eqb 0))
       (String.eqb (quote_mark ++ "r send" ++ quote_mark)) eq_refl eq_refl).

Definition contract_map_other : Contract :=
  functional 2 "map_other" N N
    (fun x => N.lor (N.shiftl (N.land x 3) 8)
      (N.lor (N.shiftl (N.land x 28) 18) (N.shiftl (N.land x 96) 19)))
    (varies_on _ 0%N 1%N (N.eqb 0) eq_refl eq_refl).

Definition contract_map_xbits : Contract :=
  functional 2 "map_xbits" N N
    (fun x => N.lor (N.shiftl (N.land x 1) 7) (N.shiftl (N.land x 126) 9))
    (varies_on _ 0%N 1%N (N.eqb 0) eq_refl eq_refl).

(* The old layout: bits 0 to 3 are kept, the others add named permissions. *)
Definition old_mask (x : N) : list Perm :=
  let bit n := N.testbit x n in
  (if bit 0%N then [PermX] else []) ++
  (if bit 1%N then [PermW; p_setattr; p_create; p_delete; p_chmod; p_chown; p_open]
   else []) ++
  (if bit 2%N then [PermR; p_getattr; p_open] else []) ++
  (if bit 3%N then [PermA] else []) ++
  (if bit 4%N then [PermL] else []) ++
  (if bit 5%N then [PermK; PermLinkSubset] else []) ++
  (if bit 6%N then [PermM] else []).

Definition contract_map_old_perms : Contract :=
  functional 2 "map_old_perms" N (list Perm) old_mask
    (varies_on _ 0%N 16%N is_nil eq_refl eq_refl).

Inductive XKind : Type :=
  | XkNone
  | XkUnconfined
  | XkName
  | XkNameChild
  | XkTable (n : N).

Record XIndex : Type := {
  xi_unsafe : bool;
  xi_inherit : bool;
  xi_unconfined : bool;
  xi_kind : XKind }.

Definition old_xindex (x : N) : XIndex :=
  let v := N.land (N.shiftr x 10) 15 in
  {| xi_unsafe := N.testbit x 8;
     xi_inherit := N.testbit x 9;
     xi_unconfined := N.testbit x 7 || N.eqb v 1;
     xi_kind := if N.eqb v 0 then XkNone
                else if N.eqb v 1 then XkUnconfined
                else if N.eqb v 2 then XkName
                else if N.eqb v 3 then XkNameChild
                else XkTable (v - 4) |}.

Definition contract_dfa_map_xindex : Contract :=
  functional 2 "dfa_map_xindex" N XIndex old_xindex
    (varies_on _ 256%N 0%N xi_unsafe eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* The decision of the system on the same input.                       *)

(* The architecture has one mode for a profile; the audit of every access is
   its audit mode. The user mode has no mode there: like enforce it lets
   nothing through that the rules leave open. *)
Definition arch_mode (m : PMode) (a : AudMode) : Mode :=
  match m with
  | PmKill => MKill
  | PmComplain => MComplain
  | PmUnconfined => MUnconfined
  | PmEnforce | PmUser => if aud_is a AmAll then MAudit else MEnforce
  end.

Definition as_entry (x : PermIn) : PermEntry :=
  {| pe_allow := filter (pb_allow (pi_perms x)) (pi_request x);
     pe_deny := filter (pb_deny (pi_perms x)) (pi_request x);
     pe_audit := filter (pb_audit (pi_perms x)) (pi_request x);
     pe_quiet := filter (pb_quiet (pi_perms x)) (pi_request x);
     pe_cond := [];
     pe_exec := None |}.

Definition as_profile (mediated : bool) (x : PermIn) : Profile :=
  {| pf_id := default_of ns_root;
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := arch_mode (pi_mode x) (pi_audit x);
     pf_mediates := fun _ => mediated;
     pf_rules := fun _ => Some {| fr_owner := as_entry x; fr_other := as_entry x |} |}.

Definition as_request (x : PermIn) : Request :=
  {| rq_class := ClFile;
     rq_name := "object";
     rq_target := Some "target";
     rq_perms := pi_request x;
     rq_fsuid := 0;
     rq_object := {| ob_uid := 0; ob_explicit := None |};
     rq_forced := false |}.

(* The decision of the permission check system for one requested permission. *)
Definition decided (mediated : bool) (x : PermIn) (p : Perm) : Decision :=
  perm_decide (as_profile mediated x) (as_request x) KPath p.

Definition open_access (x : PermIn) (p : Perm) : Prop :=
  In p (pi_request x) /\
  unspecified (as_profile true x) (as_request x) KPath p.

(* P1: no success when a requested permission that the rules leave open is
   refused by the mode. *)
Definition p1_holds (x : PermIn) (r : Outcome) : Prop :=
  forall p, open_access x p ->
    denying (pf_mode (as_profile true x)) = true ->
    dc_verdict (decided true x p) = VDenied -> fst r <> 0%Z.

(* P2: what the system logs of a refused permission is logged. *)
Definition p2_holds (x : PermIn) (r : Outcome) : Prop :=
  forall p, open_access x p ->
    denying (pf_mode (as_profile true x)) = true ->
    dc_logged (decided true x p) = true -> is_some (snd r) = true.

(* P3: a request that only complain mode lets through succeeds, and is
   logged. *)
Definition p3_holds (x : PermIn) (r : Outcome) : Prop :=
  pf_mode (as_profile true x) = MComplain ->
  (forall p, In p (pi_request x) -> dc_verdict (decided true x p) = VAllowed) ->
  forall p, open_access x p -> dc_logged (decided true x p) = true ->
    fst r = 0%Z /\ is_some (snd r) = true.

(* P4: with every access audited, a request is logged. *)
Definition p4_holds (x : PermIn) (r : Outcome) : Prop :=
  forall p, In p (pi_request x) -> pf_mode (as_profile true x) = MAudit ->
    dc_logged (decided true x p) = true -> is_some (snd r) = true.

Lemma entry_open (x : PermIn) (p : Perm) :
  In p (pi_request x) ->
  unspecified (as_profile true x) (as_request x) KPath p ->
  pb_allow (pi_perms x) p = false.
Proof.
  intros Hin [Ha _]. destruct (pb_allow (pi_perms x) p) eqn:E; [|reflexivity].
  assert (M : mem_perm p (filter (pb_allow (pi_perms x)) (pi_request x)) = true)
    by (apply mem_perm_in; apply filter_In; auto).
  unfold rules_allow, matched_entries in Ha.
  destruct p; simpl in Ha; unfold entry_at in Ha; simpl in Ha;
    rewrite M in Ha; simpl in Ha; discriminate.
Qed.

Lemma filter_not_nil {A : Type} (f : A -> bool) (l : list A) (p : A) :
  In p l -> f p = true -> is_nil (filter f l) = false.
Proof.
  intros H1 H2. assert (H : In p (filter f l)) by (apply filter_In; auto).
  destruct (filter f l); [destruct H|reflexivity].
Qed.

(* A mask bit of the policy itself lets an unspecified access through in
   enforce mode. *)
Theorem do_perms_differs_p1 : Differs contract_aa_do_perms p1_holds.
Proof.
  exists (ask_read PmEnforce AmNormal (perms_of no_perm no_perm every_perm no_perm)),
    (0%Z, Some AuAllowed).
  split; [exact I|]. split; [reflexivity|]. intros H.
  refine (H PermR _ eq_refl eq_refl eq_refl).
  split; [left; reflexivity|split; reflexivity].
Qed.

(* A quiet audit mode silences a denial that the entry does not silence. *)
Theorem do_perms_differs_p2 : Differs contract_aa_do_perms p2_holds.
Proof.
  exists (ask_read PmEnforce AmQuiet null_perms), (e_acces, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true).
  { refine (H PermR _ eq_refl eq_refl).
    split; [left; reflexivity|split; reflexivity]. }
  discriminate.
Qed.

(* A quieted access is refused in complain mode, and not logged. *)
Theorem do_perms_differs_p3 : Differs contract_aa_do_perms p3_holds.
Proof.
  exists (ask_read PmComplain AmNormal
            (perms_of no_perm no_perm no_perm every_perm)), (e_acces, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H eq_refl) with (p := PermR) as [E _].
  - intros p [<-|[]]. reflexivity.
  - split; [left; reflexivity|split; reflexivity].
  - reflexivity.
  - discriminate.
Qed.

Lemma arch_audit (m : PMode) (a : AudMode) : arch_mode m a = MAudit -> a = AmAll.
Proof. destruct m, a; simpl; intros H; congruence. Qed.

(* The same for a check of which only whether a record is written is told. *)
Definition p4_recorded (x : PermIn) (logged : bool) : Prop :=
  p4_holds x (0%Z, if logged then Some AuAudit else None).

Lemma recorded_p4 (x : PermIn) (logged : bool) :
  (pi_audit x = AmAll -> logged = true) -> p4_recorded x logged.
Proof. intros H p _ Hm _. rewrite (H (arch_audit _ _ Hm)). reflexivity. Qed.

Lemma unrecorded_p4 (x : PermIn) (p : Perm) :
  In p (pi_request x) -> pf_mode (as_profile true x) = MAudit ->
  dc_logged (decided true x p) = true -> ~ p4_recorded x false.
Proof. intros H1 H2 H3 H. discriminate (H p H1 H2 H3). Qed.

Lemma do_perms_logs_all (x : PermIn) (p : Perm) :
  In p (pi_request x) -> pi_audit x = AmAll -> is_some (snd (do_perms x)) = true.
Proof.
  intros Hp Ha. unfold do_perms, check_perms. simpl. rewrite Ha.
  set (den := filter (fun q => negb (pb_allow (pi_perms x) q) ||
                               pb_deny (pi_perms x) q) (pi_request x)).
  destruct (is_nil den) eqn:E.
  - simpl. rewrite (filter_not_nil every_perm (pi_request x) p Hp eq_refl).
    reflexivity.
  - assert (F : filter (fun q => negb (no_perm q)) den = den).
    { clear. induction den as [|q l IH]; [reflexivity|]. simpl. f_equal.
      exact IH. }
    rewrite F, E. simpl. reflexivity.
Qed.

Theorem do_perms_implies_p4 : Implies contract_aa_do_perms p4_holds.
Proof.
  split.
  - intros x y _ Hy p Hp Hm _. simpl in Hy. subst y.
    apply (do_perms_logs_all x p Hp). exact (arch_audit _ _ Hm).
  - exists (ask_read PmEnforce AmAll all_perms), (0%Z, None).
    split; [exact I|]. intros H.
    assert (E : is_some (@None AuditType) = true)
      by exact (H PermR (or_introl eq_refl) eq_refl eq_refl).
    discriminate.
Qed.

(* The permissions are those that the modes were applied to. A complain bit in
   them lets an unspecified access through, and the mode of the profile, which
   is part of the input of the entry, is not looked at. *)
Definition p1_check (x : CheckIn) (r : Outcome) : Prop :=
  p1_holds {| pi_mode := PmEnforce;
              pi_audit := AmNormal;
              pi_perms := ci_perms x;
              pi_request := ci_request x |} r.

Theorem check_perms_differs_p1 : Differs contract_aa_check_perms p1_check.
Proof.
  exists {| ci_perms := perms_of no_perm no_perm every_perm no_perm;
            ci_request := [PermR]; ci_event := true |}, (0%Z, Some AuAllowed).
  split; [exact I|]. split; [reflexivity|]. intros H.
  refine (H PermR _ eq_refl eq_refl eq_refl).
  split; [left; reflexivity|split; reflexivity].
Qed.

(* The same decision without an event: it is refused and not logged. *)
Definition p2_check (x : CheckIn) (r : Outcome) : Prop :=
  p2_holds {| pi_mode := PmEnforce;
              pi_audit := AmNormal;
              pi_perms := ci_perms x;
              pi_request := ci_request x |} r.

Theorem check_perms_differs_p2 : Differs contract_aa_check_perms p2_check.
Proof.
  exists {| ci_perms := null_perms; ci_request := [PermR]; ci_event := false |},
    (e_acces, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true).
  { refine (H PermR _ eq_refl eq_refl).
    split; [left; reflexivity|split; reflexivity]. }
  discriminate.
Qed.

(* The permissions are those of a profile in complain mode: every bit that is left
   open is a complain bit. *)
Definition complain_bits (ps : AaPerms) : Prop :=
  forall p, left_open ps p = true -> pb_complain ps p = true.

(* P3: with an event to log, what only complain mode lets through succeeds, and is
   logged. A quieted access is refused, and not logged. *)
Definition p3_check (x : CheckIn) (r : Outcome) : Prop :=
  complain_bits (ci_perms x) -> ci_event x = true ->
  p3_holds {| pi_mode := PmComplain;
              pi_audit := AmNormal;
              pi_perms := ci_perms x;
              pi_request := ci_request x |} r.

Theorem check_perms_differs_p3 : Differs contract_aa_check_perms p3_check.
Proof.
  exists {| ci_perms := perms_of no_perm no_perm every_perm every_perm;
            ci_request := [PermR]; ci_event := true |}, (e_acces, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H (fun p _ => eq_refl) eq_refl eq_refl) with (p := PermR) as [E _].
  - intros p [<-|[]]. reflexivity.
  - split; [left; reflexivity|split; reflexivity].
  - reflexivity.
  - discriminate.
Qed.

(* The permissions are those of a profile whose accesses are all audited: every
   audit bit is set, and no quiet one. *)
Definition audit_bits (ps : AaPerms) : Prop :=
  forall p, pb_audit ps p = true /\ pb_quiet ps p = false.

(* P4: each access of such a profile is logged. Without an event none is. *)
Definition p4_check (x : CheckIn) (r : Outcome) : Prop :=
  audit_bits (ci_perms x) ->
  p4_holds {| pi_mode := PmEnforce;
              pi_audit := AmAll;
              pi_perms := ci_perms x;
              pi_request := ci_request x |} r.

Theorem check_perms_differs_p4 : Differs contract_aa_check_perms p4_check.
Proof.
  exists {| ci_perms := apply_modes PmEnforce AmAll all_perms; ci_request := [PermR];
            ci_event := false |}, (0%Z, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true).
  { refine (H _ PermR (or_introl eq_refl) eq_refl eq_refl).
    intros p. split; reflexivity. }
  discriminate.
Qed.

(* P7 for one profile: an unconfined one refuses nothing. The check of the rings
   asks the rules of an unconfined profile too. *)
Definition p7_class (x : ClassCheck) (r : Outcome) : Prop :=
  label_unconfined [as_profile (cc_mediated x) (cc_perm x)] = true -> fst r = 0%Z.

Theorem uring_differs_p7 : Differs contract_profile_uring p7_class.
Proof.
  exists (mediated_read PmUnconfined null_perms), (e_acces, Some AuDenied).
  split; [exact I|]. split; [reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

(* So do the checks of the older network class, which have no way out for an unconfined
   profile either. *)
Theorem af_perm_differs_p7 : Differs contract_aa_profile_af_perm p7_class.
Proof. exact uring_differs_p7. Qed.

Theorem af_sk_perm_differs_p7 : Differs contract_aa_profile_af_sk_perm p7_class.
Proof. exact uring_differs_p7. Qed.

Theorem remote_perm_differs_p7 : Differs contract_profile_remote_perm p7_class.
Proof. exact uring_differs_p7. Qed.

(* And those of a mount, for which the names are resolved first. *)
Theorem match_mnt_differs_p7 : Differs contract_match_mnt p7_class.
Proof.
  exists (mediated_read PmUnconfined null_perms), (e_acces, Some AuDenied).
  split; [exact I|]. split; [left; reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

Theorem mnt_path_differs_p7 : Differs contract_match_mnt_path_str p7_class.
Proof. exact match_mnt_differs_p7. Qed.

Theorem umount_differs_p7 : Differs contract_profile_umount p7_class.
Proof. exact match_mnt_differs_p7. Qed.

(* The modes are applied to the permissions of an unconfined profile as to those of any
   other one, and nothing of it is let through for its mode. *)
Theorem do_perms_differs_p7 :
  Differs contract_aa_do_perms
    (fun (x : PermIn) (r : Outcome) =>
       label_unconfined [as_profile true x] = true -> fst r = 0%Z).
Proof.
  exists (ask_read PmUnconfined AmNormal null_perms), (e_acces, Some AuDenied).
  split; [exact I|]. split; [reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

(* One capability, for the set of the capabilities that a profile leaves. *)
Definition capget_ask (x : CapGet) (n : nat) : PermIn :=
  {| pi_mode := cg_mode x;
     pi_audit := AmNormal;
     pi_perms := null_perms;
     pi_request := [p_capability n] |}.

(* The capability is in the set. *)
Definition cap_left (r : N) (n : nat) : Prop := N.testbit r (N.of_nat n) = true.

(* P7: an unconfined profile takes no capability away. The entry has no way out for it,
   and gives what its rules allow. *)
Theorem capget_differs_p7 :
  Differs contract_aa_profile_capget
    (fun (x : CapGet) (r : N) =>
       label_unconfined [as_profile (cg_mediated x) (capget_ask x 0)] = true ->
       forall n, n < 41 -> cap_left r n).
Proof.
  exists (old_capget PmUnconfined 0), 0%N. split; [exact I|]. split; [reflexivity|].
  intros H. specialize (H eq_refl 0 ltac:(lia)). discriminate.
Qed.

(* P12: a class that is not mediated is ignored, so that no capability is taken away.
   The older set of the rules decides in its place. *)
Theorem capget_differs_p12 :
  Differs contract_aa_profile_capget
    (fun (x : CapGet) (r : N) =>
       forall n, n < 41 ->
         dc_verdict (decided (cg_mediated x) (capget_ask x n) (p_capability n))
           = VIgnored -> cap_left r n).
Proof.
  exists (old_capget PmEnforce 0), 0%N. split; [exact I|]. split; [reflexivity|].
  intros H. specialize (H 0 ltac:(lia) eq_refl). discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* The rows of the file check.                                         *)

Lemma path_error_open (x : PermIn) (p : Perm) :
  open_access x p -> path_error x = e_acces.
Proof.
  intros [Hin Hu]. pose proof (entry_open x p Hin Hu) as Ha.
  unfold path_error. destruct (forallb (pb_allow (pi_perms x)) (pi_request x)) eqn:E;
    [|reflexivity].
  rewrite forallb_forall in E. rewrite (E p Hin) in Ha. discriminate.
Qed.

Lemma audit_keeps_error (x : AuditIn) :
  ai_mode x <> PmComplain -> ai_error x <> 0%Z -> ai_type x <> AuAllowed ->
  fst (fst (audit_result x)) = ai_error x.
Proof.
  intros Hm He Ht. unfold audit_result, auto_type.
  assert (E : Z.eqb (ai_error x) 0 = false) by (apply Z.eqb_neq; exact He).
  destruct (ai_type x), (ai_mode x), (ai_audit x); simpl; rewrite ?E; simpl;
    try reflexivity; congruence.
Qed.

(* Without the socket condition, the second part of the input, an unspecified access
   gives an error in every mode that denies. *)
Lemma path_perm_refuses (x : PermIn) (r : Outcome) :
  path_perm_post (x, false) r -> p1_holds x r.
Proof.
  intros Hr p Hp Hd _. simpl in Hd. unfold path_perm_post in Hr. simpl in Hr.
  pose proof (path_error_open x p Hp) as He.
  destruct (pi_mode x) eqn:Em; simpl in Hr; simpl in Hd; try discriminate Hd;
    unfold file_audit_post, file_audit_result in Hr; simpl in Hr; rewrite He in Hr;
    (destruct Hr as [Hr|[_ Hr]]; [|rewrite Hr; discriminate]);
    simpl in Hr; rewrite Hr;
    match goal with
    | |- context [if is_nil ?l then _ else _] => destruct (is_nil l)
    end; try discriminate; rewrite audit_keeps_error; simpl; rewrite ?Em;
    try discriminate; destruct (existsb (pb_kill (pi_perms x)) _); discriminate.
Qed.

Definition p1_path (x : PermIn * bool) (r : Outcome) : Prop := p1_holds (fst x) r.

(* Under the condition a profile that does not mediate the unix sockets lets the access
   through, whatever its file rules leave unspecified, in enforce mode too. *)
Theorem path_perm_differs_p1 : Differs contract___aa_path_perm p1_path.
Proof.
  exists (ask_read PmEnforce AmNormal null_perms, true), (0%Z, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  refine (H PermR _ eq_refl eq_refl eq_refl).
  split; [left; reflexivity|split; reflexivity].
Qed.

Definition p2_path (x : PermIn * bool) (r : Outcome) : Prop := p2_holds (fst x) r.

Theorem path_perm_differs_p2 : Differs contract___aa_path_perm p2_path.
Proof.
  exists (ask_read PmEnforce AmQuiet null_perms, false), (e_acces, None).
  split; [exact I|]. split; [left; reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true).
  { refine (H PermR _ eq_refl eq_refl).
    split; [left; reflexivity|split; reflexivity]. }
  discriminate.
Qed.

Definition p2_file (x : FileAudit) (r : Outcome) : Prop :=
  fa_error x <> 0%Z -> p2_holds (fa_perm x) r.

Theorem audit_file_differs_p2 : Differs contract_aa_audit_file p2_file.
Proof.
  exists (denied_read PmEnforce AmQuiet null_perms), (e_acces, None).
  split; [intros _; discriminate|]. split; [left; reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true).
  { refine (H _ PermR _ eq_refl eq_refl); [discriminate|].
    split; [left; reflexivity|split; reflexivity]. }
  discriminate.
Qed.

Definition p3_file (x : FileAudit) (r : Outcome) : Prop := p3_holds (fa_perm x) r.

Theorem audit_file_differs_p3 : Differs contract_aa_audit_file p3_file.
Proof.
  exists (denied_read PmComplain AmNormal
            (perms_of no_perm no_perm no_perm every_perm)), (e_acces, None).
  split; [intros _; discriminate|]. split; [left; reflexivity|]. intros H.
  destruct (H eq_refl) with (p := PermR) as [E _].
  - intros p [<-|[]]. reflexivity.
  - split; [left; reflexivity|split; reflexivity].
  - reflexivity.
  - discriminate.
Qed.

(* P4 for the audit of a file access. *)
Definition p4_file (x : FileAudit) (r : Outcome) : Prop := p4_holds (fa_perm x) r.

Theorem audit_file_implies_p4 : Implies contract_aa_audit_file p4_file.
Proof.
  split.
  - intros x r Hpre Hr p Hp Hm _. simpl in Hpre, Hr. apply arch_audit in Hm.
    destruct Hr as [Hr|[Hr _]]; [|congruence]. subst r.
    unfold file_audit_result. rewrite Hm. simpl.
    destruct (Z.eqb (fa_error x) 0) eqn:E.
    + destruct (pi_request (fa_perm x)) as [|q l]; [destruct Hp|]. simpl.
      reflexivity.
    + apply Z.eqb_neq in E. specialize (Hpre E).
      destruct (file_missing x) as [|q l] eqn:F; [contradiction Hpre; reflexivity|].
      cbn [is_nil]. unfold audit_result, auto_type. simpl.
      destruct (pb_kill (pi_perms (fa_perm x)) q ||
                existsb (pb_kill (pi_perms (fa_perm x))) l); simpl; [reflexivity|].
      rewrite (proj2 (Z.eqb_neq _ _) E).
      destruct (mode_is (pi_mode (fa_perm x)) PmComplain); reflexivity.
  - exists (denied_read PmEnforce AmAll null_perms), (e_acces, None).
    split; [intros _; discriminate|]. intros H.
    assert (E : is_some (@None AuditType) = true)
      by exact (H PermR (or_introl eq_refl) eq_refl eq_refl).
    discriminate.
Qed.

(* The check of a name ends in that audit, so that P3 and P4 are about it too. *)
Definition p3_path (x : PermIn * bool) (r : Outcome) : Prop := p3_holds (fst x) r.

Theorem path_perm_differs_p3 : Differs contract___aa_path_perm p3_path.
Proof.
  exists (ask_read PmComplain AmNormal (perms_of no_perm no_perm no_perm every_perm),
          false), (e_acces, None).
  split; [exact I|]. split; [left; reflexivity|]. intros H.
  destruct (H eq_refl) with (p := PermR) as [E _].
  - intros p [<-|[]]. reflexivity.
  - split; [left; reflexivity|split; reflexivity].
  - reflexivity.
  - discriminate.
Qed.

Definition p4_path (x : PermIn * bool) (r : Outcome) : Prop := p4_holds (fst x) r.

(* The error of the check comes with a permission that is not allowed. *)
Lemma path_error_missing (x : PermIn) :
  file_audit_pre {| fa_perm := x; fa_error := path_error x |}.
Proof.
  unfold file_audit_pre, file_missing, path_error. simpl.
  destruct (forallb (pb_allow (pi_perms x)) (pi_request x)) eqn:E; [congruence|].
  intros _ F.
  assert (G : forallb (pb_allow (pi_perms x)) (pi_request x) = true); [|congruence].
  apply forallb_forall. intros q Hq. destruct (pb_allow (pi_perms x) q) eqn:A;
    [reflexivity|]. exfalso.
  assert (K : In q (filter (not_allowed (pi_perms x)) (pi_request x)))
    by (apply filter_In; unfold not_allowed; rewrite A; auto).
  rewrite F in K. destruct K.
Qed.

(* Without the socket condition each check of a name is logged. *)
Lemma path_perm_logs (x : PermIn) (r : Outcome) :
  path_perm_post (x, false) r -> p4_holds x r.
Proof.
  intros Hr p Hp Hm Hl. simpl in Hm. unfold path_perm_post in Hr. simpl in Hr.
  destruct (mode_is (pi_mode x) PmUnconfined) eqn:U.
  - destruct (pi_mode x); discriminate.
  - exact (proj1 audit_file_implies_p4 {| fa_perm := x; fa_error := path_error x |} r
      (path_error_missing x) Hr p Hp Hm Hl).
Qed.

(* Under it a profile that does not mediate the unix sockets is let through before the
   audit. *)
Theorem path_perm_differs_p4 : Differs contract___aa_path_perm p4_path.
Proof.
  exists (ask_read PmEnforce AmAll null_perms, true), (0%Z, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true)
    by exact (H PermR (or_introl eq_refl) eq_refl eq_refl).
  discriminate.
Qed.

(* The masks that the modes leave, before any check: what the system says of one
   permission of a profile with these modes and permissions is read from them. An
   access is logged when its audit bit is set, or its refusal is not quieted; it is
   let through when its allow bit or its complain bit is set. The intent speaks of the
   mode of a profile and of no setting of the module, so that the system is asked with
   the two fields of the profile. *)
Definition modes_ask (x : ModesIn) (p : Perm) : PermIn :=
  {| pi_mode := mi_mode x;
     pi_audit := mi_audit x;
     pi_perms := mi_perms x;
     pi_request := [p] |}.

Definition p1_modes (x : ModesIn) (r : AaPerms) : Prop :=
  forall p, open_access (modes_ask x p) p ->
    denying (pf_mode (as_profile true (modes_ask x p))) = true ->
    dc_verdict (decided true (modes_ask x p) p) = VDenied ->
    pb_allow r p = false /\ pb_complain r p = false.

Definition p2_modes (x : ModesIn) (r : AaPerms) : Prop :=
  forall p, open_access (modes_ask x p) p ->
    denying (pf_mode (as_profile true (modes_ask x p))) = true ->
    dc_logged (decided true (modes_ask x p) p) = true -> pb_quiet r p = false.

Definition p3_modes (x : ModesIn) (r : AaPerms) : Prop :=
  forall p, open_access (modes_ask x p) p ->
    pf_mode (as_profile true (modes_ask x p)) = MComplain ->
    dc_logged (decided true (modes_ask x p) p) = true ->
    pb_complain r p = true /\ pb_quiet r p = false.

Definition p4_modes (x : ModesIn) (r : AaPerms) : Prop :=
  forall p, pf_mode (as_profile true (modes_ask x p)) = MAudit ->
    dc_logged (decided true (modes_ask x p) p) = true ->
    pb_audit r p = true /\ pb_quiet r p = false.

(* The complain mode of the module gives the complain bits to a profile in enforce mode
   too. *)
Theorem apply_modes_differs_p1 : Differs contract_aa_apply_modes_to_perms p1_modes.
Proof.
  exists (null_under PmEnforce AmNormal PmComplain AmNormal),
    (modes_applied (null_under PmEnforce AmNormal PmComplain AmNormal)).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H PermR) as [_ E]; [|reflexivity|reflexivity|discriminate].
  split; [left; reflexivity|split; reflexivity].
Qed.

Theorem apply_modes_differs_p2 : Differs contract_aa_apply_modes_to_perms p2_modes.
Proof.
  exists (null_under PmEnforce AmQuiet PmEnforce AmNormal),
    (modes_applied (null_under PmEnforce AmQuiet PmEnforce AmNormal)).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : pb_quiet (modes_applied (null_under PmEnforce AmQuiet PmEnforce AmNormal))
                PermR = false).
  { apply (H PermR); [|reflexivity|reflexivity].
    split; [left; reflexivity|split; reflexivity]. }
  discriminate.
Qed.

(* The complain bits are those that the property wants; a quiet audit mode adds
   the same bits to the quiet mask. *)
Theorem apply_modes_differs_p3 : Differs contract_aa_apply_modes_to_perms p3_modes.
Proof.
  exists (null_under PmComplain AmQuiet PmEnforce AmNormal),
    (modes_applied (null_under PmComplain AmQuiet PmEnforce AmNormal)).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H PermR) as [_ E]; [|reflexivity|reflexivity|discriminate].
  split; [left; reflexivity|split; reflexivity].
Qed.

(* With the normal audit mode for the module, every audit bit of a profile in audit mode
   is set and no quiet one is left. *)
Lemma own_audit_kept (x : ModesIn) :
  mi_module_audit x = AmNormal -> p4_modes x (modes_applied x).
Proof.
  intros G p Hm _. simpl in Hm. apply arch_audit in Hm. unfold modes_applied.
  rewrite G, Hm. split; reflexivity.
Qed.

(* Any other audit mode of the module takes the place of that of the profile: a quiet one
   clears the audit bits of a profile in audit mode. *)
Theorem apply_modes_differs_p4 : Differs contract_aa_apply_modes_to_perms p4_modes.
Proof.
  exists (null_under PmEnforce AmAll PmEnforce AmQuiet),
    (modes_applied (null_under PmEnforce AmAll PmEnforce AmQuiet)).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H PermR eq_refl eq_refl) as [E _]. discriminate.
Qed.

(* P4 for the audit of one event: with every access audited it is logged. The
   mode is that of a profile whose accesses are all audited. *)
Definition p4_audit (x : AuditIn) (r : Z * option AuditType * bool) : Prop :=
  arch_mode (ai_mode x) (ai_audit x) = MAudit -> is_some (snd (fst r)) = true.

Theorem audit_implies_p4 : Implies contract_aa_audit p4_audit.
Proof.
  split.
  - intros x r _ Hr Hm. simpl in Hr. subst r. apply arch_audit in Hm.
    unfold audit_result, auto_type. rewrite Hm.
    destruct (ai_type x); simpl; try reflexivity.
    destruct (Z.eqb (ai_error x) 0); [reflexivity|].
    destruct (mode_is (ai_mode x) PmComplain); reflexivity.
  - exists (auto_audit PmEnforce AmAll 0%Z), (0%Z, None, false).
    split; [exact I|]. intros H.
    assert (E : is_some (@None AuditType) = true) by exact (H eq_refl).
    discriminate.
Qed.

(* P2 and P3 for one event. *)
Definition p2_audit (x : AuditIn) (r : Z * option AuditType * bool) : Prop :=
  denying (arch_mode (ai_mode x) (ai_audit x)) = true -> ai_error x <> 0%Z ->
  is_some (snd (fst r)) = true.

Theorem audit_differs_p2 : Differs contract_aa_audit p2_audit.
Proof.
  exists (auto_audit PmEnforce AmQuiet e_acces), (e_acces, None, false).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true) by (apply H; [reflexivity|discriminate]).
  discriminate.
Qed.

(* An access refused to a profile in complain mode, the type of whose record is
   left to the audit: it is let through, and logged. *)
Definition p3_audit (x : AuditIn) (r : Z * option AuditType * bool) : Prop :=
  arch_mode (ai_mode x) (ai_audit x) = MComplain -> ai_type x = AuAuto ->
  ai_error x = e_acces -> fst (fst r) = 0%Z /\ is_some (snd (fst r)) = true.

Theorem audit_differs_p3 : Differs contract_aa_audit p3_audit.
Proof.
  exists (auto_audit PmComplain AmQuiet e_acces), (e_acces, None, false).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H eq_refl eq_refl eq_refl) as [E _]. discriminate.
Qed.

(* The cache of the capability audit keeps a second record from being
   written, whatever the audit mode. *)
Definition p4_caps (x : CapAudit) (r : Outcome) : Prop :=
  arch_mode (ca_mode x) (ca_audit x) = MAudit -> is_some (snd r) = true.

Theorem audit_caps_differs_p4 : Differs contract_audit_caps p4_caps.
Proof.
  exists (cap_audit PmEnforce AmAll 0%Z true), (0%Z, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true) by exact (H eq_refl).
  discriminate.
Qed.

Definition p2_caps (x : CapAudit) (r : Outcome) : Prop :=
  denying (arch_mode (ca_mode x) (ca_audit x)) = true -> ca_error x <> 0%Z ->
  ca_in_quiet x = false -> is_some (snd r) = true.

Theorem audit_caps_differs_p2 : Differs contract_audit_caps p2_caps.
Proof.
  exists (cap_audit PmEnforce AmNormal e_perm true), (e_perm, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true)
    by (apply H; [reflexivity|discriminate|reflexivity]).
  discriminate.
Qed.

(* P3: a capability that only complain mode lets through is logged; with the cache
   it is let through and leaves no record. *)
Definition p3_caps (x : CapAudit) (r : Outcome) : Prop :=
  arch_mode (ca_mode x) (ca_audit x) = MComplain -> ca_error x = e_perm ->
  fst r = 0%Z /\ is_some (snd r) = true.

Theorem audit_caps_differs_p3 : Differs contract_audit_caps p3_caps.
Proof.
  exists (cap_audit PmComplain AmNormal e_perm true), (0%Z, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H eq_refl eq_refl) as [_ E]. discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* P12: a class that is not mediated, and one that has no rule.        *)

Definition p12_holds (x : ClassCheck) (r : Outcome) : Prop :=
  (forall p, dc_verdict (decided (cc_mediated x) (cc_perm x) p) = VIgnored ->
     fst r = 0%Z) /\
  (pi_perms (cc_perm x) = null_perms -> pi_request (cc_perm x) <> [] ->
   (forall p, In p (pi_request (cc_perm x)) ->
      dc_verdict (decided (cc_mediated x) (cc_perm x) p) = VDenied) ->
   fst r <> 0%Z).

Lemma decided_ignored (m : bool) (x : PermIn) (p : Perm) :
  dc_verdict (decided m x p) = VIgnored -> m = false.
Proof.
  unfold decided, perm_decide, rules_decision, class_mediated. simpl.
  destruct m; [|reflexivity].
  destruct (arch_mode (pi_mode x) (pi_audit x)); simpl;
    try (destruct (transition_perm p)); simpl; try discriminate;
    match goal with
    | |- context [rules_deny ?a ?b ?c ?d] => destruct (rules_deny a b c d)
    end; simpl; try discriminate;
    match goal with
    | |- context [rules_allow ?a ?b ?c ?d] => destruct (rules_allow a b c d)
    end; simpl; discriminate.
Qed.

Lemma decided_unmediated (x : PermIn) (p : Perm) :
  dc_verdict (decided false x p) <> VDenied.
Proof.
  unfold decided, perm_decide, rules_decision, class_mediated. simpl.
  destruct (pi_mode x), (pi_audit x); simpl; discriminate.
Qed.

(* A permission that is not allowed, or denied, without complain bits: no
   success. *)
Lemma check_denies (x : CheckIn) (p : Perm) :
  In p (ci_request x) ->
  negb (pb_allow (ci_perms x) p) || pb_deny (ci_perms x) p = true ->
  (forall q, pb_complain (ci_perms x) q = false) ->
  fst (check_perms x) <> 0%Z.
Proof.
  intros Hin Ha Hc. unfold check_perms. cbv zeta.
  assert (D : is_nil (filter (fun q => negb (pb_allow (ci_perms x) q) ||
                pb_deny (ci_perms x) q) (ci_request x)) = false)
    by exact (filter_not_nil _ _ p Hin Ha).
  rewrite D. destruct (forallb (pb_hide (ci_perms x)) _);
    (destruct (filter (fun q => negb (pb_quiet (ci_perms x) q)) _) as [|z t];
     [rewrite orb_true_r; discriminate|]);
    (destruct (ci_event x); [|discriminate]); unfold select_type; simpl;
    rewrite Hc; destruct (pb_kill (ci_perms x) z ||
      existsb (pb_kill (ci_perms x)) t); discriminate.
Qed.

Lemma check_refuses (x : CheckIn) (p : Perm) :
  In p (ci_request x) -> pb_allow (ci_perms x) p = false ->
  (forall q, pb_complain (ci_perms x) q = false) ->
  fst (check_perms x) <> 0%Z.
Proof.
  intros Hin Ha Hc. apply (check_denies x p Hin); [rewrite Ha; reflexivity|exact Hc].
Qed.

(* What the rules of the profile above say is what the masks say. *)
Lemma as_rules_deny (m : bool) (x : PermIn) (p : Perm) :
  rules_deny (as_profile m x) (as_request x) KPath p = true ->
  pb_deny (pi_perms x) p = true.
Proof.
  intros H.
  assert (M : mem_perm p (filter (pb_deny (pi_perms x)) (pi_request x)) = true).
  { destruct (mem_perm p (filter (pb_deny (pi_perms x)) (pi_request x))) eqn:E;
      [reflexivity|].
    unfold rules_deny, matched_entries in H.
    destruct p; simpl in H; unfold entry_at in H; simpl in H; rewrite E in H;
      simpl in H; discriminate. }
  apply mem_perm_in in M. apply filter_In in M. exact (proj2 M).
Qed.

Lemma as_rules_allow (m : bool) (x : PermIn) (p : Perm) :
  In p (pi_request x) ->
  rules_allow (as_profile m x) (as_request x) KPath p = false ->
  pb_allow (pi_perms x) p = false.
Proof.
  intros Hin Ha. destruct (pb_allow (pi_perms x) p) eqn:E; [|reflexivity].
  assert (M : mem_perm p (filter (pb_allow (pi_perms x)) (pi_request x)) = true)
    by (apply mem_perm_in; apply filter_In; auto).
  unfold rules_allow, matched_entries in Ha.
  destruct p; simpl in Ha; unfold entry_at in Ha; simpl in Ha;
    rewrite M in Ha; simpl in Ha; discriminate.
Qed.

(* Why the system denies a permission. *)
Lemma denied_why (x : PermIn) (p : Perm) :
  In p (pi_request x) -> dc_verdict (decided true x p) = VDenied ->
  pi_mode x <> PmUnconfined /\
  (pb_deny (pi_perms x) p = true \/
   (pb_allow (pi_perms x) p = false /\ pi_mode x <> PmComplain)).
Proof.
  intros Hin H. unfold decided, perm_decide, rules_decision, class_mediated in H.
  simpl in H.
  destruct (pi_mode x) eqn:Em, (pi_audit x); simpl in H; try discriminate H;
    (split; [discriminate|]);
    match type of H with
    | context [rules_deny ?a ?b ?c ?d] => destruct (rules_deny a b c d) eqn:D
    end; simpl in H; try (left; exact (as_rules_deny _ _ _ D));
    match type of H with
    | context [rules_allow ?a ?b ?c ?d] => destruct (rules_allow a b c d) eqn:A
    end; simpl in H; try discriminate H;
    right; (split; [exact (as_rules_allow _ _ _ Hin A)|discriminate]).
Qed.

(* Masks that hold every permission or none, without complain bits: what the system
   denies is refused. *)
Lemma uniform_denies (x : PermIn) (p : Perm) :
  (forall q, pb_deny (pi_perms x) q = pb_deny (pi_perms x) p) ->
  (forall q, pb_complain (pi_perms x) q = false) ->
  In p (pi_request x) -> dc_verdict (decided true x p) = VDenied ->
  fst (do_perms x) <> 0%Z.
Proof.
  intros U C Hin H. destruct (denied_why x p Hin H) as [_ W].
  apply (check_denies _ p); simpl; [exact Hin| |].
  - destruct W as [->|[-> _]]; [apply orb_true_r|reflexivity].
  - intros q. destruct (pi_mode x); simpl; try apply C. unfold por, left_open.
    rewrite C, U. destruct W as [->|[_ W]]; [apply andb_false_r|].
    contradiction W. reflexivity.
Qed.

(* P7 for one profile: an unconfined one refuses nothing. *)
Lemma unconfined_mode (m : bool) (x : PermIn) :
  label_unconfined [as_profile m x] = true -> pi_mode x = PmUnconfined.
Proof.
  unfold label_unconfined. simpl.
  destruct (pi_mode x), (pi_audit x); simpl; intros H; try discriminate; reflexivity.
Qed.

Lemma gated_class_p7 (x : ClassCheck) (r : Outcome) :
  r = class_check true x -> p7_class x r.
Proof.
  intros -> H. apply unconfined_mode in H. unfold class_check. rewrite H. reflexivity.
Qed.

Lemma gated_post_p7 (x : ClassCheck) (r : Outcome) : gated_check_post x r -> p7_class x r.
Proof.
  intros [H|[_ [M _]]]; [exact (gated_class_p7 x r H)|].
  intros H. apply unconfined_mode in H. contradiction.
Qed.

(* The one permission that a check of a profile is about, where the entry is given by
   whether the rules allow it: the mode of the profile, and the rules. *)
Definition known_ask (unconfined complain allowed : bool) (p : Perm) : PermIn :=
  {| pi_mode := if unconfined then PmUnconfined
                else if complain then PmComplain else PmEnforce;
     pi_audit := AmNormal;
     pi_perms := if allowed then all_perms else null_perms;
     pi_request := [p] |}.

Lemma known_unconfined (u c a : bool) (p : Perm) :
  label_unconfined [as_profile true (known_ask u c a p)] = true -> u = true.
Proof.
  intros H. apply unconfined_mode in H. simpl in H.
  destruct u; [reflexivity|destruct c; discriminate].
Qed.

Lemma class_p7_refuses :
  ~ p7_class (mediated_read PmUnconfined null_perms) (e_acces, None).
Proof. intros H. discriminate (H eq_refl). Qed.

Theorem ns_perm_implies_p7 : Implies contract_aa_profile_ns_perm p7_class.
Proof.
  split; [intros x r _ Hr; exact (gated_class_p7 x r Hr)|].
  eexists _, _. split; [exact I|exact class_p7_refuses].
Qed.

Theorem signal_perm_implies_p7 : Implies contract_profile_signal_perm p7_class.
Proof.
  split; [intros x r _ Hr; exact (gated_class_p7 x r Hr)|].
  eexists _, _. split; [exact I|exact class_p7_refuses].
Qed.

Theorem path_perm_implies_p7 :
  Implies contract___aa_path_perm
    (fun (x : PermIn * bool) (r : Outcome) =>
       label_unconfined [as_profile true (fst x)] = true -> fst r = 0%Z).
Proof.
  split.
  - intros x r _ Hr H. apply unconfined_mode in H. simpl in Hr.
    unfold path_perm_post in Hr. rewrite H in Hr. simpl in Hr. rewrite Hr. reflexivity.
  - exists (ask_read PmUnconfined AmNormal null_perms, false), (e_acces, None).
    split; [exact I|]. intros H. discriminate (H eq_refl).
Qed.

(* The null permissions refuse every request, but in complain mode. *)
Lemma null_refused (x : PermIn) :
  pi_perms x = null_perms -> pi_request x <> [] -> pi_mode x <> PmComplain ->
  fst (do_perms x) <> 0%Z.
Proof.
  intros Hp Hn Hm. destruct (pi_request x) as [|q l] eqn:Eq; [contradiction|].
  apply (check_refuses _ q).
  - simpl. rewrite Eq. left. reflexivity.
  - simpl. rewrite Hp. reflexivity.
  - intros p. simpl. rewrite Hp.
    destruct (pi_mode x); try contradiction; reflexivity.
Qed.

Lemma named_check_p12 (x : ClassCheck) (r : Outcome) :
  named_check_post x r -> p12_holds x r.
Proof.
  intros Hr. split.
  - intros p Hp. apply decided_ignored in Hp. destruct Hr as [Hr|[Hr _]].
    + rewrite Hr. unfold class_check. simpl. rewrite Hp. reflexivity.
    + congruence.
  - intros Hn Hq Hd. destruct Hr as [Hr|[_ Hr]]; [|lia].
    rewrite Hr. unfold class_check. simpl.
    destruct (pi_request (cc_perm x)) as [|q l] eqn:Eq; [contradiction|].
    specialize (Hd q (or_introl eq_refl)).
    destruct (cc_mediated x) eqn:Ec.
    + apply null_refused; [exact Hn|rewrite Eq; discriminate|].
      intros Hm. unfold decided, perm_decide, rules_decision, class_mediated in Hd.
      simpl in Hd. rewrite Hm in Hd. simpl in Hd.
      unfold rules_deny, rules_allow, matched_entries, entry_at in Hd. simpl in Hd.
      unfold as_entry in Hd. rewrite Hn, Eq in Hd. simpl in Hd.
      assert (F : filter (pb_deny null_perms) l = []).
      { clear. induction l; simpl; auto. }
      assert (G : filter (pb_allow null_perms) l = []).
      { clear. induction l; simpl; auto. }
      simpl in F, G. unfold eval_entry, select_perms in Hd. simpl in Hd.
      destruct q; simpl in Hd; rewrite ?F, ?G in Hd; simpl in Hd; discriminate.
    + exfalso. exact (decided_unmediated _ _ Hd).
Qed.

Lemma p12_refuses : ~ p12_holds
  {| cc_mediated := false; cc_perm := ask_read PmEnforce AmNormal null_perms |}
  (e_acces, None).
Proof. intros [H _]. specialize (H PermR eq_refl). discriminate. Qed.

Lemma class_check_p12 (skip : bool) (x : ClassCheck) :
  p12_holds x (class_check skip x).
Proof.
  destruct skip; [|apply named_check_p12; left; reflexivity].
  unfold class_check. simpl.
  destruct (pi_mode (cc_perm x)) eqn:Em; simpl;
    try (apply (named_check_p12 x); left; reflexivity).
  split; [reflexivity|]. intros _ Hq Hd.
  destruct (pi_request (cc_perm x)) as [|q l]; [contradiction|].
  specialize (Hd q (or_introl eq_refl)). unfold decided, perm_decide in Hd.
  simpl in Hd. rewrite Em in Hd. discriminate.
Qed.

Lemma gated_check_p12 (x : ClassCheck) (r : Outcome) :
  gated_check_post x r -> p12_holds x r.
Proof.
  intros [->|[Hc [_ Hr]]]; [apply (class_check_p12 true)|].
  split; [|intros _ _ _; lia]. intros p Hp. apply decided_ignored in Hp. congruence.
Qed.

Theorem af_perm_implies_p12 : Implies contract_aa_profile_af_perm p12_holds.
Proof.
  split; [intros x y _ ->; apply (class_check_p12 false)|].
  eexists _, _. split; [exact I|exact p12_refuses].
Qed.

Theorem ns_perm_implies_p12 : Implies contract_aa_profile_ns_perm p12_holds.
Proof.
  split; [intros x y _ ->; apply (class_check_p12 true)|].
  eexists _, _. split; [exact I|exact p12_refuses].
Qed.

Theorem uring_implies_p12 : Implies contract_profile_uring p12_holds.
Proof.
  split; [intros x y _ ->; apply (class_check_p12 false)|].
  eexists _, _. split; [exact I|exact p12_refuses].
Qed.

Theorem signal_perm_implies_p12 : Implies contract_profile_signal_perm p12_holds.
Proof.
  split; [intros x y _ ->; apply (class_check_p12 true)|].
  eexists _, _. split; [exact I|exact p12_refuses].
Qed.

Theorem umount_implies_p12 : Implies contract_profile_umount p12_holds.
Proof.
  split; [intros x y _ H; exact (named_check_p12 x y H)|].
  eexists _, _. split; [exact I|exact p12_refuses].
Qed.

Theorem match_mnt_implies_p12 : Implies contract_match_mnt p12_holds.
Proof.
  split; [intros x y _ H; exact (named_check_p12 x y H)|].
  eexists _, _. split; [exact I|exact p12_refuses].
Qed.

Theorem mnt_path_implies_p12 : Implies contract_match_mnt_path_str p12_holds.
Proof.
  split; [intros x y _ H; exact (named_check_p12 x y H)|].
  eexists _, _. split; [exact I|exact p12_refuses].
Qed.

Theorem af_sk_perm_implies_p12 : Implies contract_aa_profile_af_sk_perm p12_holds.
Proof. exact af_perm_implies_p12. Qed.

Theorem remote_perm_implies_p12 : Implies contract_profile_remote_perm p12_holds.
Proof. exact af_perm_implies_p12. Qed.

(* P12 for the unix class, of the checks that look at two classes. *)
Definition unix_class (x : UnixCheck) : ClassCheck :=
  match un_unix x with
  | Some i => {| cc_mediated := true; cc_perm := i |}
  | None => {| cc_mediated := false; cc_perm := cc_perm (un_net x) |}
  end.

Definition p12_unix (x : UnixCheck) (r : Outcome) : Prop := p12_holds (unix_class x) r.

(* The unix class is not mediated; the older network class is, without rules. *)
Definition net_instead : UnixCheck :=
  {| un_unix := None;
     un_fs := false;
     un_path := (0%Z, None);
     un_net := mediated_read PmEnforce null_perms |}.

Theorem sk_perm_differs_p12 : Differs contract_profile_sk_perm p12_unix.
Proof.
  exists net_instead, (e_acces, Some AuDenied). split; [exact I|]. split; [reflexivity|].
  intros [H _]. specialize (H PermR eq_refl). discriminate.
Qed.

Theorem create_perm_differs_p12 : Differs contract_profile_create_perm p12_unix.
Proof.
  exists net_instead, (e_acces, Some AuDenied). split; [exact I|]. split; [reflexivity|].
  intros [H _]. specialize (H PermR eq_refl). discriminate.
Qed.

Theorem accept_perm_differs_p12 : Differs contract_profile_accept_perm p12_unix.
Proof. exact sk_perm_differs_p12. Qed.

Theorem listen_perm_differs_p12 : Differs contract_profile_listen_perm p12_unix.
Proof. exact sk_perm_differs_p12. Qed.

Theorem opt_perm_differs_p12 : Differs contract_profile_opt_perm p12_unix.
Proof. exact sk_perm_differs_p12. Qed.

(* A bind to an address of a file system, the unix class being mediated without
   rules. *)
Theorem bind_perm_differs_p12 : Differs contract_profile_bind_perm p12_unix.
Proof.
  exists {| un_unix := Some (ask_read PmEnforce AmNormal null_perms);
            un_fs := true;
            un_path := (0%Z, None);
            un_net := mediated_read PmEnforce null_perms |}, (0%Z, None).
  split; [exact I|]. split; [reflexivity|]. intros [_ H].
  apply H; [reflexivity|discriminate| |reflexivity].
  intros p [<-|[]]. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* P4 for a check that looks first whether the class is mediated.      *)

(* With every access audited, a request of a class that the rules do not mediate is
   logged too. *)
Definition p4_class (x : ClassCheck) (r : Outcome) : Prop :=
  forall p, In p (pi_request (cc_perm x)) ->
    pf_mode (as_profile (cc_mediated x) (cc_perm x)) = MAudit ->
    dc_logged (decided (cc_mediated x) (cc_perm x) p) = true -> is_some (snd r) = true.

(* A profile whose accesses are all audited, and whose rules do not mediate the
   class. *)
Definition unmediated_read : ClassCheck :=
  {| cc_mediated := false; cc_perm := ask_read PmEnforce AmAll null_perms |}.

Lemma unmediated_unlogged : ~ p4_class unmediated_read (0%Z, None).
Proof.
  intros H.
  assert (E : is_some (@None AuditType) = true)
    by exact (H PermR (or_introl eq_refl) eq_refl eq_refl).
  discriminate.
Qed.

(* Where the class is mediated each request is logged, so that the rows below are about
   the other case alone. *)
Lemma mediated_logged (skip : bool) (x : ClassCheck) :
  cc_mediated x = true -> p4_class x (class_check skip x).
Proof.
  intros M p Hp Hm _. unfold class_check. rewrite M in *. simpl in Hm.
  destruct (skip && mode_is (pi_mode (cc_perm x)) PmUnconfined) eqn:U.
  - apply andb_true_iff in U. destruct U as [_ U].
    destruct (pi_mode (cc_perm x)); discriminate.
  - exact (do_perms_logs_all (cc_perm x) p Hp (arch_audit _ _ Hm)).
Qed.

(* The entries return zero for a class that is not mediated, before any audit. *)
Theorem af_perm_differs_p4 : Differs contract_aa_profile_af_perm p4_class.
Proof.
  exists unmediated_read, (0%Z, None). split; [exact I|]. split; [reflexivity|].
  exact unmediated_unlogged.
Qed.

Theorem af_sk_perm_differs_p4 : Differs contract_aa_profile_af_sk_perm p4_class.
Proof. exact af_perm_differs_p4. Qed.

Theorem remote_perm_differs_p4 : Differs contract_profile_remote_perm p4_class.
Proof. exact af_perm_differs_p4. Qed.

Theorem uring_differs_p4 : Differs contract_profile_uring p4_class.
Proof. exact af_perm_differs_p4. Qed.

Theorem ns_perm_differs_p4 : Differs contract_aa_profile_ns_perm p4_class.
Proof.
  exists unmediated_read, (0%Z, None). split; [exact I|]. split; [reflexivity|].
  exact unmediated_unlogged.
Qed.

Theorem signal_perm_differs_p4 : Differs contract_profile_signal_perm p4_class.
Proof. exact ns_perm_differs_p4. Qed.

Theorem match_mnt_differs_p4 : Differs contract_match_mnt p4_class.
Proof.
  exists unmediated_read, (0%Z, None). split; [exact I|].
  split; [left; reflexivity|exact unmediated_unlogged].
Qed.

Theorem mnt_path_differs_p4 : Differs contract_match_mnt_path_str p4_class.
Proof. exact match_mnt_differs_p4. Qed.

Theorem umount_differs_p4 : Differs contract_profile_umount p4_class.
Proof. exact match_mnt_differs_p4. Qed.

(* For the checks that look at two classes, neither of them is mediated. *)
Definition p4_unix (x : UnixCheck) (r : Outcome) : Prop := p4_class (unix_class x) r.

Definition neither_class : UnixCheck :=
  {| un_unix := None;
     un_fs := false;
     un_path := (0%Z, None);
     un_net := unmediated_read |}.

Theorem sk_perm_differs_p4 : Differs contract_profile_sk_perm p4_unix.
Proof.
  exists neither_class, (0%Z, None). split; [exact I|]. split; [reflexivity|].
  exact unmediated_unlogged.
Qed.

Theorem accept_perm_differs_p4 : Differs contract_profile_accept_perm p4_unix.
Proof. exact sk_perm_differs_p4. Qed.

Theorem listen_perm_differs_p4 : Differs contract_profile_listen_perm p4_unix.
Proof. exact sk_perm_differs_p4. Qed.

Theorem opt_perm_differs_p4 : Differs contract_profile_opt_perm p4_unix.
Proof. exact sk_perm_differs_p4. Qed.

Theorem create_perm_differs_p4 : Differs contract_profile_create_perm p4_unix.
Proof.
  exists neither_class, (0%Z, None). split; [exact I|]. split; [reflexivity|].
  exact unmediated_unlogged.
Qed.

(* A bind to an address of a file system leaves no record, the unix class being
   mediated. *)
Theorem bind_perm_differs_p4 : Differs contract_profile_bind_perm p4_unix.
Proof.
  exists {| un_unix := Some (ask_read PmEnforce AmAll null_perms);
            un_fs := true;
            un_path := (0%Z, None);
            un_net := unmediated_read |}, (0%Z, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true)
    by exact (H PermR (or_introl eq_refl) eq_refl eq_refl).
  discriminate.
Qed.

(* A capability of a class that is not mediated is refused by the older sets,
   where the property says that the class is ignored. *)
Definition p12_caps (x : CapIn) (r : Outcome) : Prop :=
  forall p, dc_verdict (decided (cc_mediated (cp_class x)) (cc_perm (cp_class x)) p)
              = VIgnored -> fst r = 0%Z.

Theorem capable_differs_p12 : Differs contract_profile_capable p12_caps.
Proof.
  exists (old_caps PmEnforce false), (e_perm, Some AuDenied).
  split; [exact I|]. split; [reflexivity|]. intros H.
  specialize (H PermR eq_refl). discriminate.
Qed.

(* P1 for a capability, in the modes that deny what is unspecified: by the
   permissions of the state where the class is mediated, by the two older sets where
   it is not. *)
Definition p1_caps (x : CapIn) (r : Outcome) : Prop :=
  let i := cc_perm (cp_class x) in
  if cc_mediated (cp_class x) then p1_holds i r
  else denying (arch_mode (pi_mode i) (pi_audit i)) = true ->
       cp_allowed x = false -> cp_denied x = false -> fst r <> 0%Z.

(* The older sets refuse what they do not name, as the property has it. *)
Lemma old_sets_deny (x : CapIn) :
  cc_mediated (cp_class x) = false -> p1_caps x (capable_result x).
Proof.
  unfold p1_caps, capable_result. intros M. rewrite M. intros D A _.
  unfold capable_old, audit_caps_result, old_cap_error. rewrite A.
  destruct (pi_mode (cc_perm (cp_class x))), (pi_audit (cc_perm (cp_class x)));
    try discriminate D; destruct (cp_noaudit x), (cp_in_kill x), (cp_in_quiet x),
    (cp_recent x); discriminate.
Qed.

(* Where the class is mediated, a complain bit of the policy itself lets an
   unspecified capability through in enforce mode. *)
Theorem capable_differs_p1 : Differs contract_profile_capable p1_caps.
Proof.
  exists (cap_check (mediated_read PmEnforce (perms_of no_perm no_perm every_perm no_perm))
            false false), (0%Z, Some AuAllowed).
  split; [exact I|]. split; [reflexivity|]. intros H.
  refine (H PermR _ eq_refl eq_refl eq_refl).
  split; [left; reflexivity|split; reflexivity].
Qed.

(* P2, P3 and P4 for a capability of a mediated class. *)
Definition p2_capable (x : CapIn) (r : Outcome) : Prop :=
  cc_mediated (cp_class x) = true -> p2_holds (cc_perm (cp_class x)) r.

Definition p3_capable (x : CapIn) (r : Outcome) : Prop :=
  cc_mediated (cp_class x) = true -> p3_holds (cc_perm (cp_class x)) r.

Definition p4_capable (x : CapIn) (r : Outcome) : Prop :=
  cc_mediated (cp_class x) = true -> p4_holds (cc_perm (cp_class x)) r.

(* With the option that asks for no audit, a denial leaves no record. *)
Theorem capable_differs_p2 : Differs contract_profile_capable p2_capable.
Proof.
  exists (cap_check (mediated_read PmEnforce null_perms) true false), (e_acces, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true).
  { refine (H eq_refl PermR _ eq_refl eq_refl).
    split; [left; reflexivity|split; reflexivity]. }
  discriminate.
Qed.

(* A quieted capability is refused in complain mode, and not logged. *)
Theorem capable_differs_p3 : Differs contract_profile_capable p3_capable.
Proof.
  exists (cap_check (mediated_read PmComplain (perms_of no_perm no_perm no_perm every_perm))
            false false), (e_acces, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H eq_refl eq_refl) with (p := PermR) as [E _].
  - intros p [<-|[]]. reflexivity.
  - split; [left; reflexivity|split; reflexivity].
  - reflexivity.
  - discriminate.
Qed.

(* With the same option an access that is allowed leaves no record either, every
   access being audited. *)
Theorem capable_differs_p4 : Differs contract_profile_capable p4_capable.
Proof.
  exists (cap_check {| cc_mediated := true; cc_perm := ask_read PmEnforce AmAll all_perms |}
            true false), (0%Z, None).
  split; [exact I|]. split; [reflexivity|]. intros H.
  assert (E : is_some (@None AuditType) = true)
    by exact (H eq_refl PermR (or_introl eq_refl) eq_refl eq_refl).
  discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* P10 and P11.                                                        *)

Definition uid_request (subject owner : nat) : Request :=
  {| rq_class := ClFile;
     rq_name := "object";
     rq_target := None;
     rq_perms := [];
     rq_fsuid := subject;
     rq_object := {| ob_uid := owner; ob_explicit := None |};
     rq_forced := false |}.

(* The entry is the one that the system selects of the two of a file rule. *)
Definition p10_holds (x : CondLookup) (r : PermEntry) : Prop :=
  forall t, cd_table x = Some t -> cd_owner_flag x = true ->
    r = select_perms (uid_request (cd_subject x) (cd_owner x))
          {| fr_owner := t (cd_index x); fr_other := t (S (cd_index x)) |}.

Theorem condperms_implies_p10 : Implies contract_aa_lookup_condperms p10_holds.
Proof.
  split.
  - intros x r _ Hr t Ht Hf. simpl in Hr. subst r. unfold cond_entry, select_perms.
    rewrite Ht, Hf. simpl. rewrite Nat.eqb_sym. reflexivity.
  - exists (owner_reads 0), empty_entry. split; [exact I|]. intros H.
    specialize (H _ eq_refl eq_refl). discriminate.
Qed.

(* The same for the permissions of the state that a name leads to. *)
Theorem str_perms_implies_p10 :
  Implies contract_aa_str_perms
    (fun (x : (nat -> string -> nat) * nat * string * (nat -> CondLookup))
         (r : nat * PermEntry) => p10_holds (snd x (fst r)) (snd r)).
Proof.
  split.
  - intros x r _ Hr. simpl in Hr. subst r. simpl.
    exact (proj1 condperms_implies_p10 (snd x _) _ I eq_refl).
  - exists (fun _ _ => 1, 1, "a", fun _ => owner_reads 0), (1, empty_entry).
    split; [exact I|]. intros H. specialize (H _ eq_refl eq_refl). discriminate.
Qed.

Definition link_profile (x : PathLink) : Profile :=
  {| pf_id := default_of ns_root;
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := arch_mode (pl_mode x) AmNormal;
     pf_mediates := fun _ => true;
     pf_rules := fun key =>
       let e := as_entry {| pi_mode := pl_mode x;
                            pi_audit := AmNormal;
                            pi_perms := pl_rules x (rk_names key);
                            pi_request := [PermL] |} in
       Some {| fr_owner := e; fr_other := e |} |}.

Definition link_request (x : PathLink) : Request :=
  {| rq_class := ClFile;
     rq_name := pl_link x;
     rq_target := Some (pl_target x);
     rq_perms := [PermL];
     rq_fsuid := 0;
     rq_object := {| ob_uid := 0; ob_explicit := None |};
     rq_forced := false |}.

(* P7: a link is refused to an unconfined profile whose rules do not give it: the entry
   has no way out for such a profile. *)
Theorem path_link_differs_p7 :
  Differs contract_profile_path_link
    (fun (x : PathLink * AudMode) (r : Z * list (list nat) * bool) =>
       label_unconfined [link_profile (fst x)] = true -> fst (fst r) = 0%Z).
Proof.
  exists ({| pl_mode := PmUnconfined;
             pl_rules := fun _ => null_perms;
             pl_index := fun _ => (0, false);
             pl_link := "/a";
             pl_target := "/b" |}, AmNormal), (e_acces, [name_codes "/a"], true).
  split; [exact I|].
  split; [split; [|intros _; reflexivity]|].
  - split; [unfold e_acces; simpl; lia|split; [auto|discriminate]].
  - intros H. discriminate (H eq_refl).
Qed.

(* P4: with every access audited, each check of a link is logged. *)
Definition link_ask (x : PathLink * AudMode) : PermIn :=
  {| pi_mode := pl_mode (fst x);
     pi_audit := snd x;
     pi_perms := pl_rules (fst x) [pl_link (fst x)];
     pi_request := [PermL] |}.

Theorem path_link_implies_p4 :
  Implies contract_profile_path_link
    (fun (x : PathLink * AudMode) (r : Z * list (list nat) * bool) =>
       p4_recorded (link_ask x) (snd r)).
Proof.
  split.
  - intros x r _ [_ H]. exact (recorded_p4 (link_ask x) (snd r) H).
  - exists (link_rules no_perm, AmAll), (e_acces, [], false). split; [exact I|].
    exact (unrecorded_p4 (link_ask (link_rules no_perm, AmAll)) PermL (or_introl eq_refl)
      eq_refl eq_refl).
Qed.

Definition p11_holds (x : PathLink) (r : Z * list (list nat)) : Prop :=
  denying (pf_mode (link_profile x)) = true -> fst r = 0%Z ->
  rules_allow (link_profile x) (link_request x) KPath PermL = true.

Theorem path_link_implies_p11 :
  Implies contract_profile_path_link
    (fun (x : PathLink * AudMode) (r : Z * list (list nat) * bool) =>
       p11_holds (fst x) (fst r)).
Proof.
  split.
  - intros [x a] [r b] _ [[_ [_ H]] _] Hm Hr. simpl in H, Hm, Hr.
    destruct (H Hr) as [Hc|[Hg _]].
    + simpl in Hm. rewrite Hc in Hm. discriminate.
    + unfold link_granted in Hg. apply andb_true_iff in Hg. destruct Hg as [G1 G2].
      unfold rules_allow, matched_entries, entry_at. simpl.
      rewrite G1, G2. reflexivity.
  - exists (link_rules no_perm, AmNormal), (0%Z, [], true). split; [exact I|]. intros H.
    specialize (H eq_refl eq_refl). discriminate.
Qed.
