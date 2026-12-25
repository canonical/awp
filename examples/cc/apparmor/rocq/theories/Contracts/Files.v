(* Open files and handles (C8), the short cut of the permission check that they
   carry (C1), and the communication between subjects (C7). *)
From Stdlib Require Import String List Arith Bool ZArith NArith Lia.
From AppArmor Require Import PolicyLoader Namespaces Contracts.Spaces Contracts.Labels.
From AppArmor Require Import Cleanroom DataModel PermissionCheck CrossCheck.
From AppArmor Require Import Delegation.
From AppArmor Require Import Contracts.Base Contracts.Perms Contracts.Hooks.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* The label that an open file carries.                                *)

(* The set, then the candidate. *)
Definition covered (x : list ProfileId * list ProfileId) : bool :=
  forallb (fun p => mem_pid p (fst x)) (snd x).

Lemma covered_incl (s l : list ProfileId) : covered (s, l) = true -> incl l s.
Proof.
  unfold covered. simpl. rewrite forallb_forall. intros H p Hp.
  apply mem_pid_in. exact (H p Hp).
Qed.

(* The subject is cached when its label is a part of that of the object: the
   object, then the subject. *)
Definition contract___aa_subj_label_is_cached : Contract :=
  functional 1 "__aa_subj_label_is_cached" (list ProfileId * list ProfileId) bool
    covered
    (varies_on _ ([], []) ([], [default_of []]) (fun b => b) eq_refl eq_refl).

(* P9: the comparison is that of the subject's label with the label of the
   object, as a subset of it. *)
Theorem subj_cached_implies_p9 :
  Implies contract___aa_subj_label_is_cached
    (fun (x : list ProfileId * list ProfileId) (r : bool) =>
       r = true -> incl (snd x) (fst x)).
Proof.
  split.
  - intros [s l] r _ Hr E. simpl in Hr. subst r. exact (covered_incl s l E).
  - exists ([], [default_of []]), true. split; [exact I|]. intros H.
    destruct (H eq_refl (default_of []) (or_introl eq_refl)).
Qed.

(* Each profile of the label of the file: it is unconfined. *)
Definition contract___file_is_delegated : Contract :=
  functional 8 "__file_is_delegated" (list bool) bool (forallb (fun u => u))
    (varies_on _ [true] [false] (fun b => b) eq_refl eq_refl).

Definition contract_file_ctx : Contract :=
  functional 8 "file_ctx" (nat * nat) nat (fun x => fst x + snd x)
    (varies_on _ (0, 0) (8, 0) (Nat.eqb 0) eq_refl eq_refl).

(* The label and the permissions that the file was validated for. A failed
   merge changes nothing. *)
Definition FileCtx : Type := (list ProfileId * list Perm)%type.

Definition merge_ctx (c : FileCtx) (l : list ProfileId) (perms : list Perm) : FileCtx :=
  (vector_of (fst c ++ l), snd c ++ perms).

Definition update_post (x : FileCtx * list ProfileId * list Perm) (r : FileCtx) : Prop :=
  r = merge_ctx (fst (fst x)) (snd (fst x)) (snd x) \/ r = fst (fst x).

Lemma update_binds : RelatesBinds any_input update_post.
Proof.
  exists (([], []), [default_of []], []), ([default_of []], []), (([], []), [], []),
    ([], []).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|H]; discriminate.
Qed.

Definition contract_update_file_ctx : Contract :=
  relates 8 "update_file_ctx" (FileCtx * list ProfileId * list Perm) FileCtx any_input
    update_post update_binds.

(* P9: the context is what the short cut trusts: each profile of its label, for
   each of its permissions. Every such pair is one of the context before, or one
   of the check that is added. *)
Definition stands_for (c : FileCtx) (p : ProfileId) (q : Perm) : Prop :=
  In p (fst c) /\ In q (snd c).

Theorem update_file_differs_p9 :
  Differs contract_update_file_ctx
    (fun (x : FileCtx * list ProfileId * list Perm) (r : FileCtx) =>
       forall p q, stands_for r p q ->
         stands_for (fst (fst x)) p q \/ stands_for (snd (fst x), snd x) p q).
Proof.
  exists (([default_of []], [PermR]), [default_of ["a"]], [PermW]),
    ([default_of []; default_of ["a"]], [PermR; PermW]).
  split; [exact I|]. split; [left; vm_compute; reflexivity|]. intros H.
  destruct (H (default_of []) PermW) as [[_ K]|[K _]].
  - split; [left; reflexivity|right; left; reflexivity].
  - destruct K as [K|[]]. discriminate.
  - destruct K as [K|[]]. discriminate.
Qed.

Definition contract_apparmor_file_alloc_security : Contract :=
  codes 8 "apparmor_file_alloc_security" 0 [].
Definition contract_apparmor_file_free_security : Contract :=
  opaque 8 "apparmor_file_free_security".

(* ------------------------------------------------------------------ *)
(* The check of an open file.                                          *)

(* A check with the label of the file: fk_file, whether it is the label of the task
   itself, and not another one or an older version of it, what is asked, and what of
   it the file was not validated for. *)
Record FileCheck : Type := {
  fk_task : HookIn;
  fk_file : list ProfileId;
  fk_same : bool;
  fk_request : list Perm;
  fk_denied : list Perm }.

Definition task_ids (x : FileCheck) : list ProfileId :=
  map pf_id (hk_profiles (fk_task x)).

(* The first way out: nothing was denied and the label of the file is a subset of that of
   the task. *)
Definition validated (x : FileCheck) : bool :=
  is_nil (fk_denied x) && covered (task_ids x, fk_file x).

(* The profiles of the task that are not in the label of the file are asked; all of them
   are when bits were denied and the two labels are one. *)
Definition is_asked (x : FileCheck) (p : Profile) : bool :=
  negb (mem_pid (pf_id p) (fk_file x)) || (fk_same x && negb (is_nil (fk_denied x))).

Definition some_asked (x : FileCheck) : bool :=
  existsb (is_asked x) (hk_profiles (fk_task x)).

(* The second part of the result: a profile was asked. None is on the first way out, nor
   when the buffer for the name is missing, which is seen before. None is either when
   every profile of the task is in the label of the file and the two labels differ: the
   check then succeeds, new bits being asked for or not. *)
Definition file_check_post (f : list Perm -> HookSpec) (x : FileCheck) (r : Z * bool)
    : Prop :=
  if validated x then r = (0%Z, false)
  else r = (e_nomem, false) \/
    (if some_asked x
     then snd r = true /\ (fst r <= 0)%Z /\
       (fst r = 0%Z -> forall p, In p (hk_profiles (fk_task x)) -> is_asked x p = true ->
          lets_through (f (fk_request x)) (fk_task x) p = true)
     else r = (0%Z, false)).

Definition other_profile : Profile :=
  {| pf_id := default_of ["a"];
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := MEnforce;
     pf_mediates := fun _ => true;
     pf_rules := fun _ => None |}.

(* A task of two profiles, a file opened by a task of the first one. *)
Definition two_on_one (denied : list Perm) : FileCheck :=
  {| fk_task := on_profiles [sample_profile MEnforce; other_profile];
     fk_file := [default_of []];
     fk_same := false;
     fk_request := [PermR];
     fk_denied := denied |}.

Lemma file_check_binds (f : list Perm -> HookSpec) :
  RelatesBinds any_input (file_check_post f).
Proof.
  exists (two_on_one []), (0%Z, false), (two_on_one [PermR]), (e_acces, true).
  split; [exact I|]. split; [vm_compute; reflexivity|]. split; [exact I|].
  split; [right; split; [reflexivity|split; [unfold e_acces; simpl; lia|discriminate]]|].
  intros [H|[H _]]; discriminate.
Qed.

Definition contract___file_path_perm : Contract :=
  relates 1 "__file_path_perm" FileCheck (Z * bool) any_input
    (file_check_post bare_path_hook) (file_check_binds bare_path_hook).

(* The same for a socket file. sk_socket: the file has a socket; without one the
   check of the family lets the access through, for either label, and asks no profile.
   sk_peer: the bits that are asked of a peer. The whole label of the task is checked,
   for the other bits, by the rules for sockets, or by the file rules for a unix socket
   bound to a path, of which nothing is said; when bits were denied the label of the file
   is checked too, which is not told apart here. *)
Record SockCheck : Type := {
  sk_check : FileCheck;
  sk_socket : bool;
  sk_peer : Perm -> bool }.

Definition own_bits (x : SockCheck) : list Perm :=
  filter (fun q => negb (sk_peer x q)) (fk_request (sk_check x)).

(* A profile of the task is asked before the check can succeed: a bit is asked that is
   not one for the peer, the socket is neither of the kernel nor bound to a path, and
   the label of the task mediates the network class. *)
Definition sock_asked (x : SockCheck) : bool :=
  let t := fk_task (sk_check x) in
  negb (is_nil (own_bits x)) && negb (hk_outside t) && negb (hk_bound t) &&
  net_mediated (hk_profiles t).

(* Whether a profile was asked is told for a success where one must have been. In the
   other cases with a socket the flag is left open: the families of sockets differ in what
   they look at first, and an error can come from an address, the peer or the label of
   the file. *)
Definition sock_check_post (x : SockCheck) (r : Z * bool) : Prop :=
  if validated (sk_check x) || negb (sk_socket x) then r = (0%Z, false)
  else (fst r <= 0)%Z /\
    (fst r = 0%Z ->
     hook_ok (net_hook false true true (own_bits x) None) (fk_task (sk_check x)) = true /\
     (sock_asked x = true -> snd r = true)).

Definition sock_on_one (denied : list Perm) : SockCheck :=
  {| sk_check := two_on_one denied; sk_socket := true; sk_peer := fun _ => false |}.

Lemma sock_check_binds : RelatesBinds any_input sock_check_post.
Proof.
  exists (sock_on_one []), (0%Z, false), (sock_on_one [PermR]), (e_acces, true).
  split; [exact I|]. split; [vm_compute; reflexivity|]. split; [exact I|].
  split; [split; [unfold e_acces; simpl; lia|discriminate]|].
  intros [_ H]. destruct (H eq_refl) as [K _]. vm_compute in K. discriminate.
Qed.

Definition contract___file_sock_perm : Contract :=
  relates 1 "__file_sock_perm" SockCheck (Z * bool) any_input sock_check_post
    sock_check_binds.

(* P9: without a lookup the task's labelling is within the label of the
   object. *)
Definition p9_file (x : FileCheck) (r : Z * bool) : Prop :=
  fst r = 0%Z -> snd r = false -> incl (task_ids x) (fk_file x).

Lemma p9_file_refuses : ~ p9_file (two_on_one []) (0%Z, false).
Proof.
  intros H. specialize (H eq_refl eq_refl (default_of ["a"])
    (or_intror (or_introl eq_refl))).
  destruct H as [H|[]]. discriminate.
Qed.

Theorem file_path_differs_p9 : Differs contract___file_path_perm p9_file.
Proof.
  exists (two_on_one []), (0%Z, false).
  split; [exact I|]. split; [vm_compute; reflexivity|exact p9_file_refuses].
Qed.

(* P4: an access that the system logs, for a profile whose accesses are all logged, can be
   logged only where a profile was asked. The first way out asks none and leaves no
   record. *)
Definition p4_opened (x : FileCheck) (r : Z * bool) : Prop :=
  forall p q, In p (hk_profiles (fk_task x)) -> pf_mode p = MAudit ->
    In q (fk_request x) ->
    dc_logged (perm_decide p
      (hook_request (bare_path_hook (fk_request x)) (fk_task x)) KPath q) = true ->
    snd r = true.

Theorem file_path_differs_p4 : Differs contract___file_path_perm p4_opened.
Proof.
  exists {| fk_task := on_profiles [sample_profile MAudit]; fk_file := [default_of []];
            fk_same := true; fk_request := [PermR]; fk_denied := [] |}, (0%Z, false).
  split; [exact I|]. split; [vm_compute; reflexivity|]. intros H.
  discriminate (H (sample_profile MAudit) PermR (or_introl eq_refl) eq_refl
    (or_introl eq_refl) eq_refl).
Qed.

(* P8: success only if every profile of the task allows what is asked. A profile that
   is in the label of the file is not asked for bits that the file was not validated
   for, when the two labels differ: here one of a task of two profiles, the other of
   which is unconfined. *)
Definition second_free : Profile :=
  {| pf_id := default_of ["a"];
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := MUnconfined;
     pf_mediates := fun _ => true;
     pf_rules := fun _ => None |}.

Definition new_bits : FileCheck :=
  {| fk_task := on_profiles [sample_profile MEnforce; second_free];
     fk_file := [default_of []];
     fk_same := false;
     fk_request := [PermR];
     fk_denied := [PermR] |}.

Theorem file_path_differs_p8 :
  Differs contract___file_path_perm
    (fun (x : FileCheck) (r : Z * bool) =>
       hook_p8 (bare_path_hook (fk_request x)) (fk_task x) (fst r)).
Proof.
  exists new_bits, (0%Z, true). split; [exact I|]. split.
  - right. split; [reflexivity|]. split; [simpl; lia|].
    intros _ p [<-|[<-|[]]] H; [discriminate H|reflexivity].
  - intros H.
    destruct (H eq_refl eq_refl (sample_profile MEnforce) (or_introl eq_refl)) as [_ K].
    exact (K PermR (or_introl eq_refl) eq_refl).
Qed.

Theorem file_sock_differs_p9 :
  Differs contract___file_sock_perm
    (fun (x : SockCheck) (r : Z * bool) => p9_file (sk_check x) r).
Proof.
  exists (sock_on_one []), (0%Z, false).
  split; [exact I|]. split; [vm_compute; reflexivity|exact p9_file_refuses].
Qed.

(* What is asked of a socket file, by the rules for sockets. *)
Definition sock_file_hook (x : SockCheck) : HookSpec :=
  net_hook false true true (fk_request (sk_check x)) None.

