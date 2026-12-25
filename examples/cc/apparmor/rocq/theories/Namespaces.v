(* C4, the policy namespaces: hierarchical sets of profiles and labels, and
   the policy a task can see and manage. *)
From Stdlib Require Import String List Arith Bool.
From AppArmor Require Import Cleanroom DataModel.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* The policy of one namespace: its profiles by name, each with a number
   that stands for its content, 0 being a built-in profile.             *)

Definition Policy : Type := list (PName * nat).

Definition builtin_content : nat := 0.

Definition pname_dec (a b : PName) : {a = b} + {a <> b} :=
  list_eq_dec string_dec a b.

Definition pids_dec (a b : list ProfileId) : {a = b} + {a <> b} :=
  list_eq_dec pid_dec a b.

(* Load a profile: replace the one of that name, or add it. *)
Fixpoint put_profile (nm : PName) (c : nat) (l : Policy) : Policy :=
  match l with
  | [] => [(nm, c)]
  | (x, d) :: r =>
      if pname_dec x nm then (nm, c) :: r else (x, d) :: put_profile nm c r
  end.

Definition drop_profile (nm : PName) (l : Policy) : Policy :=
  filter (fun x => if pname_dec (fst x) nm then false else true) l.

(* A namespace is created with its unconfined and its default profile. *)
Definition new_policy : Policy :=
  [(unconfined_name, builtin_content); (default_name, builtin_content)].

(* ------------------------------------------------------------------ *)
(* The names shown to a viewer.                                        *)

(* A namespace below the viewer is shown by its name relative to the viewer.
   The viewer's own namespace is its root, and has no name to show. Any other
   is hidden. *)
Inductive ShownName : Type :=
  | ShownAs (relative : NsPath)
  | ShownOwn
  | ShownHidden.

Definition show_ns (viewer n : NsPath) : ShownName :=
  if ns_child viewer n then ShownAs (skipn (length viewer) n)
  else if ns_eqb viewer n then ShownOwn
  else ShownHidden.

Record Display : Type := {
  sh_viewer : NsPath;
  sh_ns : NsPath;
  sh_name : ShownName }.

(* ------------------------------------------------------------------ *)
(* The namespaces, as a state machine.                                 *)

(* The current namespace of a task, and the profiles of its stack, which can
   belong to other namespaces. *)
Record TaskView : Type := {
  tv_current : NsPath;
  tv_stack : list ProfileId }.

(* ne_spaces: the namespaces that exist. ne_listed: those that the list of
   their parent holds (and the root). *)
Record NsState : Type := {
  ne_spaces : list NsPath;
  ne_listed : list NsPath;
  ne_policy : NsPath -> Policy;
  ne_labels : NsPath -> list (list ProfileId);
  ne_task : nat -> TaskView;
  ne_shown : list Display }.

Inductive NsAction : Type :=
  | NLoad (t : nat) (n : NsPath) (nm : PName) (content : nat)
  | NRemoveProfile (t : nat) (n : NsPath) (nm : PName)
  | NUnlist (t : nat) (n : NsPath)
  | NReap (n : NsPath)
  | NLabel (n : NsPath) (l : list ProfileId)
  | NEnter (t : nat) (n : NsPath)
  | NStack (t : nat) (ps : list ProfileId)
  | NShow (t : nat) (n : NsPath).

Definition at_ns {A : Type} (f : NsPath -> A) (n : NsPath) (v : A) : NsPath -> A :=
  fun m => if ns_eqb m n then v else f m.

Definition current_of (s : NsState) (t : nat) : NsPath := tv_current (ne_task s t).

(* What a task can manage: its current namespace and those below it. *)
Definition can_manage (s : NsState) (t : nat) (n : NsPath) : bool :=
  ns_below (current_of s t) n.

(* What a task can see: the profiles of the same namespaces. *)
Definition visible_policy (s : NsState) (t : nat) : list (ProfileId * nat) :=
  flat_map (fun n =>
    map (fun x => ({| pid_ns := n; pid_name := fst x |}, snd x)) (ne_policy s n))
    (filter (ns_below (current_of s t)) (ne_spaces s)).

