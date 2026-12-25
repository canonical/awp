(* Section 2 of the architecture: names, namespaces, labels, modes,
   permissions and permission entries, shared by every component. *)
From Stdlib Require Import String List Arith Bool Sorted OrderedTypeEx Lia.
From AppArmor Require Import Cleanroom.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Updates of a map from numbers.                                      *)

Definition upd {A : Type} (f : nat -> A) (k : nat) (v : A) : nat -> A :=
  fun x => if Nat.eqb x k then v else f x.

Lemma upd_same (A : Type) (f : nat -> A) (k : nat) (v : A) : upd f k v k = v.
Proof. unfold upd. rewrite Nat.eqb_refl. reflexivity. Qed.

Lemma upd_other (A : Type) (f : nat -> A) (k x : nat) (v : A) :
  x <> k -> upd f k v x = f x.
Proof.
  intros H. unfold upd. destruct (Nat.eqb_spec x k); [contradiction|reflexivity].
Qed.

(* ------------------------------------------------------------------ *)
(* Read-copy-update.                                                   *)

(* The memory of an object is about to be reclaimed: which object, and for
   each reader inside its read section, the pointers it obtained there. *)
Record Reclaim : Type := {
  rc_object : nat;
  rc_open : nat -> option (list nat) }.

(* A5: what a lockless reader points to stays good while the reader is
   within its read section. Nothing is said of a reader outside one. *)
Definition I5 (e : Reclaim) : Prop :=
  forall reader ptrs, rc_open e reader = Some ptrs -> ~ In (rc_object e) ptrs.

Theorem I5_assumes : Assumes I5.
Proof.
  split.
  - exists {| rc_object := 0; rc_open := fun _ => None |}.
    intros reader ptrs H. discriminate.
  - exists {| rc_object := 0; rc_open := fun _ => Some [0] |}.
    intros H. apply (H 0 [0] eq_refl). left. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* Strict total orders given by a comparison.                          *)

Record CmpOk {A : Type} (cmp : A -> A -> comparison) : Prop := {
  cmpok_eq : forall a b, cmp a b = Eq <-> a = b;
  cmpok_anti : forall a b, cmp a b = CompOpp (cmp b a);
  cmpok_trans : forall a b c, cmp a b = Lt -> cmp b c = Lt -> cmp a c = Lt }.

Lemma nat_cmp_ok : CmpOk Nat.compare.
Proof.
  constructor.
  - intros a b. apply Nat.compare_eq_iff.
  - intros a b. apply Nat.compare_antisym.
  - intros a b c. rewrite !Nat.compare_lt_iff. lia.
Qed.

Lemma string_cmp_ok : CmpOk String_as_OT.cmp.
Proof.
  constructor.
  - exact String_as_OT.cmp_eq.
  - exact String_as_OT.cmp_antisym.
  - intros a b c. rewrite !String_as_OT.cmp_lt. apply String_as_OT.lt_trans.
Qed.

Fixpoint list_cmp {A : Type} (cmp : A -> A -> comparison) (l m : list A)
    : comparison :=
  match l, m with
  | [], [] => Eq
  | [], _ :: _ => Lt
  | _ :: _, [] => Gt
  | a :: l', b :: m' =>
      match cmp a b with
      | Eq => list_cmp cmp l' m'
      | c => c
      end
  end.

Lemma list_cmp_ok (A : Type) (cmp : A -> A -> comparison) :
  CmpOk cmp -> CmpOk (list_cmp cmp).
Proof.
  intros [He Ha Ht]. constructor.
  - intros a. induction a as [|x a IH]; intros [|y b]; simpl; split; intros H;
      try discriminate; try reflexivity.
    + destruct (cmp x y) eqn:E; try discriminate.
      apply He in E. apply IH in H. subst. reflexivity.
    + injection H as Hx Hb. subst.
      rewrite (proj2 (He y y) eq_refl). apply IH. reflexivity.
  - intros a. induction a as [|x a IH]; intros [|y b]; simpl; try reflexivity.
    rewrite (Ha x y). destruct (cmp y x); simpl; auto.
  - intros a. induction a as [|x a IH]; intros [|y b] [|z c]; simpl;
      try discriminate; try reflexivity.
    intros H1 H2.
    destruct (cmp x y) eqn:E1; try discriminate.
    + apply He in E1. subst y. destruct (cmp x z); try discriminate; eauto.
    + destruct (cmp y z) eqn:E2; try discriminate.
      * apply He in E2. subst z. rewrite E1. reflexivity.
      * rewrite (Ht _ _ _ E1 E2). reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* Namespaces and profile names.                                       *)

