(* C3, the policy loader: compiled policy is unpacked and verified, installed
   as a set, replaced or removed, and freed after its last reference. *)
From Stdlib Require Import String List Arith Bool Lia.
From AppArmor Require Import Cleanroom DataModel MatchEngine.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Profiles in memory.                                                 *)

(* One profile of a compiled policy: its name, the parent it names, the
   profile it renames, its mode and its state machine. *)
Record Image : Type := {
  im_id : ProfileId;
  im_parent : option ProfileId;
  im_renames : option ProfileId;
  im_mode : Mode;
  im_machine : Dfa }.

(* A profile is built in (the unconfined and default profiles that come with
   a namespace) or comes from a compiled policy. *)
Inductive Origin : Type :=
  | Builtin
  | Compiled (im : Image).

(* The life of an installed profile, up to the release of its last reference.
   That release frees it, whatever its stage: freed is not a stage that a
   later step sets, but the absence of any reference (referenced, freed). *)
Inductive Stage : Type :=
  | StLive
  | StReplaced (by_cell : nat)
  | StRemoved.

Record PCell : Type := {
  pc_id : ProfileId;
  pc_origin : Origin;
  pc_stage : Stage }.

(* The cells by address, the next free address, and the profile list. *)
Record Store : Type := {
  st_heap : nat -> option PCell;
  st_next : nat;
  st_live : ProfileId -> option nat }.

Definition with_stage (c : PCell) (g : Stage) : PCell :=
  {| pc_id := pc_id c; pc_origin := pc_origin c; pc_stage := g |}.

Definition is_live (c : PCell) : bool :=
  match pc_stage c with
  | StLive => true
  | _ => false
  end.

(* The names an image takes off the list: its own, and the one it renames. *)
Definition displaced (im : Image) : list ProfileId :=
  im_id im ::
  match im_renames im with
  | Some r => [r]
  | None => []
  end.

Arguments displaced im : simpl never.

Arguments mem_pid p l : simpl never.

(* Install one image: the profiles it displaces now refer to the new one. *)
Definition install_one (st : Store) (im : Image) : Store :=
  let a := st_next st in
  {| st_heap := fun x =>
       if Nat.eqb x a
       then Some {| pc_id := im_id im;
                    pc_origin := Compiled im;
                    pc_stage := StLive |}
       else match st_heap st x with
            | Some c =>
                if is_live c && mem_pid (pc_id c) (displaced im)
                then Some (with_stage c (StReplaced a))
                else Some c
            | None => None
            end;
     st_next := S a;
     st_live := fun p =>
       if pid_eqb p (im_id im) then Some a
       else if mem_pid p (displaced im) then None
       else st_live st p |}.

Definition install_all (st : Store) (ims : list Image) : Store :=
  fold_left install_one ims st.

Definition add_builtin (st : Store) (p : ProfileId) : Store :=
  {| st_heap := upd (st_heap st) (st_next st)
       (Some {| pc_id := p; pc_origin := Builtin; pc_stage := StLive |});
     st_next := S (st_next st);
     st_live := fun q => if pid_eqb q p then Some (st_next st) else st_live st q |}.

Definition set_stage (st : Store) (a : nat) (g : Stage)
    (live : ProfileId -> option nat) : Store :=
  {| st_heap := fun x =>
       if Nat.eqb x a then option_map (fun c => with_stage c g) (st_heap st a)
       else st_heap st x;
     st_next := st_next st;
     st_live := live |}.

Definition remove_profile (st : Store) (p : ProfileId) (a : nat) : Store :=
  set_stage st a StRemoved
    (fun q => if pid_eqb q p then None else st_live st q).

Definition reclaim_cell (st : Store) (a : nat) : Store :=
  {| st_heap := upd (st_heap st) a None;
     st_next := st_next st;
     st_live := st_live st |}.

(* The profile that a cell refers to now: follow the replacements. *)
Fixpoint newest (fuel : nat) (h : nat -> option PCell) (a : nat) : nat :=
  match fuel with
  | O => a
  | S f =>
      match h a with
      | Some c =>
          match pc_stage c with
          | StReplaced b => newest f h b
          | _ => a
          end
      | None => a
      end
  end.

(* The cells that a reference reaches: those that a holder refers to, and
   those that replaced such a cell. A cell that nothing reaches refers to
   nothing any more: the release of the last reference to it also drops its
   own reference to the profile that replaced it. *)
Inductive Refd (h : nat -> option PCell) (holder : nat -> Prop) : nat -> Prop :=
  | Refd_held (a : nat) : holder a -> Refd h holder a
  | Refd_replaced (b a : nat) (c : PCell) :
      Refd h holder b -> h b = Some c -> pc_stage c = StReplaced a ->
      Refd h holder a.

(* The holders of a reference: the profile list, the tasks, and the lookups
   that took one. *)
Definition holds (st : Store) (tasks : nat -> nat) (taken : list nat) (a : nat)
    : Prop :=
  (exists p, st_live st p = Some a) \/ (exists t, tasks t = a) \/ In a taken.

(* ------------------------------------------------------------------ *)
(* The checks made before anything is installed.                       *)

Definition name_is_unconfined (p : ProfileId) : bool :=
  pid_eqb p (unconfined_of (pid_ns p)).

Definition parent_exists (st : Store) (ims : list Image) (im : Image) : bool :=
  match im_parent im with
  | None => true
  | Some p =>
      match st_live st p with
      | Some _ => true
      | None => mem_pid p (map im_id ims)
      end
  end.

Fixpoint distinct_ids (l : list ProfileId) : bool :=
  match l with
  | [] => true
  | p :: r => negb (mem_pid p r) && distinct_ids r
  end.

(* Every image of the set: its namespace is known, the parent it names is
   installed or in the set, and it displaces no unconfined profile. No two
   images of the set take the same name. *)
Definition set_ok (st : Store) (spaces : list NsPath) (ims : list Image) : bool :=
  forallb (fun im =>
    existsb (ns_eqb (pid_ns (im_id im))) spaces &&
    parent_exists st ims im &&
    forallb (fun p => negb (name_is_unconfined p)) (displaced im)) ims &&
  distinct_ids (flat_map displaced ims).

Definition images_verified (ims : list Image) : bool :=
  forallb (fun im => verify_dfa (im_machine im)) ims.

(* ------------------------------------------------------------------ *)
(* The loader, as a state machine.                                     *)

Inductive LookupResult : Type :=
  | FoundNothing
  | FoundReclaimed
  | FoundReleased
  | FoundProfile (a : nat) (c : PCell).

(* rd_open: the pointers each lockless reader obtained in its read section.
   rd_held: the references that lookups took. *)
Record Readers : Type := {
  rd_open : nat -> option (list nat);
  rd_held : list nat;
  rd_result : LookupResult }.

(* ls_admin: the tasks with the privilege to manage policy.
   ls_pending: the set just unpacked, and the task that submitted it.
   ls_checked: every image that has passed unpacking and verification.
   ls_task: the profile each task is confined by.
   ls_used: the profile that the last hook mediated with.
   ls_grants: the objects each task has been given access to. *)
Record LoaderState : Type := {
  ls_admin : nat -> bool;
  ls_store : Store;
  ls_spaces : list NsPath;
  ls_pending : option (nat * list Image);
  ls_checked : list Image;
  ls_task : nat -> nat;
  ls_used : option (nat * PCell);
  ls_grants : list (nat * nat);
  ls_readers : Readers;
  ls_outcome : option bool }.

(* A hook of the task itself, or one that runs where the credentials of the
   task can not be updated. *)
Inductive HookKind : Type :=
  | HookOwnTask
  | HookElsewhere.

Inductive LoaderAction : Type :=
  | LNamespace (t : nat) (n : NsPath)
  | LUnpack (t : nat) (ims : list Image)
  | LCommit (mem_ok : bool)
  | LRemove (t : nat) (p : ProfileId)
  | LConfine (t a : nat)
  | LHook (t : nat) (k : HookKind)
  | LGrant (t o : nat)
  | LClose (t o : nat)
  | LEnter (r : nat)
  | LFind (r a : nat)
  | LTake (r a : nat)
  | LExit (r : nat)
  | LPut (a : nat)
  | LReclaim (a : nat).

Definition set_store (s : LoaderState) (st : Store) : LoaderState :=
  {| ls_admin := ls_admin s;
     ls_store := st;
     ls_spaces := ls_spaces s;
     ls_pending := ls_pending s;
     ls_checked := ls_checked s;
     ls_task := ls_task s;
     ls_used := ls_used s;
     ls_grants := ls_grants s;
     ls_readers := ls_readers s;
     ls_outcome := ls_outcome s |}.

Definition add_space (s : LoaderState) (n : NsPath) : LoaderState :=
  {| ls_admin := ls_admin s;
     ls_store := add_builtin (add_builtin (ls_store s) (unconfined_of n))
                   (default_of n);
     ls_spaces := n :: ls_spaces s;
     ls_pending := ls_pending s;
     ls_checked := ls_checked s;
     ls_task := ls_task s;
     ls_used := ls_used s;
     ls_grants := ls_grants s;
     ls_readers := ls_readers s;
     ls_outcome := ls_outcome s |}.

Definition set_pending (s : LoaderState) (p : option (nat * list Image))
    (new : list Image) (st : Store) (o : option bool) : LoaderState :=
  {| ls_admin := ls_admin s;
     ls_store := st;
     ls_spaces := ls_spaces s;
     ls_pending := p;
     ls_checked := new ++ ls_checked s;
     ls_task := ls_task s;
     ls_used := ls_used s;
     ls_grants := ls_grants s;
     ls_readers := ls_readers s;
     ls_outcome := o |}.

Definition set_task (s : LoaderState) (f : nat -> nat) (u : option (nat * PCell))
    : LoaderState :=
  {| ls_admin := ls_admin s;
     ls_store := ls_store s;
     ls_spaces := ls_spaces s;
     ls_pending := ls_pending s;
     ls_checked := ls_checked s;
     ls_task := f;
     ls_used := u;
     ls_grants := ls_grants s;
     ls_readers := ls_readers s;
     ls_outcome := ls_outcome s |}.

Definition set_grants (s : LoaderState) (g : list (nat * nat)) : LoaderState :=
  {| ls_admin := ls_admin s;
     ls_store := ls_store s;
     ls_spaces := ls_spaces s;
     ls_pending := ls_pending s;
     ls_checked := ls_checked s;
     ls_task := ls_task s;
     ls_used := ls_used s;
     ls_grants := g;
     ls_readers := ls_readers s;
     ls_outcome := ls_outcome s |}.