Definition with_policy (s : NsState) (sp ls : list NsPath) (n : NsPath)
    (p : Policy) : NsState :=
  {| ne_spaces := sp;
     ne_listed := ls;
     ne_policy := at_ns (ne_policy s) n p;
     ne_labels := ne_labels s;
     ne_task := ne_task s;
     ne_shown := ne_shown s |}.

Definition with_task (s : NsState) (t : nat) (v : TaskView) : NsState :=
  {| ne_spaces := ne_spaces s;
     ne_listed := ne_listed s;
     ne_policy := ne_policy s;
     ne_labels := ne_labels s;
     ne_task := upd (ne_task s) t v;
     ne_shown := ne_shown s |}.

(* Something still refers to a namespace: a task, a profile of a task's
   stack, or a namespace created below it. *)
Definition ns_referenced (s : NsState) (n : NsPath) : Prop :=
  (exists t, current_of s t = n) \/
  (exists t p, In p (tv_stack (ne_task s t)) /\ pid_ns p = n) \/
  (exists m, In m (ne_spaces s) /\ ns_child n m = true).

(* NS_stack: a task takes into its stack only profiles it can see. Those of
   other namespaces that its stack holds are the ones it had when it entered
   its current namespace. *)
Inductive ns_step : NsState -> NsAction -> NsState -> Prop :=
  | NS_load (s : NsState) (t : nat) (n : NsPath) (nm : PName) (c : nat) :
      can_manage s t n = true ->
      nm <> unconfined_name ->
      In n (ne_listed s) ->
      In n (ne_spaces s) ->
      ns_step s (NLoad t n nm c)
        (with_policy s (ne_spaces s) (ne_listed s) n
           (put_profile nm c (ne_policy s n)))
  | NS_load_create (s : NsState) (t : nat) (n : NsPath) (nm : PName) (c : nat) :
      can_manage s t n = true ->
      nm <> unconfined_name ->
      ~ In n (ne_spaces s) ->
      n <> ns_root ->
      In (ns_parent n) (ne_spaces s) ->
      ns_step s (NLoad t n nm c)
        (with_policy s (n :: ne_spaces s) (n :: ne_listed s) n
           (put_profile nm c new_policy))
  | NS_remove_profile (s : NsState) (t : nat) (n : NsPath) (nm : PName) :
      can_manage s t n = true ->
      nm <> unconfined_name ->
      ns_step s (NRemoveProfile t n nm)
        (with_policy s (ne_spaces s) (ne_listed s) n
           (drop_profile nm (ne_policy s n)))
  | NS_unlist (s : NsState) (t : nat) (n : NsPath) :
      ns_child (current_of s t) n = true ->
      ns_step s (NUnlist t n)
        (with_policy s (ne_spaces s) (remove ns_dec n (ne_listed s)) n
           (ne_policy s n))
  | NS_reap (s : NsState) (n : NsPath) :
      ~ In n (ne_listed s) ->
      ~ ns_referenced s n ->
      ns_step s (NReap n)
        {| ne_spaces := remove ns_dec n (ne_spaces s);
           ne_listed := ne_listed s;
           ne_policy := at_ns (ne_policy s) n [];
           ne_labels := at_ns (ne_labels s) n [];
           ne_task := ne_task s;
           ne_shown := ne_shown s |}
  | NS_label (s : NsState) (n : NsPath) (l : list ProfileId) :
      In n (ne_spaces s) ->
      ns_step s (NLabel n l)
        {| ne_spaces := ne_spaces s;
           ne_listed := ne_listed s;
           ne_policy := ne_policy s;
           ne_labels :=
             at_ns (ne_labels s) n
               (if in_dec pids_dec (canon l) (ne_labels s n)
                then ne_labels s n else canon l :: ne_labels s n);
           ne_task := ne_task s;
           ne_shown := ne_shown s |}
  | NS_enter (s : NsState) (t : nat) (n : NsPath) :
      In n (ne_spaces s) ->
      ns_child (current_of s t) n = true ->
      ns_step s (NEnter t n)
        (with_task s t {| tv_current := n; tv_stack := tv_stack (ne_task s t) |})
  | NS_stack (s : NsState) (t : nat) (ps : list ProfileId) :
      (forall p, In p ps -> In (pid_ns p) (ne_spaces s) /\
         (can_manage s t (pid_ns p) = true \/ In p (tv_stack (ne_task s t)))) ->
      ns_step s (NStack t ps)
        (with_task s t {| tv_current := current_of s t; tv_stack := ps |})
  | NS_show (s : NsState) (t : nat) (n : NsPath) :
      In n (ne_spaces s) ->
      ns_step s (NShow t n)
        {| ne_spaces := ne_spaces s;
           ne_listed := ne_listed s;
           ne_policy := ne_policy s;
           ne_labels := ne_labels s;
           ne_task := ne_task s;
           ne_shown :=
             {| sh_viewer := current_of s t;
                sh_ns := n;
                sh_name := show_ns (current_of s t) n |} :: ne_shown s |}.

