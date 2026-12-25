(* What the contracts share: error codes, references, the view of a namespace, and
   the witnesses that a specification is not constant. *)
From Stdlib Require Import String List Arith Bool ZArith Lia Sorted.
From AppArmor Require Import Cleanroom DataModel.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Error codes, as they are returned: negative.                        *)

Definition e_perm : Z := (-1)%Z.
Definition e_noent : Z := (-2)%Z.
Definition e_child : Z := (-10)%Z.
Definition e_again : Z := (-11)%Z.
Definition e_nomem : Z := (-12)%Z.
Definition e_acces : Z := (-13)%Z.
Definition e_fault : Z := (-14)%Z.
Definition e_busy : Z := (-16)%Z.
Definition e_exist : Z := (-17)%Z.
Definition e_nodev : Z := (-19)%Z.
Definition e_inval : Z := (-22)%Z.
Definition e_fbig : Z := (-27)%Z.
Definition e_nospc : Z := (-28)%Z.
Definition e_spipe : Z := (-29)%Z.
Definition e_range : Z := (-34)%Z.
Definition e_nametoolong : Z := (-36)%Z.
Definition e_proto : Z := (-71)%Z.
Definition e_noprotoopt : Z := (-92)%Z.
Definition e_protonosupport : Z := (-93)%Z.
Definition e_opnotsupp : Z := (-95)%Z.
Definition e_afnosupport : Z := (-97)%Z.
Definition e_connrefused : Z := (-111)%Z.
Definition e_restartsys : Z := (-512)%Z.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

(* A test that tells two results apart. *)
Lemma varies_on {A B : Type} (spec : A -> B) (a b : A) (t : B -> bool) :
  t (spec a) = true -> t (spec b) = false -> exists x y, spec x <> spec y.
Proof. intros Ha Hb. exists a, b. intros E. rewrite E in Ha. congruence. Qed.

(* The specification is read from the statement to prove, before the tests. *)
Arguments varies_on {A B} & spec a b t _ _.

(* No condition is asked of the input. *)
Definition any_input {A : Type} (x : A) : Prop := True.

(* The result is the one of the specification, or one of the failures that can
   happen on any input: an allocation that fails, a copy that faults. *)
Definition may_fail {A B : Type} (fails : list B) (spec : A -> B) (x : A) (r : B)
    : Prop :=
  r = spec x \/ In r fails.

Arguments may_fail {A B} & fails spec x r.

Lemma may_fail_binds {A B : Type} (fails : list B) (spec : A -> B) (a b : A)
    (t : B -> bool) :
  t (spec a) = true -> t (spec b) = false ->
  forallb (fun f => negb (t f)) fails = true ->
  RelatesBinds any_input (may_fail fails spec).
Proof.
  intros Ha Hb Hf. exists a, (spec a), b, (spec b).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [E|E].
  - rewrite E in Ha. congruence.
  - rewrite forallb_forall in Hf. specialize (Hf _ E). rewrite Ha in Hf.
    discriminate.
Qed.

Arguments may_fail_binds {A B} & fails spec a b t _ _ _.

Definition is_some {A : Type} (o : option A) : bool :=
  match o with
  | Some _ => true
  | None => false
  end.

Definition is_nil {A : Type} (l : list A) : bool :=
  match l with
  | [] => true
  | _ :: _ => false
  end.

Lemma is_nil_spec {A : Type} (l : list A) : is_nil l = true <-> l = [].
Proof. destruct l; simpl; split; intros; congruence. Qed.

(* The first error of a sequence of checks, 0 when there is none. *)
Fixpoint first_error (l : list Z) : Z :=
  match l with
  | [] => 0%Z
  | r :: t => if Z.eqb r 0 then first_error t else r
  end.

(* ------------------------------------------------------------------ *)
(* Counted references.                                                 *)

(* An object as a pointer to it is used: its address, and its count. *)
Definition Ref : Type := (nat * nat)%type.

(* One reference more; nothing for a null pointer. The pointer comes back. *)
Definition ref_get (r : option Ref) : option Ref :=
  match r with
  | Some (a, n) => Some (a, S n)
  | None => None
  end.

(* One reference more only when the count is not zero, else no object. *)
Definition ref_get_live (r : option Ref) : option Ref :=
  match r with
  | Some (a, S n) => Some (a, S (S n))
  | _ => None
  end.