Definition set_readers (s : LoaderState) (o : nat -> option (list nat))
    (h : list nat) (r : LookupResult) : LoaderState :=
  {| ls_admin := ls_admin s;
     ls_store := ls_store s;
     ls_spaces := ls_spaces s;
     ls_pending := ls_pending s;
     ls_checked := ls_checked s;
     ls_task := ls_task s;
     ls_used := ls_used s;
     ls_grants := ls_grants s;
     ls_readers := {| rd_open := o; rd_held := h; rd_result := r |};
     ls_outcome := ls_outcome s |}.

(* The commit of the pending set: all the steps that can fail come first,
   then the whole set is installed. *)
Definition commit (s : LoaderState) (t : nat) (ims : list Image) (mem_ok : bool)
    : LoaderState :=
  if ls_admin s t && mem_ok && set_ok (ls_store s) (ls_spaces s) ims
  then set_pending s None [] (install_all (ls_store s) ims) (Some true)
  else set_pending s None [] (ls_store s) (Some false).

(* Something still refers to a cell: the profile list, a task, a reference
   that a lookup took, or a cell it replaced that is itself referenced. *)
Definition referenced (s : LoaderState) : nat -> Prop :=
  Refd (st_heap (ls_store s))
    (holds (ls_store s) (ls_task s) (rd_held (ls_readers s))).

(* A freed profile: its last reference was dropped, by whatever step did it.
   Its memory stays until it is reclaimed. *)
Definition freed (s : LoaderState) (a : nat) : Prop :=
  st_heap (ls_store s) a <> None /\ ~ referenced s a.

(* The end of a lockless lookup of the pointer a: it returns the profile, and
   takes a reference to it, only while something still refers to it. *)
Inductive lookup_ends (s : LoaderState) (a : nat) : LookupResult -> Prop :=
  | LE_reclaimed :
      st_heap (ls_store s) a = None ->
      lookup_ends s a FoundReclaimed
  | LE_released :
      freed s a ->
      lookup_ends s a FoundReleased
  | LE_profile (c : PCell) :
      st_heap (ls_store s) a = Some c ->
      referenced s a ->
      lookup_ends s a (FoundProfile a c).

Definition take_refs (r : LookupResult) : list nat :=
  match r with
  | FoundProfile a _ => [a]
  | _ => []
  end.

Fixpoint drop_one (a : nat) (l : list nat) : list nat :=
  match l with
  | [] => []
  | x :: r => if Nat.eqb x a then r else x :: drop_one a r
  end.

Definition pair_nat_dec (x y : nat * nat) : {x = y} + {x <> y}.
Proof. decide equality; apply Nat.eq_dec. Defined.

Inductive loader_step : LoaderState -> LoaderAction -> LoaderState -> Prop :=
  | LS_namespace (s : LoaderState) (t : nat) (n : NsPath) :
      ls_admin s t = true ->
      ~ In n (ls_spaces s) ->
      loader_step s (LNamespace t n) (add_space s n)
  | LS_unpack_ok (s : LoaderState) (t : nat) (ims : list Image) :
      ls_pending s = None ->
      images_verified ims = true ->
      loader_step s (LUnpack t ims)
        (set_pending s (Some (t, ims)) ims (ls_store s) None)
  | LS_unpack_fail (s : LoaderState) (t : nat) (ims : list Image) :
      ls_pending s = None ->
      images_verified ims = false ->
      loader_step s (LUnpack t ims)
        (set_pending s None [] (ls_store s) (Some false))
  | LS_commit (s : LoaderState) (t : nat) (ims : list Image) (mem_ok : bool) :
      ls_pending s = Some (t, ims) ->
      loader_step s (LCommit mem_ok) (commit s t ims mem_ok)
  | LS_remove (s : LoaderState) (t : nat) (p : ProfileId) (a : nat) :
      ls_admin s t = true ->
      name_is_unconfined p = false ->
      st_live (ls_store s) p = Some a ->
      loader_step s (LRemove t p)
        (set_store s (remove_profile (ls_store s) p a))
  | LS_confine (s : LoaderState) (t a : nat) (c : PCell) :
      st_heap (ls_store s) a = Some c ->
      pc_stage c = StLive ->
      loader_step s (LConfine t a)
        (set_task s (upd (ls_task s) t a) (ls_used s))
  | LS_hook (s : LoaderState) (t : nat) (k : HookKind) (a : nat) (c : PCell) :
      a = newest (st_next (ls_store s)) (st_heap (ls_store s)) (ls_task s t) ->
      st_heap (ls_store s) a = Some c ->
      loader_step s (LHook t k)
        (set_task s
           (match k with
            | HookOwnTask => upd (ls_task s) t a
            | HookElsewhere => ls_task s
            end) (Some (t, c)))
  | LS_grant (s : LoaderState) (t o : nat) :
      loader_step s (LGrant t o) (set_grants s ((t, o) :: ls_grants s))
  | LS_close (s : LoaderState) (t o : nat) :
      loader_step s (LClose t o)
        (set_grants s (remove pair_nat_dec (t, o) (ls_grants s)))
  | LS_enter (s : LoaderState) (r : nat) :
      rd_open (ls_readers s) r = None ->
      loader_step s (LEnter r)
        (set_readers s (upd (rd_open (ls_readers s)) r (Some []))
           (rd_held (ls_readers s)) (rd_result (ls_readers s)))
  | LS_find (s : LoaderState) (r a : nat) (ptrs : list nat) (p : ProfileId) :
      rd_open (ls_readers s) r = Some ptrs ->
      st_live (ls_store s) p = Some a \/ (exists t, ls_task s t = a) ->
      loader_step s (LFind r a)
        (set_readers s (upd (rd_open (ls_readers s)) r (Some (a :: ptrs)))
           (rd_held (ls_readers s)) (rd_result (ls_readers s)))
  | LS_take (s : LoaderState) (r a : nat) (ptrs : list nat) (l : LookupResult) :
      rd_open (ls_readers s) r = Some ptrs ->
      In a ptrs ->
      lookup_ends s a l ->
      loader_step s (LTake r a)
        (set_readers s (rd_open (ls_readers s))
           (take_refs l ++ rd_held (ls_readers s)) l)
  | LS_exit (s : LoaderState) (r : nat) :
      loader_step s (LExit r)
        (set_readers s (upd (rd_open (ls_readers s)) r None)
           (rd_held (ls_readers s)) (rd_result (ls_readers s)))
  | LS_put (s : LoaderState) (a : nat) :
      In a (rd_held (ls_readers s)) ->
      loader_step s (LPut a)
        (set_readers s (rd_open (ls_readers s))
           (drop_one a (rd_held (ls_readers s))) (rd_result (ls_readers s)))
  | LS_reclaim (s : LoaderState) (a : nat) :
      freed s a ->
      I5 {| rc_object := a; rc_open := rd_open (ls_readers s) |} ->
      loader_step s (LReclaim a) (set_store s (reclaim_cell (ls_store s) a)).

Definition empty_store : Store :=
  {| st_heap := fun _ => None; st_next := 0; st_live := fun _ => None |}.

(* The root namespace exists from system setup, with its built-in profiles. *)
Definition setup_store : Store :=
  add_builtin (add_builtin empty_store (unconfined_of ns_root))
    (default_of ns_root).

Definition loader_init (s : LoaderState) : Prop :=
  ls_store s = setup_store /\ ls_spaces s = [ns_root] /\
  ls_pending s = None /\ ls_checked s = [] /\
  (forall t, ls_task s t = 0) /\ ls_used s = None /\ ls_grants s = [] /\
  ls_readers s = {| rd_open := fun _ => None;
                    rd_held := [];
                    rd_result := FoundNothing |} /\
  ls_outcome s = None.

Definition PolicyLoaderSystem : System :=
  {| State := LoaderState;
     Action := LoaderAction;
     init := loader_init;
     step := loader_step |}.

(* ------------------------------------------------------------------ *)
(* The store.                                                          *)

Definition store_inv (st : Store) : Prop :=
  (forall a c, st_heap st a = Some c -> a < st_next st) /\
  (forall p a, st_live st p = Some a <->
     exists c, st_heap st a = Some c /\ pc_id c = p /\ pc_stage c = StLive) /\
  (forall a b c, st_heap st a = Some c -> pc_stage c = StReplaced b ->
     a < b).