(* The root namespace exists from system setup. *)
Definition ns_init (s : NsState) : Prop :=
  ne_spaces s = [ns_root] /\ ne_listed s = [ns_root] /\
  (forall n, ne_policy s n = if ns_eqb n ns_root then new_policy else []) /\
  (forall n, ne_labels s n = []) /\
  (forall t, ne_task s t =
     {| tv_current := ns_root; tv_stack := [unconfined_of ns_root] |}) /\
  ne_shown s = [].

Definition NamespaceSystem : System :=
  {| State := NsState;
     Action := NsAction;
     init := ns_init;
     step := ns_step |}.

(* The task that asks for an action. *)
Definition ns_actor (a : NsAction) : option nat :=
  match a with
  | NLoad t _ _ _ => Some t
  | NRemoveProfile t _ _ => Some t
  | NUnlist t _ => Some t
  | NEnter t _ => Some t
  | NStack t _ => Some t
  | NShow t _ => Some t
  | NReap _ => None
  | NLabel _ _ => None
  end.

(* ------------------------------------------------------------------ *)
(* Lemmas on the policy of one namespace.                              *)

Lemma put_profile_names (nm x : PName) (c : nat) (l : Policy) :
  In x (map fst (put_profile nm c l)) <-> x = nm \/ In x (map fst l).
Proof.
  induction l as [|[y d] l IH]; simpl; [intuition|].
  destruct (pname_dec y nm) as [->|Hy]; simpl; [intuition|]. rewrite IH. intuition.
Qed.

Lemma put_profile_nodup (nm : PName) (c : nat) (l : Policy) :
  NoDup (map fst l) -> NoDup (map fst (put_profile nm c l)).
Proof.
  induction l as [|[y d] l IH]; simpl; intros H.
  - constructor; [simpl; tauto|constructor].
  - inversion H as [|a b Hn Hd]; subst.
    destruct (pname_dec y nm) as [->|Hy]; simpl; [constructor; assumption|].
    constructor; [|apply IH; exact Hd]. rewrite put_profile_names.
    intros [E|E]; [contradiction|exact (Hn E)].
Qed.

Lemma put_profile_other (nm x : PName) (c d : nat) (l : Policy) :
  x <> nm -> In (x, d) l -> In (x, d) (put_profile nm c l).
Proof.
  intros Hx. induction l as [|[y e] l IH]; simpl; [auto|].
  destruct (pname_dec y nm) as [->|Hy]; simpl; intros [H|H]; auto.
  injection H as <- <-. contradiction.
Qed.

Lemma drop_profile_nodup (nm : PName) (l : Policy) :
  NoDup (map fst l) -> NoDup (map fst (drop_profile nm l)).
Proof.
  induction l as [|[y d] l IH]; simpl; intros H; [constructor|].
  inversion H as [|a b Hn Hd]; subst.
  destruct (pname_dec y nm); simpl; [auto|]. constructor; [|auto].
  intros Hin. apply Hn. apply in_map_iff in Hin.
  destruct Hin as [z [<- Hz]]. apply filter_In in Hz. apply in_map. tauto.
Qed.

Lemma drop_profile_other (nm x : PName) (d : nat) (l : Policy) :
  x <> nm -> In (x, d) l -> In (x, d) (drop_profile nm l).
Proof.
  intros Hx H. apply filter_In. split; [exact H|]. simpl.
  destruct (pname_dec x nm); [contradiction|reflexivity].