(* One reference less: the count left, and whether the object is released. *)
Definition ref_put (r : option Ref) : option nat * bool :=
  match r with
  | Some (_, n) => (Some (pred n), Nat.eqb n 1)
  | None => (None, false)
  end.

(* A reference is dropped only when the flag says so: the count left. *)
Definition ref_put_if (x : Ref * bool) : nat :=
  if snd x then pred (snd (fst x)) else snd (fst x).

Definition live_ref : option Ref := Some (1, 1).

Lemma ref_get_varies : exists x y, ref_get x <> ref_get y.
Proof. apply (varies_on ref_get live_ref None is_some); reflexivity. Qed.

Lemma ref_get_live_varies : exists x y, ref_get_live x <> ref_get_live y.
Proof. apply (varies_on ref_get_live live_ref None is_some); reflexivity. Qed.

Lemma ref_put_varies : exists x y, ref_put x <> ref_put y.
Proof. apply (varies_on ref_put live_ref None snd); reflexivity. Qed.

Lemma ref_put_if_varies : exists x y, ref_put_if x <> ref_put_if y.
Proof.
  apply (varies_on ref_put_if ((1, 1), true) ((1, 1), false) (Nat.eqb 0));
    reflexivity.
Qed.

(* A location that is read again and again without a lock: what it holds at each
   read, the first one first. The loop goes on while it reads an object whose count
   is zero. *)
Fixpoint first_settled (l : list (option Ref)) : option Ref :=
  match l with
  | Some (_, O) :: r => first_settled r
  | x :: _ => ref_get x
  | [] => None
  end.

(* The loop ends: some read gives nothing, or an object with a reference left. *)
Definition loop_ends (l : list (option Ref)) : Prop :=
  exists x, In x l /\ forall a, x <> Some (a, 0).

Definition loop_post (l : list (option Ref)) (r : option Ref) : Prop :=
  r = first_settled l.

Lemma loop_binds : RelatesBinds loop_ends loop_post.
Proof.
  exists [Some (1, 0); live_ref], (Some (1, 2)), [None], None.
  split; [exists live_ref; split; [right; left; reflexivity|discriminate]|].
  split; [reflexivity|].
  split; [exists None; split; [left; reflexivity|discriminate]|].
  split; [reflexivity|]. discriminate.
Qed.

(* What the loop gives was read at the location with a reference left. *)
Definition read_live (l : list (option Ref)) (r : option Ref) : Prop :=
  forall a n, r = Some (a, n) -> exists k, In (Some (a, S k)) l.

Lemma first_settled_live (l : list (option Ref)) : read_live l (first_settled l).
Proof.
  induction l as [|[[b [|m]]|] l IH]; intros a n H; simpl in H; try discriminate.
  - destruct (IH a n H) as [k Hk]. exists k. right. exact Hk.
  - injection H as <- _. exists m. left. reflexivity.
Qed.

(* An object without a reference left, given after nothing was read. *)
Lemma read_dead_refused :
  loop_ends [Some (1, 0); None] /\ ~ read_live [Some (1, 0); None] (Some (1, 1)).
Proof.
  split; [exists None; split; [right; left; reflexivity|discriminate]|].
  intros H. destruct (H 1 1 eq_refl) as [k [E|[E|[]]]]; discriminate.
Qed.

(* The release of an object: nothing for a null pointer. *)
Definition frees (r : option nat) : list nat :=
  match r with
  | Some a => [a]
  | None => []
  end.

Lemma frees_varies : exists x y, frees x <> frees y.
Proof. apply (varies_on frees None (Some 1) is_nil); reflexivity. Qed.

(* ------------------------------------------------------------------ *)
(* Strings.                                                            *)

Definition yes_no (b : bool) : string := if b then "yes" else "no".

(* The components of a hierarchical name, but the last. *)
Definition ancestors (n : list string) : list string := removelast n.

(* ------------------------------------------------------------------ *)
(* What a namespace sees, and who may view and manage policy.          *)