(* P4 for a socket file: the first way out makes no check and leaves no record. *)
Theorem file_sock_differs_p4 :
  Differs contract___file_sock_perm
    (fun (x : SockCheck) (r : Z * bool) =>
       forall p q, In p (hk_profiles (fk_task (sk_check x))) -> pf_mode p = MAudit ->
         In q (fk_request (sk_check x)) ->
         dc_logged (perm_decide p (hook_request (sock_file_hook x) (fk_task (sk_check x)))
           KPath q) = true ->
         snd r = true).
Proof.
  exists {| sk_check := {| fk_task := on_profiles [sample_profile MAudit];
                           fk_file := [default_of []]; fk_same := true;
                           fk_request := [PermR]; fk_denied := [] |};
            sk_socket := true; sk_peer := fun _ => false |}, (0%Z, false).
  split; [exact I|]. split; [vm_compute; reflexivity|]. intros H.
  discriminate (H (sample_profile MAudit) PermR (or_introl eq_refl) eq_refl
    (or_introl eq_refl) eq_refl).
Qed.

(* P8 for a socket file, of a socket that is not bound to a path: the first way out lets
   through a task of which one profile is not in the label of the file, and asks that
   profile nothing. *)
Theorem file_sock_differs_p8 :
  Differs contract___file_sock_perm
    (fun (x : SockCheck) (r : Z * bool) =>
       sk_socket x = true ->
       unbound_p8 (sock_file_hook x) (fk_task (sk_check x)) (fst r)).
Proof.
  exists (sock_on_one []), (0%Z, false).
  split; [exact I|]. split; [vm_compute; reflexivity|]. intros H.
  destruct (H eq_refl eq_refl eq_refl eq_refl other_profile (or_intror (or_introl eq_refl)))
    as [_ K].
  exact (K PermR (or_introl eq_refl) eq_refl).
Qed.

(* P7: an unconfined task is refused nothing. The check of a path takes its buffer before
   it looks at a profile, and that of a socket asks the label of the file too, when bits
   were denied. *)
Definition by_unconfined (denied : list Perm) : FileCheck :=
  {| fk_task := on_profiles [sample_profile MUnconfined];
     fk_file := [default_of ["a"]];
     fk_same := false;
     fk_request := [PermR];
     fk_denied := denied |}.

Theorem file_path_differs_p7 :
  Differs contract___file_path_perm
    (fun (x : FileCheck) (r : Z * bool) => hook_p7 (fk_task x) (fst r)).
Proof.
  exists (by_unconfined [PermR]), (e_nomem, false). split; [exact I|].
  split; [left; reflexivity|].
  intros H. discriminate (H eq_refl).
Qed.

Theorem file_sock_differs_p7 :
  Differs contract___file_sock_perm
    (fun (x : SockCheck) (r : Z * bool) => hook_p7 (fk_task (sk_check x)) (fst r)).
Proof.
  exists {| sk_check := by_unconfined [PermR]; sk_socket := true;
            sk_peer := fun _ => false |}, (e_acces, true).
  split; [exact I|].
  split; [split; [unfold e_acces; simpl; lia|discriminate]|].
  intros H. discriminate (H eq_refl).
Qed.

(* The check of a file as a whole, on the states of the permission check. The
   context of the file is made by the checks that it went through: its opening,
   and each check that was added to it, for the same name. *)
Inductive ctx_from (s : CheckState) (nm : string) : list Profile * list Perm -> Prop :=
  | Cf_open (ps : list Profile) (rq : Request) :
      rq_name rq = nm ->
      (forall p, In p ps -> In (rq, p) (cs_implicit s)) ->
      ctx_from s nm (ps, rq_perms rq)
  | Cf_update (c : list Profile * list Perm) (ps : list Profile) (rq : Request) :
      ctx_from s nm c ->
      rq_name rq = nm ->
      (forall p, In p ps -> In (rq, p) (cs_implicit s)) ->
      ctx_from s nm (fst c ++ ps, snd c ++ rq_perms rq).

(* fp_null: the file is the null device of the system. *)
Record FilePerm : Type := {
  fp_state : CheckState;
  fp_ctx : list Profile * list Perm;
  fp_task : list Profile;
  fp_request : Request;
  fp_null : bool }.

Definition file_perm_pre (x : FilePerm) : Prop :=
  Reachable PermissionCheckSystem (fp_state x) /\
  ctx_from (fp_state x) (rq_name (fp_request x)) (fp_ctx x).

Definition nothing_denied (x : FilePerm) : bool :=
  forallb (fun p => mem_perm p (snd (fp_ctx x))) (rq_perms (fp_request x)).

Definition cached (x : FilePerm) : bool :=
  covered (map pf_id (fst (fp_ctx x)), map pf_id (fp_task x)).

(* The check that ends by the short cut: the label of the file is what the
   system calls its implicit label. *)
Definition short_cut (x : FilePerm) : CheckState :=
  let s := fp_state x in
  {| cs_order := cs_order s;
     cs_hooks := cs_hooks s;
     cs_implicit := cs_implicit s;
     cs_run := Some
       {| rn_task := fp_task x;
          rn_req := fp_request x;
          rn_dac := true;
          rn_todo := [];
          rn_phase := PhFinished true;
          rn_results := map (fun n => {| nr_ns := n;
                                         nr_route := ByImplicit;
                                         nr_ok := true |})
                          (nodup ns_dec (map prof_ns (fp_task x)));
          rn_log := [] |};
     cs_log := cs_log s |}.

(* The state after is given for the short cut only: the entry says of the other
   ways out what they return. *)
Definition file_perm_post (x : FilePerm) (r : Z * CheckState) : Prop :=
  if fp_null x then fst r = e_acces
  else if label_unconfined (fp_task x) || label_unconfined (fst (fp_ctx x))
  then fst r = 0%Z
  else if nothing_denied x && cached x then r = (0%Z, short_cut x)
  else (fst r <= 0)%Z.

(* ------------------------------------------------------------------ *)
(* A full check of one profile, as a run of the system.                *)

Definition ready (s : CheckState) : Prop :=
  Reachable PermissionCheckSystem s /\ cs_order s = [ModAppArmor] /\
  In (ModAppArmor, 0) (cs_hooks s) /\ no_check_running s.

Lemma members_one (p : Profile) : members (prof_ns p) [p] = [p].
Proof. unfold members. simpl. rewrite ns_eqb_refl. reflexivity. Qed.

Lemma full_check (s : CheckState) (rq : Request) (p : Profile) :
  ready s -> ob_explicit (rq_object rq) = None ->
  profile_passes rq KPath p = true -> ~ In (rq, p) (cs_implicit s) ->
  exists s', ready s' /\ cs_implicit s' = (rq, p) :: cs_implicit s.
Proof.
  intros [Hr [Ho [Hh Hn]]] Hx Hp Hi.
  set (r1 := start_run [p] rq true).
  set (s1 := with_run s r1 [] []).
  assert (R1 : Reachable PermissionCheckSystem s1).
  { apply (R_step PermissionCheckSystem s (AStart [p] rq true [ModAppArmor]));
      [exact Hr|].
    apply (CS_start s [p] rq true [ModAppArmor] 0);
      [|left; reflexivity|exact Hh|discriminate|exact Hn].
    unfold I2. simpl. rewrite Ho. apply Sub_take. apply Sub_nil. }
  set (r2 := set_phase r1 PhExplicit). set (s2 := with_run s1 r2 [] []).
  assert (R2 : Reachable PermissionCheckSystem s2).
  { apply (R_step PermissionCheckSystem s1 ACheckLabel); [exact R1|].
    apply (CS_label_miss s1 r1 (prof_ns p) []); [reflexivity|reflexivity|reflexivity|].
    intros H. apply Hi. apply (H p). apply members_in.
    split; [left; reflexivity|reflexivity]. }
  set (r3 := set_phase r2 PhPath). set (s3 := with_run s2 r3 [] []).
  assert (R3 : Reachable PermissionCheckSystem s3).
  { apply (R_step PermissionCheckSystem s2 ACheckExplicit); [exact R2|].
    apply (CS_explicit_miss s2 r2 (prof_ns p) []);
      [reflexivity|reflexivity|reflexivity|]. left. exact Hx. }
  eexists. split.
  - split; [apply (R_step PermissionCheckSystem s3 (ACheckPath Connected)); [exact R3|];
      apply (CS_path s3 r3 (prof_ns p) [] Connected); reflexivity|].
    split; [exact Ho|]. split; [exact Hh|].
    intros r H. injection H as <-. eexists. reflexivity.
  - transitivity (path_grants Connected r3 (prof_ns p) ++ cs_implicit s3);
      [reflexivity|].
    unfold path_grants. change (rn_task r3) with [p]. change (rn_req r3) with rq.
    rewrite members_one. unfold stack_passes. cbn [forallb]. rewrite Hp.
    reflexivity.
Qed.

(* A profile that allows one permission, and two requests for one file. *)
Definition allows_only (n : NsPath) (q : Perm) : Profile :=
  {| pf_id := default_of n;
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := MEnforce;
     pf_mediates := fun _ => true;
     pf_rules := fun _ => Some {| fr_owner := allow_entry [q];
                                  fr_other := allow_entry [q] |} |}.

Definition ask_file (q : Perm) : Request :=
  {| rq_class := ClFile;
     rq_name := "/f";
     rq_target := None;
     rq_perms := [q];
     rq_fsuid := 0;
     rq_object := {| ob_uid := 0; ob_explicit := None |};
     rq_forced := false |}.

Definition reader : Profile := allows_only [] PermR.
Definition writer : Profile := allows_only ["a"] PermW.

Lemma hooked_ready : ready (boot_state [(ModAppArmor, 0)]).
Proof.
  split; [exact hooked_reachable|]. split; [reflexivity|].
  split; [left; reflexivity|]. intros r H. discriminate.
Qed.

(* One task read the file, another wrote it. *)
Lemma read_then_written : exists s, Reachable PermissionCheckSystem s /\
  cs_implicit s = [(ask_file PermW, writer); (ask_file PermR, reader)].
Proof.
  destruct (full_check _ (ask_file PermR) reader hooked_ready eq_refl eq_refl)
    as [s1 [H1 E1]]; [intros H; destruct H|].
  destruct (full_check s1 (ask_file PermW) writer H1 eq_refl eq_refl)
    as [s2 [H2 E2]].
  - rewrite E1. intros [H|[]]. apply (f_equal (fun x => rq_perms (fst x))) in H.
    discriminate.
  - exists s2. split; [exact (proj1 H2)|]. rewrite E2, E1. reflexivity.
Qed.

(* The file then stands for both labels and for both permissions. *)
Definition both_ctx : list Profile * list Perm := ([reader; writer], [PermR; PermW]).

Lemma both_from (s : CheckState) :
  cs_implicit s = [(ask_file PermW, writer); (ask_file PermR, reader)] ->
  ctx_from s "/f" both_ctx.
Proof.
  intros E. apply (Cf_update s "/f" ([reader], [PermR]) [writer] (ask_file PermW)).
  - apply (Cf_open s "/f" [reader] (ask_file PermR)); [reflexivity|].
    intros p [<-|[]]. rewrite E. right. left. reflexivity.
  - reflexivity.
  - intros p [<-|[]]. rewrite E. left. reflexivity.
Qed.

Definition file_by (s : CheckState) (null : bool) : FilePerm :=
  {| fp_state := s;
     fp_ctx := both_ctx;
     fp_task := [reader];
     fp_request := ask_file PermW;
     fp_null := null |}.

Lemma file_perm_binds : RelatesBinds file_perm_pre file_perm_post.
Proof.
  destruct read_then_written as [s [Hr E]].
  exists (file_by s false), (0%Z, short_cut (file_by s false)), (file_by s true),
    (e_acces, s).
  split; [split; [exact Hr|exact (both_from s E)]|]. split; [reflexivity|].
  split; [split; [exact Hr|exact (both_from s E)]|]. split; [reflexivity|].
  intros H. discriminate.
Qed.

Definition contract_aa_file_perm : Contract :=
  relates 1 "aa_file_perm" FilePerm (Z * CheckState) file_perm_pre file_perm_post
    file_perm_binds.

(* P9, the invariant of the system on the state after: the label of the file
   grows with one check and its permissions with another, so that the short cut
   lets a profile through that no check allowed the access. *)
Theorem file_perm_differs_p9 :
  Differs contract_aa_file_perm
    (fun (x : FilePerm) (r : Z * CheckState) => short_cut_sound (snd r)).
Proof.
  destruct read_then_written as [s [Hr E]].
  exists (file_by s false), (0%Z, short_cut (file_by s false)).
  split; [split; [exact Hr|exact (both_from s E)]|]. split; [reflexivity|].
  intros H.
  destruct (H _ {| nr_ns := []; nr_route := ByImplicit; nr_ok := true |} eq_refl
    (or_introl eq_refl) eq_refl reader (or_introl eq_refl) eq_refl) as [Hin _].
  simpl in Hin. rewrite E in Hin. destruct Hin as [K|[K|[]]].
  - apply (f_equal (fun x => pf_id (snd x))) in K. discriminate.
  - apply (f_equal (fun x => rq_perms (fst x))) in K. discriminate.
Qed.

(* P7: an unconfined task is refused the null device. *)
Theorem file_perm_differs_p7 :
  Differs contract_aa_file_perm
    (fun (x : FilePerm) (r : Z * CheckState) =>
       label_unconfined (fp_task x) = true -> fst r = 0%Z).
Proof.
  destruct read_then_written as [s [Hr E]].
  exists {| fp_state := s; fp_ctx := both_ctx; fp_task := [sample_profile MUnconfined];
            fp_request := ask_file PermW; fp_null := true |}, (e_acces, s).
  split; [split; [exact Hr|exact (both_from s E)]|]. split; [reflexivity|].
  intros H. discriminate (H eq_refl).
Qed.

(* A profile whose accesses are all logged, which may read. It read the file once,
   by a full check, and asks to read it again. *)
Definition audited_reader : Profile :=
  {| pf_id := default_of [];
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := MAudit;
     pf_mediates := fun _ => true;
     pf_rules := fun _ => Some {| fr_owner := allow_entry [PermR];
                                  fr_other := allow_entry [PermR] |} |}.