Qed.

Arguments put_profile nm c l : simpl never.

Arguments drop_profile nm l : simpl never.

Lemma remove_nodup (n : NsPath) (l : list NsPath) :
  NoDup l -> NoDup (remove ns_dec n l).
Proof.
  induction 1 as [|x l Hx Hl IH]; simpl; [constructor|].
  destruct (ns_dec n x); [exact IH|]. constructor; [|exact IH].
  intros H. apply in_remove in H. tauto.
Qed.

Lemma at_ns_same (A : Type) (f : NsPath -> A) (n : NsPath) (v : A) :
  at_ns f n v n = v.
Proof. unfold at_ns. rewrite ns_eqb_refl. reflexivity. Qed.

Lemma at_ns_other (A : Type) (f : NsPath -> A) (n m : NsPath) (v : A) :
  m <> n -> at_ns f n v m = f m.
Proof. intros H. unfold at_ns. rewrite (proj2 (ns_eqb_neq m n) H). reflexivity. Qed.

(* ------------------------------------------------------------------ *)
(* The invariants.                                                     *)

(* P27: one namespace of each name, one profile and one label of each name
   in a namespace; and the same name in two namespaces is two profiles. *)
Definition unique_names (s : NsState) : Prop :=
  NoDup (ne_spaces s) /\
  (forall n, NoDup (map fst (ne_policy s n))) /\
  (forall n, NoDup (ne_labels s n)) /\
  (forall t n m nm, n <> m ->
     pid_eqb {| pid_ns := n; pid_name := nm |}
             {| pid_ns := m; pid_name := nm |} = false /\
     NoDup (map fst (visible_policy s t))).

(* P31. *)
Definition unconfined_present (s : NsState) : Prop :=
  In ns_root (ne_spaces s) /\
  forall n, In n (ne_spaces s) ->
    In (unconfined_name, builtin_content) (ne_policy s n).

(* P32. *)
Definition names_hidden (s : NsState) : Prop :=
  forall d rel, In d (ne_shown s) -> sh_name d = ShownAs rel ->
    ns_child (sh_viewer d) (sh_ns d) = true /\ sh_ns d = sh_viewer d ++ rel.

Definition names_inv (s : NsState) : Prop :=
  NoDup (ne_spaces s) /\
  (forall n, NoDup (map fst (ne_policy s n))) /\
  (forall n, NoDup (ne_labels s n)).

Lemma new_policy_nodup : NoDup (map fst new_policy).
Proof.
  simpl. constructor.
  - simpl. intros [H|H]; [discriminate|exact H].
  - constructor; [simpl; tauto|constructor].
Qed.

Lemma names_inv_holds : Invariant NamespaceSystem names_inv.
Proof.
  apply invariant_of_inductive. split.
  - intros s [H1 [_ [H3 [H4 _]]]]. split; [|split].
    + rewrite H1. constructor; [simpl; tauto|constructor].
    + intros n. rewrite H3. destruct (ns_eqb n ns_root);
        [exact new_policy_nodup|constructor].
    + intros n. rewrite H4. constructor.
  - intros s a s' [H1 [H2 H3]] Hst. simpl in Hst.
    assert (HP : forall n p, NoDup (map fst p) ->
              forall m, NoDup (map fst (at_ns (ne_policy s) n p m))).
    { intros n p Hp m. unfold at_ns. destruct (ns_eqb m n); auto. }
    destruct Hst; split; try split; simpl; auto using put_profile_nodup,
      drop_profile_nodup, new_policy_nodup, remove_nodup.
    + constructor; assumption.
    + apply HP. constructor.
    + intros m. unfold at_ns. destruct (ns_eqb m n); [constructor|auto].
    + intros m. unfold at_ns. destruct (ns_eqb m n); [|auto].
      destruct (in_dec pids_dec (canon l) (ne_labels s n)); [auto|].
      constructor; auto.
Qed.

Lemma visible_nodup (s : NsState) (t : nat) :
  names_inv s -> NoDup (map fst (visible_policy s t)).