(* The viewed namespace is the viewer's, or, when namespaces below are shown,
   one that has the viewer's among its parents. *)
Definition visible (x : NsPath * NsPath * bool) : bool :=
  ns_eqb (fst (fst x)) (snd (fst x)) || (snd x && ns_child (fst (fst x)) (snd (fst x))).

(* Who may view policy: the current task is root, the namespace is visible, and
   the user namespace is the first one, or a setting lets others view at their
   level. *)
Record ViewIn : Type := {
  vw_root : bool;
  vw_label_ns : NsPath;
  vw_ns : option NsPath;
  vw_init_user_ns : bool;
  vw_setting : bool;
  vw_user_level : nat }.

Definition view_target (x : ViewIn) : NsPath :=
  match vw_ns x with
  | Some n => n
  | None => vw_label_ns x
  end.

Definition view_capable (x : ViewIn) : bool :=
  vw_root x && visible (vw_label_ns x, view_target x, true) &&
  (vw_init_user_ns x ||
   (vw_setting x && Nat.eqb (vw_user_level x) (ns_level (vw_label_ns x)))).

(* Who may manage policy: one who may view it, the capability being there, for the
   credentials and for the label, and policy not being locked. *)
Record AdminIn : Type := {
  ad_view : ViewIn;
  ad_cap : bool;
  ad_locked : bool }.

Definition admin_capable (x : AdminIn) : bool :=
  view_capable (ad_view x) && ad_cap x && negb (ad_locked x).

Lemma view_capable_below (x : ViewIn) :
  view_capable x = true -> ns_below (vw_label_ns x) (view_target x) = true.
Proof.
  unfold view_capable. intros E.
  apply andb_true_iff in E. destruct E as [E _]. apply andb_true_iff in E.
  destruct E as [_ E]. unfold visible in E. simpl in E.
  apply orb_true_iff in E. destruct E as [E|E].
  - apply ns_eqb_eq in E. rewrite <- E. apply ns_below_refl.
  - apply ns_child_spec in E. exact (proj1 E).
Qed.

Lemma admin_capable_below (x : AdminIn) :
  admin_capable x = true ->
  ns_below (vw_label_ns (ad_view x)) (view_target (ad_view x)) = true.
Proof.
  unfold admin_capable. intros E. apply andb_true_iff in E. destruct E as [E _].
  apply andb_true_iff in E. exact (view_capable_below (ad_view x) (proj1 E)).
Qed.

(* ------------------------------------------------------------------ *)
(* The order of names.                                                 *)

(* The entries compare hierarchical names as strings, the components joined by
   their separator: a//b comes after a-b, where the canonical order of the
   intent, taken component by component, puts it before. *)
Definition hname (n : list string) : string := String.concat "//" n.

Definition str_cmp : string -> string -> comparison := OrderedTypeEx.String_as_OT.cmp.

Definition lex {A B : Type} (f : A -> A -> comparison) (g : B -> B -> comparison)
    (x y : A * B) : comparison :=
  match f (fst x) (fst y) with
  | Eq => g (snd x) (snd y)
  | c => c
  end.

Lemma lex_ok {A B : Type} (f : A -> A -> comparison) (g : B -> B -> comparison) :
  CmpOk f -> CmpOk g -> CmpOk (lex f g).
Proof.
  intros [Fe Fa Ft] [Ge Ga Gt']. constructor.
  - intros [a b] [c d]. unfold lex. simpl. split.
    + destruct (f a c) eqn:E; try discriminate. intros H. apply Fe in E.
      apply Ge in H. subst. reflexivity.
    + intros H. injection H as -> ->. rewrite (proj2 (Fe c c) eq_refl).
      apply Ge. reflexivity.
  - intros [a b] [c d]. unfold lex. simpl. rewrite (Fa a c).
    destruct (f c a); simpl; auto.
  - intros [a b] [c d] [e h]. unfold lex. simpl.
    destruct (f a c) eqn:E1; try discriminate.
    + apply Fe in E1. subst c. destruct (f a e); try discriminate; eauto.
    + destruct (f c e) eqn:E2; try discriminate.
      * apply Fe in E2. subst e. rewrite E1. reflexivity.
      * rewrite (Ft _ _ _ E1 E2). reflexivity.
Qed.

Lemma pulled_ok {A B : Type} (h : A -> B) (f : B -> B -> comparison) :
  (forall a b, h a = h b -> a = b) -> CmpOk f -> CmpOk (fun a b => f (h a) (h b)).
Proof.
  intros Hi [Fe Fa Ft]. constructor.
  - intros a b. rewrite Fe. split; [apply Hi|intros ->; reflexivity].
  - intros a b. apply Fa.
  - intros a b c. apply Ft.
Qed.

(* Level first, then the name. *)
Definition space_key (n : NsPath) : nat * string := (length n, hname n).

Definition space_order (x : NsPath * NsPath) : comparison :=
  lex Nat.compare str_cmp (space_key (fst x)) (space_key (snd x)).

(* The namespaces, then the names. *)
Definition profile_key (p : ProfileId) : (nat * string) * string :=
  (space_key (pid_ns p), hname (pid_name p)).

Definition key_cmp : (nat * string) * string -> (nat * string) * string -> comparison :=
  lex (lex Nat.compare str_cmp) str_cmp.

Definition profile_order (x : ProfileId * ProfileId) : comparison :=
  key_cmp (profile_key (fst x)) (profile_key (snd x)).

(* The order by which vectors are sorted. No component of a name holds the
   separator, so that two profiles of one text are one profile; the lists of
   strings of the model can hold it, and their tie is broken here. *)
Definition vec_order (a b : ProfileId) : comparison :=
  lex key_cmp pid_cmp (profile_key a, a) (profile_key b, b).

Lemma vec_order_ok : CmpOk vec_order.
Proof.
  apply (pulled_ok (fun p : ProfileId => (profile_key p, p)) (lex key_cmp pid_cmp)).
  - intros a b H. exact (f_equal snd H).
  - apply lex_ok; [|exact pid_cmp_ok].
    apply lex_ok; [apply lex_ok; [exact nat_cmp_ok|exact string_cmp_ok]|].
    exact string_cmp_ok.
Qed.

Fixpoint insert_name (p : ProfileId) (l : list ProfileId) : list ProfileId :=
  match l with
  | [] => [p]
  | q :: r =>
      match vec_order p q with
      | Eq => l
      | Lt => p :: l
      | Gt => q :: insert_name p r
      end
  end.

(* A vector sorted by the order of the entries, without repeated entries. *)
Definition vector_of (l : list ProfileId) : list ProfileId :=
  fold_right insert_name [] l.

Definition name_before (a b : ProfileId) : Prop := vec_order a b = Lt.

Lemma insert_name_in (p x : ProfileId) (l : list ProfileId) :
  In x (insert_name p l) <-> x = p \/ In x l.
Proof.
  induction l as [|q r IH]; simpl; [intuition|].
  destruct (vec_order p q) eqn:E; simpl.
  - apply (cmpok_eq _ vec_order_ok) in E. subst. intuition.
  - intuition.
  - rewrite IH. intuition.
Qed.

Lemma vector_in (x : ProfileId) (l : list ProfileId) : In x (vector_of l) <-> In x l.
Proof.
  induction l as [|p l IH]; simpl; [reflexivity|].
  rewrite insert_name_in, IH. intuition.
Qed.

Lemma insert_name_sorted (p : ProfileId) (l : list ProfileId) :
  StronglySorted name_before l -> StronglySorted name_before (insert_name p l).
Proof.
  induction l as [|q r IH]; intros H; simpl; [repeat constructor|].
  inversion H as [|a l' Hr Hq]; subst. destruct (vec_order p q) eqn:E.
  - exact H.
  - constructor; [exact H|]. constructor; [exact E|].
    rewrite Forall_forall in *. intros x Hx.
    apply (cmpok_trans _ vec_order_ok) with q; [exact E|apply Hq; exact Hx].
  - constructor; [apply IH; exact Hr|].
    rewrite Forall_forall in *. intros x Hx.
    apply insert_name_in in Hx. destruct Hx as [->|Hx]; [|apply Hq; exact Hx].
    unfold name_before. rewrite (cmpok_anti _ vec_order_ok), E. reflexivity.
Qed.

Lemma vector_sorted (l : list ProfileId) : StronglySorted name_before (vector_of l).
Proof.
  induction l as [|p l IH]; simpl; [constructor|]. apply insert_name_sorted. exact IH.
Qed.

Lemma name_sorted_nodup (l : list ProfileId) :
  StronglySorted name_before l -> NoDup l.
Proof.
  induction 1 as [|a l Hl IH Ha]; constructor; [|exact IH].
  intros Hin. rewrite Forall_forall in Ha. specialize (Ha a Hin).
  unfold name_before in Ha.
  rewrite (proj2 (cmpok_eq _ vec_order_ok a a) eq_refl) in Ha. discriminate.
Qed.