Definition read_again (s : CheckState) : FilePerm :=
  {| fp_state := s;
     fp_ctx := ([audited_reader], [PermR]);
     fp_task := [audited_reader];
     fp_request := ask_file PermR;
     fp_null := false |}.

Lemma read_once : exists s, file_perm_pre (read_again s).
Proof.
  destruct (full_check _ (ask_file PermR) audited_reader hooked_ready eq_refl eq_refl)
    as [s [[Hr _] E]]; [intros H; destruct H|].
  exists s. split; [exact Hr|].
  apply (Cf_open s "/f" [audited_reader] (ask_file PermR)); [reflexivity|].
  intros p [<-|[]]. rewrite E. left. reflexivity.
Qed.

(* P4, the invariant of the system on the state after: every access of a profile in
   audit mode is logged. The short cut of the entry makes no check, and logs
   nothing. *)
Theorem file_perm_differs_p4 :
  Differs contract_aa_file_perm
    (fun (x : FilePerm) (r : Z * CheckState) => audit_logs_all (snd r)).
Proof.
  destruct read_once as [s Hs].
  exists (read_again s), (0%Z, short_cut (read_again s)).
  split; [exact Hs|]. split; [reflexivity|]. intros H.
  destruct (H _ true audited_reader PermR eq_refl eq_refl (or_introl eq_refl) eq_refl
    (or_introl eq_refl)) as [v [g [Hg _]]].
  destruct Hg.
Qed.

(* P8: a file that an unconfined task opened is let through for any task, and none of
   the profiles of a confined one is asked. *)
Definition read_unconfined (s : CheckState) : FilePerm :=
  {| fp_state := s;
     fp_ctx := ([sample_profile MUnconfined], [PermR]);
     fp_task := [sample_profile MEnforce];
     fp_request := ask_file PermR;
     fp_null := false |}.

Lemma unconfined_read : exists s, file_perm_pre (read_unconfined s).
Proof.
  destruct (full_check _ (ask_file PermR) (sample_profile MUnconfined) hooked_ready
    eq_refl eq_refl) as [s [[Hr _] E]]; [intros H; destruct H|].
  exists s. split; [exact Hr|].
  apply (Cf_open s "/f" [sample_profile MUnconfined] (ask_file PermR)); [reflexivity|].
  intros p [<-|[]]. rewrite E. left. reflexivity.
Qed.

Theorem file_perm_differs_p8 :
  Differs contract_aa_file_perm
    (fun (x : FilePerm) (r : Z * CheckState) =>
       fst r = 0%Z -> forall p, In p (fp_task x) ->
         profile_allows (fp_request x) KPath p).
Proof.
  destruct unconfined_read as [s Hs]. exists (read_unconfined s), (0%Z, s).
  split; [exact Hs|]. split; [reflexivity|]. intros H.
  destruct (H eq_refl (sample_profile MEnforce) (or_introl eq_refl)) as [_ K].
  exact (K PermR (or_introl eq_refl) eq_refl).
Qed.

(* P24: the access was granted before: each profile of the task, or one that it
   replaced, which has its name, is one that the file was validated for, and the
   file was validated for what is asked. *)
Definition granted_before (x : FilePerm) : Prop :=
  (forall p, In p (fp_task x) -> exists q, In q (fst (fp_ctx x)) /\ pf_id q = pf_id p) /\
  forall q, In q (rq_perms (fp_request x)) -> In q (snd (fp_ctx x)).

(* What was granted is not taken back, whatever the rules of the profiles are now.
   The null device, which is put in the place of a file, is no access that was
   granted. *)
Definition access_kept (x : FilePerm) (r : Z * CheckState) : Prop :=
  fp_null x = false -> granted_before x -> fst r = 0%Z.

Lemma granted_is_cached (x : FilePerm) :
  granted_before x -> nothing_denied x && cached x = true.
Proof.
  intros [H1 H2]. apply andb_true_iff. split.
  - apply forallb_forall. intros q Hq. apply mem_perm_in. exact (H2 q Hq).
  - unfold cached, covered. simpl. apply forallb_forall. intros i Hi.
    apply in_map_iff in Hi. destruct Hi as [p [<- Hp]].
    destruct (H1 p Hp) as [q [Hq E]]. apply mem_pid_in. rewrite <- E.
    apply in_map. exact Hq.
Qed.

Theorem file_perm_implies_p24 : Implies contract_aa_file_perm access_kept.
Proof.
  split.
  - intros x r _ Hr Hn Hg. simpl in Hr. unfold file_perm_post in Hr.
    rewrite Hn, (granted_is_cached x Hg) in Hr.
    destruct (label_unconfined (fp_task x) || label_unconfined (fst (fp_ctx x)));
      [exact Hr|]. rewrite Hr. reflexivity.
  - destruct read_once as [s Hs]. exists (read_again s), (e_acces, s).
    split; [exact Hs|]. intros H.
    assert (G : granted_before (read_again s)).
    { split; [intros p Hp; exists p; split; [exact Hp|reflexivity]|intros q Hq; exact Hq]. }
    discriminate (H eq_refl G).
Qed.

(* The hooks of an open file: the mask that each asks, and the result of the
   check of the file for a mask. *)
Definition contract_common_file_perm : Contract :=
  functional 1 "common_file_perm" ((list Perm -> Z) * list Perm) Z
    (fun x => fst x (snd x))
    (varies_on _ (fun _ => 0%Z, []) (fun _ => e_acces, []) (Z.eqb 0) eq_refl eq_refl).
Definition contract_apparmor_file_permission : Contract :=
  functional 1 "apparmor_file_permission" ((list Perm -> Z) * list Perm) Z
    (fun x => fst x (snd x))
    (varies_on _ (fun _ => 0%Z, []) (fun _ => e_acces, []) (Z.eqb 0) eq_refl eq_refl).
Definition contract_apparmor_file_lock : Contract :=
  functional 1 "apparmor_file_lock" ((list Perm -> Z) * bool) Z
    (fun x => fst x (PermK :: if snd x then [PermW] else []))
    (varies_on _ (fun _ => 0%Z, true) (fun _ => e_acces, true) (Z.eqb 0)
       eq_refl eq_refl).

(* The protection asked: read, write, execute; the mapping is private. *)
Record MapIn : Type := {
  mp_check : option (list Perm -> Z);
  mp_read : bool;
  mp_write : bool;
  mp_exec : bool;
  mp_private : bool }.

Definition map_mask (x : MapIn) : list Perm :=
  (if mp_read x then [PermR] else []) ++
  (if mp_write x && negb (mp_private x) then [PermW] else []) ++
  (if mp_exec x then [PermM] else []).

(* No file, or a file without a context: nothing is asked. *)
Definition map_result (x : MapIn) : Z :=
  match mp_check x with
  | Some f => f (map_mask x)
  | None => 0%Z
  end.

Definition writes_only (l : list Perm) : Z := if mem_perm PermW l then e_acces else 0%Z.

Definition map_in (private : bool) : MapIn :=
  {| mp_check := Some writes_only; mp_read := true; mp_write := true; mp_exec := false;
     mp_private := private |}.

Definition contract_common_mmap : Contract :=
  functional 1 "common_mmap" MapIn Z map_result
    (varies_on _ (map_in true) (map_in false) (Z.eqb 0) eq_refl eq_refl).
Definition contract_apparmor_mmap_file : Contract :=
  functional 1 "apparmor_mmap_file" MapIn Z map_result
    (varies_on _ (map_in true) (map_in false) (Z.eqb 0) eq_refl eq_refl).
Definition contract_apparmor_file_mprotect : Contract :=
  functional 1 "apparmor_file_mprotect" MapIn Z map_result
    (varies_on _ (map_in true) (map_in false) (Z.eqb 0) eq_refl eq_refl).

(* The opening: the check of the path; an exec, whose permissions are fixed; and
   the permissions that the file is then said to be validated for, whatever the
   check returned. *)
Record OpenIn : Type := {
  on_hook : HookIn;
  on_exec : bool;
  on_mode : OpenMode }.

(* The permissions that the opening is for. *)
Definition exec_perms : list Perm := [PermX; PermR; PermM].

Definition opened_perms (x : OpenIn) : list Perm :=
  if on_exec x then exec_perms else file_perms (on_mode x).

(* The last part of the result: the check of the path was made, in which the rules are
   looked at and the access is logged. An exec is let through before it. *)
Definition open_post (x : OpenIn) (r : Z * option (list Perm) * bool) : Prop :=
  if hk_outside (on_hook x) then r = (0%Z, None, false)
  else if on_exec x then r = (0%Z, Some exec_perms, false)
  else if label_unconfined (hk_profiles (on_hook x)) then r = (0%Z, None, false)
  else hook_post (path_hook true (file_perms (on_mode x))) (on_hook x) (fst (fst r)) /\
       snd (fst r) = Some (file_perms (on_mode x)) /\ snd r = true.

Definition open_by (m : Mode) (exec : bool) : OpenIn :=
  {| on_hook := on_profiles [sample_profile m]; on_exec := exec; on_mode := read_mode |}.

Lemma open_refused : open_post (open_by MEnforce false) (e_acces, Some [PermR], true).
Proof.
  split; [|split; reflexivity].
  split; [unfold e_acces; simpl; lia|]. split; [discriminate|].
  split; discriminate.
Qed.

Lemma open_binds : RelatesBinds any_input open_post.
Proof.
  exists (open_by MUnconfined false), (0%Z, None, false), (open_by MEnforce false),
    (e_acces, Some [PermR], true).
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  split; [exact open_refused|]. intros [_ [H _]]. discriminate.
Qed.

Definition contract_apparmor_file_open : Contract :=
  relates 1 "apparmor_file_open" OpenIn (Z * option (list Perm) * bool) any_input open_post
    open_binds.

(* P7: an unconfined label opens every file. *)
Theorem file_open_implies_p7 :
  Implies contract_apparmor_file_open
    (fun (x : OpenIn) (r : Z * option (list Perm) * bool) =>
       hook_p7 (on_hook x) (fst (fst r))).
Proof.
  split.
  - intros x r _ H Hu. simpl in H. unfold open_post in H. rewrite Hu in H.
    destruct (hk_outside (on_hook x)); [rewrite H; reflexivity|].
    destruct (on_exec x); rewrite H; reflexivity.
  - exists (open_by MUnconfined false), (e_acces, None, false).
    split; [exact I|exact hook_p7_refuses].
Qed.

(* P8: the opening succeeds only if every profile of the task allows what the file is
   opened for. The opening for an exec succeeds, and asks no profile. *)
Theorem file_open_differs_p8 :
  Differs contract_apparmor_file_open
    (fun (x : OpenIn) (r : Z * option (list Perm) * bool) =>
       hook_p8 (path_hook true (opened_perms x)) (on_hook x) (fst (fst r))).
Proof.
  exists (open_by MEnforce true), (0%Z, Some exec_perms, false).
  split; [exact I|]. split; [reflexivity|].
  apply (hook_p8_refuses (path_hook true exec_perms)); [reflexivity|discriminate].
Qed.

(* P4: what the system logs of a profile whose accesses are all logged is logged by the
   check of the path. The way out for an exec comes before it, and leaves no record. *)
Theorem file_open_differs_p4 :
  Differs contract_apparmor_file_open
    (fun (x : OpenIn) (r : Z * option (list Perm) * bool) =>
       hk_outside (on_hook x) = false ->
       forall p q, In p (hk_profiles (on_hook x)) -> pf_mode p = MAudit ->
         In q (opened_perms x) ->
         dc_logged (perm_decide p
           (hook_request (path_hook true (opened_perms x)) (on_hook x)) KPath q) = true ->
         snd r = true).
Proof.
  exists (open_by MAudit true), (0%Z, Some exec_perms, false).
  split; [exact I|]. split; [reflexivity|]. intros H.
  discriminate (H eq_refl (sample_profile MAudit) PermX (or_introl eq_refl) eq_refl
    (or_introl eq_refl) eq_refl).
Qed.

(* P9: the short cut trusts what is stored with the file, so that what is stored
   is what a check allowed to every profile of the task. *)
Theorem file_open_differs_p9 :
  Differs contract_apparmor_file_open
    (fun (x : OpenIn) (r : Z * option (list Perm) * bool) =>
       forall perms, snd (fst r) = Some perms ->
         fst (fst r) = 0%Z /\
         forall p, In p (hk_profiles (on_hook x)) ->
           profile_allows (hook_request (path_hook true perms) (on_hook x)) KPath p).
Proof.
  exists (open_by MEnforce false), (e_acces, Some [PermR], true).
  split; [exact I|]. split; [exact open_refused|]. intros H.
  destruct (H _ eq_refl) as [E _]. discriminate.
Qed.

(* A socket file: the inode, the private data and the socket are there, and the
   family is the unix one. *)
Definition contract___is_unix_file : Contract :=
  functional 8 "__is_unix_file" (bool * bool * bool) bool
    (fun x => fst (fst x) && snd (fst x) && snd x)
    (varies_on _ (true, true, true) (true, true, false) (fun b => b) eq_refl eq_refl).

(* The peer and the last one seen, the label of the socket, that of the
   subject. *)
Definition contract___unix_needs_revalidation : Contract :=
  functional 8 "__unix_needs_revalidation"
    (option nat * option nat * list ProfileId * list ProfileId) bool
    (fun x => let '(peer, seen, sock, l) := x in
              negb (match peer, seen with
                    | Some a, Some b => Nat.eqb a b
                    | None, None => true
                    | _, _ => false
                    end) || negb (covered (sock, l)))
    (varies_on _ (Some 1, None, [], []) (None, None, [], []) (fun b => b)
       eq_refl eq_refl).

(* P9: the check of an open socket is skipped, no validation being needed, only when the
   label of the subject is a subset of that of the socket. *)
Theorem revalidation_implies_p9 :
  Implies contract___unix_needs_revalidation
    (fun (x : option nat * option nat * list ProfileId * list ProfileId) (r : bool) =>
       r = false -> incl (snd x) (snd (fst x))).