Proof.
  intros [H1 [H2 _]]. unfold visible_policy.
  assert (H : NoDup (filter (ns_below (current_of s t)) (ne_spaces s)))
    by (apply NoDup_filter; exact H1).
  induction H as [|n l Hn Hl IH]; [constructor|].
  cbn [flat_map]. rewrite map_app. apply NoDup_app.
  - rewrite map_map. simpl. rewrite <- (map_map fst
      (fun nm => {| pid_ns := n; pid_name := nm |})).
    apply NoDup_map_NoDup_ForallPairs; [|apply H2].
    intros x y _ _ E. injection E as E. exact E.
  - exact IH.
  - intros p Hp Hq. apply in_map_iff in Hp. destruct Hp as [x [<- Hx]].
    apply in_map_iff in Hx. destruct Hx as [y [<- _]].
    apply in_map_iff in Hq. destruct Hq as [z [E Hz]].
    apply in_flat_map in Hz. destruct Hz as [m [Hm Hz]].
    apply in_map_iff in Hz. destruct Hz as [w [<- _]].
    injection E as E _. subst m. exact (Hn Hm).
Qed.

Theorem unique_names_holds : Invariant NamespaceSystem unique_names.
Proof.
  intros s Hs. pose proof (names_inv_holds s Hs) as HI.
  destruct HI as [H1 [H2 H3]]. repeat split; auto.
  - apply pid_eqb_neq. intros E. injection E as E. contradiction.
  - apply visible_nodup. repeat split; auto.
Qed.

Lemma listed_root_inv :
  Invariant NamespaceSystem (fun s => In ns_root (ne_listed s)).
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [H _]]. rewrite H. left. reflexivity.
  - intros s a s' H Hst. simpl in Hst. destruct Hst; simpl; auto.
    apply in_in_remove; [|exact H]. intros <-.
    match goal with
    | K : ns_child _ _ = true |- _ => apply ns_child_spec in K; destruct K as [K1 K2]
    end.
    destruct (current_of s t); [apply K2; reflexivity|discriminate].
Qed.

Theorem unconfined_present_holds : Invariant NamespaceSystem unconfined_present.
Proof.
  intros s Hs. induction Hs as [s H|s a s' Hr IH Hst].
  - destruct H as [H1 [_ [H3 _]]]. split.
    + rewrite H1. left. reflexivity.
    + intros n. rewrite H1, H3. intros [<-|[]]. left. reflexivity.
  - pose proof (listed_root_inv s Hr) as HL. cbv beta in HL.
    destruct IH as [H1 H2]. simpl in Hst.
    destruct Hst; unfold unconfined_present; simpl.
    + split; [exact H1|]. intros m Hm. unfold at_ns.
      destruct (ns_eqb m n) eqn:E; [|auto]. apply ns_eqb_eq in E. subst m.
      apply put_profile_other; auto.
    + split; [right; exact H1|]. intros m Hm. unfold at_ns.
      destruct (ns_eqb m n) eqn:E.
      * apply put_profile_other; [auto|]. left. reflexivity.
      * destruct Hm as [<-|Hm]; [|auto].
        rewrite ns_eqb_refl in E. discriminate.
    + split; [exact H1|]. intros m Hm. unfold at_ns.
      destruct (ns_eqb m n) eqn:E; [|auto]. apply ns_eqb_eq in E. subst m.
      apply drop_profile_other; auto.
    + split; [exact H1|]. intros m Hm. unfold at_ns.
      destruct (ns_eqb m n) eqn:E; [|auto]. apply ns_eqb_eq in E. subst m. auto.
    + split.
      * apply in_in_remove; [|exact H1]. intros <-. contradiction.
      * intros m Hm. apply in_remove in Hm. destruct Hm as [Hm Hne].
        rewrite at_ns_other by exact Hne. auto.
    + split; assumption.
    + split; assumption.
    + split; assumption.
    + split; assumption.
Qed.

Theorem names_hidden_holds : Invariant NamespaceSystem names_hidden.
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [_ [_ [_ [_ H]]]]] d rel Hd. rewrite H in Hd. destruct Hd.
  - intros s a s' HN Hst. simpl in Hst. destruct Hst; try exact HN.
    intros d rel Hd Hs. simpl in Hd. destruct Hd as [<-|Hd]; [|eauto].
    simpl in *. unfold show_ns in Hs.
    destruct (ns_child (current_of s t) n) eqn:E.
    + split; [reflexivity|]. injection Hs as <-.
      apply ns_child_spec in E. destruct E as [E _]. apply ns_below_app in E.
      destruct E as [r ->]. rewrite skipn_app, skipn_all, Nat.sub_diag.
      reflexivity.
    + destruct (ns_eqb (current_of s t) n); discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* The laws of the steps.                                              *)