(* A policy namespace is named by its path from the root namespace, so its
   parent and its depth are read from its name. The root is the empty path. *)
Definition NsPath : Type := list string.

Definition ns_root : NsPath := [].

Definition ns_level (n : NsPath) : nat := length n.

Definition ns_parent (n : NsPath) : NsPath := removelast n.

(* ns_below a b: b is a, or a namespace that a controls (a descendant). *)
Fixpoint ns_below (a b : NsPath) : bool :=
  match a, b with
  | [], _ => true
  | _ :: _, [] => false
  | x :: a', y :: b' => String.eqb x y && ns_below a' b'
  end.

Definition ns_cmp : NsPath -> NsPath -> comparison := list_cmp String_as_OT.cmp.

Definition ns_eqb (a b : NsPath) : bool :=
  match ns_cmp a b with
  | Eq => true
  | _ => false
  end.

(* ns_child a b: b is strictly below a. *)
Definition ns_child (a b : NsPath) : bool := ns_below a b && negb (ns_eqb a b).

Lemma ns_eqb_eq (a b : NsPath) : ns_eqb a b = true <-> a = b.
Proof.
  unfold ns_eqb, ns_cmp.
  pose proof (cmpok_eq _ (list_cmp_ok _ _ string_cmp_ok) a b) as H.
  destruct (list_cmp String_as_OT.cmp a b); split; intros E; try discriminate;
    try reflexivity;
    first [apply H; reflexivity | apply H in E; discriminate].
Qed.

Lemma ns_eqb_refl (a : NsPath) : ns_eqb a a = true.
Proof. apply ns_eqb_eq. reflexivity. Qed.

Lemma ns_eqb_neq (a b : NsPath) : ns_eqb a b = false <-> a <> b.
Proof.
  split; intros H.
  - intros E. apply ns_eqb_eq in E. congruence.
  - destruct (ns_eqb a b) eqn:E; [|reflexivity]. apply ns_eqb_eq in E. contradiction.
Qed.

Definition ns_dec (a b : NsPath) : {a = b} + {a <> b} :=
  list_eq_dec string_dec a b.

Lemma ns_below_app (a b : NsPath) :
  ns_below a b = true <-> exists rest, b = a ++ rest.
Proof.
  revert b. induction a as [|x a IH]; intros b; simpl.
  - split; [intros _; exists b; reflexivity|reflexivity].
  - destruct b as [|y b].
    + split; [discriminate|]. intros [r H]. discriminate.
    + rewrite andb_true_iff, IH, String.eqb_eq. split.
      * intros [-> [r ->]]. exists r. reflexivity.
      * intros [r H]. injection H as -> ->. split; [reflexivity|].
        exists r. reflexivity.
Qed.

Lemma ns_below_refl (a : NsPath) : ns_below a a = true.
Proof. apply ns_below_app. exists []. rewrite app_nil_r. reflexivity. Qed.

Lemma ns_below_trans (a b c : NsPath) :
  ns_below a b = true -> ns_below b c = true -> ns_below a c = true.
Proof.
  rewrite !ns_below_app. intros [r ->] [q ->]. exists (r ++ q).
  rewrite app_assoc. reflexivity.
Qed.

Lemma ns_below_antisym (a b : NsPath) :
  ns_below a b = true -> ns_below b a = true -> a = b.
Proof.
  rewrite !ns_below_app. intros [r ->] [q H].
  rewrite <- app_assoc in H.
  assert (L : length a = length (a ++ r ++ q)) by (rewrite <- H; reflexivity).
  rewrite !length_app in L. destruct r; [rewrite app_nil_r; reflexivity|].
  simpl in L. lia.
Qed.