(* Every cell stays, with its name and origin. *)
Definition store_extends (st st' : Store) : Prop :=
  forall a c, st_heap st a = Some c ->
    exists c', st_heap st' a = Some c' /\ pc_id c' = pc_id c /\
      pc_origin c' = pc_origin c.

Lemma store_extends_refl (st : Store) : store_extends st st.
Proof. intros a c H. exists c. auto. Qed.

Lemma store_extends_trans (x y z : Store) :
  store_extends x y -> store_extends y z -> store_extends x z.
Proof.
  intros H1 H2 a c H. destruct (H1 a c H) as [c1 [E1 [I1 O1]]].
  destruct (H2 a c1 E1) as [c2 [E2 [I2' O2]]].
  exists c2. split; [exact E2|]. split; congruence.
Qed.

Lemma present_extends (st st' : Store) (a : nat) :
  store_extends st st' -> st_heap st a <> None -> st_heap st' a <> None.
Proof.
  intros HE H. destruct (st_heap st a) as [c|] eqn:E; [|contradiction].
  destruct (HE a c E) as [c' [Hc' _]]. congruence.
Qed.

(* A cell that a change of the store made, at an address never used before. *)
Definition fresh (st st' : Store) (a : nat) : Prop :=
  st_next st <= a /\ st_heap st' a <> None.

(* A change of the store brings no cell back: what is referenced after it was
   referenced before it, or is new. *)
Definition no_revival (st st' : Store) : Prop :=
  forall tasks taken a,
    Refd (st_heap st') (holds st' tasks taken) a ->
    Refd (st_heap st) (holds st tasks taken) a \/ fresh st st' a.

Lemma no_revival_intro (st st' : Store) :
  store_inv st ->
  (forall p a, st_live st' p = Some a ->
     (exists q, st_live st q = Some a) \/ fresh st st' a) ->
  (forall a b c, st_heap st' a = Some c -> pc_stage c = StReplaced b ->
     (exists d, st_heap st a = Some d /\ pc_stage d = StReplaced b) \/
     fresh st st' b) ->
  no_revival st st'.
Proof.
  intros [H1 _] HL HS tasks taken a H.
  induction H as [a [[p Hp]|H]|b a c _ IH Hc Hs].
  - destruct (HL p a Hp) as [Hq|Hf]; [|right; exact Hf].
    left. apply Refd_held. left. exact Hq.
  - left. apply Refd_held. right. exact H.
  - destruct (HS b a c Hc Hs) as [[d [Hd Hsd]]|Hf]; [|right; exact Hf].
    destruct IH as [IH|[Hn _]]; [|specialize (H1 _ _ Hd); lia].
    left. exact (Refd_replaced _ _ b a d IH Hd Hsd).
Qed.

Lemma no_revival_trans (x y z : Store) :
  st_next x <= st_next y -> store_extends y z ->
  no_revival x y -> no_revival y z -> no_revival x z.
Proof.
  intros HN HE H1 H2 tasks taken a H.
  destruct (H2 tasks taken a H) as [H'|[Hn Hp]]; [|right; split; [lia|exact Hp]].
  destruct (H1 tasks taken a H') as [H''|[Hn Hp]]; [left; exact H''|].
  right. split; [exact Hn|]. eapply present_extends; eauto.
Qed.

(* The same for a change of the holders. *)
Lemma refd_holders (h : nat -> option PCell) (R R' : nat -> Prop) :
  (forall a, R' a -> Refd h R a) -> forall a, Refd h R' a -> Refd h R a.
Proof.
  intros HR a H. induction H as [a H|b a c _ IH Hc Hs]; [auto|].
  exact (Refd_replaced _ _ b a c IH Hc Hs).
Qed.

Lemma is_live_spec (c : PCell) : is_live c = true <-> pc_stage c = StLive.
Proof. unfold is_live. destruct (pc_stage c); split; intros; congruence. Qed.

Lemma install_one_extends (st : Store) (im : Image) :
  store_inv st -> store_extends st (install_one st im).
Proof.
  intros [H1 _] a c H. simpl.
  destruct (Nat.eqb_spec a (st_next st)) as [->|_];
    [specialize (H1 _ _ H); lia|].
  rewrite H. destruct (is_live c && mem_pid (pc_id c) (displaced im)).
  - eexists. split; [reflexivity|]. simpl. split; reflexivity.
  - eexists. split; [reflexivity|]. auto.
Qed.

Lemma install_one_no_revival (st : Store) (im : Image) :
  store_inv st -> no_revival st (install_one st im).
Proof.
  intros HI.
  assert (HF : fresh st (install_one st im) (st_next st)).
  { split; [lia|]. simpl. rewrite Nat.eqb_refl. discriminate. }
  apply no_revival_intro; [exact HI| |].
  - intros p a. simpl. destruct (pid_eqb p (im_id im)).
    + intros H. injection H as <-. right. exact HF.
    + destruct (mem_pid p (displaced im)); [discriminate|]. eauto.
  - intros a b c. simpl. destruct (Nat.eqb a (st_next st)).
    + intros H. injection H as <-. discriminate.
    + destruct (st_heap st a) as [c0|] eqn:E; [|discriminate].
      destruct (is_live c0 && mem_pid (pc_id c0) (displaced im)).
      * intros H Hs. injection H as <-. injection Hs as <-. right. exact HF.
      * intros H Hs. injection H as <-. left. eauto.
Qed.

Lemma install_one_inv (st : Store) (im : Image) :
  store_inv st -> store_inv (install_one st im).
Proof.
  intros HI. destruct HI as [H1 [H2 H3]]. split; [|split].
  - intros a c. simpl. destruct (Nat.eqb_spec a (st_next st)); [lia|].
    destruct (st_heap st a) as [c0|] eqn:E; [|discriminate].
    intros _. specialize (H1 _ _ E). lia.
  - intros p a. simpl. split.
    + destruct (pid_eqb p (im_id im)) eqn:Ep.
      * apply pid_eqb_eq in Ep. intros H. injection H as <-.
        rewrite Nat.eqb_refl. eexists. split; [reflexivity|]. simpl. auto.
      * destruct (mem_pid p (displaced im)) eqn:Em; [discriminate|].
        intros H. apply H2 in H. destruct H as [c [Hc [Hi Hs]]].
        exists c. destruct (Nat.eqb_spec a (st_next st)) as [->|_];
          [specialize (H1 _ _ Hc); lia|].
        rewrite Hc, Hi, Em, andb_false_r. auto.
    + intros [c [Hc [Hi Hs]]].
      destruct (Nat.eqb_spec a (st_next st)) as [->|_].
      * injection Hc as <-. simpl in Hi. subst p. rewrite pid_eqb_refl. reflexivity.
      * destruct (st_heap st a) as [c0|] eqn:E; [|discriminate].
        destruct (is_live c0 && mem_pid (pc_id c0) (displaced im)) eqn:El.
        -- injection Hc as <-. discriminate.
        -- injection Hc as <-. rewrite (proj2 (is_live_spec c0) Hs) in El.
           simpl in El. rewrite Hi in El. rewrite El.
           assert (En : pid_eqb p (im_id im) = false).
           { apply pid_eqb_neq. intros ->. unfold displaced, mem_pid in El.
             simpl in El. rewrite pid_eqb_refl in El. discriminate. }
           rewrite En. apply H2. exists c0. auto.
  - intros a b c. simpl. destruct (Nat.eqb_spec a (st_next st)).
    + intros H. injection H as <-. discriminate.
    + destruct (st_heap st a) as [c0|] eqn:E; [|discriminate].
      destruct (is_live c0 && mem_pid (pc_id c0) (displaced im)).
      * intros H Hs. injection H as <-. injection Hs as <-. exact (H1 _ _ E).
      * intros H Hs. injection H as <-. exact (H3 _ _ _ E Hs).
Qed.

Lemma install_all_inv (ims : list Image) (st : Store) :
  store_inv st ->
  store_inv (install_all st ims) /\ store_extends st (install_all st ims) /\
  no_revival st (install_all st ims) /\ st_next st <= st_next (install_all st ims).
Proof.
  revert st. induction ims as [|im ims IH]; intros st H; simpl.
  - split; [exact H|]. split; [apply store_extends_refl|]. split; [|lia].
    intros tasks taken a Ha. left. exact Ha.
  - destruct (IH (install_one st im) (install_one_inv st im H))
      as [H1 [H2 [H3 H4]]].
    split; [exact H1|]. split; [|split].
    + eapply store_extends_trans; [|exact H2].
      apply install_one_extends. exact H.
    + eapply no_revival_trans; [|exact H2| |exact H3]; [simpl; lia|].
      apply install_one_no_revival. exact H.
    + apply Nat.le_trans with (st_next (install_one st im)); [simpl; lia|exact H4].
Qed.

Lemma install_all_origin (ims : list Image) (st : Store) (a : nat) (c : PCell)
    (im : Image) :
  st_heap (install_all st ims) a = Some c -> pc_origin c = Compiled im ->
  In im ims \/ exists c0, st_heap st a = Some c0 /\ pc_origin c0 = Compiled im.
Proof.
  revert st. induction ims as [|x ims IH]; intros st H Ho; simpl in H.
  - right. eauto.
  - destruct (IH _ H Ho) as [Hin|[c0 [Hc Ho0]]]; [left; right; exact Hin|].
    simpl in Hc. destruct (Nat.eqb a (st_next st)).
    + injection Hc as <-. injection Ho0 as <-. left. left. reflexivity.
    + destruct (st_heap st a) as [c1|]; [|discriminate].
      destruct (is_live c1 && mem_pid (pc_id c1) (displaced x));
        injection Hc as <-; right; eauto.
Qed.

Lemma install_one_other (st : Store) (im : Image) (p : ProfileId) :
  ~ In p (displaced im) -> st_live (install_one st im) p = st_live st p.
Proof.
  intros H. simpl. assert (E : mem_pid p (displaced im) = false).
  { destruct (mem_pid p (displaced im)) eqn:E; [|reflexivity].
    apply mem_pid_in in E. contradiction. }
  rewrite E. assert (En : pid_eqb p (im_id im) = false).
  { apply pid_eqb_neq. intros ->. apply H. left. reflexivity. }
  rewrite En. reflexivity.
Qed.

Lemma install_all_other (ims : list Image) (st : Store) (p : ProfileId) :
  ~ In p (flat_map displaced ims) -> st_live (install_all st ims) p = st_live st p.
Proof.
  revert st. induction ims as [|im ims IH]; intros st H; [reflexivity|].
  cbn [flat_map] in H. rewrite in_app_iff in H. cbn [install_all fold_left].
  change (st_live (install_all (install_one st im) ims) p = st_live st p).
  rewrite IH by tauto. apply install_one_other. tauto.
Qed.

(* A live profile that no later image displaces keeps its cell as it is. *)
Lemma install_all_keeps (ims : list Image) (st : Store) (a : nat) (c : PCell) :
  store_inv st -> st_heap st a = Some c ->
  ~ In (pc_id c) (flat_map displaced ims) ->
  st_heap (install_all st ims) a = Some c.
Proof.
  revert st. induction ims as [|im ims IH]; intros st HI Hc Hn; [exact Hc|].
  cbn [flat_map] in Hn. rewrite in_app_iff in Hn.
  change (st_heap (install_all (install_one st im) ims) a = Some c).
  apply IH; [apply install_one_inv; exact HI| |tauto].
  simpl. destruct (Nat.eqb_spec a (st_next st)) as [->|_];
    [destruct HI as [H1 _]; specialize (H1 _ _ Hc); lia|].
  rewrite Hc. destruct (mem_pid (pc_id c) (displaced im)) eqn:E.
  - apply mem_pid_in in E. tauto.
  - rewrite andb_false_r. reflexivity.
Qed.

Lemma distinct_app (l m : list ProfileId) :
  distinct_ids (l ++ m) = true ->
  distinct_ids m = true /\ forall p, In p l -> ~ In p m.
Proof.
  induction l as [|x l IH]; simpl; intros H.
  - split; [exact H|]. intros p Hp. destruct Hp.
  - apply andb_true_iff in H. destruct H as [Hx H].
    destruct (IH H) as [H1 H2]. split; [exact H1|].
    intros p [<-|Hp]; [|apply H2; exact Hp].
    intros Hm. apply negb_true_iff in Hx.
    assert (E : mem_pid x (l ++ m) = true)
      by (apply mem_pid_in; apply in_or_app; right; exact Hm).
    congruence.
Qed.

(* Every image of a set with distinct names is live after the install. *)
Lemma install_all_live (ims : list Image) (st : Store) (im : Image) :
  store_inv st -> distinct_ids (flat_map displaced ims) = true -> In im ims ->
  exists a, st_live (install_all st ims) (im_id im) = Some a /\
    st_heap (install_all st ims) a =
      Some {| pc_id := im_id im; pc_origin := Compiled im; pc_stage := StLive |}.
Proof.
  revert st. induction ims as [|x ims IH]; intros st HI Hd Hin; [destruct Hin|].
  cbn [flat_map] in Hd. destruct (distinct_app _ _ Hd) as [Hd' Hsep].
  change (install_all st (x :: ims)) with (install_all (install_one st x) ims).
  destruct Hin as [->|Hin].
  - assert (Hn : ~ In (im_id im) (flat_map displaced ims))
      by (apply Hsep; left; reflexivity).
    exists (st_next st). split.
    + rewrite install_all_other by exact Hn. simpl. rewrite pid_eqb_refl.
      reflexivity.
    + apply install_all_keeps; [apply install_one_inv; exact HI| |exact Hn].
      simpl. rewrite Nat.eqb_refl. reflexivity.
  - apply IH; [apply install_one_inv; exact HI|exact Hd'|exact Hin].
Qed.

Lemma add_builtin_inv (st : Store) (p : ProfileId) :
  store_inv st -> st_live st p = None ->
  store_inv (add_builtin st p) /\ store_extends st (add_builtin st p) /\
  no_revival st (add_builtin st p).
Proof.
  intros HI Hp. assert (HI' := HI). destruct HI' as [H1 [H2 H3]].
  assert (HE : forall a c, st_heap st a = Some c ->
            st_heap (add_builtin st p) a = Some c).
  { intros a c H. simpl. rewrite upd_other; [exact H|].
    specialize (H1 _ _ H). lia. }
  split.
  - split; [|split].
    + intros a c. simpl. unfold upd. destruct (Nat.eqb_spec a (st_next st));
        [lia|]. intros H. specialize (H1 _ _ H). lia.
    + intros q a. simpl. unfold upd. split.
      * destruct (pid_eqb q p) eqn:E.
        -- apply pid_eqb_eq in E. intros H. injection H as <-.
           rewrite Nat.eqb_refl. eexists. split; [reflexivity|]. simpl. auto.
        -- intros H. apply H2 in H. destruct H as [c [Hc Hr]]. exists c.
           destruct (Nat.eqb_spec a (st_next st)) as [->|_]; [|auto].
           specialize (H1 _ _ Hc). lia.
      * intros [c [Hc [Hi Hs]]].
        destruct (Nat.eqb_spec a (st_next st)) as [->|_].
        -- injection Hc as <-. simpl in Hi. subst q. rewrite pid_eqb_refl.
           reflexivity.
        -- assert (L : st_live st q = Some a) by (apply H2; eauto).
           destruct (pid_eqb q p) eqn:E; [|exact L].
           apply pid_eqb_eq in E. congruence.
    + intros a b c. simpl. unfold upd.
      destruct (Nat.eqb_spec a (st_next st)).
      * intros H. injection H as <-. discriminate.
      * apply H3.
  - split.
    + intros a c H. exists c. split; [exact (HE _ _ H)|auto].
    + apply no_revival_intro; [exact HI| |].
      * intros q a. simpl. destruct (pid_eqb q p); [|eauto].
        intros H. injection H as <-. right. split; [lia|]. simpl.
        rewrite upd_same. discriminate.
      * intros a b c. simpl. unfold upd at 1. destruct (Nat.eqb a (st_next st)).
        -- intros H. injection H as <-. discriminate.
        -- intros H Hs. left. eauto.
Qed.

Lemma remove_inv (st : Store) (p : ProfileId) (a : nat) :
  store_inv st -> st_live st p = Some a ->
  store_inv (remove_profile st p a) /\ store_extends st (remove_profile st p a) /\
  no_revival st (remove_profile st p a).
Proof.
  intros HI Hp. assert (HI' := HI). destruct HI' as [H1 [H2 H3]].
  destruct (proj1 (H2 p a) Hp) as [c0 [Hc0 [Hi0 Hs0]]].
  assert (HE : store_extends st (remove_profile st p a)).
  { intros x c H. simpl. destruct (Nat.eqb_spec x a) as [->|_].
    - rewrite H. eexists. split; [reflexivity|]. simpl. split; reflexivity.
    - exists c. auto. }
  assert (HN : no_revival st (remove_profile st p a)).
  { apply no_revival_intro; [exact HI| |].
    - intros q x. simpl. destruct (pid_eqb q p); [discriminate|]. eauto.
    - intros x b c. simpl. destruct (Nat.eqb x a).
      + rewrite Hc0. simpl. intros H. injection H as <-. discriminate.
      + intros H Hs. left. eauto. }
  split; [|split; [exact HE|exact HN]]. split; [|split].
  - intros x c. simpl. destruct (Nat.eqb_spec x a) as [->|_].
    + intros _. exact (H1 _ _ Hc0).
    + apply H1.
  - intros q x. simpl. split.
    + destruct (pid_eqb q p) eqn:E; [discriminate|]. intros H.
      apply H2 in H. destruct H as [c [Hc [Hi Hs]]].
      destruct (Nat.eqb_spec x a) as [->|_].
      * apply pid_eqb_neq in E. congruence.
      * eauto.
    + intros [c [Hc [Hi Hs]]]. destruct (Nat.eqb_spec x a) as [->|Hx].
      * rewrite Hc0 in Hc. simpl in Hc. injection Hc as <-. discriminate.
      * assert (L : st_live st q = Some x) by (apply H2; eauto).
        destruct (pid_eqb q p) eqn:E; [|exact L].
        apply pid_eqb_eq in E. congruence.
  - intros x b c. simpl. destruct (Nat.eqb_spec x a) as [->|_].
    + rewrite Hc0. simpl. intros H. injection H as <-. discriminate.
    + apply H3.
Qed.

Lemma reclaim_inv (st : Store) (a : nat) :
  store_inv st -> (forall p, st_live st p <> Some a) ->
  store_inv (reclaim_cell st a) /\ no_revival st (reclaim_cell st a).
Proof.
  intros HI Hn. assert (HI' := HI). destruct HI' as [H1 [H2 H3]]. split.
  - split; [|split].
    + intros x d. simpl. unfold upd. destruct (Nat.eqb x a); [discriminate|].
      apply H1.
    + intros p x. simpl. unfold upd. split.
      * intros H. destruct (Nat.eqb_spec x a) as [->|_]; [destruct (Hn p H)|].
        apply H2. exact H.
      * intros [d [Hd Hr]]. destruct (Nat.eqb x a); [discriminate|].
        apply H2. eauto.
    + intros x b d. simpl. unfold upd. destruct (Nat.eqb x a); [discriminate|].
      apply H3.
  - apply no_revival_intro; [exact HI|eauto|].
    intros x b d. simpl. unfold upd at 1. destruct (Nat.eqb x a); [discriminate|].
    intros H Hs. left. eauto.
Qed.

(* ------------------------------------------------------------------ *)
(* The invariant of the loader.                                        *)

Definition origin_ok (s : LoaderState) (c : PCell) : Prop :=
  forall im, pc_origin c = Compiled im ->
    In im (ls_checked s) /\ verify_dfa (im_machine im) = true.

Record loader_inv (s : LoaderState) : Prop := {
  li_store : store_inv (ls_store s);
  li_spaces : forall p a, st_live (ls_store s) p = Some a ->
    In (pid_ns p) (ls_spaces s);
  li_refd : forall a, referenced s a -> st_heap (ls_store s) a <> None;
  li_open : forall r ptrs a, rd_open (ls_readers s) r = Some ptrs ->
    In a ptrs -> st_heap (ls_store s) a <> None;
  li_origin : forall a c, st_heap (ls_store s) a = Some c -> origin_ok s c;
  li_used : forall t c, ls_used s = Some (t, c) -> origin_ok s c;
  li_pending : forall t ims im, ls_pending s = Some (t, ims) -> In im ims ->
    In im (ls_checked s) /\ verify_dfa (im_machine im) = true;
  li_result : rd_result (ls_readers s) <> FoundReclaimed }.

Lemma live_referenced (s : LoaderState) (p : ProfileId) (a : nat) :
  st_live (ls_store s) p = Some a -> referenced s a.
Proof. intros H. apply Refd_held. left. eauto. Qed.

Lemma task_referenced (s : LoaderState) (t : nat) : referenced s (ls_task s t).
Proof. apply Refd_held. right. left. eauto. Qed.

(* The end of the replacements of a referenced cell is referenced, in memory,
   and not itself replaced. *)
Lemma newest_good (st : Store) (R : nat -> Prop) :
  store_inv st -> (forall a, Refd (st_heap st) R a -> st_heap st a <> None) ->
  forall f a, st_next st - a <= f -> Refd (st_heap st) R a ->
  Refd (st_heap st) R (newest f (st_heap st) a) /\
  exists c, st_heap st (newest f (st_heap st) a) = Some c /\
    (pc_stage c = StLive \/ pc_stage c = StRemoved).
Proof.
  intros [H1 [H2 H3]] HP f. induction f as [|f IH]; intros a Hf Ha;
    specialize (HP a Ha) as Hp;
    destruct (st_heap st a) as [c|] eqn:Hc; try contradiction.
  - specialize (H1 _ _ Hc). lia.
  - simpl. rewrite Hc. destruct (pc_stage c) as [|b|] eqn:E.
    + split; [exact Ha|]. exists c. auto.
    + pose proof (H3 _ _ _ Hc E). apply IH; [lia|].
      exact (Refd_replaced _ _ a b c Ha Hc E).
    + split; [exact Ha|]. exists c. auto.
Qed.

Lemma hook_newest (s : LoaderState) (t : nat) :
  loader_inv s ->
  let a := newest (st_next (ls_store s)) (st_heap (ls_store s)) (ls_task s t) in
  referenced s a /\
  exists c, st_heap (ls_store s) a = Some c /\
    (pc_stage c = StLive \/ pc_stage c = StRemoved).
Proof.
  intros HI. apply newest_good;
    [apply (li_store s HI)|apply (li_refd s HI)|lia|apply task_referenced].
Qed.

Lemma set_ok_images (st : Store) (sp : list NsPath) (ims : list Image)
    (im : Image) :
  set_ok st sp ims = true -> In im ims ->
  In (pid_ns (im_id im)) sp /\ parent_exists st ims im = true /\
  forall p, In p (displaced im) -> name_is_unconfined p = false.
Proof.
  intros H Hin. unfold set_ok in H. apply andb_true_iff in H.
  destruct H as [H _]. rewrite forallb_forall in H. specialize (H im Hin).
  apply andb_true_iff in H. destruct H as [H H3].
  apply andb_true_iff in H. destruct H as [H1 H2].
  apply existsb_exists in H1. destruct H1 as [n [Hn En]].
  apply ns_eqb_eq in En. subst n. split; [exact Hn|]. split; [exact H2|].
  intros p Hp. rewrite forallb_forall in H3. apply negb_true_iff. auto.
Qed.

Lemma install_all_spaces (ims : list Image) (st : Store) (sp : list NsPath) :
  (forall im, In im ims -> In (pid_ns (im_id im)) sp) ->
  (forall p a, st_live st p = Some a -> In (pid_ns p) sp) ->
  forall p a, st_live (install_all st ims) p = Some a -> In (pid_ns p) sp.
Proof.
  revert st. induction ims as [|im ims IH]; intros st Hi Hs p a H.
  - eapply Hs. exact H.
  - apply (IH (install_one st im)) with (a := a); [| |exact H].
    + intros x Hx. apply Hi. right. exact Hx.
    + intros q b. simpl. destruct (pid_eqb q (im_id im)) eqn:E.
      * apply pid_eqb_eq in E. subst q. intros _. apply Hi. left. reflexivity.
      * destruct (mem_pid q (displaced im)); [discriminate|]. apply Hs.
Qed.

Lemma drop_one_in (a x : nat) (l : list nat) : In x (drop_one a l) -> In x l.
Proof.
  induction l as [|y l IH]; simpl; [auto|]. destruct (Nat.eqb y a); simpl; tauto.
Qed.

(* A step that only extends the store keeps the invariant. *)
Lemma extend_store_inv (s s' : LoaderState) :
  loader_inv s ->
  store_inv (ls_store s') -> store_extends (ls_store s) (ls_store s') ->
  no_revival (ls_store s) (ls_store s') ->
  (forall p a, st_live (ls_store s') p = Some a -> In (pid_ns p) (ls_spaces s')) ->
  (forall a c im, st_heap (ls_store s') a = Some c -> pc_origin c = Compiled im ->
     In im (ls_checked s) /\ verify_dfa (im_machine im) = true) ->
  ls_checked s' = ls_checked s -> ls_task s' = ls_task s ->
  ls_used s' = ls_used s -> ls_readers s' = ls_readers s ->
  (ls_pending s' = None \/ ls_pending s' = ls_pending s) ->
  loader_inv s'.
Proof.
  intros HI HS HE HN Hsp Ho Ec Et Eu Er Ep. destruct HI. constructor.
  - exact HS.
  - exact Hsp.
  - intros a. unfold referenced. rewrite Et, Er. intros H.
    destruct (HN _ _ a H) as [H'|[_ H']]; [|exact H'].
    eapply present_extends; [exact HE|]. apply li_refd0. exact H'.
  - intros r ptrs a. rewrite Er. intros H1 H2. eapply present_extends; eauto.
  - intros a c H im Hc. rewrite Ec. eauto.
  - intros t c. rewrite Eu. intros H im Hc. rewrite Ec. exact (li_used0 t c H im Hc).
  - intros t ims im H Hin. rewrite Ec. destruct Ep as [Ep|Ep]; rewrite Ep in H.
    + discriminate.
    + eauto.
  - rewrite Er. assumption.
Qed.

Lemma fresh_space_live (s : LoaderState) (n : NsPath) (p : ProfileId) :
  loader_inv s -> ~ In n (ls_spaces s) -> pid_ns p = n ->
  st_live (ls_store s) p = None.
Proof.
  intros HI Hn Hp. destruct (st_live (ls_store s) p) as [a|] eqn:E; [|reflexivity].
  exfalso. apply Hn. rewrite <- Hp. eapply li_spaces; eauto.
Qed.

Lemma default_not_unconfined (n m : NsPath) :
  pid_eqb (default_of n) (unconfined_of m) = false.
Proof. apply pid_eqb_neq. discriminate. Qed.

Lemma empty_store_inv : store_inv empty_store.
Proof.
  split; [|split].
  - intros a c H. discriminate.
  - intros p a. split; [discriminate|]. intros [c [H _]]. discriminate.
  - intros a b c H. discriminate.
Qed.

Lemma setup_store_inv : store_inv setup_store.
Proof.
  destruct (add_builtin_inv empty_store (unconfined_of ns_root) empty_store_inv
    eq_refl) as [H _].
  exact (proj1 (add_builtin_inv _ (default_of ns_root) H eq_refl)).
Qed.

(* Where nothing was replaced, only what is held is referenced. *)
Lemma refd_unreplaced (h : nat -> option PCell) (R : nat -> Prop) (a : nat) :
  (forall b c d, h b = Some c -> pc_stage c <> StReplaced d) ->
  Refd h R a -> R a.
Proof.
  intros Hn H. destruct H as [a H|b a c _ Hc Hs]; [exact H|].
  destruct (Hn b c a Hc Hs).
Qed.

Lemma setup_unreplaced (b d : nat) (c : PCell) :
  st_heap setup_store b = Some c -> pc_stage c <> StReplaced d.
Proof.
  simpl. unfold upd. simpl. destruct (Nat.eqb b 1).
  - intros H. injection H as <-. discriminate.
  - destruct (Nat.eqb b 0); [|discriminate].
    intros H. injection H as <-. discriminate.
Qed.

Lemma setup_origin (a : nat) (c : PCell) :
  st_heap setup_store a = Some c -> pc_origin c = Builtin.
Proof.
  simpl. unfold upd. simpl. destruct (Nat.eqb a 1).
  - intros H. injection H as <-. reflexivity.
  - destruct (Nat.eqb a 0); [|discriminate].
    intros H. injection H as <-. reflexivity.
Qed.

Lemma loader_inv_init (s : LoaderState) : loader_init s -> loader_inv s.
Proof.
  intros [E1 [E2 [E3 [E4 [E5 [E6 [E7 [E8 E9]]]]]]]]. constructor.
  - rewrite E1. exact setup_store_inv.
  - intros p a. rewrite E1, E2. simpl.
    destruct (pid_eqb p (default_of ns_root)) eqn:F1.
    + apply pid_eqb_eq in F1. subst p. intros _. left. reflexivity.
    + destruct (pid_eqb p (unconfined_of ns_root)) eqn:F2; [|discriminate].
      apply pid_eqb_eq in F2. subst p. intros _. left. reflexivity.
  - intros a H. unfold referenced in H. rewrite E1, E8 in H.
    apply refd_unreplaced in H; [|intros b c d; apply setup_unreplaced].
    rewrite E1. destruct H as [[p H]|[[t H]|[]]].
    + destruct setup_store_inv as [_ [H2 _]]. apply H2 in H.
      destruct H as [c [Hc _]]. rewrite Hc. discriminate.
    + rewrite E5 in H. subst a. discriminate.
  - intros r ptrs a. rewrite E8. discriminate.
  - intros a c. rewrite E1. intros H im Hc.
    rewrite (setup_origin a c H) in Hc. discriminate.
  - intros t c. rewrite E6. discriminate.
  - intros t ims im. rewrite E3. discriminate.
  - rewrite E8. discriminate.
Qed.

(* A step brings no profile back: what is referenced after it was referenced
   before it, or is a profile that the step made. *)
Definition step_no_revival (s s' : LoaderState) : Prop :=
  st_next (ls_store s) <= st_next (ls_store s') /\
  forall a, referenced s' a ->
    referenced s a \/ fresh (ls_store s) (ls_store s') a.

Definition refs_present (s : LoaderState) : Prop :=
  forall a, referenced s a -> st_heap (ls_store s) a <> None.

Lemma same_store_refs (s s' : LoaderState) :
  loader_inv s -> ls_store s' = ls_store s ->
  (forall t, referenced s (ls_task s' t)) ->
  (forall a, In a (rd_held (ls_readers s')) -> referenced s a) ->
  step_no_revival s s' /\ refs_present s'.
Proof.
  intros HI E HT HH.
  assert (HR : forall a, referenced s' a -> referenced s a).
  { intros a. unfold referenced at 1. rewrite E. apply refd_holders.
    intros x [[p Hp]|[[t <-]|Hx]].
    - exact (live_referenced s p x Hp).
    - apply HT.
    - apply HH. exact Hx. }
  split; [split; [rewrite E; lia|auto]|].
  intros a Ha. rewrite E. apply (li_refd s HI). auto.
Qed.

Lemma new_store_refs (s s' : LoaderState) :
  loader_inv s -> store_extends (ls_store s) (ls_store s') ->
  no_revival (ls_store s) (ls_store s') ->
  st_next (ls_store s) <= st_next (ls_store s') ->
  ls_task s' = ls_task s -> ls_readers s' = ls_readers s ->
  step_no_revival s s' /\ refs_present s'.
Proof.
  intros HI HE HN Hn Et Er.
  assert (HR : forall a, referenced s' a ->
    referenced s a \/ fresh (ls_store s) (ls_store s') a).
  { intros a. unfold referenced. rewrite Et, Er. apply HN. }
  split; [split; assumption|]. intros a Ha. destruct (HR a Ha) as [H|[_ H]].
  - eapply present_extends; [exact HE|]. apply (li_refd s HI). exact H.
  - exact H.
Qed.

Lemma take_refs_in (s : LoaderState) (a b : nat) (l : LookupResult) :
  lookup_ends s a l -> In b (take_refs l) -> referenced s b.
Proof.
  intros H Hb. destruct H as [_|_|c _ Hr]; [destruct Hb|destruct Hb|].
  destruct Hb as [<-|[]]. exact Hr.
Qed.

Lemma held_referenced (s : LoaderState) (a : nat) :
  In a (rd_held (ls_readers s)) -> referenced s a.
Proof. intros H. apply Refd_held. right. right. exact H. Qed.

Lemma new_space_store (s : LoaderState) (n : NsPath) :
  loader_inv s -> ~ In n (ls_spaces s) ->
  store_inv (ls_store (add_space s n)) /\
  store_extends (ls_store s) (ls_store (add_space s n)) /\
  no_revival (ls_store s) (ls_store (add_space s n)).
Proof.
  intros HI Hn.
  pose proof (fresh_space_live s n (unconfined_of n) HI Hn eq_refl) as L1.
  pose proof (fresh_space_live s n (default_of n) HI Hn eq_refl) as L2.
  destruct (add_builtin_inv _ _ (li_store s HI) L1) as [I1 [X1 N1]].
  destruct (add_builtin_inv (add_builtin (ls_store s) (unconfined_of n))
    (default_of n) I1) as [I2' [X2 N2]].
  { cbn [add_builtin st_live]. rewrite default_not_unconfined. exact L2. }
  split; [exact I2'|]. split; [eapply store_extends_trans; eauto|].
  eapply no_revival_trans; [|exact X2|exact N1|exact N2]. simpl. lia.
Qed.

Lemma step_refs (s : LoaderState) (a : LoaderAction) (s' : LoaderState) :
  loader_inv s -> loader_step s a s' -> step_no_revival s s' /\ refs_present s'.
Proof.
  intros HI Hst.
  assert (HT := task_referenced s). assert (HH := held_referenced s).
  destruct Hst as
    [ s t n Ht Hn
    | s t ims Hp Hv
    | s t ims Hp Hv
    | s t ims mem_ok Hp
    | s t p a Ht Hu Hl
    | s t a c Hc Hs
    | s t k a c Ha Hc
    | s t o
    | s t o
    | s r Hr
    | s r a ptrs p Hr Hf
    | s r a ptrs l Hr Hin Hle
    | s r
    | s a Hin
    | s a Hfr H5 ];
    try (apply same_store_refs; [exact HI|reflexivity|exact HT|exact HH]).
  - destruct (new_space_store s n HI Hn) as [_ [X N]].
    apply new_store_refs; auto. simpl. lia.
  - unfold commit.
    destruct (ls_admin s t && mem_ok && set_ok (ls_store s) (ls_spaces s) ims).
    + destruct (install_all_inv ims _ (li_store s HI)) as [_ [X [N L]]].
      apply new_store_refs; auto.
    + apply same_store_refs; [exact HI|reflexivity|exact HT|exact HH].
  - destruct (remove_inv _ _ _ (li_store s HI) Hl) as [_ [X N]].
    apply new_store_refs; auto.
  - apply same_store_refs; [exact HI|reflexivity| |exact HH].
    intros u. simpl. unfold upd. destruct (Nat.eqb u t); [|apply HT].
    apply (live_referenced s (pc_id c)). apply (proj1 (proj2 (li_store s HI))).
    eauto.
  - apply same_store_refs; [exact HI|reflexivity| |exact HH].
    intros u. simpl. destruct k; [|apply HT]. unfold upd.
    destruct (Nat.eqb u t); [|apply HT]. rewrite Ha. apply hook_newest. exact HI.
  - apply same_store_refs; [exact HI|reflexivity|exact HT|].
    intros b. simpl. rewrite in_app_iff. intros [H|H]; [|exact (HH b H)].
    exact (take_refs_in s a b l Hle H).
  - apply same_store_refs; [exact HI|reflexivity|exact HT|].
    intros b H. apply HH. exact (drop_one_in _ _ _ H).
  - assert (HL : forall p, st_live (ls_store s) p <> Some a).
    { intros p H. apply (proj2 Hfr). exact (live_referenced s p a H). }
    destruct (reclaim_inv _ _ (li_store s HI) HL) as [_ N].
    assert (HR : forall b, referenced (set_store s (reclaim_cell (ls_store s) a)) b ->
      referenced s b).
    { intros b Hb. destruct (N _ _ b Hb) as [H|[H1 H2]]; [exact H|].
      exfalso. simpl in H2. unfold upd in H2.
      destruct (Nat.eqb b a); [apply H2; reflexivity|].
      destruct (st_heap (ls_store s) b) as [d|] eqn:E; [|apply H2; reflexivity].
      pose proof (proj1 (li_store s HI) b d E). lia. }
    split; [split; [simpl; lia|auto]|].
    intros b Hb. specialize (HR b Hb). simpl. rewrite upd_other.
    + apply (li_refd s HI). exact HR.
    + intros ->. exact (proj2 Hfr HR).
Qed.

Lemma loader_inv_step (s : LoaderState) (a : LoaderAction) (s' : LoaderState) :
  loader_inv s -> loader_step s a s' -> loader_inv s'.
Proof.
  intros HI Hst. pose proof (proj2 (step_refs s a s' HI Hst)) as HP.
  destruct Hst as
    [ s t n Ht Hn
    | s t ims Hp Hv
    | s t ims Hp Hv
    | s t ims mem_ok Hp
    | s t p a Ht Hu Hl
    | s t a c Hc Hs
    | s t k a c Ha Hc
    | s t o
    | s t o
    | s r Hr
    | s r a ptrs p Hr Hf
    | s r a ptrs l Hr Hin Hle
    | s r
    | s a Hin
    | s a Hfr H5 ].
  - (* namespace *)
    destruct (new_space_store s n HI Hn) as [I1 [X1 N1]].
    apply (extend_store_inv s); try reflexivity; auto.
    + intros q b. simpl. destruct (pid_eqb q (default_of n)) eqn:F1.
      * apply pid_eqb_eq in F1. subst q. auto.
      * destruct (pid_eqb q (unconfined_of n)) eqn:F2.
        -- apply pid_eqb_eq in F2. subst q. auto.
        -- intros H. right. eapply li_spaces; eauto.
    + intros b c im. simpl. unfold upd.
      destruct (Nat.eqb b (S (st_next (ls_store s)))).
      * intros H. injection H as <-. discriminate.
      * destruct (Nat.eqb b (st_next (ls_store s))).
        -- intros H. injection H as <-. discriminate.
        -- intros H Ho. exact (li_origin s HI b c H im Ho).
  - (* unpack *)
    unfold images_verified in Hv. rewrite forallb_forall in Hv.
    destruct HI. constructor; simpl; auto.
    + intros b c H im Ho. destruct (li_origin0 b c H im Ho).
      split; [apply in_or_app; right|]; assumption.
    + intros u c H im Ho. destruct (li_used0 u c H im Ho).
      split; [apply in_or_app; right|]; assumption.
    + intros u ims' im H Hin. injection H as <- <-.
      split; [apply in_or_app; left; exact Hin|]. apply Hv. exact Hin.
  - destruct HI. constructor; simpl; auto. intros u ims' im H. discriminate.
  - (* commit *)
    unfold commit.
    destruct (ls_admin s t && mem_ok && set_ok (ls_store s) (ls_spaces s) ims)
      eqn:E.
    + apply andb_true_iff in E. destruct E as [_ E].
      destruct (install_all_inv ims _ (li_store s HI)) as [I1 [X1 [N1 _]]].
      apply (extend_store_inv s); try reflexivity; auto.
      * intros p a. simpl. apply install_all_spaces.
        -- intros im Him. apply (set_ok_images _ _ _ _ E Him).
        -- intros q b. apply (li_spaces s HI).
      * intros b c im H Ho. simpl in H.
        destruct (install_all_origin _ _ _ _ _ H Ho) as [Hin|[c0 [Hc0 Ho0]]].
        -- exact (li_pending s HI t ims im Hp Hin).
        -- exact (li_origin s HI b c0 Hc0 im Ho0).
    + destruct HI. constructor; simpl; auto. intros u ims' im H. discriminate.
  - (* remove *)
    destruct (remove_inv _ _ _ (li_store s HI) Hl) as [I1 [X1 N1]].
    apply (extend_store_inv s); try reflexivity; auto.
    + intros q b. simpl. destruct (pid_eqb q p); [discriminate|].
      apply (li_spaces s HI).
    + intros b c im. simpl. destruct (Nat.eqb_spec b a) as [->|_].
      * destruct (st_heap (ls_store s) a) as [c0|] eqn:E; [|discriminate].
        simpl. intros H Ho. injection H as <-. exact (li_origin s HI a c0 E im Ho).
      * intros H Ho. exact (li_origin s HI b c H im Ho).
  - (* confine *)
    destruct HI. constructor; simpl; auto.
  - (* hook *)
    pose proof (li_origin s HI a c Hc) as Hor.
    destruct HI. constructor; simpl; auto.
    intros u c1 H. injection H as <- <-. exact Hor.
  - destruct HI. constructor; simpl; auto.
  - destruct HI. constructor; simpl; auto.
  - (* enter *)
    destruct HI. constructor; simpl; auto.
    intros x ptrs a. unfold upd. destruct (Nat.eqb x r); [|eauto].
    intros H. injection H as <-. intros Hin. destruct Hin.
  - (* find *)
    assert (Ha : referenced s a).
    { destruct Hf as [Hf|[t <-]];
        [exact (live_referenced s p a Hf)|apply task_referenced]. }
    destruct HI. constructor; simpl; auto.
    intros x ptrs' b. unfold upd. destruct (Nat.eqb x r); [|eauto].
    intros H. injection H as <-. intros [<-|Hin]; eauto.
  - (* take *)
    pose proof (li_open s HI r ptrs a Hr Hin) as Hpres.
    destruct HI. constructor; simpl; auto.
    destruct Hle; [contradiction|discriminate|discriminate].
  - (* exit *)
    destruct HI. constructor; simpl; auto.
    intros x ptrs a. unfold upd. destruct (Nat.eqb x r); [discriminate|eauto].
  - (* put *)
    destruct HI. constructor; simpl; auto.
  - (* reclaim *)
    assert (HL : forall p, st_live (ls_store s) p <> Some a).
    { intros p H. apply (proj2 Hfr). exact (live_referenced s p a H). }
    destruct (reclaim_inv _ _ (li_store s HI) HL) as [I1 _].
    destruct HI. constructor; simpl; auto.
    + intros r ptrs b H1 H2. rewrite upd_other; [eauto|]. intros ->.
      exact (H5 r ptrs H1 H2).
    + intros b d. unfold upd. destruct (Nat.eqb b a); [discriminate|].
      apply li_origin0.
Qed.

Lemma loader_inv_holds : Invariant PolicyLoaderSystem loader_inv.
Proof.
  apply invariant_of_inductive. split; [exact loader_inv_init|].
  intros s a s'. apply loader_inv_step.
Qed.

(* ------------------------------------------------------------------ *)
(* The properties.                                                     *)

(* The profiles that confine: those of the last mediation, of the profile
   list, and of every task. *)
Definition enforced (s : LoaderState) (c : PCell) : Prop :=
  (exists t, ls_used s = Some (t, c)) \/
  (exists p a, st_live (ls_store s) p = Some a /\
     st_heap (ls_store s) a = Some c) \/
  (exists t, st_heap (ls_store s) (ls_task s t) = Some c).

(* P19. *)
Definition verified_before_use (s : LoaderState) : Prop :=
  forall c im, enforced s c -> pc_origin c = Compiled im ->
    In im (ls_checked s) /\ verify_dfa (im_machine im) = true.

Theorem verified_before_use_holds :
  Invariant PolicyLoaderSystem verified_before_use.
Proof.
  intros s Hs c im He Ho. pose proof (loader_inv_holds s Hs) as HI.
  destruct He as [[t Ht]|[[p [a [_ Ha]]]|[t Ht]]].
  - exact (li_used s HI t c Ht im Ho).
  - exact (li_origin s HI a c Ha im Ho).
  - exact (li_origin s HI _ c Ht im Ho).
Qed.

(* P20. *)
Theorem atomic_load (s s' : LoaderState) (t : nat) (ims : list Image)
    (mem_ok : bool) :
  Reachable PolicyLoaderSystem s ->
  ls_pending s = Some (t, ims) ->
  loader_step s (LCommit mem_ok) s' ->
  (ls_outcome s' = Some true /\
   forall im, In im ims -> exists a,
     st_live (ls_store s') (im_id im) = Some a /\
     st_heap (ls_store s') a =
       Some {| pc_id := im_id im; pc_origin := Compiled im; pc_stage := StLive |}) \/
  (ls_outcome s' = Some false /\ ls_store s' = ls_store s).
Proof.
  intros Hr Hp Hst. pose proof (loader_inv_holds s Hr) as HI.
  inversion Hst as [| | |s0 t0 ims0 m Hp0 E1 E2| | | | | | | | | | |]; subst.
  rewrite Hp in Hp0. injection Hp0 as <- <-. unfold commit.
  destruct (ls_admin s t && mem_ok && set_ok (ls_store s) (ls_spaces s) ims) eqn:E.
  - left. split; [reflexivity|]. intros im Him. simpl.
    apply install_all_live; [apply (li_store s HI)| |exact Him].
    apply andb_true_iff in E. destruct E as [_ E]. unfold set_ok in E.
    apply andb_true_iff in E. exact (proj2 E).
  - right. split; reflexivity.
Qed.

(* The task on whose behalf an action manages policy. *)
Definition loader_actor (s : LoaderState) (a : LoaderAction) : option nat :=
  match a with
  | LNamespace t _ => Some t
  | LRemove t _ => Some t
  | LCommit _ => option_map fst (ls_pending s)
  | _ => None
  end.

(* P21: a step that adds, replaces or takes off a name of the profile list. *)
Theorem loading_is_privileged (s s' : LoaderState) (a : LoaderAction)
    (p : ProfileId) :
  Reachable PolicyLoaderSystem s ->
  loader_step s a s' ->
  st_live (ls_store s') p <> st_live (ls_store s) p ->
  exists t, loader_actor s a = Some t /\ ls_admin s t = true.
Proof.
  intros _ Hst Hd. destruct Hst; simpl in *; try contradiction; eauto.
  - match goal with
    | H : ls_pending _ = _ |- _ => rewrite H
    end.
    unfold commit in Hd.
    destruct (ls_admin s t) eqn:E; [exists t; auto|]. simpl in Hd. contradiction.
Qed.

(* P22: the parent is neither installed nor in the set itself. *)
Theorem parent_must_exist (s s' : LoaderState) (t : nat) (ims : list Image)
    (im : Image) (parent : ProfileId) (mem_ok : bool) :
  Reachable PolicyLoaderSystem s ->
  ls_pending s = Some (t, ims) -> In im ims -> im_parent im = Some parent ->
  st_live (ls_store s) parent = None -> ~ In parent (map im_id ims) ->
  loader_step s (LCommit mem_ok) s' ->
  ls_outcome s' = Some false /\ ls_store s' = ls_store s.
Proof.
  intros _ Hp Hin Hpar Hnl Hni Hst.
  inversion Hst as [| | |s0 t0 ims0 m Hp0 E1 E2| | | | | | | | | | |]; subst.
  rewrite Hp in Hp0. injection Hp0 as <- <-. unfold commit.
  destruct (ls_admin s t && mem_ok && set_ok (ls_store s) (ls_spaces s) ims) eqn:E.
  - exfalso. apply andb_true_iff in E. destruct E as [_ E].
    destruct (set_ok_images _ _ _ _ E Hin) as [_ [Hx _]].
    unfold parent_exists in Hx. rewrite Hpar, Hnl in Hx.
    apply mem_pid_in in Hx. contradiction.
  - split; reflexivity.
Qed.

Lemma unconfined_name_ok (n : NsPath) : name_is_unconfined (unconfined_of n) = true.
Proof. apply pid_eqb_refl. Qed.

Lemma unconfined_kept (s s' : LoaderState) (n : NsPath) (a : nat) :
  loader_inv s -> (exists x, loader_step s x s') ->
  st_live (ls_store s) (unconfined_of n) = Some a ->
  st_live (ls_store s') (unconfined_of n) = Some a.
Proof.
  intros HI [x Hst] H.
  destruct Hst as
    [ s t m Ht Hn
    | s t ims Hp Hv
    | s t ims Hp Hv
    | s t ims mem_ok Hp
    | s t p b Ht Hu Hl
    | s t b c Hc Hs
    | s t k b c Ha Hc
    | s t o
    | s t o
    | s r Hr
    | s r b ptrs p Hr Hf
    | s r b ptrs l Hr Hin Hle
    | s r
    | s b Hin
    | s b Hfr H5 ]; try exact H.
  - simpl. assert (Hm : n <> m).
    { intros ->. apply Hn. exact (li_spaces s HI _ _ H). }
    assert (E1 : pid_eqb (unconfined_of n) (default_of m) = false)
      by (apply pid_eqb_neq; discriminate).
    assert (E2 : pid_eqb (unconfined_of n) (unconfined_of m) = false)
      by (apply pid_eqb_neq; intros E; injection E as E; contradiction).
    rewrite E1, E2. exact H.
  - unfold commit.
    destruct (ls_admin s t && mem_ok && set_ok (ls_store s) (ls_spaces s) ims)
      eqn:E; [|exact H].
    simpl. rewrite install_all_other; [exact H|]. intros Hin.
    apply in_flat_map in Hin. destruct Hin as [im [Him Hd]].
    apply andb_true_iff in E. destruct E as [_ E].
    destruct (set_ok_images _ _ _ _ E Him) as [_ [_ Hx]].
    specialize (Hx _ Hd). rewrite unconfined_name_ok in Hx. discriminate.
  - simpl. destruct (pid_eqb (unconfined_of n) p) eqn:E; [|exact H].
    apply pid_eqb_eq in E. subst p. rewrite unconfined_name_ok in Hu. discriminate.
Qed.

(* A run that replaces the default profile of the root namespace. *)
Definition new_default : Image :=
  {| im_id := default_of ns_root;
     im_parent := None;
     im_renames := None;
     im_mode := MEnforce;
     im_machine := sample_dfa |}.

Definition setup_state : LoaderState :=
  {| ls_admin := fun _ => true;
     ls_store := setup_store;
     ls_spaces := [ns_root];
     ls_pending := None;
     ls_checked := [];
     ls_task := fun _ => 0;
     ls_used := None;
     ls_grants := [];
     ls_readers := {| rd_open := fun _ => None;
                      rd_held := [];
                      rd_result := FoundNothing |};
     ls_outcome := None |}.

Definition unpacked_state : LoaderState :=
  set_pending setup_state (Some (0, [new_default])) [new_default] setup_store None.

Lemma setup_reachable : Reachable PolicyLoaderSystem setup_state.
Proof. apply R_init. repeat split. Qed.

Lemma unpacked_reachable : Reachable PolicyLoaderSystem unpacked_state.
Proof.
  apply (R_step PolicyLoaderSystem setup_state (LUnpack 0 [new_default]));
    [exact setup_reachable|].
  apply (LS_unpack_ok setup_state 0 [new_default]); [reflexivity|].
  vm_compute. reflexivity.
Qed.

Lemma default_replaced :
  loader_step unpacked_state (LCommit true) (commit unpacked_state 0 [new_default] true) /\
  st_live (ls_store unpacked_state) (default_of ns_root) = Some 1 /\
  st_live (ls_store (commit unpacked_state 0 [new_default] true))
    (default_of ns_root) = Some 2.
Proof.
  split; [apply LS_commit; reflexivity|]. split; vm_compute; reflexivity.
Qed.

(* P23. *)
Theorem unconfined_immutable :
  (forall s s' n a, Reachable PolicyLoaderSystem s ->
     Steps PolicyLoaderSystem (fun _ => True) s s' ->
     st_live (ls_store s) (unconfined_of n) = Some a ->
     st_live (ls_store s') (unconfined_of n) = Some a) /\
  (exists s s' a b mem_ok, Reachable PolicyLoaderSystem s /\
     loader_step s (LCommit mem_ok) s' /\
     st_live (ls_store s) (default_of ns_root) = Some a /\
     st_live (ls_store s') (default_of ns_root) = Some b /\ a <> b).
Proof.
  split.
  - intros s s' n a Hr Hs Ha. induction Hs as [|s t u x Hs IH _ Hst];
      [exact Ha|].
    apply (unconfined_kept t u n a).
    + apply loader_inv_holds. eapply steps_reachable; eauto.
    + exists x. exact Hst.
    + apply IH; assumption.
  - destruct default_replaced as [H1 [H2 H3]].
    exists unpacked_state, (commit unpacked_state 0 [new_default] true), 1, 2, true.
    split; [exact unpacked_reachable|]. split; [exact H1|].
    split; [exact H2|]. split; [exact H3|discriminate].
Qed.

(* P24: only the task itself ends an access it was granted; no load, no
   replacement and no removal does. *)
Theorem replacement_keeps_access (s s' : LoaderState) (t o : nat) :
  Reachable PolicyLoaderSystem s ->
  Steps PolicyLoaderSystem (fun a => a <> LClose t o) s s' ->
  In (t, o) (ls_grants s) -> In (t, o) (ls_grants s').
Proof.
  intros _ Hs Hin. induction Hs as [|s x u a _ IH Ha Hst]; [exact Hin|].
  specialize (IH Hin). simpl in Hst. destruct Hst; simpl; auto.
  - unfold commit.
    match goal with
    | |- context [if ?b then _ else _] => destruct b
    end; exact IH.
  - apply in_in_remove; [|exact IH]. intros E. injection E as <- <-.
    apply Ha. reflexivity.
Qed.

(* b is a, or replaced it, directly or not. *)
Inductive Replacement (h : nat -> option PCell) : nat -> nat -> Prop :=
  | Rep_self (a : nat) : Replacement h a a
  | Rep_next (a b x : nat) (c : PCell) :
      h a = Some c -> pc_stage c = StReplaced b -> Replacement h b x ->
      Replacement h a x.

Lemma newest_replacement (h : nat -> option PCell) (f a : nat) :
  Replacement h a (newest f h a).
Proof.
  revert a. induction f as [|f IH]; intros a; simpl; [constructor|].
  destruct (h a) as [c|] eqn:E; [|constructor].
  destruct (pc_stage c) eqn:Es; try constructor.
  eapply Rep_next; eauto.
Qed.

(* P25: the hook mediates with the profile at the end of the replacements of
   the task's own: never a replaced one, and the listed one of its name
   unless it was removed. The task keeps it only in a hook of its own. *)
Theorem current_version_used (s s' : LoaderState) (t : nat) (k : HookKind) :
  Reachable PolicyLoaderSystem s ->
  loader_step s (LHook t k) s' ->
  exists a c, ls_used s' = Some (t, c) /\
    st_heap (ls_store s) a = Some c /\
    Replacement (st_heap (ls_store s)) (ls_task s t) a /\
    (forall b, pc_stage c <> StReplaced b) /\
    (st_live (ls_store s) (pc_id c) = Some a \/ pc_stage c = StRemoved) /\
    ls_task s' t = match k with
                   | HookOwnTask => a
                   | HookElsewhere => ls_task s t
                   end.
Proof.
  intros Hr Hst. pose proof (loader_inv_holds s Hr) as HI.
  inversion Hst as [| | | | | |s0 t0 k0 a c Ha Hc E1 E2| | | | | | | |]; subst.
  destruct (hook_newest s t HI) as [_ [c' [Hc' Hs']]].
  rewrite Hc in Hc'. injection Hc' as <-.
  eexists _, c. split; [reflexivity|]. split; [exact Hc|].
  split; [apply newest_replacement|]. split.
  - intros b. destruct Hs'; congruence.
  - split.
    + destruct Hs' as [Hs'|Hs']; [left|right; exact Hs'].
      destruct (li_store s HI) as [_ [H2 _]]. apply H2. eauto.
    + simpl. destruct k; [apply upd_same|reflexivity].
Qed.

(* The parts of P26 that are about profiles (the property itself, for profiles
   and labels, is in Release.v). First, a lookup never reaches reclaimed
   memory, and whatever is still referenced is still in memory. *)
Definition no_use_after_release (s : LoaderState) : Prop :=
  rd_result (ls_readers s) <> FoundReclaimed /\
  (forall a, referenced s a -> st_heap (ls_store s) a <> None).

Theorem no_use_after_release_holds :
  Invariant PolicyLoaderSystem no_use_after_release.
Proof.
  intros s Hs. pose proof (loader_inv_holds s Hs) as HI.
  split; [exact (li_result s HI)|exact (li_refd s HI)].
Qed.

(* The lookup of a profile returns it only while something refers to it, and
   then adds its own reference; once the last one was dropped it returns no
   profile and takes nothing. *)
Theorem profile_lookup_takes_reference (s s' : LoaderState) (r a : nat) :
  Reachable PolicyLoaderSystem s ->
  loader_step s (LTake r a) s' ->
  exists c, st_heap (ls_store s) a = Some c /\
    ((referenced s a /\ rd_result (ls_readers s') = FoundProfile a c /\
      In a (rd_held (ls_readers s'))) \/
     (~ referenced s a /\ rd_result (ls_readers s') = FoundReleased /\
      rd_held (ls_readers s') = rd_held (ls_readers s))).
Proof.
  intros Hr Hst. pose proof (loader_inv_holds s Hr) as HI.
  inversion Hst as [| | | | | | | | | | |s0 r0 a0 ptrs l Ho Hin Hle| | |]; subst.
  pose proof (li_open s HI r ptrs a Ho Hin) as Hp.
  destruct Hle as [Hn|[Hn Hf]|c Hc Hf]; [contradiction| |].
  - destruct (st_heap (ls_store s) a) as [c|]; [|contradiction].
    exists c. split; [reflexivity|]. right. auto.
  - exists c. split; [exact Hc|]. left. split; [exact Hf|].
    split; [reflexivity|]. left. reflexivity.
Qed.

(* The release of the last reference is final: whatever happens afterwards,
   nothing refers to the profile again. *)
Theorem released_profile_stays_released (s s' : LoaderState) (a : nat) :
  Reachable PolicyLoaderSystem s ->
  Steps PolicyLoaderSystem (fun _ => True) s s' ->
  a < st_next (ls_store s) -> ~ referenced s a -> ~ referenced s' a.
Proof.
  intros Hr Hs Ha Hn.
  assert (H : a < st_next (ls_store s') /\ ~ referenced s' a);
    [|exact (proj2 H)].
  induction Hs as [s|s t u x Hs IH _ Hst]; [split; assumption|].
  destruct (IH Hr Ha Hn) as [Ha' Hn'].
  assert (HI : loader_inv t)
    by (apply loader_inv_holds; eapply steps_reachable; eauto).
  destruct (step_refs t x u HI Hst) as [[HN HR] _].
  split; [lia|]. intros H. destruct (HR a H) as [H'|[H' _]]; [auto|lia].
Qed.

(* So no lookup returns the profile, then or at any later time. *)
Theorem released_profile_not_returned (s s' s'' : LoaderState) (a r b : nat)
    (c : PCell) :
  Reachable PolicyLoaderSystem s -> freed s a ->
  Steps PolicyLoaderSystem (fun _ => True) s s' ->
  loader_step s' (LTake r b) s'' ->
  rd_result (ls_readers s'') = FoundProfile b c -> b <> a.
Proof.
  intros Hr [Hp Hn] Hs Hst Hf ->.
  assert (Ha : a < st_next (ls_store s)).
  { destruct (st_heap (ls_store s) a) as [d|] eqn:E; [|contradiction].
    exact (proj1 (li_store s (loader_inv_holds s Hr)) a d E). }
  pose proof (released_profile_stays_released s s' a Hr Hs Ha Hn) as Hn'.
  assert (Hr' : Reachable PolicyLoaderSystem s') by (eapply steps_reachable; eauto).
  destruct (profile_lookup_takes_reference s' s'' r a Hr' Hst)
    as [d [_ [[H _]|[_ [H _]]]]]; [contradiction|congruence].
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

Theorem verified_before_use_excludes : Excludes verified_before_use.
Proof.
  exists (set_task setup_state (fun _ => 0)
    (Some (0, {| pc_id := default_of ns_root;
                 pc_origin := Compiled new_default;
                 pc_stage := StLive |}))).
  intros H. destruct (H _ new_default (or_introl (ex_intro _ 0 eq_refl)) eq_refl)
    as [Hin _].
  destruct Hin.
Qed.

Theorem no_use_after_release_excludes : Excludes no_use_after_release.
Proof.
  exists (set_readers setup_state (fun _ => None) [] FoundReclaimed).
  intros [H _]. apply H. reflexivity.
Qed.

(* A reader points to the default profile of the root namespace; the profile
   is removed, which drops its last reference; the lookup of the reader then
   returns no profile, and the memory can not be reclaimed before the reader
   leaves its read section. *)
Definition reader_points : LoaderState :=
  set_readers setup_state (upd (upd (fun _ => None) 0 (Some [])) 0 (Some [1]))
    [] FoundNothing.

Definition default_removed : LoaderState :=
  set_store reader_points (remove_profile setup_store (default_of ns_root) 1).

Lemma default_removed_reachable : Reachable PolicyLoaderSystem default_removed.
Proof.
  apply (R_step PolicyLoaderSystem reader_points (LRemove 0 (default_of ns_root)));
    [|apply LS_remove; reflexivity].
  apply (R_step PolicyLoaderSystem
    (set_readers setup_state (upd (fun _ => None) 0 (Some [])) [] FoundNothing)
    (LFind 0 1)).
  - apply (R_step PolicyLoaderSystem setup_state (LEnter 0));
      [exact setup_reachable|]. apply (LS_enter setup_state 0). reflexivity.
  - apply (LS_find
      (set_readers setup_state (upd (fun _ => None) 0 (Some [])) [] FoundNothing)
      0 1 [] (default_of ns_root)); [reflexivity|]. left. reflexivity.
Qed.

Lemma default_removed_freed : freed default_removed 1.
Proof.
  split; [discriminate|]. intros H. apply refd_unreplaced in H.
  - destruct H as [[p H]|[[t H]|[]]]; [|discriminate].
    simpl in H. destruct (pid_eqb p (default_of ns_root)); [discriminate|].
    destruct (pid_eqb p (unconfined_of ns_root)); discriminate.
  - intros b c d. simpl. destruct (Nat.eqb b 1).
    + intros E. injection E as <-. discriminate.
    + apply setup_unreplaced.
Qed.

Theorem removal_drops_last_reference :
  exists s s', Reachable PolicyLoaderSystem s /\ freed s 1 /\
    loader_step s (LTake 0 1) s' /\
    rd_result (ls_readers s') = FoundReleased /\
    ~ I5 {| rc_object := 1; rc_open := rd_open (ls_readers s) |}.
Proof.
  exists default_removed. eexists. split; [exact default_removed_reachable|].
  split; [exact default_removed_freed|]. split.
  - apply (LS_take default_removed 0 1 [1] FoundReleased);
      [reflexivity|left; reflexivity|].
    apply LE_released. exact default_removed_freed.
  - split; [reflexivity|]. intros H. apply (H 0 [1] eq_refl). left. reflexivity.
Qed.