(* P28: a namespace above the current one of a task. The task sees none of its
   profiles, nor its name; and no action of the task changes its policy or
   takes a profile of it. *)
Theorem child_cannot_reach_parent (s : NsState) (t : nat) (parent : NsPath) :
  Reachable NamespaceSystem s ->
  ns_child parent (current_of s t) = true ->
  (forall x, In x (visible_policy s t) -> pid_ns (fst x) <> parent) /\
  show_ns (current_of s t) parent = ShownHidden /\
  (forall a s', ns_actor a = Some t -> ns_step s a s' ->
     ne_policy s' parent = ne_policy s parent /\
     (In parent (ne_spaces s') <-> In parent (ne_spaces s)) /\
     (In parent (ne_listed s') <-> In parent (ne_listed s)) /\
     (forall q, pid_ns q = parent -> In q (tv_stack (ne_task s' t)) ->
        In q (tv_stack (ne_task s t)))).
Proof.
  intros _ Hc. apply ns_child_spec in Hc. destruct Hc as [Hb Hne].
  assert (Hno : forall n, ns_below (current_of s t) n = true -> parent <> n).
  { intros n Hn <-. apply Hne. apply ns_below_antisym; assumption. }
  split; [|split].
  - intros x Hx E. unfold visible_policy in Hx. apply in_flat_map in Hx.
    destruct Hx as [n [Hn Hx]]. apply filter_In in Hn.
    apply in_map_iff in Hx. destruct Hx as [y [<- _]]. simpl in E. subst n.
    exact (Hno parent (proj2 Hn) eq_refl).
  - unfold show_ns. destruct (ns_child (current_of s t) parent) eqn:E.
    + apply ns_child_spec in E. exfalso. exact (Hno parent (proj1 E) eq_refl).
    + destruct (ns_eqb (current_of s t) parent) eqn:F; [|reflexivity].
      apply ns_eqb_eq in F. congruence.
  - intros a s' Ha Hst.
    assert (HT : forall q, pid_ns q = parent -> In q (tv_stack (ne_task s' t)) ->
              In q (tv_stack (ne_task s t))).
    { intros q Hq. destruct Hst; simpl in Ha; try discriminate;
        injection Ha as ->; simpl; auto; rewrite upd_same; simpl; auto.
      intros Hin. match goal with
        | K : forall p, In p ps -> _ |- _ => destruct (K q Hin) as [_ [E|E]]
      end; [|exact E].
      exfalso. exact (Hno _ E (eq_sym Hq)). }
    rewrite <- !and_assoc. split; [rewrite !and_assoc|exact HT]. clear HT.
    destruct Hst; simpl in Ha; try discriminate; injection Ha as ->; simpl;
      try (split; [reflexivity|split; reflexivity]).
    + rewrite at_ns_other by (apply Hno; assumption).
      split; [reflexivity|split; reflexivity].
    + assert (Hx : parent <> n) by (apply Hno; assumption).
      rewrite at_ns_other by exact Hx. split; [reflexivity|].
      split; (split; [intros [E|E]; [congruence|exact E]|auto]).
    + rewrite at_ns_other by (apply Hno; assumption).
      split; [reflexivity|split; reflexivity].
    + assert (Hx : parent <> n).
      { apply Hno. match goal with
        | K : ns_child _ _ = true |- _ => apply ns_child_spec in K; exact (proj1 K)
        end. }
      rewrite at_ns_other by exact Hx. split; [reflexivity|].
      split; [reflexivity|]. split; intros Hin.
      * apply in_remove in Hin. tauto.
      * apply in_in_remove; assumption.
Qed.

(* P29. *)
Theorem manipulation_is_relative (s s' : NsState) (a : NsAction) (t : nat) :
  Reachable NamespaceSystem s ->
  ns_actor a = Some t -> ns_step s a s' ->
  (forall n, ne_policy s' n <> ne_policy s n \/
             ~ (In n (ne_listed s') <-> In n (ne_listed s)) ->
     ns_below (current_of s t) n = true) /\
  (forall q, In q (tv_stack (ne_task s t)) ->
     ns_below (current_of s t) (pid_ns q) = false ->
     ne_policy s' (pid_ns q) = ne_policy s (pid_ns q)).
Proof.
  intros _ Ha Hst.
  assert (H : forall n, ns_below (current_of s t) n = false ->
     ne_policy s' n = ne_policy s n /\
     (In n (ne_listed s') <-> In n (ne_listed s))).
  { intros m Hm.
    destruct Hst; simpl in Ha; try discriminate; injection Ha as ->; simpl;
      try (split; reflexivity).
    - rewrite at_ns_other; [split; reflexivity|]. intros ->.
      unfold can_manage in *. congruence.
    - assert (Hx : m <> n) by (intros ->; unfold can_manage in *; congruence).
      rewrite at_ns_other by exact Hx. split; [reflexivity|].
      split; [intros [E|E]; [congruence|exact E]|auto].
    - rewrite at_ns_other; [split; reflexivity|]. intros ->.
      unfold can_manage in *. congruence.
    - match goal with
      | K : ns_child _ _ = true |- _ => apply ns_child_spec in K; destruct K as [K _]
      end.
      assert (Hx : m <> n) by (intros ->; congruence).
      rewrite at_ns_other by exact Hx. split; [reflexivity|]. split; intros Hin.
      + apply in_remove in Hin. tauto.
      + apply in_in_remove; assumption. }
  split.
  - intros n Hn. destruct (ns_below (current_of s t) n) eqn:E; [reflexivity|].
    destruct (H n E) as [H1 H2]. exfalso.
    destruct Hn as [Hn|Hn]; [exact (Hn H1)|exact (Hn H2)].
  - intros q _ Hq. exact (proj1 (H _ Hq)).
Qed.

(* P30: a step that changes the policy of a namespace changes neither the
   profiles nor the labels of any other. *)
Theorem changes_are_isolated (s s' : NsState) (a : NsAction) (n : NsPath) :
  Reachable NamespaceSystem s ->
  ns_step s a s' ->
  ne_policy s' n <> ne_policy s n ->
  forall m, m <> n ->
    ne_policy s' m = ne_policy s m /\ ne_labels s' m = ne_labels s m.
Proof.
  intros _ Hst Hd m Hm.
  assert (HA : forall (k : NsPath) (p : Policy),
    at_ns (ne_policy s) k p n <> ne_policy s n -> n = k).
  { intros k p H. destruct (ns_dec n k) as [E|E]; [exact E|].
    exfalso. apply H. apply at_ns_other. exact E. }
  destruct Hst; simpl in *; try contradiction;
    apply HA in Hd; subst; rewrite ?at_ns_other by exact Hm; split; reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

Definition sample_spaces (sp : list NsPath) (sh : list Display) : NsState :=
  {| ne_spaces := sp;
     ne_listed := sp;
     ne_policy := fun _ => [];
     ne_labels := fun _ => [];
     ne_task := fun _ => {| tv_current := ns_root; tv_stack := [] |};
     ne_shown := sh |}.

Theorem unique_names_excludes : Excludes unique_names.
Proof.
  exists (sample_spaces [ns_root; ns_root] []). intros [H _].
  inversion H as [|x l Hx _]. apply Hx. left. reflexivity.
Qed.

Theorem unconfined_present_excludes : Excludes unconfined_present.
Proof.
  exists (sample_spaces [ns_root] []). intros [_ H].
  destruct (H ns_root (or_introl eq_refl)).
Qed.

Theorem names_hidden_excludes : Excludes names_hidden.
Proof.
  exists (sample_spaces [] [{| sh_viewer := ["child"%string];
                               sh_ns := ns_root;
                               sh_name := ShownAs ns_root |}]).
  intros H. destruct (H _ _ (or_introl eq_refl) eq_refl) as [E _]. discriminate.
Qed.