Proof.
  split.
  - intros [[[p q] sock] l] r _ Hr E. simpl in Hr. rewrite Hr in E.
    apply orb_false_iff in E. destruct E as [_ E]. apply negb_false_iff in E.
    exact (covered_incl sock l E).
  - exists (None, None, [], [default_of []]), false. split; [exact I|]. intros H.
    destruct (H eq_refl (default_of []) (or_introl eq_refl)).
Qed.

(* The number of the descriptor. *)
Definition contract_get_next_file : Contract :=
  functional 8 "get_next_file" nat nat S (varies_on _ 0 1 (Nat.eqb 1) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* The handles that go with an exec.                                   *)

(* What an open file is checked with, for the new label. fv_unconfined: the
   profiles that are unconfined. *)
Record FileView : Type := {
  fv_policy : DelPolicy;
  fv_objects : nat -> option DObject;
  fv_task : nat;
  fv_subject : Subject;
  fv_unconfined : ProfileId -> bool }.

(* The check of an open file refuses one on the null device; it lets the access
   through when the label of the subject or that of the file is unconfined, before
   anything is looked up. *)
Definition file_unconfined (v : FileView) (h : Handle) : bool :=
  negb (is_nil (hd_label h)) && forallb (fv_unconfined v) (hd_label h).

Definition subject_unconfined (v : FileView) : bool :=
  forallb (fv_unconfined v) (sj_label (fv_subject v)).

Definition file_allowed (v : FileView) (h : Handle) : bool :=
  match hd_object h with
  | None => false
  | Some _ =>
      subject_unconfined v || file_unconfined v h ||
      keeps_handle (fv_policy v) (fv_objects v) (fv_subject v) h
  end.

(* ih_null: the null device could be opened. Without it the descriptor is
   closed. *)
Record InheritIn : Type := {
  ih_view : FileView;
  ih_handles : list Handle;
  ih_null : bool }.

Definition allowed_handle (x : InheritIn) (h : Handle) : bool :=
  negb (Nat.eqb (hd_task h) (fv_task (ih_view x))) || file_allowed (ih_view x) h.

(* The handle on the null device, under the same number. *)
Definition on_null (h : Handle) : Handle :=
  {| hd_task := hd_task h;
     hd_id := hd_id h;
     hd_object := None;
     hd_how := hd_how h;
     hd_label := [] |}.

Definition inherited (x : InheritIn) : list Handle :=
  if ih_null x
  then map (fun h => if allowed_handle x h then h else on_null h) (ih_handles x)
  else filter (allowed_handle x) (ih_handles x).

Definition handle_with (l : list ProfileId) : Handle :=
  {| hd_task := 0;
     hd_id := 0;
     hd_object := Some 0;
     hd_how := HOpened;
     hd_label := l |}.

Definition closed_view : FileView :=
  {| fv_policy := closed_rules;
     fv_objects := fun _ => Some {| do_path := "/f"; do_implicit := [];
                                    do_explicit := None |};
     fv_task := 0;
     fv_subject := sample_subject;
     fv_unconfined := fun p => pid_eqb p (unconfined_of (pid_ns p)) |}.

Definition inherit_with (l : list ProfileId) (null : bool) : InheritIn :=
  {| ih_view := closed_view; ih_handles := [handle_with l]; ih_null := null |}.

Definition contract_aa_inherit_files : Contract :=
  functional 8 "aa_inherit_files" InheritIn (list Handle) inherited
    (varies_on _ (inherit_with [] false) (inherit_with [] true) is_nil
       eq_refl eq_refl).

(* P54: a handle of the task that is left on an object is one that the new
   label may open, or whose open file is labelled for all its profiles. *)
Definition handle_right (v : FileView) (h : Handle) : Prop :=
  forall o, hd_object h = Some o ->
    exists ob, fv_objects v o = Some ob /\
      (open_allowed (fv_policy v) (fv_subject v) ob = true \/
       incl (sj_label (fv_subject v)) (hd_label h)).

Definition p54_holds (x : InheritIn) (r : list Handle) : Prop :=
  forall h, In h r -> hd_task h = fv_task (ih_view x) -> handle_right (ih_view x) h.

(* A handle that an unconfined task opened, which the new label may not open. *)
Lemma unconfined_handle_wrong :
  ~ handle_right closed_view (handle_with [unconfined_of []]).
Proof.
  intros H. destruct (H 0 eq_refl) as [ob [Hob [K|K]]].
  - injection Hob as <-. discriminate.
  - destruct (K (default_of []) (or_introl eq_refl)) as [E|[]]. discriminate.
Qed.

Theorem inherit_differs_p54 : Differs contract_aa_inherit_files p54_holds.
Proof.
  exists (inherit_with [unconfined_of []] true), [handle_with [unconfined_of []]].
  split; [exact I|]. split; [vm_compute; reflexivity|]. intros H.
  exact (unconfined_handle_wrong (H _ (or_introl eq_refl) eq_refl)).
Qed.

(* The terminal: none, one without an open file, or one with its first open
   file, which is checked. It stays that of the task. *)
Definition contract_revalidate_tty : Contract :=
  functional 8 "revalidate_tty" (FileView * option (option Handle)) bool
    (fun x => match snd x with
              | Some (Some h) => file_allowed (fst x) h
              | Some None => true
              | None => false
              end)
    (varies_on _ (closed_view, Some None) (closed_view, Some (Some (handle_with [])))
       (fun b => b) eq_refl eq_refl).

Theorem revalidate_tty_differs_p54 :
  Differs contract_revalidate_tty
    (fun (x : FileView * option (option Handle)) (r : bool) =>
       r = true -> forall h, snd x = Some (Some h) -> handle_right (fst x) h).
Proof.
  exists (closed_view, Some (Some (handle_with [unconfined_of []]))), true.
  split; [exact I|]. split; [vm_compute; reflexivity|]. intros H.
  exact (unconfined_handle_wrong (H eq_refl _ eq_refl)).
Qed.

(* A file that is received: its handle and its mode, with the label of the receiver
   and the rules; and the answer of the check of the file for a mask, when it
   comes to that. rv_check is asked only when neither the null device nor an
   unconfined label, of the receiver or of the file, ends the check of an open
   file before. *)
Record ReceiveIn : Type := {
  rv_view : FileView;
  rv_handle : Handle;
  rv_mode : OpenMode;
  rv_check : list Perm -> Z }.

Definition receive_result (x : ReceiveIn) : Z :=
  let v := rv_view x in
  match hd_object (rv_handle x) with
  | None => e_acces
  | Some _ =>
      if subject_unconfined v || file_unconfined v (rv_handle x)
      then 0%Z else rv_check x (file_perms (rv_mode x))
  end.

Definition receive_of (l : list ProfileId) : ReceiveIn :=
  {| rv_view := closed_view; rv_handle := handle_with l; rv_mode := read_mode;
     rv_check := fun _ => e_acces |}.

Definition contract_apparmor_file_receive : Contract :=
  functional 1 "apparmor_file_receive" ReceiveIn Z receive_result
    (varies_on _ (receive_of [unconfined_of []]) (receive_of []) (Z.eqb 0)
       eq_refl eq_refl).

(* P54 where a handle is passed: the receiver gets it on the object only when it is
   allowed the object, or the open file is labelled for it. One that an unconfined
   task opened is received without a look at the rules. *)
Theorem file_receive_differs_p54 :
  Differs contract_apparmor_file_receive
    (fun (x : ReceiveIn) (r : Z) => r = 0%Z -> handle_right (rv_view x) (rv_handle x)).
Proof.
  exists (receive_of [unconfined_of []]), 0%Z.
  split; [exact I|]. split; [vm_compute; reflexivity|]. intros H.
  exact (unconfined_handle_wrong (H eq_refl)).
Qed.

(* The commit of the credentials of an exec: both labels share their proxy; the
   new one is unconfined; the open files. Unless one of the two holds the files
   are checked, the signal of the death of the parent is cleared and the limits
   change: the first part of the result; the second is the handles after. *)
Definition committed_files (x : bool * bool * InheritIn) : bool * list Handle :=
  if fst (fst x) || snd (fst x) then (false, ih_handles (snd x))
  else (true, inherited (snd x)).

Definition contract_apparmor_bprm_committing_creds : Contract :=
  functional 6 "apparmor_bprm_committing_creds" (bool * bool * InheritIn)
    (bool * list Handle) committed_files
    (varies_on _ (false, false, inherit_with [] true) (true, false, inherit_with [] true)
       fst eq_refl eq_refl).

(* P54: nothing is checked when the label is only a newer version of the old
   one. *)
Theorem committing_differs_p54 :
  Differs contract_apparmor_bprm_committing_creds
    (fun (x : bool * bool * InheritIn) (r : bool * list Handle) =>
       p54_holds (snd x) (snd r)).
Proof.
  exists (true, false, inherit_with [] true), (false, [handle_with []]).
  split; [exact I|]. split; [reflexivity|]. intros H.
  destruct (H _ (or_introl eq_refl) eq_refl 0 eq_refl) as [ob [Hob [K|K]]].
  - injection Hob as <-. discriminate.
  - destruct (K (default_of []) (or_introl eq_refl)).
Qed.

(* ------------------------------------------------------------------ *)
(* Signals and unix messages.                                          *)

Definition is_send (a : CommAction) : Prop := exists x y c, a = XSend x y c.

(* A signal: the subject that sends it and the one it is for; and what the check of one
   profile reads, for the signal that is sent: the mode of each profile, whether its rules
   mediate signals, and the permissions of the state that the signal and a profile of the
   label of the other end lead to. *)
Record SignalIn : Type := {
  sg_from : nat;
  sg_to : nat;
  sg_mode : ProfileId -> PMode;
  sg_audit : ProfileId -> AudMode;
  sg_mediates : ProfileId -> bool;
  sg_perms : ProfileId -> ProfileId -> AaPerms }.

(* The request of profile p about profile q: to send on one side, to receive on the
   other. *)
Definition signal_check (x : SignalIn) (p q : ProfileId) (perm : Perm) : ClassCheck :=
  {| cc_mediated := sg_mediates x p;
     cc_perm := {| pi_mode := sg_mode x p;
                   pi_audit := sg_audit x p;
                   pi_perms := sg_perms x p q;
                   pi_request := [perm] |} |}.

(* The answer of profile_signal_perm. *)
Definition signal_lets (x : SignalIn) (p q : ProfileId) (perm : Perm) : bool :=
  Z.eqb 0 (fst (class_check true (signal_check x p q perm))).

(* The policy of the state is what these checks answer for the two labels: it is the one
   that the rules above stand for, and no case is left out. *)
Definition signal_pre (x : SignalIn) (s : CommState) : Prop :=
  forall p q, In p (cx_subject s (sg_from x)) -> In q (cx_subject s (sg_to x)) ->
    cm_send (cx_policy s) p ChSignal q = signal_lets x p q PermSend /\
    cm_receive (cx_policy s) q ChSignal p = signal_lets x q p PermReceive.