Lemma ns_child_spec (a b : NsPath) :
  ns_child a b = true <-> ns_below a b = true /\ a <> b.
Proof.
  unfold ns_child. rewrite andb_true_iff, negb_true_iff, ns_eqb_neq. reflexivity.
Qed.

(* A profile name: the hierarchical name, a child profile being listed under
   its parent. A profile is identified by its namespace and its name. *)
Definition PName : Type := list string.

Record ProfileId : Type := {
  pid_ns : NsPath;
  pid_name : PName }.

Definition unconfined_name : PName := ["unconfined"].

Definition default_name : PName := ["default"].

Definition unconfined_of (n : NsPath) : ProfileId :=
  {| pid_ns := n; pid_name := unconfined_name |}.

Definition default_of (n : NsPath) : ProfileId :=
  {| pid_ns := n; pid_name := default_name |}.

(* The hat h of profile p: a child profile, named under its parent. *)
Definition hat_of (h : string) (p : ProfileId) : ProfileId :=
  {| pid_ns := pid_ns p; pid_name := pid_name p ++ [h] |}.

(* The text names of section 2: colons round a namespace name, // between a
   parent and its child, //& between the members of a compound label. *)
Definition ns_text (n : NsPath) : string :=
  (":" ++ String.concat "//" n ++ ":")%string.

Definition pid_text (p : ProfileId) : string :=
  (ns_text (pid_ns p) ++ String.concat "//" (pid_name p))%string.

Definition label_text (l : list ProfileId) : string :=
  String.concat "//&" (map pid_text l).

(* The canonical order of the members of a label: namespace level, then
   namespace name, then profile name. *)
Definition pid_cmp (a b : ProfileId) : comparison :=
  match Nat.compare (ns_level (pid_ns a)) (ns_level (pid_ns b)) with
  | Eq =>
      match ns_cmp (pid_ns a) (pid_ns b) with
      | Eq => list_cmp String_as_OT.cmp (pid_name a) (pid_name b)
      | c => c
      end
  | c => c
  end.

Definition pid_before (a b : ProfileId) : Prop := pid_cmp a b = Lt.

Lemma pid_cmp_ok : CmpOk pid_cmp.
Proof.
  pose proof (list_cmp_ok _ _ string_cmp_ok) as [Le La Lt'].
  constructor.
  - intros [n p] [m q]. unfold pid_cmp, ns_cmp. simpl. split.
    + destruct (Nat.compare (ns_level n) (ns_level m)); try discriminate.
      destruct (list_cmp String_as_OT.cmp n m) eqn:E; try discriminate.
      intros H. apply Le in E. apply Le in H. subst. reflexivity.
    + intros H. injection H as -> ->. rewrite Nat.compare_refl.
      rewrite (proj2 (Le m m) eq_refl). apply Le. reflexivity.
  - intros [n p] [m q]. unfold pid_cmp, ns_cmp. simpl.
    rewrite (Nat.compare_antisym (ns_level m) (ns_level n)).
    destruct (Nat.compare (ns_level m) (ns_level n)); simpl; try reflexivity.
    rewrite (La n m). destruct (list_cmp String_as_OT.cmp m n); simpl; auto.
  - intros [n p] [m q] [k r]. unfold pid_cmp, ns_cmp. simpl.
    destruct (Nat.compare_spec (ns_level n) (ns_level m)) as [E1|E1|E1];
      try discriminate;
      destruct (Nat.compare_spec (ns_level m) (ns_level k)) as [E2|E2|E2];
      try discriminate; intros H1 H2.
    + rewrite E1, E2, Nat.compare_refl.
      destruct (list_cmp String_as_OT.cmp n m) eqn:F1; try discriminate.
      * apply Le in F1. subst m.
        destruct (list_cmp String_as_OT.cmp n k); try discriminate; eauto.
      * destruct (list_cmp String_as_OT.cmp m k) eqn:F2; try discriminate.
        -- apply Le in F2. subst k. rewrite F1. reflexivity.
        -- rewrite (Lt' _ _ _ F1 F2). reflexivity.
    + rewrite (proj2 (Nat.compare_lt_iff _ _)) by lia. reflexivity.
    + rewrite (proj2 (Nat.compare_lt_iff _ _)) by lia. reflexivity.
    + rewrite (proj2 (Nat.compare_lt_iff _ _)) by lia. reflexivity.
Qed.

Definition pid_eqb (a b : ProfileId) : bool :=
  match pid_cmp a b with
  | Eq => true
  | _ => false
  end.

Lemma pid_eqb_eq (a b : ProfileId) : pid_eqb a b = true <-> a = b.
Proof.
  unfold pid_eqb. pose proof (cmpok_eq _ pid_cmp_ok a b) as H.
  destruct (pid_cmp a b); split; intros E; try discriminate; try reflexivity;
    first [apply H; reflexivity | apply H in E; discriminate].
Qed.

Lemma pid_eqb_refl (a : ProfileId) : pid_eqb a a = true.
Proof. apply pid_eqb_eq. reflexivity. Qed.

Lemma pid_eqb_neq (a b : ProfileId) : pid_eqb a b = false <-> a <> b.
Proof.
  split; intros H.
  - intros E. apply pid_eqb_eq in E. congruence.
  - destruct (pid_eqb a b) eqn:E; [|reflexivity].
    apply pid_eqb_eq in E. contradiction.
Qed.

Lemma pid_dec (a b : ProfileId) : {a = b} + {a <> b}.
Proof.
  destruct (pid_eqb a b) eqn:E; [left|right].
  - apply pid_eqb_eq. exact E.
  - apply pid_eqb_neq. exact E.
Qed.

Lemma pid_before_irrefl (a : ProfileId) : ~ pid_before a a.
Proof.
  unfold pid_before. rewrite (proj2 (cmpok_eq _ pid_cmp_ok a a) eq_refl).
  discriminate.
Qed.

Definition mem_pid (p : ProfileId) (l : list ProfileId) : bool :=
  existsb (pid_eqb p) l.

Lemma mem_pid_in (p : ProfileId) (l : list ProfileId) :
  mem_pid p l = true <-> In p l.
Proof.
  unfold mem_pid. rewrite existsb_exists. split.
  - intros [x [H E]]. apply pid_eqb_eq in E. subst. exact H.
  - intros H. exists p. split; [exact H|apply pid_eqb_refl].
Qed.

(* ------------------------------------------------------------------ *)
(* The canonical form of a set of profiles.                            *)

Fixpoint insert_pid (p : ProfileId) (l : list ProfileId) : list ProfileId :=
  match l with
  | [] => [p]
  | q :: r =>
      match pid_cmp p q with
      | Eq => l
      | Lt => p :: l
      | Gt => q :: insert_pid p r
      end
  end.

(* canon merges and sorts: the member list of the label of a set. *)
Definition canon (l : list ProfileId) : list ProfileId :=
  fold_right insert_pid [] l.

Definition Canonical_order (l : list ProfileId) : Prop :=
  StronglySorted pid_before l.

Lemma insert_pid_in (p x : ProfileId) (l : list ProfileId) :
  In x (insert_pid p l) <-> x = p \/ In x l.
Proof.
  induction l as [|q r IH]; simpl.
  - intuition.
  - destruct (pid_cmp p q) eqn:E; simpl.
    + apply (cmpok_eq _ pid_cmp_ok) in E. subst. intuition.
    + intuition.
    + rewrite IH. intuition.
Qed.

Lemma canon_in (x : ProfileId) (l : list ProfileId) : In x (canon l) <-> In x l.
Proof.
  induction l as [|p l IH]; simpl; [reflexivity|].
  rewrite insert_pid_in, IH. intuition.
Qed.

Lemma insert_pid_sorted (p : ProfileId) (l : list ProfileId) :
  Canonical_order l -> Canonical_order (insert_pid p l).
Proof.
  unfold Canonical_order. induction l as [|q r IH]; intros H; simpl.
  - repeat constructor.
  - inversion H as [|a l' Hr Hq]; subst.
    destruct (pid_cmp p q) eqn:E.
    + exact H.
    + constructor; [exact H|]. constructor; [exact E|].
      rewrite Forall_forall in *. intros x Hx.
      apply (cmpok_trans _ pid_cmp_ok) with q; [exact E|apply Hq; exact Hx].
    + constructor; [apply IH; exact Hr|].
      rewrite Forall_forall in *. intros x Hx.
      apply insert_pid_in in Hx. destruct Hx as [->|Hx]; [|apply Hq; exact Hx].
      unfold pid_before. rewrite (cmpok_anti _ pid_cmp_ok), E. reflexivity.
Qed.

Lemma canon_sorted (l : list ProfileId) : Canonical_order (canon l).
Proof.
  induction l as [|p l IH]; simpl; [constructor|].
  apply insert_pid_sorted. exact IH.
Qed.

Lemma canonical_nodup (l : list ProfileId) : Canonical_order l -> NoDup l.
Proof.
  induction 1 as [|a l Hl IH Ha]; constructor; [|exact IH].
  intros Hin. rewrite Forall_forall in Ha.
  exact (pid_before_irrefl a (Ha a Hin)).
Qed.

(* ------------------------------------------------------------------ *)
(* Modes, mediation classes, permissions.                              *)

Inductive Mode : Type :=
  | MEnforce
  | MKill
  | MAudit
  | MComplain
  | MUnconfined
  | MNoexec.

Definition mode_eqb (a b : Mode) : bool :=
  match a, b with
  | MEnforce, MEnforce | MKill, MKill | MAudit, MAudit
  | MComplain, MComplain | MUnconfined, MUnconfined | MNoexec, MNoexec => true
  | _, _ => false
  end.

Lemma mode_eqb_eq (a b : Mode) : mode_eqb a b = true <-> a = b.
Proof. destruct a, b; simpl; split; intros H; congruence. Qed.

(* The modes under which an unspecified access is denied and logged. *)
Definition denying (m : Mode) : bool :=
  match m with
  | MEnforce | MKill | MAudit => true
  | _ => false
  end.

Inductive MedClass : Type :=
  | ClFile
  | ClCapability
  | ClRlimit
  | ClDomain
  | ClMount
  | ClPtrace
  | ClSignal
  | ClNetwork
  | ClLabel
  | ClMqueue
  | ClAio
  | ClModule
  | ClX
  | ClDbus.

(* The seven coarse letters, the permissions the text names apart, and the
   permissions of the classes that are not files, by number. The meaning of
   a, k and m is not spelled out by the documentation. *)
Inductive Perm : Type :=
  | PermR
  | PermW
  | PermX
  | PermL
  | PermA
  | PermK
  | PermM
  | PermChangeProfile
  | PermChangeOnexec
  | PermLinkSubset
  | PermSend
  | PermReceive
  | PermClass (n : nat).

Definition perm_dec (a b : Perm) : {a = b} + {a <> b}.
Proof. decide equality. apply Nat.eq_dec. Defined.

Definition mem_perm (p : Perm) (l : list Perm) : bool :=
  if in_dec perm_dec p l then true else false.

Lemma mem_perm_in (p : Perm) (l : list Perm) : mem_perm p l = true <-> In p l.
Proof.
  unfold mem_perm. destruct (in_dec perm_dec p l); split; intros H;
    try discriminate; auto; contradiction.
Qed.

(* Execute and the profile transition permissions. *)
Definition transition_perm (p : Perm) : bool :=
  match p with
  | PermX | PermChangeProfile | PermChangeOnexec => true
  | _ => false
  end.

(* The transition type that an execute permission carries. *)
Inductive ExecType : Type :=
  | XInherit
  | XUnconfined
  | XUnsafe
  | XName
  | XNameChild
  | XNamed (target : string).

(* Conditional information, evaluated against the object. *)
Inductive Condition : Type :=
  | CondOwner
  | CondNotOwner
  | CondObjectUid (uid : nat).

(* The permission entry, in its extended form. *)
Record PermEntry : Type := {
  pe_allow : list Perm;
  pe_deny : list Perm;
  pe_audit : list Perm;
  pe_quiet : list Perm;
  pe_cond : list Condition;
  pe_exec : option ExecType }.

Definition empty_entry : PermEntry :=
  {| pe_allow := [];
     pe_deny := [];
     pe_audit := [];
     pe_quiet := [];
     pe_cond := [];
     pe_exec := None |}.