(* The signal goes when the profiles of both ends let it. *)
Definition signal_rel (x : SignalIn) (s s' : CommState) (r : Z) : Prop :=
  let from := cx_subject s (sg_from x) in
  let to := cx_subject s (sg_to x) in
  let ok := cross_ok (cx_policy s) ChSignal from to in
  (r = 0%Z /\ ok = true /\ s' = deliver s ChSignal from to) \/
  ((r < 0)%Z /\ ok = false /\ s' = s).

Lemma signal_sound (x : SignalIn) (s s' : CommState) (r : Z) :
  Reachable CrossCheckSystem s -> signal_pre x s -> signal_rel x s s' r ->
  Steps CrossCheckSystem is_send s s'.
Proof.
  intros _ _ [[_ [_ ->]]|[_ [_ ->]]]; [|apply S_refl].
  apply (S_tail CrossCheckSystem is_send s s _ (XSend (sg_from x) (sg_to x) ChSignal));
    [apply S_refl|repeat eexists|]. exact (XS_send s (sg_from x) (sg_to x) ChSignal).
Qed.

Lemma send_narrows : exists a, ~ is_send a.
Proof. exists (XPolicy closed_policy). intros [x [y [c H]]]. discriminate. Qed.

Lemma closed_reachable : Reachable CrossCheckSystem (sample_comm []).
Proof. apply R_init. repeat split. Qed.

(* A signal from the first subject to the second, all profiles being in enforce mode with
   the same permissions. *)
Definition signal_with (ps : AaPerms) : SignalIn :=
  {| sg_from := 0; sg_to := 1; sg_mode := fun _ => PmEnforce;
     sg_audit := fun _ => AmNormal; sg_mediates := fun _ => true;
     sg_perms := fun _ _ => ps |}.

Lemma closed_pre : signal_pre (signal_with null_perms) (sample_comm []).
Proof. intros p q _ _. split; reflexivity. Qed.

Lemma closed_signal :
  signal_rel (signal_with null_perms) (sample_comm []) (sample_comm []) e_acces.
Proof. right. split; [reflexivity|]. split; reflexivity. Qed.

Lemma signal_sat : exists x s s' r, Reachable CrossCheckSystem s /\ signal_pre x s /\
  signal_rel x s s' r.
Proof.
  exists (signal_with null_perms), (sample_comm []), (sample_comm []), e_acces.
  split; [exact closed_reachable|]. split; [exact closed_pre|exact closed_signal].
Qed.

Definition open_comm : CommState :=
  {| cx_policy := {| cm_send := fun _ _ _ => true; cm_receive := fun _ _ _ => true |};
     cx_subject := fun _ => [default_of ns_root];
     cx_channel := fun _ => None;
     cx_handles := [];
     cx_delivered := [] |}.

Definition open_delivered : CommState :=
  deliver open_comm ChSignal [default_of ns_root] [default_of ns_root].

Lemma open_reachable : Reachable CrossCheckSystem open_comm.
Proof. apply R_init. repeat split. Qed.

Lemma open_signal (ps : AaPerms) : signal_rel (signal_with ps) open_comm open_delivered 0%Z.
Proof. left. split; [reflexivity|split; reflexivity]. Qed.

Lemma signal_binds :
  PerformsBinds CrossCheckSystem is_send signal_pre signal_rel.
Proof.
  right. exists (signal_with all_perms), open_comm, open_delivered, 0%Z,
    (signal_with null_perms), (sample_comm []), (sample_comm []), e_acces.
  split; [exact open_reachable|]. split; [intros p q _ _; split; reflexivity|].
  split; [apply open_signal|].
  split; [exact closed_reachable|]. split; [exact closed_pre|]. split; [exact closed_signal|].
  intros [[_ [H _]]|[H _]]; discriminate.
Qed.

Definition contract_aa_may_signal : Contract :=
  performs 7 "aa_may_signal" CrossCheckSystem SignalIn Z is_send signal_pre signal_rel
    signal_sound send_narrows signal_sat signal_binds.
Definition contract_apparmor_task_kill : Contract :=
  performs 7 "apparmor_task_kill" CrossCheckSystem SignalIn Z is_send signal_pre signal_rel
    signal_sound send_narrows signal_sat signal_binds.

(* The signal, the bounds of the real-time signals, the base they are mapped
   to, and the table for the others. *)
Definition signal_number (x : nat * (nat * nat) * nat * list nat) : option nat :=
  let '(n, (lo, hi), base, table) := x in
  if Nat.ltb hi n then None
  else if Nat.leb lo n then Some (n - lo + base)
  else nth_error table n.

Definition contract_map_signal_num : Contract :=
  functional 7 "map_signal_num" (nat * (nat * nat) * nat * list nat) (option nat)
    signal_number
    (varies_on _ (40, (32, 64), 128, []) (70, (32, 64), 128, []) is_some
       eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Tracing.                                                            *)

Definition contract_profile_ptrace_perm : Contract :=
  functional 7 "profile_ptrace_perm" PermIn Outcome do_perms
    (varies_on _ (ask_read PmEnforce AmNormal all_perms)
       (ask_read PmEnforce AmNormal null_perms) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl).

(* P7: the entry has no way out for an unconfined profile, whose rules are asked. *)
Theorem ptrace_perm_differs_p7 :
  Differs contract_profile_ptrace_perm
    (fun (x : PermIn) (r : Outcome) =>
       label_unconfined [as_profile true x] = true -> fst r = 0%Z).
Proof. exact do_perms_differs_p7. Qed.

(* P4: with every access audited, each request is logged. *)
Theorem ptrace_perm_implies_p4 : Implies contract_profile_ptrace_perm p4_holds.
Proof. exact do_perms_implies_p4. Qed.

(* The tracer is unconfined; then the check of the profile of the tracee. *)
Definition contract_profile_tracee_perm : Contract :=
  functional 7 "profile_tracee_perm" (bool * ClassCheck) Outcome
    (fun x => if fst x then (0%Z, None) else class_check true (snd x))
    (varies_on _ (true, mediated_read PmEnforce null_perms)
       (false, mediated_read PmEnforce null_perms) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl).

(* P12: an unconfined tracer is let through by a tracee whose class is mediated
   and has no rule. *)
Theorem tracee_differs_p12 :
  Differs contract_profile_tracee_perm
    (fun (x : bool * ClassCheck) (r : Outcome) => p12_holds (snd x) r).
Proof.
  exists (true, mediated_read PmEnforce null_perms), (0%Z, None).
  split; [exact I|]. split; [reflexivity|]. intros [_ H].
  apply H; [reflexivity|discriminate| |reflexivity].
  intros p [<-|[]]. reflexivity.
Qed.

(* P4: an unconfined tracer, or a class that is not mediated, is let through before any
   audit, with every access audited too. *)
Theorem tracee_differs_p4 :
  Differs contract_profile_tracee_perm
    (fun (x : bool * ClassCheck) (r : Outcome) => p4_class (snd x) r).
Proof.
  exists (false, unmediated_read), (0%Z, None).
  split; [exact I|]. split; [reflexivity|exact unmediated_unlogged].
Qed.

(* P7 for the profile of the tracee: an unconfined one refuses nothing. *)
Theorem tracee_implies_p7 :
  Implies contract_profile_tracee_perm
    (fun (x : bool * ClassCheck) (r : Outcome) => p7_class (snd x) r).
Proof.
  split.
  - intros [u c] r _ Hr. simpl in Hr. destruct u; [rewrite Hr; intros _; reflexivity|].
    exact (gated_class_p7 c r Hr).
  - exists (false, mediated_read PmUnconfined null_perms), (e_acces, None).
    split; [exact I|exact class_p7_refuses].
Qed.

(* For a class that is not mediated: the tracee has the label of the tracer, or
   the answer for the capability decides. *)
Record TracerCheck : Type := {
  tk_class : ClassCheck;
  tk_same : bool;
  tk_capable : Z }.

Definition tracer_check (x : TracerCheck) : Outcome :=
  let i := cc_perm (tk_class x) in
  if mode_is (pi_mode i) PmUnconfined then (0%Z, None)
  else if cc_mediated (tk_class x) then do_perms i
  else if tk_same x then (0%Z, None)
  else fst (audit_result (auto_audit (pi_mode i) (pi_audit i) (tk_capable x))).

Definition tracer_of (capable : Z) : TracerCheck :=
  {| tk_class := {| cc_mediated := false;
                    cc_perm := ask_read PmEnforce AmNormal null_perms |};
     tk_same := false;
     tk_capable := capable |}.

Definition contract_profile_tracer_perm : Contract :=
  functional 7 "profile_tracer_perm" TracerCheck Outcome tracer_check
    (varies_on _ (tracer_of 0%Z) (tracer_of e_perm) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl).

(* P7 for the profile of a tracer: an unconfined one refuses nothing. *)
Theorem tracer_implies_p7 :
  Implies contract_profile_tracer_perm
    (fun (x : TracerCheck) (r : Outcome) => p7_class (tk_class x) r).
Proof.
  split.
  - intros x r _ Hr H. apply unconfined_mode in H. simpl in Hr. subst r.
    unfold tracer_check. rewrite H. reflexivity.
  - exists {| tk_class := mediated_read PmUnconfined null_perms; tk_same := false;
              tk_capable := 0 |}, (e_acces, None).
    split; [exact I|exact class_p7_refuses].
Qed.

(* P4: for a class that is not mediated, a tracee with the label of the tracer is let
   through before any audit, with every access audited too. *)
Theorem tracer_differs_p4 :
  Differs contract_profile_tracer_perm
    (fun (x : TracerCheck) (r : Outcome) => p4_class (tk_class x) r).
Proof.
  exists {| tk_class := unmediated_read; tk_same := true; tk_capable := 0 |}, (0%Z, None).
  split; [exact I|]. split; [reflexivity|exact unmediated_unlogged].
Qed.

(* P12: a class that is not mediated is ignored. *)
Theorem tracer_differs_p12 :
  Differs contract_profile_tracer_perm
    (fun (x : TracerCheck) (r : Outcome) => p12_holds (tk_class x) r).
Proof.
  exists (tracer_of e_perm), (e_perm, Some AuDenied).
  split; [exact I|]. split; [reflexivity|]. intros [H _].
  specialize (H PermR eq_refl). discriminate.
Qed.

(* Each profile of the label of the tracer, with what its check reads, for the request;
   and each profile of the label of the tracee, for the request on its side. *)
Record TraceIn : Type := {
  tc_tracers : list TracerCheck;
  tc_tracees : list ClassCheck }.

Definition tracer_unconfined (x : TraceIn) : bool :=
  forallb (fun c => mode_is (pi_mode (cc_perm (tk_class c))) PmUnconfined) (tc_tracers x).

(* The two checks above, that of the tracee letting an unconfined tracer through. *)
Definition trace_ok (x : TraceIn) : bool :=
  forallb (fun c => Z.eqb 0 (fst (tracer_check c))) (tc_tracers x) &&
  forallb (fun c => tracer_unconfined x || Z.eqb 0 (fst (class_check true c)))
    (tc_tracees x).

(* Which error comes back when several checks fail is not said. *)
Definition trace_post (x : TraceIn) (r : Z) : Prop :=
  (r <= 0)%Z /\ (r = 0%Z <-> trace_ok x = true).

Definition trace_by (c : TracerCheck) : TraceIn :=
  {| tc_tracers := [c]; tc_tracees := [] |}.

Lemma trace_binds : RelatesBinds any_input trace_post.
Proof.
  exists (trace_by (tracer_of 0%Z)), 0%Z, (trace_by (tracer_of e_perm)), e_acces.
  split; [exact I|]. split; [split; [lia|split; reflexivity]|]. split; [exact I|].
  split; [split; [unfold e_acces; lia|split; discriminate]|].
  intros [_ [H _]]. discriminate (H eq_refl).
Qed.

Definition contract_aa_may_ptrace : Contract :=
  relates 7 "aa_may_ptrace" TraceIn Z any_input trace_post trace_binds.
Definition contract_apparmor_ptrace_access_check : Contract :=
  relates 7 "apparmor_ptrace_access_check" TraceIn Z any_input trace_post trace_binds.
Definition contract_apparmor_ptrace_traceme : Contract :=
  relates 7 "apparmor_ptrace_traceme" TraceIn Z any_input trace_post trace_binds.

(* The profiles of an unconfined label, each given by its mode and permissions. *)
Lemma unconfined_modes {A : Type} (f : A -> bool) (g : A -> PermIn) (l : list A) :
  label_unconfined (map (fun x => as_profile (f x) (g x)) l) = true ->
  forall x, In x l -> pi_mode (g x) = PmUnconfined.
Proof.
  intros H x Hx. unfold label_unconfined in H. rewrite forallb_forall in H.
  specialize (H _ (in_map (fun y => as_profile (f y) (g y)) l x Hx)).
  apply (unconfined_mode (f x)). unfold label_unconfined. cbn [forallb].
  rewrite H. reflexivity.
Qed.

(* P7: an unconfined tracer is refused nothing: its own profiles let it through, and so
   do those of the tracee. *)
Definition trace_p7 (x : TraceIn) (r : Z) : Prop :=
  label_unconfined (map (fun c => as_profile (cc_mediated (tk_class c))
                                    (cc_perm (tk_class c))) (tc_tracers x)) = true ->
  r = 0%Z.

Theorem may_ptrace_implies_p7 : Implies contract_aa_may_ptrace trace_p7.
Proof.
  split.
  - intros x r _ [_ H] Hu. apply H.
    pose proof (unconfined_modes _ (fun c => cc_perm (tk_class c)) _ Hu) as U.
    unfold trace_ok. apply andb_true_iff. split; apply forallb_forall.
    + intros c Hc. unfold tracer_check. rewrite (U c Hc). reflexivity.
    + intros c _. apply orb_true_iff. left. unfold tracer_unconfined.
      apply forallb_forall. intros d Hd. rewrite (U d Hd). reflexivity.
  - exists (trace_by {| tk_class := mediated_read PmUnconfined null_perms;
                        tk_same := false; tk_capable := 0 |}), e_acces.
    split; [exact I|]. intros H. discriminate (H eq_refl).
Qed.

(* P8: success only if every profile of the tracer allows the request. A complain bit of
   the policy itself lets through what the system denies. *)
Theorem may_ptrace_differs_p8 :
  Differs contract_aa_may_ptrace
    (fun (x : TraceIn) (r : Z) =>
       r = 0%Z -> forall c p, In c (tc_tracers x) ->
         In p (pi_request (cc_perm (tk_class c))) ->
         dc_verdict (decided (cc_mediated (tk_class c)) (cc_perm (tk_class c)) p)
           <> VDenied).
Proof.
  exists (trace_by {| tk_class := complain_bit_check; tk_same := false;
                      tk_capable := 0 |}), 0%Z.
  split; [exact I|]. split; [split; [lia|split; reflexivity]|]. intros H.
  apply (H eq_refl _ PermR (or_introl eq_refl) (or_introl eq_refl)). reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* Unix sockets and their peers.                                       *)

(* One side alone, for whatever is asked of the peer: to connect, to accept, to send
   or to receive. What one confined profile has for a socket and its peer. pk_unix:
   its rules mediate the unix class. pk_path: the answer of the file rules for the
   path of the peer, or for the local one, when one is given. pk_peers: for each
   profile of the label of the peer, whether it is in scope and the permissions of
   the state that its label leads to. pk_net: the permissions of the older network
   class, asked when the unix class is not mediated, None when that one is not
   mediated either. *)
Record PeerCheck : Type := {
  pk_mode : PMode;
  pk_audit : AudMode;
  pk_unix : bool;
  pk_path : option Z;
  pk_peers : list (bool * AaPerms);
  pk_net : option AaPerms }.

(* The rules of the profile give the request. *)
Definition gives_all (x : PeerCheck) (request : list Perm) (ps : AaPerms) : bool :=
  Z.eqb 0 (fst (do_perms {| pi_mode := pk_mode x;
                            pi_audit := pk_audit x;
                            pi_perms := ps;
                            pi_request := request |})).

Definition peer_ok (request : list Perm) (x : PeerCheck) : bool :=
  if pk_unix x
  then match pk_path x with
       | Some e => Z.eqb 0 e
       | None => forallb (fun q => negb (fst q) || gives_all x request (snd q))
                   (pk_peers x)
       end
  else match pk_net x with
       | Some ps => gives_all x request ps
       | None => true
       end.

(* Which error comes back when several checks fail is not said. *)
Definition peer_post (x : list Perm * PeerCheck) (r : Z) : Prop :=
  (r <= 0)%Z /\ (r = 0%Z <-> peer_ok (fst x) (snd x) = true).

(* The profiles of a label: the confined ones are asked. *)
Definition peer_confined (x : PeerCheck) : bool := negb (mode_is (pk_mode x) PmUnconfined).

Definition label_peer_post (x : list Perm * list PeerCheck) (r : Z) : Prop :=
  (r <= 0)%Z /\
  (r = 0%Z <-> forallb (peer_ok (fst x)) (filter peer_confined (snd x)) = true).

Definition peer_with (ps : AaPerms) : PeerCheck :=
  {| pk_mode := PmEnforce;
     pk_audit := AmNormal;
     pk_unix := true;
     pk_path := None;
     pk_peers := [(true, ps)];
     pk_net := None |}.

(* The second part of the result: a record is written. There is none when neither the
   unix class nor the older network class is mediated; of the other cases nothing is
   said. *)
Definition peer_logs_post (x : list Perm * PeerCheck) (r : Z * bool) : Prop :=
  peer_post x (fst r) /\ (pk_unix (snd x) = false -> pk_net (snd x) = None -> snd r = false).

Lemma peer_binds : RelatesBinds any_input peer_logs_post.
Proof.
  exists ([PermSend], peer_with all_perms), (0%Z, false),
    ([PermSend], peer_with null_perms), (e_acces, true).
  split; [exact I|].
  split; [split; [split; [simpl; lia|split; reflexivity]|discriminate]|].
  split; [exact I|].
  split; [split; [split; [unfold e_acces; simpl; lia|split; discriminate]|discriminate]|].
  intros [[_ [H _]] _]. discriminate (H eq_refl).
Qed.

Lemma label_peer_binds : RelatesBinds any_input label_peer_post.
Proof.
  exists ([PermSend], [peer_with all_perms]), 0%Z,
    ([PermSend], [peer_with null_perms]), e_acces.
  split; [exact I|]. split; [split; [lia|split; reflexivity]|]. split; [exact I|].
  split; [split; [unfold e_acces; lia|split; discriminate]|].
  intros [_ [H _]]. discriminate (H eq_refl).
Qed.

Definition contract_profile_peer_perm : Contract :=
  relates 7 "profile_peer_perm" (list Perm * PeerCheck) (Z * bool) any_input
    peer_logs_post peer_binds.
Definition contract_unix_peer_perm : Contract :=
  relates 7 "unix_peer_perm" (list Perm * list PeerCheck) Z any_input label_peer_post
    label_peer_binds.
Definition contract_aa_unix_peer_perm : Contract :=
  relates 7 "aa_unix_peer_perm" (list Perm * list PeerCheck) Z any_input
    label_peer_post label_peer_binds.

(* The permissions that decide for a profile when no path is given: those of each
   profile of the peer in scope for the unix class, or those of the older network
   class. *)
Definition asked_perms (x : PeerCheck) : list AaPerms :=
  if pk_unix x
  then match pk_path x with
       | Some _ => []
       | None => map snd (filter fst (pk_peers x))
       end
  else match pk_net x with
       | Some ps => [ps]
       | None => []
       end.

Definition peer_ask (x : PeerCheck) (request : list Perm) (ps : AaPerms) : PermIn :=
  {| pi_mode := pk_mode x; pi_audit := pk_audit x; pi_perms := ps;
     pi_request := request |}.

(* P8: success only if every profile of the label allows the request; where a path is
   given the file rules decide, and nothing is said of them here. A complain bit of
   the policy itself lets through what the system denies. *)
Theorem peer_perm_differs_p8 :
  Differs contract_unix_peer_perm
    (fun (x : list Perm * list PeerCheck) (r : Z) =>
       r = 0%Z -> forall k ps p, In k (snd x) -> In ps (asked_perms k) ->
         In p (fst x) -> dc_verdict (decided true (peer_ask k (fst x) ps) p) <> VDenied).
Proof.
  exists ([PermSend], [peer_with (perms_of no_perm no_perm every_perm no_perm)]), 0%Z.
  split; [exact I|]. split; [split; [lia|split; reflexivity]|]. intros H.
  apply (H eq_refl _ _ PermSend (or_introl eq_refl) (or_introl eq_refl)
    (or_introl eq_refl)). reflexivity.
Qed.

(* P7: a label whose profiles are all unconfined is refused nothing. *)
Theorem peer_perm_implies_p7 :
  Implies contract_unix_peer_perm
    (fun (x : list Perm * list PeerCheck) (r : Z) =>
       label_unconfined (map (fun k => as_profile true (peer_ask k (fst x) null_perms))
         (snd x)) = true -> r = 0%Z).
Proof.
  split.
  - intros x r _ [_ H] Hu. apply H.
    pose proof (unconfined_modes (fun _ => true) (fun k => peer_ask k (fst x) null_perms)
      (snd x) Hu) as U.
    apply forallb_forall. intros k Hk. apply filter_In in Hk. destruct Hk as [Hk C].
    specialize (U k Hk). simpl in U. unfold peer_confined in C. rewrite U in C.
    discriminate.
  - exists ([PermSend], [{| pk_mode := PmUnconfined; pk_audit := AmNormal;
                            pk_unix := true; pk_path := None; pk_peers := [];
                            pk_net := None |}]), e_acces.
    split; [exact I|]. intros H. discriminate (H eq_refl).
Qed.

(* P12 for the unix class, with the permissions of each profile of the peer in scope:
   a class that is not mediated is ignored. The older network class is asked in its
   place. *)
Definition p12_peer (x : list Perm * PeerCheck) (r : Z * bool) : Prop :=
  forall ps, In (true, ps) (pk_peers (snd x)) ->
    p12_holds {| cc_mediated := pk_unix (snd x);
                 cc_perm := peer_ask (snd x) (fst x) ps |} (fst r, None).

Theorem peer_perm_differs_p12 : Differs contract_profile_peer_perm p12_peer.
Proof.
  exists ([PermSend], {| pk_mode := PmEnforce; pk_audit := AmNormal; pk_unix := false;
                         pk_path := None; pk_peers := [(true, null_perms)];
                         pk_net := Some null_perms |}), (e_acces, true).
  split; [exact I|].
  split; [split; [split; [unfold e_acces; simpl; lia|split; discriminate]|discriminate]|].
  intros H. destruct (H null_perms (or_introl eq_refl)) as [K _].
  discriminate (K PermSend eq_refl).
Qed.

(* P4 for a profile whose rules mediate neither class: the entry returns zero before any
   audit, with every access audited too. *)
Theorem peer_perm_differs_p4 :
  Differs contract_profile_peer_perm
    (fun (x : list Perm * PeerCheck) (r : Z * bool) =>
       forall ps p, In (true, ps) (pk_peers (snd x)) -> In p (fst x) ->
         pf_mode (as_profile (pk_unix (snd x)) (peer_ask (snd x) (fst x) ps)) = MAudit ->
         dc_logged (decided (pk_unix (snd x)) (peer_ask (snd x) (fst x) ps) p) = true ->
         snd r = true).
Proof.
  exists ([PermSend], {| pk_mode := PmEnforce; pk_audit := AmAll; pk_unix := false;
                         pk_path := None; pk_peers := [(true, null_perms)];
                         pk_net := None |}), (0%Z, false).
  split; [exact I|].
  split; [split; [split; [simpl; lia|split; reflexivity]|reflexivity]|]. intros H.
  discriminate (H null_perms PermSend (or_introl eq_refl) (or_introl eq_refl)
    eq_refl eq_refl).
Qed.

Definition all_policy (b : bool) : CommPolicy :=
  {| cm_send := fun _ _ _ => b; cm_receive := fun _ _ _ => b |}.

(* A connection, or the use of a connected socket: both ends are asked, but
   when one of the two sockets, the local one or that of the peer, is bound to a
   path: that path is then checked in the place of the labels. *)
Record ConnectIn : Type := {
  cn_policy : CommPolicy;
  cn_label : list ProfileId;
  cn_peer : list ProfileId;
  cn_local_bound : bool;
  cn_peer_bound : bool }.

Definition cn_bound (x : ConnectIn) : bool := cn_local_bound x || cn_peer_bound x.

Definition both_allow (x : ConnectIn) : bool :=
  both_ways (cn_policy x) ChUnix (cn_label x) (cn_peer x).

(* The leave to connect and to accept is asked with that to send and to receive, so
   that nothing is said of when a connection succeeds. *)
Definition connect_post (x : ConnectIn) (r : Z) : Prop :=
  (r <= 0)%Z /\ (cn_bound x = false -> r = 0%Z -> both_allow x = true).

(* bound: the local socket is, and that of the peer is not. *)
Definition connect_with (b bound : bool) : ConnectIn :=
  {| cn_policy := all_policy b; cn_label := [default_of []]; cn_peer := [default_of []];
     cn_local_bound := bound; cn_peer_bound := false |}.

Lemma connect_binds : RelatesBinds any_input connect_post.
Proof.
  exists (connect_with true false), 0%Z, (connect_with false false), e_acces.
  split; [exact I|]. split; [split; [lia|reflexivity]|]. split; [exact I|].
  split; [split; [unfold e_acces; lia|discriminate]|].
  intros [_ H]. discriminate (H eq_refl eq_refl).
Qed.

Definition contract_unix_connect_perm : Contract :=
  relates 7 "unix_connect_perm" ConnectIn Z any_input connect_post connect_binds.

(* One message, from the label to the peer. The rules for paths decide in the
   place of a match of the labels when one of the sockets is bound to a path. *)
Definition may_send_post (x : ConnectIn) (r : Z) : Prop :=
  (r <= 0)%Z /\
  (cn_bound x = false ->
   (r = 0%Z <-> cross_ok (cn_policy x) ChUnix (cn_label x) (cn_peer x) = true)).

Lemma may_send_binds : RelatesBinds any_input may_send_post.
Proof.
  exists (connect_with true false), 0%Z, (connect_with false false), e_acces.
  split; [exact I|]. split; [split; [lia|intros _; split; reflexivity]|].
  split; [exact I|].
  split; [split; [unfold e_acces; lia|intros _; split; discriminate]|].
  intros [_ H]. discriminate (proj1 (H eq_refl) eq_refl).
Qed.

Definition contract_apparmor_unix_may_send : Contract :=
  relates 7 "apparmor_unix_may_send" ConnectIn Z any_input may_send_post may_send_binds.

(* The use of a socket file: what is asked, and whether the socket has a peer.
   Success needs of the profiles of the label what was asked of the peer. The
   local request can be refused by itself, and which request is made for the
   label of the peer is not said, so nothing is said of either. *)
Record UnixFile : Type := {
  uf_ends : ConnectIn;
  uf_request : list Perm;
  uf_peer : bool }.

Definition asks_for (q : Perm) (allows : ProfileId -> ChanType -> ProfileId -> bool)
    (x : UnixFile) : bool :=
  negb (mem_perm q (uf_request x)) ||
  forallb (fun a => forallb (fun b => allows a ChUnix b) (cn_peer (uf_ends x)))
    (cn_label (uf_ends x)).

Definition unix_file_post (x : UnixFile) (r : Z) : Prop :=
  uf_peer x = true -> cn_bound (uf_ends x) = false -> r = 0%Z ->
  asks_for PermSend (cm_send (cn_policy (uf_ends x))) x = true /\
  asks_for PermReceive (cm_receive (cn_policy (uf_ends x))) x = true.

Definition file_sends (b bound : bool) : UnixFile :=
  {| uf_ends := connect_with b bound; uf_request := [PermSend]; uf_peer := true |}.

Lemma unix_file_binds : RelatesBinds any_input unix_file_post.
Proof.
  exists (file_sends true false), 0%Z, (file_sends false false), e_acces.
  split; [exact I|]. split; [intros _ _ _; split; reflexivity|]. split; [exact I|].
  split; [intros _ _ H; discriminate|]. intros H.
  destruct (H eq_refl eq_refl eq_refl) as [K _]. discriminate.
Qed.

Definition contract_aa_unix_file_perm : Contract :=
  relates 7 "aa_unix_file_perm" UnixFile Z any_input unix_file_post unix_file_binds.

(* P47: success only when the profiles of both ends allow it. *)
Definition p47_holds (x : ConnectIn) (r : Z) : Prop :=
  r = 0%Z -> cross_ok (cn_policy x) ChUnix (cn_label x) (cn_peer x) = true.

Theorem may_send_differs_p47 : Differs contract_apparmor_unix_may_send p47_holds.
Proof.
  exists (connect_with false true), 0%Z.
  split; [exact I|]. split; [split; [lia|discriminate]|].
  intros H. discriminate (H eq_refl).
Qed.

Theorem connect_differs_p47 : Differs contract_unix_connect_perm p47_holds.
Proof.
  exists (connect_with false true), 0%Z.
  split; [exact I|]. split; [split; [lia|discriminate]|].
  intros H. discriminate (H eq_refl).
Qed.

Theorem unix_file_differs_p47 :
  Differs contract_aa_unix_file_perm
    (fun (x : UnixFile) (r : Z) =>
       uf_peer x = true -> In PermSend (uf_request x) -> p47_holds (uf_ends x) r).
Proof.
  exists (file_sends false true), 0%Z.
  split; [exact I|]. split; [intros _ H; discriminate|].
  intros H. discriminate (H eq_refl (or_introl eq_refl) eq_refl).
Qed.

(* The same for a signal, under the policy of the state. *)
Definition p47_signal (x : SignalIn * CommState) (y : CommState * Z) : Prop :=
  snd y = 0%Z ->
  forall p q, In p (cx_subject (snd x) (sg_from (fst x))) ->
    In q (cx_subject (snd x) (sg_to (fst x))) ->
    cm_send (cx_policy (snd x)) p ChSignal q = true /\
    cm_receive (cx_policy (snd x)) q ChSignal p = true.

Theorem may_signal_implies_p47 : Implies contract_aa_may_signal p47_signal.
Proof.
  split.
  - intros [x s] [s' r] _ [_ H] Hr. simpl in Hr. subst r. simpl.
    destruct H as [[_ [H _]]|[H _]]; [|discriminate]. apply cross_ok_spec. exact H.
  - exists (signal_with null_perms, sample_comm []), (sample_comm [], 0%Z).
    split; [split; [exact closed_reachable|exact closed_pre]|].
    intros H. destruct (H eq_refl _ _ (or_introl eq_refl) (or_introl eq_refl)) as [E _].
    discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* P7 where two ends are asked.                                        *)

(* A profile of these states, which name it only: the unconfined one of a namespace is
   in the unconfined mode, and nothing is read of the mode of another. *)
Definition end_profile (p : ProfileId) : Profile :=
  {| pf_id := p;
     pf_attach := None;
     pf_is_hat := false;
     pf_mode := if PolicyLoader.name_is_unconfined p then MUnconfined else MEnforce;
     pf_mediates := fun _ => true;
     pf_rules := fun _ => None |}.

(* P7: an unconfined label is refused nothing. *)
Definition p7_sender (sender : list ProfileId) (r : Z) : Prop :=
  label_unconfined (map end_profile sender) = true -> r = 0%Z.

(* The unconfined profile allows all; any other one refuses to receive. *)
Definition guarded_policy : CommPolicy :=
  {| cm_send := fun _ _ _ => true;
     cm_receive := fun q _ _ => PolicyLoader.name_is_unconfined q |}.

(* The first subject is unconfined, the others are not. *)
Definition guarded_comm : CommState :=
  {| cx_policy := guarded_policy;
     cx_subject := fun t => [if Nat.eqb t 0 then unconfined_of ns_root
                             else default_of ns_root];
     cx_channel := fun _ => None;
     cx_handles := [];
     cx_delivered := [] |}.

Definition guarded_ends : ConnectIn :=
  {| cn_policy := guarded_policy;
     cn_label := [unconfined_of ns_root];
     cn_peer := [default_of ns_root];
     cn_local_bound := false;
     cn_peer_bound := false |}.

(* The first subject sends a signal to the second; no rule gives anything. *)
Definition guarded_signal : SignalIn :=
  {| sg_from := 0; sg_to := 1;
     sg_mode := fun p => if PolicyLoader.name_is_unconfined p then PmUnconfined
                         else PmEnforce;
     sg_audit := fun _ => AmNormal; sg_mediates := fun _ => true;
     sg_perms := fun _ _ => null_perms |}.

(* The profiles of the target refuse a signal of an unconfined sender. The modes are those
   that the check reads. *)
Definition p7_signal (x : SignalIn * CommState) (y : CommState * Z) : Prop :=
  label_unconfined (map (fun p => as_profile (sg_mediates (fst x) p)
      (ask_read (sg_mode (fst x) p) (sg_audit (fst x) p) null_perms))
    (cx_subject (snd x) (sg_from (fst x)))) = true -> snd y = 0%Z.

Theorem may_signal_differs_p7 : Differs contract_aa_may_signal p7_signal.
Proof.
  exists (guarded_signal, guarded_comm), (guarded_comm, e_acces).
  split; [split; [apply R_init; repeat split|]|].
  { intros p q [<-|[]] [<-|[]]. split; reflexivity. }
  split; [split; [apply S_refl|right; split; [reflexivity|split; reflexivity]]|].
  intros H. discriminate (H eq_refl).
Qed.

Theorem task_kill_differs_p7 : Differs contract_apparmor_task_kill p7_signal.
Proof. exact may_signal_differs_p7. Qed.

(* P8: success only if every profile of the sender allows the signal, for each profile of
   the target. The check of each is that of a permission set, where a complain bit of the
   policy itself lets through what the system denies. *)
Definition p8_signal (x : SignalIn * CommState) (y : CommState * Z) : Prop :=
  snd y = 0%Z -> forall p q, In p (cx_subject (snd x) (sg_from (fst x))) ->
    In q (cx_subject (snd x) (sg_to (fst x))) ->
    dc_verdict (decided (sg_mediates (fst x) p)
      (cc_perm (signal_check (fst x) p q PermSend)) PermSend) <> VDenied.

Theorem may_signal_differs_p8 : Differs contract_aa_may_signal p8_signal.
Proof.
  exists (signal_with (perms_of no_perm no_perm every_perm no_perm), open_comm),
    (open_delivered, 0%Z).
  assert (P : signal_pre (signal_with (perms_of no_perm no_perm every_perm no_perm))
                open_comm) by (intros p q _ _; split; reflexivity).
  split; [split; [exact open_reachable|exact P]|].
  split; [split; [|apply open_signal]|].
  - exact (signal_sound _ _ _ _ open_reachable P (open_signal _)).
  - intros H. apply (H eq_refl _ _ (or_introl eq_refl) (or_introl eq_refl)). reflexivity.
Qed.

Theorem task_kill_differs_p8 : Differs contract_apparmor_task_kill p8_signal.
Proof. exact may_signal_differs_p8. Qed.

(* The profiles of the peer refuse an unconfined label: neither socket is bound to a
   path. *)
Definition p7_ends (x : ConnectIn) (r : Z) : Prop := p7_sender (cn_label x) r.

Theorem may_send_differs_p7 : Differs contract_apparmor_unix_may_send p7_ends.
Proof.
  exists guarded_ends, e_acces. split; [exact I|].
  split; [split; [unfold e_acces; lia|intros _; split; discriminate]|].
  intros H. discriminate (H eq_refl).
Qed.

Theorem connect_differs_p7 : Differs contract_unix_connect_perm p7_ends.
Proof.
  exists guarded_ends, e_acces. split; [exact I|].
  split; [split; [unfold e_acces; lia|discriminate]|].
  intros H. discriminate (H eq_refl).
Qed.

Theorem unix_file_differs_p7 :
  Differs contract_aa_unix_file_perm
    (fun (x : UnixFile) (r : Z) => p7_ends (uf_ends x) r).
Proof.
  exists {| uf_ends := guarded_ends; uf_request := [PermSend]; uf_peer := true |},
    e_acces.
  split; [exact I|]. split; [intros _ _ H; discriminate|].
  intros H. discriminate (H eq_refl).
Qed.

(* The labels of a socket: its own, that of its peer, and the peer that was
   seen last. *)
Record SockCtx : Type := {
  so_label : option nat;
  so_peer : option nat;
  so_last : option nat }.

Definition sock_of (l : option nat) : SockCtx :=
  {| so_label := l; so_peer := None; so_last := None |}.

Definition linked (a b : SockCtx) : SockCtx * SockCtx :=
  ({| so_label := so_label a; so_peer := so_label b; so_last := so_label b |},
   {| so_label := so_label b; so_peer := so_label a; so_last := so_last b |}).

Definition contract_unix_connect_peers : Contract :=
  functional 7 "unix_connect_peers" (SockCtx * SockCtx) (SockCtx * SockCtx)
    (fun x => linked (fst x) (snd x))
    (varies_on _ (sock_of (Some 1), sock_of (Some 2)) (sock_of (Some 1), sock_of None)
       (fun r => is_some (so_peer (fst r))) eq_refl eq_refl).

(* The two ends of the connection, the connecting socket, and the label of the
   socket that listens: the result is that of the check of a connection, and
   after a success the new socket gets that label, and is linked. *)
Definition stream_post (x : ConnectIn * SockCtx * option nat)
    (r : Z * option (SockCtx * SockCtx)) : Prop :=
  connect_post (fst (fst x)) (fst r) /\
  snd r = if Z.eqb (fst r) 0
          then Some (linked (snd (fst x)) (sock_of (snd x))) else None.

Lemma stream_binds : RelatesBinds any_input stream_post.
Proof.
  exists (connect_with true false, sock_of (Some 1), Some 2),
    (0%Z, Some (linked (sock_of (Some 1)) (sock_of (Some 2)))),
    (connect_with false false, sock_of (Some 1), Some 2), (e_acces, None).
  split; [exact I|].
  split; [split; [split; [simpl; lia|reflexivity]|reflexivity]|].
  split; [exact I|].
  split; [split; [split; [unfold e_acces; simpl; lia|discriminate]|reflexivity]|].
  intros [[_ H] _]. discriminate (H eq_refl eq_refl).
Qed.

Definition contract_apparmor_unix_stream_connect : Contract :=
  relates 7 "apparmor_unix_stream_connect" (ConnectIn * SockCtx * option nat)
    (Z * option (SockCtx * SockCtx)) any_input stream_post stream_binds.

Theorem stream_connect_differs_p47 :
  Differs contract_apparmor_unix_stream_connect
    (fun (x : ConnectIn * SockCtx * option nat) (r : Z * option (SockCtx * SockCtx)) =>
       p47_holds (fst (fst x)) (fst r)).
Proof.
  exists (connect_with false true, sock_of (Some 1), Some 2),
    (0%Z, Some (linked (sock_of (Some 1)) (sock_of (Some 2)))).
  split; [exact I|].
  split; [split; [split; [simpl; lia|discriminate]|reflexivity]|].
  intros H. discriminate (H eq_refl).
Qed.

Theorem stream_connect_differs_p7 :
  Differs contract_apparmor_unix_stream_connect
    (fun (x : ConnectIn * SockCtx * option nat) (r : Z * option (SockCtx * SockCtx)) =>
       p7_ends (fst (fst x)) (fst r)).
Proof.
  exists (guarded_ends, sock_of (Some 1), Some 2), (e_acces, None).
  split; [exact I|].
  split; [split; [split; [unfold e_acces; simpl; lia|discriminate]|reflexivity]|].
  intros H. discriminate (H eq_refl).
Qed.

(* The merge of the label of the peer, none before; a failure changes
   nothing. *)
Definition peer_updated (x : option (list ProfileId) * list ProfileId)
    : option (list ProfileId) :=
  Some match fst x with
       | Some l => vector_of (l ++ snd x)
       | None => snd x
       end.

Definition update_peer_post (x : option (list ProfileId) * list ProfileId)
    (r : option (list ProfileId)) : Prop :=
  r = peer_updated x \/ (fst x <> None /\ r = fst x).

Lemma update_peer_binds : RelatesBinds any_input update_peer_post.
Proof.
  exists (None, [default_of []]), (Some [default_of []]), (None, []), (Some []).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|[H _]]; [discriminate|apply H; reflexivity].
Qed.

Definition contract_update_peer_ctx : Contract :=
  relates 7 "update_peer_ctx" (option (list ProfileId) * list ProfileId)
    (option (list ProfileId)) any_input update_peer_post update_peer_binds.

(* Of the label of the socket: it grows by the label given, or stays. *)
Definition update_sk_post (x : list ProfileId * list ProfileId) (r : list ProfileId)
    : Prop :=
  r = vector_of (fst x ++ snd x) \/ r = fst x.

Lemma update_sk_binds : RelatesBinds any_input update_sk_post.
Proof.
  exists ([], [default_of []]), [default_of []], ([], []), [].
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|H]; discriminate.
Qed.

Definition contract_update_sk_ctx : Contract :=
  relates 7 "update_sk_ctx" (list ProfileId * list ProfileId) (list ProfileId)
    any_input update_sk_post update_sk_binds.

Definition contract_sk_peer_get_label : Contract :=
  functional 7 "sk_peer_get_label" (option nat) (Z + nat)
    (fun x => match x with
              | Some l => inr l
              | None => inl e_noprotoopt
              end)
    (varies_on _ (Some 1) None
       (fun r => match r with
                 | inr _ => true
                 | inl _ => false
                 end) eq_refl eq_refl).

(* The label of the peer as text, relative to the namespace of the current label, with
   the namespaces below it; no flag asks for the view of the root. ps_peer: the label
   of the peer, None for none, as its namespace and its members; ps_length: the length
   of a text, its mode counted, which the text of the model leaves out; ps_room: the
   size of the buffer. *)
Record PeerSecIn : Type := {
  ps_viewer : NsPath;
  ps_peer : option (NsPath * list ProfileId);
  ps_length : LabelText -> nat;
  ps_room : nat }.

Definition peer_print (viewer : NsPath) (l : NsPath * list ProfileId) : LabelPrint :=
  {| ll_view := Some viewer;
     ll_own := fst l;
     ll_root := false;
     ll_sub := true;
     ll_hide := true;
     ll_members := snd l |}.

(* The code, and the text that is given to user space, None for none. A copy can fail;
   whether the text is written when it is too long for the buffer is not told apart. *)
Definition peersec_post (x : PeerSecIn) (r : Z * option LabelText) : Prop :=
  match ps_peer x with
  | None => r = (e_noprotoopt, None)
  | Some l =>
      r = (e_nomem, None) \/
      exists t, label_print_post (peer_print (ps_viewer x) l) t /\
        (snd r = Some t \/ (snd r = None /\ fst r <> 0%Z)) /\
        (fst r = e_fault \/
         fst r = if Nat.ltb (ps_room x) (ps_length x t) then e_range else 0%Z)
  end.

Definition peersec_of (l : option (NsPath * list ProfileId)) : PeerSecIn :=
  {| ps_viewer := ["a"]; ps_peer := l; ps_length := fun _ => 1; ps_room := 9 |}.

Lemma peersec_binds : RelatesBinds any_input peersec_post.
Proof.
  exists (peersec_of None), (e_noprotoopt, None), (peersec_of (Some ([], []))),
    (e_nomem, None).
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  split; [left; reflexivity|].
  intros [H|[t [_ [_ [H|H]]]]]; discriminate.
Qed.

Definition contract_apparmor_socket_getpeersec_stream : Contract :=
  relates 7 "apparmor_socket_getpeersec_stream" PeerSecIn (Z * option LabelText)
    any_input peersec_post peersec_binds.

(* P32: a name is shown only of a namespace below that of the current label. *)
Theorem getpeersec_implies_p32 :
  Implies contract_apparmor_socket_getpeersec_stream
    (fun (x : PeerSecIn) (r : Z * option LabelText) =>
       forall mark items p rel, snd r = Some (inr (mark, items)) ->
         In (p, ShownAs rel) items -> ns_child (ps_viewer x) (pid_ns p) = true).
Proof.
  split.
  - intros x [e o] _ H mark items p rel E Hin. simpl in E. subst o.
    simpl in H. unfold peersec_post in H. simpl in H.
    destruct (ps_peer x) as [l|]; [|discriminate].
    destruct H as [H|[t [Ht [[K|[K _]] _]]]]; [discriminate| |discriminate].
    injection K as <-. destruct Ht as [_ [_ [_ Ht]]].
    destruct (Ht p _ Hin) as [N|N]; [discriminate|].
    exact (proj1 ns_name_implies_p32 (ps_viewer x, pid_ns p, true) _ I eq_refl rel
      (eq_sym N)).
  - exists (peersec_of (Some (["b"], [default_of ["b"]]))),
      (0%Z, Some (inr (false, [(default_of ["b"], ShownAs ["b"])]))).
    split; [exact I|]. intros H.
    discriminate (H _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.
Definition contract_apparmor_socket_getpeersec_dgram : Contract :=
  codes 7 "apparmor_socket_getpeersec_dgram" (-92) [].

Definition contract_apparmor_sk_alloc_security : Contract :=
  functional 7 "apparmor_sk_alloc_security" nat SockCtx (fun l => sock_of (Some l))
    (varies_on _ 1 2 (fun s => match so_label s with
                               | Some n => Nat.eqb n 1
                               | None => false
                               end) eq_refl eq_refl).
Definition contract_apparmor_sk_clone_security : Contract :=
  functional 7 "apparmor_sk_clone_security" SockCtx SockCtx (fun s => s)
    (varies_on _ (sock_of (Some 1)) (sock_of None) (fun s => is_some (so_label s))
       eq_refl eq_refl).
Definition contract_apparmor_sk_free_security : Contract :=
  opaque 7 "apparmor_sk_free_security".

(* The slot, and the label of the current task. *)
Definition contract_apparmor_sock_graft : Contract :=
  functional 7 "apparmor_sock_graft" (option nat * nat) nat
    (fun x => match fst x with
              | Some l => l
              | None => snd x
              end)
    (varies_on _ (Some 1, 2) (None, 2) (Nat.eqb 1) eq_refl eq_refl).

(* A socket of the kernel; it has a sock; the labels of the kernel and of the
   task; the slot as it was. *)
Definition contract_apparmor_socket_post_create : Contract :=
  functional 7 "apparmor_socket_post_create" (bool * bool * (nat * nat) * option nat)
    (option nat)
    (fun x => let '(kern, has, (k, cur), old) := x in
              if has then Some (if kern then k else cur) else old)
    (varies_on _ (true, true, (1, 2), None) (true, false, (1, 2), None) is_some
       eq_refl eq_refl).

(* The label of the task, and whether the sockets are unix ones. *)
Definition contract_apparmor_socket_socketpair : Contract :=
  functional 7 "apparmor_socket_socketpair" (nat * bool) (SockCtx * SockCtx)
    (fun x => let s := sock_of (Some (fst x)) in
              if snd x then linked s s else (s, s))
    (varies_on _ (1, true) (1, false) (fun r => is_some (so_peer (fst r)))
       eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* What the callbacks of these checks write into an audit record.      *)

(* The fields, in the order they are written. A mask is given by its bits, not by the
   text that is made of them. A family or a type is its name, or its number when it is
   unknown. The label of a peer or of a target is the text of its print, None when the
   print failed: nothing is then written of it. *)
Inductive RecordField : Type :=
  | RfRequested (mask : list Perm)
  | RfDenied (mask : list Perm)
  | RfLabel (text : option LabelText)
  | RfFamily (family : string + nat)
  | RfType (type : string + nat)
  | RfProtocol (n : nat)
  | RfLocal (a : AddrText)
  | RfPeerAddr (a : AddrText)
  | RfFsuid (n : nat)
  | RfOwner (n : nat)
  | RfTarget (s : string).

(* What every one of them reads of the audit data. ev_request and ev_denied: the bits of
   the two masks that the callback looks at. ev_subject: the namespace of the label of
   the subject. ev_peer: the label of the peer, or of the target, as its namespace and
   its members, None when it is not set. *)
Record EventData : Type := {
  ev_request : list Perm;
  ev_denied : list Perm;
  ev_subject : NsPath;
  ev_peer : option (NsPath * list ProfileId) }.

(* The denied mask is written with the requested one only. *)
Definition mask_fields (x : EventData) : list RecordField :=
  if is_nil (ev_request x) then []
  else RfRequested (ev_request x) ::
       (if is_nil (ev_denied x) then [] else [RfDenied (ev_denied x)]).

(* The label is printed relative to the namespace of the subject. The entries do not name
   the flags of the print, so that whether the namespaces below are shown, and how a
   label without a visible member is written, is left open; that the view is another one,
   that of the root, they exclude. *)
Definition event_print (view : NsPath) (sub hide : bool) (l : NsPath * list ProfileId)
    : LabelPrint :=
  {| ll_view := Some view;
     ll_own := fst l;
     ll_root := false;
     ll_sub := sub;
     ll_hide := hide;
     ll_members := snd l |}.

Definition label_fields (x : EventData) (r : list RecordField) : Prop :=
  match ev_peer x with
  | None => r = []
  | Some l => exists o, r = [RfLabel o] /\
      forall t, o = Some t ->
        exists sub hide, label_print_post (event_print (ev_subject x) sub hide l) t
  end.

(* P32 for the fields of a record: a name is shown only of a namespace below the viewer,
   whoever reads the log. *)
Definition record_hides (r : list RecordField) : Prop :=
  forall viewer mark items p rel, In (RfLabel (Some (inr (mark, items)))) r ->
    In (p, ShownAs rel) items -> ns_child viewer (pid_ns p) = true.

(* A subject of the root namespace, and a peer of the namespace b. *)
Definition event_with (request : list Perm) : EventData :=
  {| ev_request := request;
     ev_denied := [];
     ev_subject := ns_root;
     ev_peer := Some (["b"], [default_of ["b"]]) |}.

Definition label_of_b : LabelText := inr (false, [(default_of ["b"], ShownAs ["b"])]).

Lemma event_shown (request : list Perm) :
  label_fields (event_with request) [RfLabel (Some label_of_b)].
Proof.
  eexists. split; [reflexivity|]. intros t E. injection E as <-.
  exists true, true. split; [discriminate|]. split; [reflexivity|].
  split; [reflexivity|]. intros p n [H|[]]. injection H as <- <-. right. reflexivity.
Qed.

(* A reader inside the namespace a is shown the name of b. *)
Lemma record_shows (r : list RecordField) :
  In (RfLabel (Some label_of_b)) r -> ~ record_hides r.
Proof. intros Hr H. discriminate (H ["a"] _ _ _ _ Hr (or_introl eq_refl)). Qed.

(* Tracing: the masks, then the label of the peer, which is always set. *)
Definition trace_cb_pre (x : EventData) : Prop := ev_peer x <> None.

Definition masks_label_post (x : EventData) (r : list RecordField) : Prop :=
  exists l, r = mask_fields x ++ l /\ label_fields x l.

Definition masks_label_of (p : Perm) : list RecordField :=
  [RfRequested [p]; RfLabel (Some label_of_b)].

Lemma masks_label_shown (p : Perm) :
  masks_label_post (event_with [p]) (masks_label_of p).
Proof. eexists. split; [|apply event_shown]. reflexivity. Qed.

Lemma masks_label_other : ~ masks_label_post (event_with [PermW]) (masks_label_of PermR).
Proof. intros [l [H _]]. discriminate. Qed.

Lemma trace_cb_binds : RelatesBinds trace_cb_pre masks_label_post.
Proof.
  exists (event_with [PermR]), (masks_label_of PermR), (event_with [PermW]),
    (masks_label_of PermW).
  split; [discriminate|]. split; [apply masks_label_shown|]. split; [discriminate|].
  split; [apply masks_label_shown|exact masks_label_other].
Qed.

Definition contract_audit_ptrace_cb : Contract :=
  relates 1 "audit_ptrace_cb" EventData (list RecordField) trace_cb_pre masks_label_post
    trace_cb_binds.

Theorem ptrace_cb_differs_p32 :
  Differs contract_audit_ptrace_cb
    (fun (x : EventData) (r : list RecordField) => record_hides r).
Proof.
  exists (event_with [PermR]), (masks_label_of PermR).
  split; [discriminate|]. split; [apply masks_label_shown|].
  apply record_shows. right. left. reflexivity.
Qed.

(* The rings: the same, for the label of the target, when it is set. *)
Lemma uring_cb_binds : RelatesBinds any_input masks_label_post.
Proof.
  exists (event_with [PermR]), (masks_label_of PermR), (event_with [PermW]),
    (masks_label_of PermW).
  split; [exact I|]. split; [apply masks_label_shown|]. split; [exact I|].
  split; [apply masks_label_shown|exact masks_label_other].
Qed.

Definition contract_audit_uring_cb : Contract :=
  relates 1 "audit_uring_cb" EventData (list RecordField) any_input masks_label_post
    uring_cb_binds.

Theorem uring_cb_differs_p32 :
  Differs contract_audit_uring_cb
    (fun (x : EventData) (r : list RecordField) => record_hides r).
Proof.
  exists (event_with [PermR]), (masks_label_of PermR).
  split; [exact I|]. split; [apply masks_label_shown|].
  apply record_shows. right. left. reflexivity.
Qed.

(* The network: the family and the type, each as its name or, unknown, its number; the
   protocol; the masks. ne_unix: the family is that of the unix sockets, for which come
   the local address, ne_address being the one of the audit data and ne_socket that of the
   socket, None for none, and, when bits of a peer are requested, that of the peer. Last
   comes the label of the peer, when it is set. *)
Record NetEvent : Type := {
  ne_data : EventData;
  ne_family : string + nat;
  ne_type : string + nat;
  ne_protocol : nat;
  ne_unix : bool;
  ne_address : option AddrText;
  ne_socket : option AddrText;
  ne_peer_bits : bool;
  ne_peer_address : AddrText }.

Definition address_fields (x : NetEvent) : list RecordField :=
  if ne_unix x
  then match ne_address x, ne_socket x with
       | Some a, _ => [RfLocal a]
       | None, Some a => [RfLocal a]
       | None, None => []
       end ++ (if ne_peer_bits x then [RfPeerAddr (ne_peer_address x)] else [])
  else [].

Definition net_cb_post (x : NetEvent) (r : list RecordField) : Prop :=
  exists l, r = [RfFamily (ne_family x); RfType (ne_type x); RfProtocol (ne_protocol x)] ++
                mask_fields (ne_data x) ++ address_fields x ++ l /\
            label_fields (ne_data x) l.

Definition net_event (p : Perm) : NetEvent :=
  {| ne_data := event_with [p];
     ne_family := inl "unix";
     ne_type := inl "stream";
     ne_protocol := 0;
     ne_unix := true;
     ne_address := None;
     ne_socket := None;
     ne_peer_bits := false;
     ne_peer_address := AtNone |}.

Definition net_record (p : Perm) : list RecordField :=
  [RfFamily (inl "unix"); RfType (inl "stream"); RfProtocol 0; RfRequested [p];
   RfLabel (Some label_of_b)].

Lemma net_shown (p : Perm) : net_cb_post (net_event p) (net_record p).
Proof. eexists. split; [|apply event_shown]. reflexivity. Qed.

Lemma net_cb_binds : RelatesBinds any_input net_cb_post.
Proof.
  exists (net_event PermR), (net_record PermR), (net_event PermW), (net_record PermW).
  split; [exact I|]. split; [apply net_shown|]. split; [exact I|].
  split; [apply net_shown|]. intros [l [H _]]. discriminate.
Qed.

Definition contract_audit_net_cb : Contract :=
  relates 1 "audit_net_cb" NetEvent (list RecordField) any_input net_cb_post net_cb_binds.

Theorem net_cb_differs_p32 :
  Differs contract_audit_net_cb
    (fun (x : NetEvent) (r : list RecordField) => record_hides r).
Proof.
  exists (net_event PermR), (net_record PermR).
  split; [exact I|]. split; [apply net_shown|].
  apply record_shows. do 4 right. left. reflexivity.
Qed.

(* Files. fe_cred: the identity of the credentials of the subject, None when there are
   none; fe_task: that of the current task. The entry logs the two masks when either has
   bits of a file; whether one that is empty is written beside the other it does not
   tell. The two identities come with the requested bits. The target is the label of the
   peer, or the name when no peer is set. *)
Record FileEvent : Type := {
  fe_data : EventData;
  fe_cred : option nat;
  fe_task : nat;
  fe_owner : nat;
  fe_name : string }.

Definition file_masks (x : EventData) (r : list RecordField) : Prop :=
  r = (if is_nil (ev_request x) then [] else [RfRequested (ev_request x)]) ++
      (if is_nil (ev_denied x) then [] else [RfDenied (ev_denied x)]) \/
  ((ev_request x <> [] \/ ev_denied x <> []) /\
   r = [RfRequested (ev_request x); RfDenied (ev_denied x)]).

Definition identity_fields (x : FileEvent) : list RecordField :=
  if is_nil (ev_request (fe_data x)) then []
  else [RfFsuid match fe_cred x with
                | Some n => n
                | None => fe_task x
                end; RfOwner (fe_owner x)].

Definition target_fields (x : FileEvent) (r : list RecordField) : Prop :=
  match ev_peer (fe_data x) with
  | Some _ => label_fields (fe_data x) r
  | None => r = [RfTarget (fe_name x)]
  end.

Definition file_cb_post (x : FileEvent) (r : list RecordField) : Prop :=
  exists m l, r = m ++ identity_fields x ++ l /\ file_masks (fe_data x) m /\
    target_fields x l.

Definition file_event (p : Perm) : FileEvent :=
  {| fe_data := event_with [p];
     fe_cred := None;
     fe_task := 0;
     fe_owner := 0;
     fe_name := "/a" |}.

Definition file_record (p : Perm) : list RecordField :=
  [RfRequested [p]; RfFsuid 0; RfOwner 0; RfLabel (Some label_of_b)].

Lemma file_shown (p : Perm) : file_cb_post (file_event p) (file_record p).
Proof.
  exists [RfRequested [p]], [RfLabel (Some label_of_b)]. split; [reflexivity|].
  split; [left; reflexivity|exact (event_shown [p])].
Qed.

Lemma file_cb_binds : RelatesBinds any_input file_cb_post.
Proof.
  exists (file_event PermR), (file_record PermR), (file_event PermW), (file_record PermW).
  split; [exact I|]. split; [apply file_shown|]. split; [exact I|].
  split; [apply file_shown|].
  intros [m [l [H [[K|[_ K]] _]]]]; rewrite K in H; discriminate.
Qed.

Definition contract_file_audit_cb : Contract :=
  relates 1 "file_audit_cb" FileEvent (list RecordField) any_input file_cb_post
    file_cb_binds.

Theorem file_cb_differs_p32 :
  Differs contract_file_audit_cb
    (fun (x : FileEvent) (r : list RecordField) => record_hides r).
Proof.
  exists (file_event PermR), (file_record PermR).
  split; [exact I|]. split; [apply file_shown|].
  apply record_shows. do 3 right. left. reflexivity.
Qed.
