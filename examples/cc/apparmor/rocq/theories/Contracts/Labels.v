(* The label store (C5) and the table of security identifiers (C11). *)
From Stdlib Require Import String List Arith Bool ZArith NArith Lia Sorted.
From AppArmor Require Import Cleanroom DataModel PolicyLoader LabelStore.
From AppArmor Require Import Namespaces SecidTable.
From AppArmor Require Import Contracts.Base Contracts.Perms Contracts.Spaces.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Order.                                                              *)

(* The sign of the result is that of the comparison. *)
Definition sign_of (c : comparison) (r : Z) : Prop :=
  match c with
  | Eq => r = 0%Z
  | Lt => (r < 0)%Z
  | Gt => (0 < r)%Z
  end.

Lemma sign_binds {A : Type} (cmp : A -> comparison) (a b : A) :
  cmp a = Eq -> cmp b = Lt -> RelatesBinds any_input (fun x r => sign_of (cmp x) r).
Proof.
  intros Ha Hb. exists a, 0%Z, b, (-1)%Z. rewrite Ha, Hb.
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  split; [reflexivity|]. simpl. lia.
Qed.

(* Entry by entry, then the lengths. *)
Definition vector_order (x : list ProfileId * list ProfileId) : comparison :=
  list_cmp (fun a b => profile_order (a, b)) (fst x) (snd x).

Definition contract_ns_cmp : Contract :=
  relates 5 "ns_cmp" (NsPath * NsPath) Z any_input (fun x r => sign_of (space_order x) r)
    (sign_binds space_order ([], []) ([], ["a"]) eq_refl eq_refl).

(* Two profiles, and whether they share the pointer to their hierarchical name:
   they have then one name, in one namespace or in two. The comparison says that
   such profiles are equal before it looks at their namespaces. *)
Definition SharedPair : Type := (ProfileId * ProfileId * bool)%type.

Definition share_pre (x : SharedPair) : Prop :=
  snd x = true -> pid_name (fst (fst x)) = pid_name (snd (fst x)).

Definition pair_order (x : SharedPair) : comparison :=
  if snd x then Eq else profile_order (fst x).

Definition pair_post (x : SharedPair) (r : Z) : Prop := sign_of (pair_order x) r.

Lemma pair_binds : RelatesBinds share_pre pair_post.
Proof.
  exists (default_of [], default_of [], false), 0%Z,
    (default_of [], default_of ["a"], false), (-1)%Z.
  split; [discriminate|]. split; [reflexivity|]. split; [discriminate|].
  split; [reflexivity|]. intros H. vm_compute in H. discriminate.
Qed.

Definition contract_profile_cmp : Contract :=
  relates 5 "profile_cmp" SharedPair Z share_pre pair_post pair_binds.
Definition contract_sort_cmp : Contract :=
  relates 5 "sort_cmp" SharedPair Z share_pre pair_post pair_binds.

(* Here, and wherever vectors of profiles are compared, sorted or merged, a profile
   is its namespace and its name: that two profiles of different namespaces share
   the pointer to their name, and are then taken for equal, is said of the
   comparison of two profiles above and left out below. *)
Definition contract_vec_cmp : Contract :=
  relates 5 "vec_cmp" (list ProfileId * list ProfileId) Z any_input
    (fun x r => sign_of (vector_order x) r)
    (sign_binds vector_order ([], []) ([], [default_of []]) eq_refl eq_refl).
Definition contract_label_cmp : Contract :=
  relates 5 "label_cmp" (list ProfileId * list ProfileId) Z any_input
    (fun x r => sign_of (vector_order x) r)
    (sign_binds vector_order ([], []) ([], [default_of []]) eq_refl eq_refl).

(* The merge of two labels beside a third. *)
Definition merge_order (x : list ProfileId * list ProfileId * list ProfileId)
    : comparison :=
  vector_order (vector_of (fst (fst x) ++ snd (fst x)), snd x).

Definition contract_label_merge_cmp : Contract :=
  relates 5 "label_merge_cmp" (list ProfileId * list ProfileId * list ProfileId) Z
    any_input (fun x r => sign_of (merge_order x) r)
    (sign_binds merge_order ([], [], []) ([], [], [default_of []]) eq_refl eq_refl).

(* P36 with the canonical order of the system, which compares names component by
   component: a//b is before a-b there, and after it as a string. *)
Definition canonical_sign (x : ProfileId * ProfileId) (r : Z) : Prop :=
  (r < 0)%Z <-> pid_before (fst x) (snd x).

Definition child_ab : ProfileId := {| pid_ns := []; pid_name := ["a"; "b"] |}.
Definition dashed_ab : ProfileId := {| pid_ns := []; pid_name := ["a-b"] |}.

Theorem profile_cmp_differs_p36 :
  Differs contract_profile_cmp
    (fun (x : SharedPair) (r : Z) => canonical_sign (fst x) r).
Proof.
  exists (child_ab, dashed_ab, false), 1%Z. split; [discriminate|].
  split; [vm_compute; reflexivity|].
  intros [_ H]. assert (K : (1 < 0)%Z) by (apply H; vm_compute; reflexivity). lia.
Qed.

(* P27: two profiles are taken for the same only when they are, of one namespace and
   one name. *)
Theorem profile_cmp_differs_p27 :
  Differs contract_profile_cmp
    (fun (x : SharedPair) (r : Z) =>
       r = 0%Z -> pid_eqb (fst (fst x)) (snd (fst x)) = true).
Proof.
  exists (default_of [], default_of ["a"], true), 0%Z.
  split; [intros _; reflexivity|].
  split; [reflexivity|]. intros H. discriminate (H eq_refl).
Qed.

(* P36 for the namespaces of two profiles of one name. *)
Theorem ns_cmp_differs_p36 :
  Differs contract_ns_cmp
    (fun (x : NsPath * NsPath) (r : Z) =>
       canonical_sign (unconfined_of (fst x), unconfined_of (snd x)) r).
Proof.
  exists (["a"; "b"], ["a-b"; "c"]), 1%Z. split; [exact I|].
  split; [vm_compute; reflexivity|].
  intros [_ H]. assert (K : (1 < 0)%Z) by (apply H; reflexivity). lia.
Qed.

(* ------------------------------------------------------------------ *)
(* Vectors of profiles.                                                *)

(* How many entries are dropped, and the entries that stay, in order. *)
Definition merged (l : list ProfileId) : nat * list ProfileId :=
  (length l - length (vector_of l), vector_of l).

Definition contract_aa_vec_unique : Contract :=
  functional 5 "aa_vec_unique" (list ProfileId) (nat * list ProfileId) merged
    (varies_on _ [default_of []] [default_of []; default_of []]
       (fun r => Nat.eqb (fst r) 0) eq_refl eq_refl).

(* Of a sorted vector, each entry equal to the last one kept is dropped. *)
Fixpoint drop_equal (l : list ProfileId) : list ProfileId :=
  match l with
  | [] => []
  | p :: r =>
      match drop_equal r with
      | q :: t => if pid_eqb p q then q :: t else p :: q :: t
      | [] => [p]
      end
  end.

Definition name_sorted (l : list ProfileId) : Prop :=
  StronglySorted (fun a b => vec_order a b <> Gt) l.

Definition unique_post (l : list ProfileId) (r : nat * list ProfileId) : Prop :=
  r = (length l - length (drop_equal l), drop_equal l).

Lemma twice_sorted : name_sorted [default_of []; default_of []].
Proof.
  constructor; [repeat constructor|]. constructor; [|constructor].
  vm_compute. discriminate.
Qed.

Lemma unique_binds : RelatesBinds name_sorted unique_post.
Proof.
  exists [default_of []], (0, [default_of []]), [default_of []; default_of []],
    (1, [default_of []]).
  split; [repeat constructor|]. split; [reflexivity|]. split; [exact twice_sorted|].
  split; [reflexivity|]. discriminate.
Qed.

Definition contract_unique : Contract :=
  relates 5 "unique" (list ProfileId) (nat * list ProfileId) name_sorted unique_post
    unique_binds.

(* P33 for the vector of a label. *)
Definition no_repeat (l : list ProfileId) (r : nat * list ProfileId) : Prop :=
  NoDup (snd r).

Theorem vec_unique_implies_p33 : Implies contract_aa_vec_unique no_repeat.
Proof.
  split.
  - intros l r _ ->. unfold no_repeat. simpl. apply name_sorted_nodup.
    apply vector_sorted.
  - exists [], (0, [default_of []; default_of []]). split; [exact I|].
    intros H. inversion H as [|x t Hx _]. apply Hx. left. reflexivity.
Qed.

Lemma drop_equal_strict (l : list ProfileId) :
  name_sorted l ->
  StronglySorted name_before (drop_equal l) /\ incl (drop_equal l) l.
Proof.
  induction 1 as [|p r Hr [IH1 IH2] Hp]; simpl.
  - split; [constructor|apply incl_refl].
  - rewrite Forall_forall in Hp. destruct (drop_equal r) as [|q t] eqn:E.
    + split; [repeat constructor|]. intros x [<-|[]]. left. reflexivity.
    + destruct (pid_eqb p q) eqn:F.
      * split; [exact IH1|]. intros x Hx. right. exact (IH2 x Hx).
      * apply pid_eqb_neq in F. split.
        -- constructor; [exact IH1|]. rewrite Forall_forall. intros x Hx.
           unfold name_before. destruct (vec_order p x) eqn:G; [|reflexivity|].
           ++ exfalso. apply (cmpok_eq _ vec_order_ok) in G. subst x.
              destruct Hx as [Hx|Hx]; [exact (F (eq_sym Hx))|].
              inversion IH1 as [|a b _ Hq]; subst. rewrite Forall_forall in Hq.
              specialize (Hq p Hx). unfold name_before in Hq.
              apply (Hp q (IH2 q (or_introl eq_refl))).
              rewrite (cmpok_anti _ vec_order_ok), Hq. reflexivity.
           ++ exfalso. exact (Hp x (IH2 x Hx) G).
        -- intros x [<-|Hx]; [left; reflexivity|right; exact (IH2 x Hx)].
Qed.

Theorem unique_implies_p33 : Implies contract_unique no_repeat.
Proof.
  split.
  - intros l r Hl ->. unfold no_repeat. simpl. apply name_sorted_nodup.
    exact (proj1 (drop_equal_strict l Hl)).
  - exists [], (0, [default_of []; default_of []]). split; [constructor|].
    intros H. inversion H as [|x t Hx _]. apply Hx. left. reflexivity.
Qed.

(* P36: the vector is in the order of the strings. *)
Theorem vec_unique_differs_p36 :
  Differs contract_aa_vec_unique
    (fun (l : list ProfileId) (r : nat * list ProfileId) => Canonical_order (snd r)).
Proof.
  exists [child_ab; dashed_ab], (0, [dashed_ab; child_ab]). split; [exact I|].
  split; [vm_compute; reflexivity|]. intros H.
  inversion H as [|a l _ Ha]. inversion Ha as [|b m Hb _].
  vm_compute in Hb. discriminate.
Qed.

(* The next profile of the candidate that is not in the set, both in order, and
   what is left of the candidate. *)
Fixpoint next_not_in (set l : list ProfileId) : option ProfileId * list ProfileId :=
  match l with
  | [] => (None, [])
  | p :: r => if mem_pid p set then next_not_in set r else (Some p, r)
  end.

Definition contract___aa_label_next_not_in_set : Contract :=
  functional 5 "__aa_label_next_not_in_set" (list ProfileId * list ProfileId)
    (option ProfileId * list ProfileId) (fun x => next_not_in (fst x) (snd x))
    (varies_on _ ([], [default_of []]) ([default_of []], [default_of []])
       (fun r => is_some (fst r)) eq_refl eq_refl).

Definition contract_aa_label_next_in_merge : Contract :=
  functional 5 "aa_label_next_in_merge" (list ProfileId * list ProfileId)
    (option ProfileId * list ProfileId)
    (fun x => match vector_of (fst x ++ snd x) with
              | [] => (None, [])
              | p :: r => (Some p, r)
              end)
    (varies_on _ ([], [default_of []]) ([], []) (fun r => is_some (fst r))
       eq_refl eq_refl).

(* P33 for the merge that is walked: the profile that is given does not come again in
   what is left, nor is any other there twice. *)
Definition walk_no_repeat (x : list ProfileId * list ProfileId)
    (r : option ProfileId * list ProfileId) : Prop :=
  NoDup (match fst r with
         | Some p => p :: snd r
         | None => snd r
         end).

Theorem next_in_merge_implies_p33 :
  Implies contract_aa_label_next_in_merge walk_no_repeat.
Proof.
  split.
  - intros x r _ Hr. simpl in Hr. subst r. unfold walk_no_repeat.
    pose proof (name_sorted_nodup _ (vector_sorted (fst x ++ snd x))) as H.
    destruct (vector_of (fst x ++ snd x)); exact H.
  - exists ([], []), (Some (default_of []), [default_of []]). split; [exact I|].
    intros H. inversion H as [|y t Hy _]. apply Hy. left. reflexivity.
Qed.

(* The set, then the candidate. *)
Definition subset (x : list ProfileId * list ProfileId) : bool :=
  forallb (fun p => mem_pid p (fst x)) (snd x).

Definition contract_aa_label_is_subset : Contract :=
  functional 5 "aa_label_is_subset" (list ProfileId * list ProfileId) bool subset
    (varies_on _ ([], []) ([], [default_of []]) (fun b => b) eq_refl eq_refl).

(* Each profile of the candidate, with whether it is unconfined. *)
Definition confined_subset (x : list ProfileId * list (ProfileId * bool)) : bool :=
  forallb (fun p => snd p || mem_pid (fst p) (fst x)) (snd x).

Definition contract_aa_label_is_unconfined_subset : Contract :=
  functional 5 "aa_label_is_unconfined_subset"
    (list ProfileId * list (ProfileId * bool)) bool confined_subset
    (varies_on _ ([], [(default_of [], true)]) ([], [(default_of [], false)])
       (fun b => b) eq_refl eq_refl).

(* Whether each profile is unconfined, and the index to begin at. *)
Fixpoint next_confined (l : list bool) (i : nat) (from : nat) : nat :=
  match l with
  | [] => i
  | u :: r => if Nat.leb from i && negb u then i else next_confined r (S i) from
  end.

Definition contract_aa_label_next_confined : Contract :=
  functional 5 "aa_label_next_confined" (list bool * nat) nat
    (fun x => next_confined (fst x) 0 (snd x))
    (varies_on _ ([false], 0) ([true], 0) (Nat.eqb 0) eq_refl eq_refl).

Definition contract_labels_profile : Contract :=
  functional 5 "labels_profile" (list ProfileId) (option ProfileId)
    (fun l => hd_error (rev l))
    (varies_on _ [default_of []] [] is_some eq_refl eq_refl).

Definition contract_vec_is_stale : Contract :=
  functional 5 "vec_is_stale" (list bool * nat) bool
    (fun x => existsb (fun b => b) (firstn (snd x) (fst x)))
    (varies_on _ ([true], 1) ([true], 0) (fun b => b) eq_refl eq_refl).

(* What is read of each profile when a label is made: unconfined, stale, and
   the classes it mediates. *)
Record MemberInfo : Type := {
  mi_unconfined : bool;
  mi_stale : bool;
  mi_mediates : N }.

(* None: the flags of a label of one profile are left as they are. *)
Definition gathered (l : list MemberInfo) : option (bool * bool * N) :=
  match l with
  | [_] => None
  | _ => Some (forallb mi_unconfined l, existsb mi_stale l,
               fold_right (fun m n => N.lor (mi_mediates m) n) 0%N l)
  end.

Definition member_info (u : bool) : MemberInfo :=
  {| mi_unconfined := u; mi_stale := false; mi_mediates := 0 |}.

Definition contract_accum_label_info : Contract :=
  functional 5 "accum_label_info" (list MemberInfo) (option (bool * bool * N)) gathered
    (varies_on _ [member_info true; member_info true] [member_info true] is_some
       eq_refl eq_refl).

(* P35: flagged unconfined only when every member is. *)
Definition flag_sound (l : list MemberInfo) (r : option (bool * bool * N)) : Prop :=
  forall s n, r = Some (true, s, n) -> forall m, In m l -> mi_unconfined m = true.

Theorem accum_info_implies_p35 : Implies contract_accum_label_info flag_sound.
Proof.
  split.
  - intros l r _ Hr s n E m Hm. simpl in Hr. subst r.
    assert (F : forallb mi_unconfined l = true).
    { destruct l as [|a [|b t]]; [reflexivity|discriminate|].
      unfold gathered in E. injection E as E _ _. exact E. }
    rewrite forallb_forall in F. exact (F m Hm).
  - exists [member_info true; member_info false], (Some (true, false, 0%N)).
    split; [exact I|]. intros H.
    specialize (H _ _ eq_refl (member_info false) (or_intror (or_introl eq_refl))).
    discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* References to labels, as steps of the store.                        *)

Definition is_get (a : LabelAction) : Prop := exists v, a = TGet v.
Definition is_put (a : LabelAction) : Prop := exists v, a = TPut v.
Definition is_merge (a : LabelAction) : Prop :=
  (exists n v w, a = TMerge n v w) \/ exists v, a = TGet v.

Lemma get_narrows : exists a, ~ is_get a.
Proof. exists (TExit 0). intros [v H]. discriminate. Qed.
Lemma put_label_narrows : exists a, ~ is_put a.
Proof. exists (TExit 0). intros [v H]. discriminate. Qed.
Lemma merge_narrows : exists a, ~ is_merge a.
Proof. exists (TExit 0). intros [[n [v [w H]]]|[v H]]; discriminate. Qed.

(* The caller holds a reference, or knows of one. *)
Definition holds_ref (i : option nat) (s : LabelState) : Prop :=
  forall v, i = Some v -> exists c, ts_heap s v = Some c /\ lc_refs c > 0.

Definition present (i : option nat) (s : LabelState) : Prop :=
  forall v, i = Some v -> ts_heap s v <> None.

Definition get_label_rel (i : option nat) (s s' : LabelState) (r : option nat)
    : Prop :=
  r = i /\ s' = match i with
                | Some v => edit_cell s v LabelStore.get_ref
                | None => s
                end.

Definition put_label_rel (i : option nat) (s s' : LabelState) (r : unit) : Prop :=
  s' = match i with
       | Some v => edit_cell s v LabelStore.put_ref
       | None => s
       end.

(* A label whose count is zero gives nothing. *)
Definition try_label_rel (i : option nat) (s s' : LabelState) (r : option nat)
    : Prop :=
  match i with
  | Some v =>
      exists c, ts_heap s v = Some c /\
        ((lc_refs c > 0 /\ r = Some v /\ s' = edit_cell s v LabelStore.get_ref) \/
         (lc_refs c = 0 /\ r = None /\ s' = s))
  | None => r = None /\ s' = s
  end.

Lemma one_step (acts : LabelAction -> Prop) (s s' : LabelState) (a : LabelAction) :
  acts a -> label_step s a s' -> Steps LabelStoreSystem acts s s'.
Proof.
  intros Ha H. apply (S_tail LabelStoreSystem acts s s s' a);
    [apply S_refl|exact Ha|exact H].
Qed.

Lemma get_label_sound (i : option nat) (s s' : LabelState) (r : option nat) :
  Reachable LabelStoreSystem s -> holds_ref i s -> get_label_rel i s s' r ->
  Steps LabelStoreSystem is_get s s'.
Proof.
  intros _ Hp [_ ->]. destruct i as [v|]; [|apply S_refl].
  destruct (Hp v eq_refl) as [c [Hc Hr]].
  apply (one_step _ _ _ (TGet v)); [eexists; reflexivity|exact (TS_get s v c Hc Hr)].
Qed.

Lemma put_label_sound (i : option nat) (s s' : LabelState) (r : unit) :
  Reachable LabelStoreSystem s -> holds_ref i s -> put_label_rel i s s' r ->
  Steps LabelStoreSystem is_put s s'.
Proof.
  intros _ Hp ->. destruct i as [v|]; [|apply S_refl].
  destruct (Hp v eq_refl) as [c [Hc Hr]].
  apply (one_step _ _ _ (TPut v)); [eexists; reflexivity|exact (TS_put s v c Hc Hr)].
Qed.

Lemma try_label_sound (i : option nat) (s s' : LabelState) (r : option nat) :
  Reachable LabelStoreSystem s -> present i s -> try_label_rel i s s' r ->
  Steps LabelStoreSystem is_get s s'.
Proof.
  intros _ _ H. destruct i as [v|]; [|destruct H as [_ ->]; apply S_refl].
  destruct H as [c [Hc [[Hr [_ ->]]|[_ [_ ->]]]]]; [|apply S_refl].
  apply (one_step _ _ _ (TGet v)); [eexists; reflexivity|exact (TS_get s v c Hc Hr)].
Qed.

Lemma one_holds : holds_ref (Some 0) one_inserted.
Proof.
  intros v H. injection H as <-. eexists. split; [reflexivity|]. simpl. lia.
Qed.

(* The count of the first label tells these states apart. *)
Definition first_count (s : LabelState) : nat :=
  match ts_heap s 0 with
  | Some c => lc_refs c
  | None => 0
  end.

Lemma get_label_sat : exists i s s' r, Reachable LabelStoreSystem s /\
  holds_ref i s /\ get_label_rel i s s' r.
Proof.
  exists (Some 0), one_inserted, (edit_cell one_inserted 0 LabelStore.get_ref), (Some 0).
  split; [exact one_inserted_reachable|]. split; [exact one_holds|].
  split; reflexivity.
Qed.

Lemma put_label_sat : exists i s s' r, Reachable LabelStoreSystem s /\
  holds_ref i s /\ put_label_rel i s s' r.
Proof.
  exists (Some 0), one_inserted, (edit_cell one_inserted 0 LabelStore.put_ref), tt.
  split; [exact one_inserted_reachable|]. split; [exact one_holds|reflexivity].
Qed.

Lemma one_present : present (Some 0) one_inserted.
Proof. intros v H. injection H as <-. discriminate. Qed.

Lemma try_label_sat : exists i s s' r, Reachable LabelStoreSystem s /\
  present i s /\ try_label_rel i s s' r.
Proof.
  exists (Some 0), one_inserted, (edit_cell one_inserted 0 LabelStore.get_ref), (Some 0).
  split; [exact one_inserted_reachable|]. split; [exact one_present|].
  eexists. split; [reflexivity|]. left. split; [simpl; lia|split; reflexivity].
Qed.

Lemma get_label_performs :
  PerformsBinds LabelStoreSystem is_get holds_ref get_label_rel.
Proof.
  left. exists (Some 0), one_inserted, one_inserted.
  split; [exact one_inserted_reachable|]. split; [exact one_holds|].
  split; [apply S_refl|]. intros r [_ H].
  apply (f_equal first_count) in H. discriminate.
Qed.

Lemma put_label_performs :
  PerformsBinds LabelStoreSystem is_put holds_ref put_label_rel.
Proof.
  left. exists (Some 0), one_inserted, one_inserted.
  split; [exact one_inserted_reachable|]. split; [exact one_holds|].
  split; [apply S_refl|]. intros r H.
  apply (f_equal first_count) in H. discriminate.
Qed.

Lemma try_label_performs :
  PerformsBinds LabelStoreSystem is_get present try_label_rel.
Proof.
  left. exists (Some 0), one_inserted, one_inserted.
  split; [exact one_inserted_reachable|]. split; [exact one_present|].
  split; [apply S_refl|]. intros r [c [Hc [[_ [_ H]]|[H _]]]].
  - apply (f_equal first_count) in H. discriminate.
  - injection Hc as <-. discriminate.
Qed.

Definition contract_aa_get_label : Contract :=
  performs 5 "aa_get_label" LabelStoreSystem (option nat) (option nat) is_get
    holds_ref get_label_rel get_label_sound get_narrows get_label_sat
    get_label_performs.
Definition contract_aa_put_label : Contract :=
  performs 5 "aa_put_label" LabelStoreSystem (option nat) unit is_put holds_ref
    put_label_rel put_label_sound put_label_narrows put_label_sat put_label_performs.
Definition contract___aa_get_label : Contract :=
  performs 5 "__aa_get_label" LabelStoreSystem (option nat) (option nat) is_get
    present try_label_rel try_label_sound get_narrows try_label_sat
    try_label_performs.

(* P26: a label that is given had a reference left. *)
Definition gave_live (x : option nat * LabelState) (y : LabelState * option nat)
    : Prop :=
  forall v, snd y = Some v ->
    exists c, ts_heap (snd x) v = Some c /\ lc_refs c > 0.

Theorem try_label_implies_p26 : Implies contract___aa_get_label gave_live.
Proof.
  split.
  - intros [i s] [s' r] _ [_ H] v E. simpl in *. subst r. destruct i as [w|].
    + destruct H as [c [Hc [[Hr [Hw _]]|[_ [Hw _]]]]]; [|discriminate].
      injection Hw as ->. eauto.
    + destruct H as [H _]. discriminate.
  - exists (Some 0, edit_cell one_inserted 0 LabelStore.put_ref),
      (one_inserted, Some 0).
    split.
    + split; [exact one_released_reachable|]. intros v H. injection H as <-.
      discriminate.
    + intros H. destruct (H 0 eq_refl) as [c [Hc Hr]]. injection Hc as <-.
      simpl in Hr. lia.
Qed.

(* The slot, as what it holds at each read of the loop: a label whose count is zero
   is read past. That the loop ends is the assumption of the entry. *)
Definition contract_aa_get_label_rcu : Contract :=
  relates 5 "aa_get_label_rcu" (list (option Ref)) (option Ref) loop_ends loop_post
    loop_binds.

Theorem get_label_rcu_implies_p26 : Implies contract_aa_get_label_rcu read_live.
Proof.
  split; [intros l r _ ->; apply first_settled_live|].
  eexists _, _. exact read_dead_refused.
Qed.

Lemma no_labels_reachable : Reachable LabelStoreSystem no_labels.
Proof. apply R_init. repeat split. Qed.

Lemma first_insert : inserted no_labels ns_root [default_of ns_root] 0 one_inserted.
Proof. apply (Ins_new no_labels). intros v c H. discriminate. Qed.

(* The members of the labels of the store are in the canonical order of the
   system; which profiles they are is what the entries of the label store and
   its states have in common. *)

(* A label of the tree with these members and a reference left, an outdated one too:
   it is given with one more reference, and nothing is inserted. The members: the
   namespace of the set, and the profiles. *)
Definition found_equal (i : NsPath * list ProfileId) (s s' : LabelState) (x : nat)
    : Prop :=
  exists c, ts_heap s x = Some c /\ lc_ns c = fst i /\ lc_in_tree c = true /\
    label_ids (lc_label c) = canon (snd i) /\ lc_refs c > 0 /\
    s' = edit_cell s x LabelStore.get_ref.

(* An insertion in the set of a namespace. The label that is inserted can be stale
   itself, and so can a profile of it, which the states of the store do not tell:
   ia_stale and ia_member_stale say so. The system makes every label it inserts valid,
   so that an insertion is no step of it: it is given as a relation on its states. *)
Record AddIn : Type := {
  ia_state : LabelState;
  ia_ns : NsPath;
  ia_ids : list ProfileId;
  ia_stale : bool;
  ia_member_stale : bool }.

(* The label is stale once it is in the tree: it was before, or it gets the stale flag of
   its profiles, but for a label of one profile. It gets it as a new node, and also when
   it takes the place of an equal label: the entry of __label_replace, which is how one
   label takes the place of another, gathers the flags of the profiles too. *)
Definition comes_stale (x : AddIn) : Prop :=
  ia_stale x = true \/ (ia_member_stale x = true /\ length (ia_ids x) <> 1).

(* The label is added, or takes the place of an equal one: what the system does, but
   for the stale flag. *)
Definition added_label (x : AddIn) (v : nat) (t : LabelState) : Prop :=
  v = ts_next (ia_state x) /\
  exists u, inserted (ia_state x) (ia_ns x) (ia_ids x) v u /\
    ((~ comes_stale x /\ t = u) \/
     (comes_stale x /\ t = edit_cell u v LabelStore.invalidate)).

(* Without replacement: an equal label that is not stale is given in its place. *)
Definition put_in_set (x : AddIn) (v : nat) (t : LabelState) : Prop :=
  (found_equal (ia_ns x, ia_ids x) (ia_state x) t v /\
   exists c, ts_heap (ia_state x) v = Some c /\ lb_invalid (lc_label c) = false) \/
  added_label x v t.

(* For a label that is not stale a lookup comes first, which gives any equal label. *)
Definition insert_post (x : AddIn) (r : nat * LabelState) : Prop :=
  (ia_stale x = false /\
   found_equal (ia_ns x, ia_ids x) (ia_state x) (snd r) (fst r)) \/
  put_in_set x (fst r) (snd r).

Definition insert_pre (x : AddIn) : Prop :=
  Reachable LabelStoreSystem (ia_state x) /\ ia_ids x <> [].

Definition add_first (stale : bool) : AddIn :=
  {| ia_state := no_labels;
     ia_ns := ns_root;
     ia_ids := [default_of ns_root];
     ia_stale := stale;
     ia_member_stale := false |}.

Lemma add_first_pre (stale : bool) : insert_pre (add_first stale).
Proof. split; [exact no_labels_reachable|discriminate]. Qed.

(* The same label, stale or not, is not the same outcome. *)
Lemma insert_binds : RelatesBinds insert_pre insert_post.
Proof.
  exists (add_first false), (0, one_inserted), (add_first true),
    (0, edit_cell one_inserted 0 LabelStore.invalidate).
  split; [apply add_first_pre|]. split.
  - right. right. split; [reflexivity|]. exists one_inserted.
    split; [exact first_insert|]. left.
    split; [intros [H|[H _]]; discriminate|reflexivity].
  - split; [apply add_first_pre|]. split.
    + right. right. split; [reflexivity|]. exists one_inserted.
      split; [exact first_insert|]. right. split; [left; reflexivity|reflexivity].
    + intros [[H _]|[[[c [Hc _]] _]|[_ [u [_ [[N _]|[_ H]]]]]]]; try discriminate.
      * apply N. left. reflexivity.
      * apply (f_equal (fun s => match ts_heap s 0 with
                                 | Some c => lb_invalid (lc_label c)
                                 | None => true
                                 end)) in H.
        simpl in H. destruct (ts_heap u 0); discriminate.
Qed.

(* A vector: the state, the namespace, the profiles, not empty and without a repeated
   entry, and whether one of them is stale. The label that is made of it is new, and
   is not stale before it is inserted. *)
Definition VectorIn : Type := (LabelState * NsPath * list ProfileId * bool)%type.

Definition vector_pre (x : VectorIn) : Prop :=
  let '(s, n, ids, stale) := x in
  Reachable LabelStoreSystem s /\ ids <> [] /\ NoDup ids.

Definition vector_add (x : VectorIn) : AddIn :=
  let '(s, n, ids, stale) := x in
  {| ia_state := s;
     ia_ns := n;
     ia_ids := ids;
     ia_stale := false;
     ia_member_stale := stale |}.

(* The label of a single profile is given as it is, with one reference more:
   nothing is asked of it, so that it can be outdated or out of the tree. *)
Definition own_label (i : NsPath * list ProfileId) (s s' : LabelState) (x : nat)
    : Prop :=
  exists c, ts_heap s x = Some c /\ label_ids (lc_label c) = canon (snd i) /\
    lc_refs c > 0 /\ s' = edit_cell s x LabelStore.get_ref.

(* A vector of one profile gives the label of that profile; a longer one has its
   label inserted. *)
Definition create_post (x : VectorIn) (r : option nat * LabelState) : Prop :=
  let '(s, n, ids, stale) := x in
  match fst r with
  | Some v => if Nat.eqb (length ids) 1 then own_label (n, ids) s (snd r) v
              else put_in_set (vector_add x) v (snd r)
  | None => snd r = s
  end.

(* A label of the tree that is equal, else what the creation gives. *)
Definition find_create_post (x : VectorIn) (r : option nat * LabelState) : Prop :=
  let '(s, n, ids, stale) := x in
  (exists v, fst r = Some v /\ found_equal (n, ids) s (snd r) v) \/ create_post x r.

(* The vector of one profile, whose label is the first of the store, or is in none. *)
Definition one_vector (s : LabelState) : VectorIn :=
  (s, ns_root, [default_of ns_root], false).

Lemma one_vector_pre (s : LabelState) :
  Reachable LabelStoreSystem s -> vector_pre (one_vector s).
Proof.
  intros H. split; [exact H|]. split; [discriminate|].
  constructor; [intros K; exact K|constructor].
Qed.

Lemma one_own : create_post (one_vector one_inserted)
  (Some 0, edit_cell one_inserted 0 LabelStore.get_ref).
Proof.
  eexists. split; [reflexivity|]. split; [reflexivity|].
  split; [simpl; lia|reflexivity].
Qed.

Lemma create_binds : RelatesBinds vector_pre create_post.
Proof.
  exists (one_vector one_inserted),
    (Some 0, edit_cell one_inserted 0 LabelStore.get_ref),
    (one_vector no_labels), (None, no_labels).
  split; [apply one_vector_pre; exact one_inserted_reachable|]. split; [exact one_own|].
  split; [apply one_vector_pre; exact no_labels_reachable|]. split; [reflexivity|].
  intros [c [H _]]. discriminate.
Qed.

Lemma find_create_binds : RelatesBinds vector_pre find_create_post.
Proof.
  exists (one_vector one_inserted),
    (Some 0, edit_cell one_inserted 0 LabelStore.get_ref),
    (one_vector no_labels), (None, no_labels).
  split; [apply one_vector_pre; exact one_inserted_reachable|].
  split; [right; exact one_own|].
  split; [apply one_vector_pre; exact no_labels_reachable|].
  split; [right; reflexivity|].
  intros [[v [_ [c [H _]]]]|[c [H _]]]; discriminate.
Qed.

Definition contract_aa_vec_find_or_create_label : Contract :=
  relates 5 "aa_vec_find_or_create_label" VectorIn (option nat * LabelState) vector_pre
    find_create_post find_create_binds.
Definition contract_vec_create_and_insert_label : Contract :=
  relates 5 "vec_create_and_insert_label" VectorIn (option nat * LabelState) vector_pre
    create_post create_binds.
Definition contract_aa_label_insert : Contract :=
  relates 5 "aa_label_insert" AddIn (nat * LabelState) insert_pre insert_post
    insert_binds.

(* P27 for the labels of a namespace: after an insertion no two valid labels of the
   trees have one namespace and the same members. An equal label is given, or its place
   is taken. *)
Lemma counted_unique (s : LabelState) (v : nat) :
  labels_unique s -> labels_unique (edit_cell s v LabelStore.get_ref).
Proof.
  intros H. apply unique_kept with s; [exact H|].
  apply none_added_edit; intros d; [apply refs_active|apply refs_same].
Qed.

Lemma found_unique (i : NsPath * list ProfileId) (s t : LabelState) (v : nat) :
  labels_unique s -> found_equal i s t v -> labels_unique t.
Proof. intros HU [c [_ [_ [_ [_ [_ ->]]]]]]. apply counted_unique. exact HU. Qed.

Lemma put_unique (x : AddIn) (v : nat) (t : LabelState) :
  labels_unique (ia_state x) -> put_in_set x v t -> labels_unique t.
Proof.
  intros HU [[H _]|[_ [u [Hu D]]]]; [exact (found_unique _ _ _ _ HU H)|].
  pose proof (inserted_unique _ _ _ _ _ HU Hu) as HW.
  destruct D as [[_ ->]|[_ ->]]; [exact HW|].
  apply unique_kept with u; [exact HW|].
  apply none_added_edit; [exact invalidate_active|exact invalidate_same].
Qed.

Theorem insert_label_implies_p27 :
  Implies contract_aa_label_insert
    (fun (x : AddIn) (r : nat * LabelState) => labels_unique (snd r)).
Proof.
  split.
  - intros x r [Hr _] H. pose proof (labels_unique_holds _ Hr) as HU.
    destruct H as [[_ H]|H]; [exact (found_unique _ _ _ _ HU H)|].
    exact (put_unique _ _ _ HU H).
  - destruct labels_unique_excludes as [s Hs]. exists (add_first false), (0, s).
    split; [apply add_first_pre|exact Hs].
Qed.

(* The same for the label of a vector, made and inserted, or found first. *)
Lemma create_unique_after (x : VectorIn) (r : option nat * LabelState) :
  vector_pre x -> create_post x r -> labels_unique (snd r).
Proof.
  destruct x as [[[s n] ids] stale]. destruct r as [o t]. intros [Hr _] H. simpl in H.
  pose proof (labels_unique_holds _ Hr) as HU. destruct o as [v|]; [|subst t; exact HU].
  destruct (Nat.eqb (length ids) 1).
  - destruct H as [c [_ [_ [_ H]]]]. simpl in H. subst t. apply counted_unique. exact HU.
  - refine (put_unique _ v t _ H). exact HU.
Qed.

Theorem create_label_implies_p27 :
  Implies contract_vec_create_and_insert_label
    (fun (x : VectorIn) (r : option nat * LabelState) => labels_unique (snd r)).
Proof.
  split; [exact create_unique_after|].
  destruct labels_unique_excludes as [s Hs]. exists (one_vector no_labels), (Some 0, s).
  split; [apply one_vector_pre; exact no_labels_reachable|exact Hs].
Qed.

Theorem find_or_create_label_implies_p27 :
  Implies contract_aa_vec_find_or_create_label
    (fun (x : VectorIn) (r : option nat * LabelState) => labels_unique (snd r)).
Proof.
  split.
  - intros x r Hx H. assert (K : create_post x r \/
      exists i v, found_equal i (fst (fst (fst x))) (snd r) v).
    { destruct x as [[[s n] ids] stale]. destruct H as [[v [_ H]]|H]; [right|left; exact H].
      exists (n, ids), v. exact H. }
    destruct K as [K|[i [v K]]]; [exact (create_unique_after x r Hx K)|].
    refine (found_unique i _ _ v _ K). apply labels_unique_holds.
    destruct x as [[[s n] ids] stale]. exact (proj1 Hx).
  - destruct labels_unique_excludes as [s Hs]. exists (one_vector no_labels), (Some 0, s).
    split; [apply one_vector_pre; exact no_labels_reachable|exact Hs].
Qed.

(* The merge of two labels, each at its newest version, in the set of one of the
   two namespaces. A label merged with itself gives its newest version; one that
   holds the members of the other is given itself. *)
Definition merge_pre (i : nat * nat) (s : LabelState) : Prop :=
  holds_ref (Some (fst i)) s /\ holds_ref (Some (snd i)) s.

Definition newest_label (s : LabelState) (v : nat) : nat :=
  current_version (ts_next s) (ts_heap s) v.

Definition merge_rel (i : nat * nat) (s s' : LabelState) (r : option nat) : Prop :=
  match r with
  | None => s' = s
  | Some x =>
      exists c d, ts_heap s (newest_label s (fst i)) = Some c /\
        ts_heap s (newest_label s (snd i)) = Some d /\
        (((x = newest_label s (fst i) \/ x = newest_label s (snd i)) /\
          (fst i = snd i \/ exists e, ts_heap s x = Some e /\
             label_ids (lc_label e) = canon (merge_ids (lc_label c) (lc_label d))) /\
          holds_ref (Some x) s /\ s' = edit_cell s x LabelStore.get_ref) \/
         (fst i <> snd i /\ exists n, (n = lc_ns c \/ n = lc_ns d) /\
          inserted s n (merge_ids (lc_label c) (lc_label d)) x s'))
  end.

Lemma merge_sound (i : nat * nat) (s s' : LabelState) (r : option nat) :
  Reachable LabelStoreSystem s -> merge_pre i s -> merge_rel i s s' r ->
  Steps LabelStoreSystem is_merge s s'.
Proof.
  intros _ _ H. destruct r as [x|]; simpl in H; [|subst s'; apply S_refl].
  destruct H as [c [d [Hc [Hd [[_ [_ [Hx ->]]]|[_ [n [_ H]]]]]]]].
  - destruct (Hx x eq_refl) as [e [He Hr]].
    apply (one_step _ _ _ (TGet x)); [right; eexists; reflexivity|].
    exact (TS_get s x e He Hr).
  - apply (one_step _ _ _ (TMerge n (newest_label s (fst i)) (newest_label s (snd i))));
      [left; repeat eexists|].
    exact (TS_merge s s' n _ _ x c d Hc Hd H).
Qed.

Lemma merge_sat : exists i s s' r, Reachable LabelStoreSystem s /\ merge_pre i s /\
  merge_rel i s s' r.
Proof.
  exists (0, 0), one_inserted, one_inserted, None.
  split; [exact one_inserted_reachable|].
  split; [split; exact one_holds|reflexivity].
Qed.

Lemma merge_performs : PerformsBinds LabelStoreSystem is_merge merge_pre merge_rel.
Proof.
  right. exists (0, 0), one_inserted, (edit_cell one_inserted 0 LabelStore.get_ref),
    (Some 0), (0, 0), one_inserted, one_inserted, None.
  split; [exact one_inserted_reachable|]. split; [split; exact one_holds|]. split.
  - eexists _, _. split; [reflexivity|]. split; [reflexivity|]. left.
    split; [left; reflexivity|]. split; [left; reflexivity|].
    split; [exact one_holds|reflexivity].
  - split; [exact one_inserted_reachable|]. split; [split; exact one_holds|].
    split; [reflexivity|].
    intros [c [d [_ [_ [[_ [_ [_ H]]]|[H _]]]]]]; [|apply H; reflexivity].
    apply (f_equal first_count) in H. discriminate.
Qed.

Definition contract_aa_label_merge : Contract :=
  performs 5 "aa_label_merge" LabelStoreSystem (nat * nat) (option nat) is_merge
    merge_pre merge_rel merge_sound merge_narrows merge_sat merge_performs.

(* An error, that there is no memory, takes the place of a missing label. *)
Definition contract_label_merge_wrap : Contract :=
  functional 5 "label_merge_wrap" (option nat) (Z + nat)
    (fun r => match r with
              | Some v => inr v
              | None => inl e_nomem
              end)
    (varies_on _ (Some 1) None is_value eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Outdating a label.                                                  *)

(* These entries outdate a label by itself, before or without the insertion of
   the one that takes its place, which the system does in one step: they are
   given as relations on its states. *)
Definition outdated (new : option nat) (in_tree : bool) (c : LCell) : LCell :=
  {| lc_ns := lc_ns c;
     lc_label := {| lb_members := lb_members (lc_label c);
                    lb_unconfined := lb_unconfined (lc_label c);
                    lb_invalid := true |};
     lc_in_tree := in_tree && lc_in_tree c;
     lc_refs := lc_refs c;
     lc_current := match new with
                   | Some w => Some w
                   | None => lc_current c
                   end |}.

Definition put_in_tree (c : LCell) : LCell :=
  {| lc_ns := lc_ns c;
     lc_label := lc_label c;
     lc_in_tree := true;
     lc_refs := lc_refs c;
     lc_current := lc_current c |}.

Definition was_in_tree (s : LabelState) (v : nat) : bool :=
  match ts_heap s v with
  | Some c => lc_in_tree c
  | None => false
  end.

Definition OutdateIn : Type := (LabelState * nat * option nat)%type.

Definition outdate_pre (x : OutdateIn) : Prop :=
  Reachable LabelStoreSystem (fst (fst x)) /\
  ts_heap (fst (fst x)) (snd (fst x)) <> None.

(* The same labels, but for the counts of their references. *)
Definition recount (r : nat) (c : LCell) : LCell :=
  {| lc_ns := lc_ns c;
     lc_label := lc_label c;
     lc_in_tree := lc_in_tree c;
     lc_refs := r;
     lc_current := lc_current c |}.

Definition but_counts (s t : LabelState) : Prop :=
  ts_next t = ts_next s /\ ts_profiles t = ts_profiles s /\
  forall x, match ts_heap s x, ts_heap t x with
            | Some c, Some d => d = recount (lc_refs d) c
            | None, None => True
            | _, _ => False
            end.

Lemma but_counts_refl (s : LabelState) : but_counts s s.
Proof.
  split; [reflexivity|]. split; [reflexivity|]. intros x.
  destruct (ts_heap s x) as [c|]; [destruct c; reflexivity|exact I].
Qed.

(* A proxy that is led to another label takes a reference to it and drops the one
   to the label it held, so that nothing is said of the counts then. *)
Definition remove_label_post (x : OutdateIn) (r : bool * LabelState) : Prop :=
  let '(s, v, new) := x in
  fst r = was_in_tree s v /\
  match new with
  | None => snd r = edit_cell s v (outdated None false)
  | Some w => but_counts (edit_cell s v (outdated (Some w) false)) (snd r)
  end.

(* The label, and the unconfined label of its namespace, which is read from the
   namespace and takes the place. *)
Definition RemoveIn : Type := (LabelState * nat * nat)%type.

Definition remove_from_pre (x : RemoveIn) : Prop :=
  let '(s, v, u) := x in
  Reachable LabelStoreSystem s /\
  exists c d, ts_heap s v = Some c /\ ts_heap s u = Some d /\ lc_ns d = lc_ns c /\
    label_ids (lc_label d) = [unconfined_of (lc_ns c)].

Definition remove_from_post (x : RemoveIn) (r : bool * LabelState) : Prop :=
  let '(s, v, u) := x in remove_label_post (s, v, Some u) r.

(* Two labels: the state, the old one and the new one. *)
Definition PairIn : Type := (LabelState * nat * nat)%type.

(* The label that the proxy of a label leads to: the label itself until it is
   redirected. *)
Definition proxy_label (s : LabelState) (v : nat) : nat :=
  match ts_heap s v with
  | Some c => match lc_current c with
              | Some w => w
              | None => v
              end
  | None => v
  end.

(* The proxy holds a counted reference to the label it leads to. *)
Definition redirect_pre (x : PairIn) : Prop :=
  let '(s, v, w) := x in
  Reachable LabelStoreSystem s /\ ts_heap s v <> None /\ ts_heap s w <> None /\
  holds_ref (Some (proxy_label s v)) s.

Definition one_if (b : bool) : nat := if b then 1 else 0.

(* The old label is stale and its proxy leads to the new one, which has one
   reference more; the label that the proxy held has one less. When that was its
   last one its release follows, which is not said here. *)
Definition redirect_post (x : PairIn) (t : LabelState) : Prop :=
  let '(s, v, w) := x in
  but_counts (edit_cell s v (outdated (Some w) true)) t /\
  forall y c d, ts_heap s y = Some c -> ts_heap t y = Some d ->
    lc_refs d + one_if (Nat.eqb y (proxy_label s v)) =
    lc_refs c + one_if (Nat.eqb y w).

(* A new label that is in no tree, on which the caller holds a reference, and which
   orders as the old one. *)
Definition replace_label_pre (x : PairIn) : Prop :=
  let '(s, v, w) := x in
  Reachable LabelStoreSystem s /\ w <> v /\
  exists b c, ts_heap s v = Some b /\ ts_heap s w = Some c /\
    lc_in_tree c = false /\ lc_refs c > 0 /\
    label_ids (lc_label c) = label_ids (lc_label b).

(* What the new label is once it is in the tree: its flags are added to by those of
   its profiles, but for a label of one profile, whose flags stay. The unconfined
   flag is set when every profile is unconfined; the stale one can be set, when a
   profile is stale, which the states of the store do not tell; none is cleared. *)
Definition accumulated (t : ProfileTable) (c d : LCell) : Prop :=
  lc_ns d = lc_ns c /\ lc_in_tree d = true /\ lc_refs d = lc_refs c /\
  lc_current d = lc_current c /\
  lb_members (lc_label d) = lb_members (lc_label c) /\
  match lb_members (lc_label c) with
  | [_] => lc_label d = lc_label c
  | l => lb_unconfined (lc_label d) = lb_unconfined (lc_label c) ||
           forallb (fun m => mode_eqb (member_mode t m) MUnconfined) l /\
         (lb_invalid (lc_label c) = true -> lb_invalid (lc_label d) = true)
  end.

Definition replace_label_post (x : PairIn) (r : bool * LabelState) : Prop :=
  let '(s, v, w) := x in
  let t := snd r in
  fst r = was_in_tree s v /\
  ts_next t = ts_next s /\ ts_profiles t = ts_profiles s /\
  ts_heap t v = option_map (outdated None false) (ts_heap s v) /\
  (forall y, y <> v -> y <> w -> ts_heap t y = ts_heap s y) /\
  if was_in_tree s v
  then exists c d, ts_heap s w = Some c /\ ts_heap t w = Some d /\
         accumulated (ts_profiles s) c d
  else ts_heap t w = ts_heap s w.

(* Two labels of one name: the first is out of the tree, its profile having been
   replaced, and leads to the second. *)
Definition two_labels : LabelState :=
  create_label (edit_cell unconfined_replaced 0 (superseded_by 1)) ns_root
    [default_of ns_root].

Lemma two_labels_reachable : Reachable LabelStoreSystem two_labels.
Proof.
  apply (R_step LabelStoreSystem unconfined_replaced
    (TInsert ns_root [default_of ns_root])).
  - apply (R_step LabelStoreSystem
      (create_label unconfined_start ns_root [default_of ns_root])
      (TReplace (default_of ns_root) MEnforce)); [|apply TS_replace].
    apply (R_step LabelStoreSystem unconfined_start
      (TInsert ns_root [default_of ns_root])).
    + apply R_init. repeat split.
    + apply TS_insert with (x := 0); [discriminate|].
      apply (Ins_new unconfined_start). intros v c H. discriminate.
  - apply TS_insert with (x := 1); [discriminate|].
    eapply (Ins_supersede unconfined_replaced _ _ 0);
      [reflexivity|repeat split|]. intros H. vm_compute in H. discriminate.
Qed.

(* The second one was released: neither is in the tree. *)
Definition none_in_tree : LabelState := edit_cell two_labels 1 LabelStore.put_ref.

Lemma none_in_tree_reachable : Reachable LabelStoreSystem none_in_tree.
Proof.
  apply (R_step LabelStoreSystem two_labels (TPut 1)); [exact two_labels_reachable|].
  eapply TS_put; [reflexivity|]. simpl. lia.
Qed.

(* A state after a redirection. *)
Definition redirected (s : LabelState) (v w : nat) : LabelState :=
  let e := edit_cell s v (outdated (Some w) true) in
  with_heap e
    (fun y => option_map (fun c => recount (lc_refs c + one_if (Nat.eqb y w) -
                                   one_if (Nat.eqb y (proxy_label s v))) c) (ts_heap e y))
    (ts_next e).

Lemma redirected_post (s : LabelState) (v w : nat) :
  holds_ref (Some (proxy_label s v)) s -> redirect_post (s, v, w) (redirected s v w).
Proof.
  intros Hp. destruct (Hp _ eq_refl) as [h [Hh Hr]]. split.
  - split; [reflexivity|]. split; [reflexivity|]. intros y.
    unfold redirected. cbn [with_heap ts_heap].
    destruct (ts_heap (edit_cell s v (outdated (Some w) true)) y); [reflexivity|exact I].
  - intros y c d Hc Hd. unfold redirected in Hd. simpl in Hd. unfold upd in Hd.
    assert (E : lc_refs d = lc_refs c + one_if (Nat.eqb y w) -
                 one_if (Nat.eqb y (proxy_label s v))).
    { destruct (Nat.eqb_spec y v) as [->|_]; rewrite Hc in Hd; simpl in Hd;
        injection Hd as <-; reflexivity. }
    rewrite E. destruct (Nat.eqb_spec y (proxy_label s v)) as [->|_]; simpl; [|lia].
    rewrite Hh in Hc. injection Hc as <-. lia.
Qed.

(* A state after a replacement, for a label of one profile. *)
Definition label_put (s : LabelState) (v w : nat) : bool * LabelState :=
  let t := edit_cell s v (outdated None false) in
  (was_in_tree s v, if was_in_tree s v then edit_cell t w put_in_tree else t).

Lemma label_put_post (s : LabelState) (v w : nat) (c : LCell) (m : Member) :
  ts_heap s w = Some c -> lb_members (lc_label c) = [m] -> w <> v ->
  replace_label_post (s, v, w) (label_put s v w).
Proof.
  intros Hc Hm Hw. unfold label_put. split; [reflexivity|]. simpl.
  destruct (was_in_tree s v); simpl;
    (split; [reflexivity|]); (split; [reflexivity|]).
  - split; [rewrite upd_other by congruence; apply upd_same|].
    split; [intros y H1 H2; rewrite !upd_other by assumption; reflexivity|].
    exists c, (put_in_tree c). split; [exact Hc|].
    split; [rewrite upd_same, upd_other, Hc by exact Hw; reflexivity|].
    repeat (split; [reflexivity|]). rewrite Hm. reflexivity.
  - split; [apply upd_same|].
    split; [intros y H1 _; apply upd_other; exact H1|apply upd_other; exact Hw].
Qed.

Lemma one_pre (new : option nat) : outdate_pre (one_inserted, 0, new).
Proof. split; [exact one_inserted_reachable|discriminate]. Qed.

Definition one_released : LabelState := edit_cell one_inserted 0 LabelStore.put_ref.

Lemma released_pre (new : option nat) : outdate_pre (one_released, 0, new).
Proof. split; [exact one_released_reachable|discriminate]. Qed.

(* The labels of the two profiles that the root namespace comes with. *)
Definition with_unconfined : LabelState :=
  create_label (create_label unconfined_start ns_root [default_of ns_root]) ns_root
    [unconfined_of ns_root].

Lemma with_unconfined_reachable : Reachable LabelStoreSystem with_unconfined.
Proof.
  apply (R_step LabelStoreSystem
    (create_label unconfined_start ns_root [default_of ns_root])
    (TInsert ns_root [unconfined_of ns_root])).
  - apply (R_step LabelStoreSystem unconfined_start
      (TInsert ns_root [default_of ns_root])).
    + apply R_init. repeat split.
    + apply TS_insert with (x := 0); [discriminate|].
      apply (Ins_new unconfined_start). intros v c H. discriminate.
  - apply TS_insert with (x := 1); [discriminate|].
    apply (Ins_new (create_label unconfined_start ns_root [default_of ns_root])).
    intros [|v] c H; [|discriminate]. injection H as <-.
    intros [_ [_ [_ K]]]. vm_compute in K. discriminate.
Qed.

(* The first of them was released: it is in no tree. *)
Definition default_released : LabelState :=
  edit_cell with_unconfined 0 LabelStore.put_ref.

Lemma default_released_reachable : Reachable LabelStoreSystem default_released.
Proof.
  apply (R_step LabelStoreSystem with_unconfined (TPut 0));
    [exact with_unconfined_reachable|]. eapply TS_put; [reflexivity|]. simpl. lia.
Qed.

Lemma remove_from_ready (s : LabelState) :
  s = with_unconfined \/ s = default_released -> remove_from_pre (s, 0, 1).
Proof.
  intros [->| ->];
    (split; [first [exact with_unconfined_reachable|exact default_released_reachable]|]);
    eexists _, _; (split; [reflexivity|]); (split; [reflexivity|]); split; reflexivity.
Qed.

Lemma remove_from_binds : RelatesBinds remove_from_pre remove_from_post.
Proof.
  exists (with_unconfined, 0, 1),
    (true, edit_cell with_unconfined 0 (outdated (Some 1) false)), (default_released, 0, 1),
    (false, edit_cell default_released 0 (outdated (Some 1) false)).
  split; [apply remove_from_ready; auto|].
  split; [split; [reflexivity|apply but_counts_refl]|].
  split; [apply remove_from_ready; auto|].
  split; [split; [reflexivity|apply but_counts_refl]|].
  intros [H _]. discriminate.
Qed.

Lemma two_redirect_pre (v w : nat) :
  v < 2 -> w < 2 -> redirect_pre (two_labels, v, w).
Proof.
  intros Hv Hw. split; [exact two_labels_reachable|].
  assert (P : forall y, y < 2 -> ts_heap two_labels y <> None)
    by (intros [|[|y]] H; [discriminate|discriminate|lia]).
  split; [exact (P v Hv)|]. split; [exact (P w Hw)|].
  intros y H. injection H as <-. destruct v as [|[|v]]; [| |lia];
    (eexists; split; [reflexivity|simpl; lia]).
Qed.

Lemma two_redirected (v w : nat) :
  v < 2 -> w < 2 -> redirect_post (two_labels, v, w) (redirected two_labels v w).
Proof.
  intros Hv Hw. apply redirected_post.
  destruct (two_redirect_pre v w Hv Hw) as [_ [_ [_ H]]]. exact H.
Qed.

Lemma redirect_binds : RelatesBinds redirect_pre redirect_post.
Proof.
  exists (two_labels, 1, 0), (redirected two_labels 1 0), (two_labels, 0, 1),
    (redirected two_labels 0 1).
  split; [apply two_redirect_pre; lia|]. split; [apply two_redirected; lia|].
  split; [apply two_redirect_pre; lia|]. split; [apply two_redirected; lia|].
  intros [[_ [_ H]] _]. specialize (H 1). vm_compute in H. discriminate.
Qed.

Lemma new_label_pre (s : LabelState) :
  s = two_labels \/ s = none_in_tree -> replace_label_pre (s, 1, 0).
Proof.
  intros [->| ->];
    (split; [first [exact two_labels_reachable|exact none_in_tree_reachable]|]);
    (split; [discriminate|]); eexists _, _;
    (split; [reflexivity|]); (split; [reflexivity|]); (split; [reflexivity|]);
    (split; [simpl; lia|reflexivity]).
Qed.

Lemma replace_label_binds : RelatesBinds replace_label_pre replace_label_post.
Proof.
  exists (two_labels, 1, 0), (label_put two_labels 1 0), (none_in_tree, 1, 0),
    (label_put none_in_tree 1 0).
  split; [apply new_label_pre; auto|].
  split; [eapply label_put_post; [reflexivity|reflexivity|discriminate]|].
  split; [apply new_label_pre; auto|].
  split; [eapply label_put_post; [reflexivity|reflexivity|discriminate]|].
  intros [H _]. vm_compute in H. discriminate.
Qed.

Lemma remove_label_binds : RelatesBinds outdate_pre remove_label_post.
Proof.
  exists (one_inserted, 0, None), (true, edit_cell one_inserted 0 (outdated None false)),
    (one_released, 0, None), (false, edit_cell one_released 0 (outdated None false)).
  split; [apply one_pre|]. split; [split; reflexivity|].
  split; [apply released_pre|]. split; [split; reflexivity|].
  intros [H _]. discriminate.
Qed.

Definition contract___label_remove : Contract :=
  relates 5 "__label_remove" OutdateIn (bool * LabelState) outdate_pre
    remove_label_post remove_label_binds.
Definition contract_aa_label_remove : Contract :=
  relates 5 "aa_label_remove" RemoveIn (bool * LabelState) remove_from_pre
    remove_from_post remove_from_binds.
Definition contract___aa_proxy_redirect : Contract :=
  relates 5 "__aa_proxy_redirect" PairIn LabelState redirect_pre redirect_post
    redirect_binds.
Definition contract___label_replace : Contract :=
  relates 5 "__label_replace" PairIn (bool * LabelState) replace_label_pre
    replace_label_post replace_label_binds.

(* P34: every label keeps its namespace, its members and its unconfined flag,
   and no invalid flag is cleared. *)
Definition cells_kept (s t : LabelState) : Prop :=
  forall v c, ts_heap s v = Some c ->
    exists d, ts_heap t v = Some d /\ same_cell c d.

Definition labels_kept (x : OutdateIn) (r : bool * LabelState) : Prop :=
  cells_kept (fst (fst x)) (snd r).

Lemma but_counts_kept (s t : LabelState) : but_counts s t -> cells_kept s t.
Proof.
  intros [_ [_ H]] v c Hc. specialize (H v). rewrite Hc in H.
  destruct (ts_heap t v) as [d|]; [|destruct H]. exists d. split; [reflexivity|].
  rewrite H. repeat split; auto.
Qed.

Lemma kept_trans (s t u : LabelState) :
  cells_kept s t -> cells_kept t u -> cells_kept s u.
Proof.
  intros H1 H2 v c Hc. destruct (H1 v c Hc) as [d [Hd S1]].
  destruct (H2 v d Hd) as [e [He S2]]. exists e. split; [exact He|].
  exact (same_cell_trans _ _ _ S1 S2).
Qed.

Lemma edit_keeps (s : LabelState) (v : nat) (f : LCell -> LCell) :
  (forall c, same_cell c (f c)) ->
  forall x c, ts_heap s x = Some c ->
    exists d, ts_heap (edit_cell s v f) x = Some d /\ same_cell c d.
Proof.
  intros Hf x c Hc. simpl. unfold upd. destruct (Nat.eqb_spec x v) as [->|_].
  - rewrite Hc. simpl. eauto.
  - exists c. split; [exact Hc|apply same_cell_refl].
Qed.

Lemma outdated_same (new : option nat) (b : bool) (c : LCell) :
  same_cell c (outdated new b c).
Proof. repeat split; auto. Qed.

Lemma kept_refused : ~ labels_kept (one_inserted, 0, None) (true, no_labels).
Proof.
  intros H. destruct (H 0 _ eq_refl) as [d [E _]]. discriminate.
Qed.

Lemma remove_label_kept (x : OutdateIn) (r : bool * LabelState) :
  remove_label_post x r -> labels_kept x r.
Proof.
  destruct x as [[s v] new]. intros [_ H]. unfold labels_kept. simpl.
  destruct new as [w|].
  - eapply kept_trans; [|exact (but_counts_kept _ _ H)].
    exact (edit_keeps s v _ (outdated_same _ _)).
  - rewrite H. exact (edit_keeps s v _ (outdated_same _ _)).
Qed.

Theorem label_remove_implies_p34 : Implies contract___label_remove labels_kept.
Proof.
  split; [intros x r _ H; exact (remove_label_kept x r H)|].
  exists (one_inserted, 0, None), (true, no_labels).
  split; [apply one_pre|exact kept_refused].
Qed.

Theorem aa_label_remove_implies_p34 :
  Implies contract_aa_label_remove
    (fun (x : RemoveIn) (r : bool * LabelState) => cells_kept (fst (fst x)) (snd r)).
Proof.
  split.
  - intros [[s v] u] r _ H. exact (remove_label_kept (s, v, Some u) r H).
  - exists (with_unconfined, 0, 1), (true, no_labels).
    split; [apply remove_from_ready; auto|]. intros H.
    destruct (H 0 _ eq_refl) as [d [E _]]. discriminate.
Qed.

(* P25: a label that is removed with another in its place leads to that one, whose newest
   version is then its own. *)
Theorem label_remove_implies_p25 :
  Implies contract___label_remove
    (fun (x : OutdateIn) (r : bool * LabelState) =>
       forall w, snd x = Some w -> forall f,
         current_version (S f) (ts_heap (snd r)) (snd (fst x)) =
         current_version f (ts_heap (snd r)) w).
Proof.
  split.
  - intros [[s v] new] [b t] [_ Hv] [_ H] w E f. cbn [fst snd] in *. subst new.
    destruct H as [_ [_ H]]. specialize (H v). simpl in H. unfold upd in H.
    rewrite Nat.eqb_refl in H.
    destruct (ts_heap s v) as [c|]; [|contradiction]. simpl in H.
    destruct (ts_heap t v) as [d|] eqn:D; [|destruct H]. simpl. rewrite D, H. reflexivity.
  - exists (one_inserted, 0, Some 5), (true, one_inserted). split; [apply one_pre|].
    intros H. specialize (H 5 eq_refl 0). vm_compute in H. discriminate.
Qed.

Lemma two_kept_refused : ~ cells_kept two_labels no_labels.
Proof. intros H. destruct (H 0 _ eq_refl) as [d [E _]]. discriminate. Qed.

Theorem proxy_redirect_implies_p34 :
  Implies contract___aa_proxy_redirect
    (fun (x : PairIn) (t : LabelState) => cells_kept (fst (fst x)) t).
Proof.
  split.
  - intros [[s v] w] t _ [H _]. simpl.
    eapply kept_trans; [|exact (but_counts_kept _ _ H)].
    exact (edit_keeps s v _ (outdated_same _ _)).
  - exists (two_labels, 1, 0), no_labels.
    split; [apply two_redirect_pre; lia|exact two_kept_refused].
Qed.

(* P25: the label that was outdated leads to the one that took its place, so that the
   newest version of the one is that of the other. *)
Theorem proxy_redirect_implies_p25 :
  Implies contract___aa_proxy_redirect
    (fun (x : PairIn) (t : LabelState) =>
       forall f, current_version (S f) (ts_heap t) (snd (fst x)) =
                 current_version f (ts_heap t) (snd x)).
Proof.
  split.
  - intros [[s v] w] t [_ [Hv _]] [[_ [_ H]] _] f. simpl in *. specialize (H v).
    unfold upd in H. rewrite Nat.eqb_refl in H.
    destruct (ts_heap s v) as [c|]; [|contradiction]. simpl in H.
    destruct (ts_heap t v) as [d|]; [|destruct H]. rewrite H. reflexivity.
  - exists (two_labels, 1, 0), two_labels. split; [apply two_redirect_pre; lia|].
    intros H. specialize (H 0). vm_compute in H. discriminate.
Qed.

(* The unconfined flag of a label of the store is that of its profiles already, so
   that adding theirs changes nothing. *)
Lemma accumulated_same (t : ProfileTable) (c d : LCell) :
  label_wf t (lc_label c) -> accumulated t c d -> same_cell c d.
Proof.
  intros [_ [_ W]] [N [_ [_ [_ [M A]]]]]. split; [exact N|]. split; [exact M|].
  assert (K : lb_unconfined (lc_label c) ||
    forallb (fun m => mode_eqb (member_mode t m) MUnconfined) (lb_members (lc_label c)) =
    lb_unconfined (lc_label c)).
  { destruct (forallb (fun m => mode_eqb (member_mode t m) MUnconfined)
      (lb_members (lc_label c))) eqn:F; [|apply orb_false_r].
    rewrite (proj2 W); [reflexivity|]. intros m Hm. rewrite forallb_forall in F.
    apply mode_eqb_eq. exact (F m Hm). }
  destruct (lb_members (lc_label c)) as [|a [|b l]].
  - destruct A as [A1 A2]. split; [rewrite A1; exact K|exact A2].
  - rewrite A. auto.
  - destruct A as [A1 A2]. split; [rewrite A1; exact K|exact A2].
Qed.

Theorem label_replace_implies_p34 :
  Implies contract___label_replace
    (fun (x : PairIn) (r : bool * LabelState) => cells_kept (fst (fst x)) (snd r)).
Proof.
  split.
  - intros [[s v] w] [b t] [Hs _] [_ [_ [_ [H1 [H2 H3]]]]] y c Hc. simpl in *.
    destruct (Nat.eq_dec y v) as [->|Hy].
    + rewrite H1, Hc. simpl. eexists. split; [reflexivity|apply outdated_same].
    + destruct (Nat.eq_dec y w) as [->|Hw].
      * destruct (was_in_tree s v).
        -- destruct H3 as [c' [d [Hc' [Hd A]]]]. rewrite Hc in Hc'. injection Hc' as <-.
           exists d. split; [exact Hd|].
           exact (accumulated_same _ c d (proj2 (store_ok_holds s Hs w c Hc)) A).
        -- rewrite H3, Hc. eexists. split; [reflexivity|apply same_cell_refl].
      * rewrite (H2 y Hy Hw), Hc. eexists. split; [reflexivity|apply same_cell_refl].
  - exists (two_labels, 1, 0), (true, no_labels).
    split; [apply new_label_pre; auto|exact two_kept_refused].
Qed.

(* The new label takes the proxy of the old one, which leads to it, so that it is its
   own newest version. *)
Definition own_version (c : LCell) : LCell :=
  {| lc_ns := lc_ns c;
     lc_label := lc_label c;
     lc_in_tree := lc_in_tree c;
     lc_refs := lc_refs c;
     lc_current := None |}.

(* The old label and the new one, and the count of the proxy that the new one had. *)
Definition ShareIn : Type := (PairIn * nat)%type.

Definition proxies_pre (x : ShareIn) : Prop :=
  redirect_pre (fst x) /\ snd (fst x) <> snd (fst (fst x)) /\ snd x > 0.

(* The old label is stale, and the proxy of both leads to the new one. The former proxy
   of the new label loses one reference: the second part of the result. Whether that
   was its last one, and what label it then lets go, is not told, so that nothing is
   said of the counts of the labels. *)
Definition proxies_post (x : ShareIn) (r : LabelState * nat) : Prop :=
  let '(s, v, w) := fst x in
  but_counts (edit_cell (edit_cell s v (outdated (Some w) true)) w own_version)
    (fst r) /\
  snd r = pred (snd x).

Definition shared (s : LabelState) (v w : nat) : LabelState :=
  edit_cell (edit_cell s v (outdated (Some w) true)) w own_version.

Lemma two_share_pre (v w : nat) :
  v < 2 -> w < 2 -> w <> v -> proxies_pre (two_labels, v, w, 1).
Proof.
  intros Hv Hw H. split; [exact (two_redirect_pre v w Hv Hw)|]. split; [exact H|].
  simpl. lia.
Qed.

Lemma proxies_binds : RelatesBinds proxies_pre proxies_post.
Proof.
  exists (two_labels, 1, 0, 1), (shared two_labels 1 0, 0), (two_labels, 0, 1, 1),
    (shared two_labels 0 1, 0).
  split; [apply two_share_pre; lia|]. split; [split; [apply but_counts_refl|reflexivity]|].
  split; [apply two_share_pre; lia|]. split; [split; [apply but_counts_refl|reflexivity]|].
  intros [[_ [_ H]] _]. specialize (H 1). vm_compute in H. discriminate.
Qed.

Definition contract___proxy_share : Contract :=
  relates 5 "__proxy_share" ShareIn (LabelState * nat) proxies_pre proxies_post
    proxies_binds.

(* P25: the newest version of the outdated label is the new one. *)
Theorem proxy_share_implies_p25 :
  Implies contract___proxy_share
    (fun (x : ShareIn) (r : LabelState * nat) =>
       forall f, current_version (S f) (ts_heap (fst r)) (snd (fst (fst x))) =
                 snd (fst x)).
Proof.
  split.
  - intros [[[s v] w] n] [t m] [[_ [Hv [Hw _]]] [Hd _]] [[_ [_ H]] _] f.
    cbn [fst snd] in *.
    pose proof (H v) as A. pose proof (H w) as B. clear H.
    simpl in A, B. unfold upd in A, B.
    rewrite (proj2 (Nat.eqb_neq v w)) in A by congruence.
    rewrite (proj2 (Nat.eqb_neq w v)) in B by congruence.
    rewrite Nat.eqb_refl in A, B.
    destruct (ts_heap s v) as [c|]; [|contradiction].
    destruct (ts_heap s w) as [d|]; [|contradiction]. simpl in A, B.
    simpl. destruct (ts_heap t v) as [c'|]; [|destruct A]. rewrite A. simpl.
    destruct f as [|f]; [reflexivity|]. simpl.
    destruct (ts_heap t w) as [d'|]; [|destruct B]. rewrite B. reflexivity.
  - exists (two_labels, 1, 0, 1), (two_labels, 0).
    split; [apply two_share_pre; lia|].
    intros H. specialize (H 0). vm_compute in H. discriminate.
Qed.

(* P34: the two labels change their proxies, and the old one becomes stale; no label
   changes its members. *)
Theorem proxy_share_implies_p34 :
  Implies contract___proxy_share
    (fun (x : ShareIn) (r : LabelState * nat) =>
       cells_kept (fst (fst (fst x))) (fst r)).
Proof.
  split.
  - intros [[[s v] w] n] [t m] _ [H _]. cbn [fst snd] in *.
    eapply kept_trans; [|exact (but_counts_kept _ _ H)].
    apply kept_trans with (edit_cell s v (outdated (Some w) true)).
    + exact (edit_keeps s v _ (outdated_same _ _)).
    + exact (edit_keeps _ w own_version (fun c => same_cell_refl c)).
  - exists (two_labels, 1, 0, 1), (no_labels, 0).
    split; [apply two_share_pre; lia|exact two_kept_refused].
Qed.

(* The members at their newest versions, merged; None: no memory. *)
Definition contract___label_update : Contract :=
  relates 5 "__label_update" (list ProfileId * (ProfileId -> ProfileId))
    (option (list ProfileId)) any_input
    (may_fail [None] (fun x => Some (vector_of (map (snd x) (fst x)))))
    (may_fail_binds _ _ ([], fun p => p) ([default_of []], fun p => p)
       (fun r => match r with
                 | Some [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* P33: two versions of one profile have one newest version, and it is once in the label
   that takes the place of the old one. *)
Theorem label_update_implies_p33 :
  Implies contract___label_update
    (fun (_ : list ProfileId * (ProfileId -> ProfileId)) (r : option (list ProfileId)) =>
       forall l, r = Some l -> NoDup l).
Proof.
  split.
  - intros x r _ [Hr|[Hr|[]]] l E; subst r; [|discriminate]. injection E as <-.
    apply name_sorted_nodup. apply vector_sorted.
  - exists ([], fun p => p), (Some [default_of []; default_of []]). split; [exact I|].
    intros H. specialize (H _ eq_refl). inversion H as [|y t Hy _]. apply Hy.
    left. reflexivity.
Qed.

(* The labels of a set, with their stale flag: none is stale afterwards. *)
Definition no_stale (x : list (nat * bool)) (r : list (nat * bool)) : Prop :=
  forallb (fun e => negb (snd e)) r = true /\
  forall v, In (v, false) x -> In (v, false) r.

Lemma no_stale_binds : RelatesBinds any_input no_stale.
Proof.
  exists [], [], [(1, false)], [(1, false)].
  split; [exact I|]. split; [split; [reflexivity|intros v H; destruct H]|].
  split; [exact I|]. split; [split; [reflexivity|auto]|].
  intros [_ H]. destruct (H 1 (or_introl eq_refl)).
Qed.

Definition contract___labelset_update : Contract :=
  relates 5 "__labelset_update" (list (nat * bool)) (list (nat * bool)) any_input
    no_stale no_stale_binds.

(* The same for a namespace and those below it that the lists of children lead to: the
   namespace, and the labels of each. No other namespace is touched. *)
Definition LabelSets : Type := NsPath -> list (nat * bool).

Definition subtree_post (x : NsPath * LabelSets) (r : LabelSets) : Prop :=
  forall n, if ns_below (fst x) n then no_stale (snd x n) (r n) else r n = snd x n.

Definition stale_everywhere : LabelSets := fun _ => [(1, true)].

(* The labels after an update of the namespace n and of those below it. *)
Definition updated_below (n : NsPath) : LabelSets :=
  fun m => if ns_below n m then [] else [(1, true)].

Lemma updated_post (n : NsPath) : subtree_post (n, stale_everywhere) (updated_below n).
Proof.
  intros m. unfold updated_below, stale_everywhere. simpl.
  destruct (ns_below n m); [|reflexivity].
  split; [reflexivity|]. intros v [H|[]]. discriminate.
Qed.

Lemma subtree_binds : RelatesBinds any_input subtree_post.
Proof.
  exists (["a"], stale_everywhere), (updated_below ["a"]), (["b"], stale_everywhere),
    (updated_below ["b"]).
  split; [exact I|]. split; [apply updated_post|]. split; [exact I|].
  split; [apply updated_post|]. intros H. specialize (H ["b"]). simpl in H.
  destruct H as [H _]. discriminate.
Qed.

Definition contract___aa_labelset_update_subtree : Contract :=
  relates 5 "__aa_labelset_update_subtree" (NsPath * LabelSets) LabelSets any_input
    subtree_post subtree_binds.

(* P30 for labels: when those of one namespace change, those of no other do. *)
Theorem update_subtree_differs_p30 :
  Differs contract___aa_labelset_update_subtree
    (fun (x : NsPath * LabelSets) (r : LabelSets) =>
       forall n, r n <> snd x n -> forall m, m <> n -> r m = snd x m).
Proof.
  exists (["a"], stale_everywhere), (updated_below ["a"]).
  split; [exact I|]. split; [apply updated_post|]. intros H.
  specialize (H ["a"] ltac:(discriminate) ["a"; "b"] ltac:(discriminate)).
  discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* Lookups in a set of labels.                                         *)

(* The labels of a set, by members, each with its count: the one that is equal,
   with one reference more, unless it has none left. *)
Definition LabelSet : Type := list (list ProfileId * Ref).

Definition same_members (a b : list ProfileId) : bool :=
  match list_cmp pid_cmp a b with
  | Eq => true
  | _ => false
  end.

Lemma same_members_eq (a b : list ProfileId) : same_members a b = true -> a = b.
Proof.
  unfold same_members. intros H. apply (cmpok_eq _ (list_cmp_ok _ _ pid_cmp_ok)).
  destruct (list_cmp pid_cmp a b); [reflexivity|discriminate|discriminate].
Qed.

(* The replacement of a label by another. Of two labels of one namespace and one name
   the new one takes the place of the old one in the tree. Else the old one is removed
   and the new one is inserted in the set of its own namespace: the second part of the
   input tells whether that insertion gave the new label. *)
Definition ReplaceIn : Type := (PairIn * bool)%type.

Definition replace_pre (x : ReplaceIn) : Prop :=
  let '(s, v, w) := fst x in
  Reachable LabelStoreSystem s /\ w <> v /\ ts_heap s v <> None /\
  holds_ref (Some w) s.

Definition one_name (s : LabelState) (v w : nat) : bool :=
  match ts_heap s v, ts_heap s w with
  | Some b, Some c => ns_eqb (lc_ns b) (lc_ns c) &&
                      same_members (label_ids (lc_label b)) (label_ids (lc_label c))
  | _, _ => false
  end.

(* What becomes of the new label: it keeps its proxy, or shares that of the label whose
   place it takes; and it stays where it was, or comes into a tree, where the flags of
   its profiles are added to its own. *)
Definition brought_in (t : ProfileTable) (c d : LCell) : Prop :=
  exists b, (b = c \/ b = own_version c) /\
    (d = recount (lc_refs d) b \/ accumulated t (recount (lc_refs d) b) d).

(* The labels other than the old one, as far as they are still there. An insertion can
   take the place of a third label, one that is equal to the new one: that label is then
   stale, in no tree, and leads to the new one. Every other one stays as it is. *)
Definition others_after (s : LabelState) (v w : nat) (t : LabelState) : Prop :=
  forall y c d, y <> v -> ts_heap s y = Some c -> ts_heap t y = Some d ->
    if Nat.eqb y w then brought_in (ts_profiles s) c d
    else d = recount (lc_refs d) c \/
         (one_name s v w = false /\ one_name s y w = true /\
          d = recount (lc_refs d) (outdated (Some w) false c)).

(* Both ways the old label is stale and in no tree, and its proxy leads to the new one.
   Nothing is said of the counts. *)
Definition replace_post (x : ReplaceIn) (r : bool * LabelState) : Prop :=
  let '(s, v, w) := fst x in
  fst r = (if one_name s v w then was_in_tree s v else snd x) /\
  (exists c d, ts_heap s v = Some c /\ ts_heap (snd r) v = Some d /\
     d = recount (lc_refs d) (outdated (Some w) false c)) /\
  (fst r = true -> was_in_tree (snd r) w = true) /\
  others_after s v w (snd r).

Definition led_to (s : LabelState) (v w : nat) : LabelState :=
  edit_cell s v (outdated (Some w) false).

Lemma pair_replace_pre (s : LabelState) :
  s = two_labels \/ s = none_in_tree -> replace_pre (s, 1, 0, false).
Proof.
  intros [->| ->];
    (split; [first [exact two_labels_reachable|exact none_in_tree_reachable]|]);
    (split; [discriminate|]); (split; [discriminate|]);
    intros y H; injection H as <-; (eexists; split; [reflexivity|simpl; lia]).
Qed.

Lemma replace_binds : RelatesBinds replace_pre replace_post.
Proof.
  exists (two_labels, 1, 0, false), (true, edit_cell (led_to two_labels 1 0) 0 put_in_tree),
    (none_in_tree, 1, 0, false), (false, led_to none_in_tree 1 0).
  split; [apply pair_replace_pre; auto|].
  split.
  { split; [vm_compute; reflexivity|]. split; [|split; [intros _; reflexivity|]].
    - eexists _, _. split; [reflexivity|]. split; reflexivity.
    - intros [|[|y]] c d Hy Hc Hd; [|contradiction Hy; reflexivity|discriminate Hc].
      injection Hc as <-. injection Hd as <-. eexists. split; [left; reflexivity|].
      right. repeat split. }
  split; [apply pair_replace_pre; auto|].
  split.
  { split; [vm_compute; reflexivity|]. split; [|split; [discriminate|]].
    - eexists _, _. split; [reflexivity|]. split; reflexivity.
    - intros [|[|y]] c d Hy Hc Hd; [|contradiction Hy; reflexivity|discriminate Hc].
      injection Hc as <-. injection Hd as <-. eexists. split; [left; reflexivity|].
      left. reflexivity. }
  intros [H _]. vm_compute in H. discriminate.
Qed.

Definition contract_aa_label_replace : Contract :=
  relates 5 "aa_label_replace" ReplaceIn (bool * LabelState) replace_pre replace_post
    replace_binds.

(* P25: the label that was outdated leads to the one that takes its place. *)
Theorem aa_label_replace_implies_p25 :
  Implies contract_aa_label_replace
    (fun (x : ReplaceIn) (r : bool * LabelState) =>
       forall f, current_version (S f) (ts_heap (snd r)) (snd (fst (fst x))) =
                 current_version f (ts_heap (snd r)) (snd (fst x))).
Proof.
  split.
  - intros [[[s v] w] g] [b t] _ [_ [[c [d [_ [Hd E]]]] _]] f. cbn [fst snd] in *.
    assert (K : lc_current d = Some w) by (rewrite E; reflexivity).
    simpl. rewrite Hd, K. reflexivity.
  - exists (two_labels, 1, 0, false), (true, two_labels).
    split; [apply pair_replace_pre; auto|]. intros H. specialize (H 0).
    vm_compute in H. discriminate.
Qed.

(* The labels as the loader has its profiles: a label was replaced when it leads to one of
   the same namespace and the same members, a newer version of the same profiles, and was
   removed when it is stale without one, or leads to another. *)
Definition label_stage (s : LabelState) (v : nat) (c : LCell) : Stage :=
  match lc_current c with
  | Some w => if one_name s v w then StReplaced w else StRemoved
  | None => if lb_invalid (lc_label c) then StRemoved else StLive
  end.

Definition label_cells (s : LabelState) (v : nat) : option PCell :=
  option_map (fun c => {| pc_id := hd (unconfined_of (lc_ns c)) (label_ids (lc_label c));
                          pc_origin := Builtin;
                          pc_stage := label_stage s v c |}) (ts_heap s v).

(* P25 as the system has it, for the label that a user of the removed one is led to: it
   is the end of the replacements of that label. A removed label leads to the unconfined
   one of its namespace, which did not replace it. *)
Theorem aa_label_remove_differs_p25 :
  Differs contract_aa_label_remove
    (fun (x : RemoveIn) (r : bool * LabelState) =>
       let t := snd r in
       let e := current_version (ts_next t) (ts_heap t) (snd (fst x)) in
       Replacement (label_cells t) (snd (fst x)) e /\
       forall c b, label_cells t e = Some c -> pc_stage c <> StReplaced b).
Proof.
  exists (with_unconfined, 0, 1),
    (true, edit_cell with_unconfined 0 (outdated (Some 1) false)).
  split; [apply remove_from_ready; auto|].
  split; [split; [reflexivity|apply but_counts_refl]|].
  intros [H _]. cbn [fst snd] in H.
  assert (E : current_version 2
    (ts_heap (edit_cell with_unconfined 0 (outdated (Some 1) false))) 0 = 1)
    by (vm_compute; reflexivity).
  change (ts_next (edit_cell with_unconfined 0 (outdated (Some 1) false))) with 2 in H.
  rewrite E in H. inversion H as [|a b y c Hc Hs Hy]; subst.
  vm_compute in Hc. injection Hc as <-. discriminate.
Qed.

(* P34, as the law of the system has it: a label that is still there has the namespace,
   the members and the unconfined flag that it had, and no stale flag is cleared. *)
Definition stable_labels (s t : LabelState) : Prop :=
  forall y c d, ts_heap s y = Some c -> ts_heap t y = Some d -> same_cell c d.

Definition strip_members (c : LCell) : LCell :=
  {| lc_ns := lc_ns c;
     lc_label := {| lb_members := [];
                    lb_unconfined := lb_unconfined (lc_label c);
                    lb_invalid := lb_invalid (lc_label c) |};
     lc_in_tree := lc_in_tree c;
     lc_refs := lc_refs c;
     lc_current := lc_current c |}.

Theorem aa_label_replace_implies_p34 :
  Implies contract_aa_label_replace
    (fun (x : ReplaceIn) (r : bool * LabelState) =>
       stable_labels (fst (fst (fst x))) (snd r)).
Proof.
  split.
  - intros [[[s v] w] g] [b t] [Hs _] [_ [[c0 [d0 [Hc0 [Hd0 E0]]]] [_ H]]] y c d Hc Hd.
    cbn [fst snd] in *. destruct (Nat.eq_dec y v) as [->|Hy].
    + rewrite Hc0 in Hc. rewrite Hd0 in Hd. injection Hc as <-. injection Hd as <-.
      rewrite E0. repeat split; auto.
    + specialize (H y c d Hy Hc Hd). destruct (Nat.eqb y w).
      * pose proof (proj2 (store_ok_holds s Hs y c Hc)) as W.
        destruct H as [e [[->| ->] [H|H]]];
          first [rewrite H; repeat split; auto; fail
                |exact (accumulated_same (ts_profiles s) (recount (lc_refs d) c) d W H)
                |exact (accumulated_same (ts_profiles s)
                          (recount (lc_refs d) (own_version c)) d W H)].
      * destruct H as [H|[_ [_ H]]]; rewrite H; repeat split; auto.
  - exists (two_labels, 1, 0, false), (true, edit_cell two_labels 1 strip_members).
    split; [apply pair_replace_pre; auto|]. intros H.
    destruct (H 1 _ _ eq_refl eq_refl) as [_ [M _]]. discriminate.
Qed.

(* An insertion in the tree of a set: the labels by members, each with its stale
   flag and its count. An equal label that is there is given when no replacement
   is asked for, it is not stale and has a reference left; else the new label
   takes its place. The result: what was done, the label given with one more
   reference, and the tree after. *)
(* The new label: its members, its own stale flag, whether one of its profiles is
   stale, and its count. *)
Record NewLabel : Type := {
  nl_members : list ProfileId;
  nl_stale : bool;
  nl_member_stale : bool;
  nl_ref : Ref }.

(* The label that is put in the tree gets the flags of its profiles, but for a label of
   one profile: as a new node, and also when it takes the place of an equal one, as the
   entry of __label_replace says of a replacement in the tree. *)
Definition added_stale (x : NewLabel) : bool :=
  nl_stale x || (nl_member_stale x && negb (Nat.eqb (length (nl_members x)) 1)).

Definition LabelNode : Type := (list ProfileId * (bool * Ref))%type.

Inductive InsertOut : Type :=
  | IoExisting
  | IoReplaced
  | IoAdded.

Definition InsertIn : Type := (list LabelNode * NewLabel * bool)%type.

Definition InsertRes : Type := (InsertOut * Ref * list LabelNode)%type.

Fixpoint insert_node (new : NewLabel) (replace : bool) (l : list LabelNode)
    : InsertRes :=
  let mine := (fst (nl_ref new), S (snd (nl_ref new))) in
  match l with
  | [] => (IoAdded, mine, [(nl_members new, (added_stale new, mine))])
  | (k, (stale, (a, n))) :: t =>
      if same_members k (nl_members new)
      then if negb replace && negb stale && negb (Nat.eqb n 0)
           then (IoExisting, (a, S n), (k, (stale, (a, S n))) :: t)
           else (IoReplaced, mine, (nl_members new, (added_stale new, mine)) :: t)
      else let '(o, r, t') := insert_node new replace t in
           (o, r, (k, (stale, (a, n))) :: t')
  end.

Definition label_inserted (x : InsertIn) : InsertRes :=
  insert_node (snd (fst x)) (snd x) (fst (fst x)).

Definition new_label (l : list ProfileId) : NewLabel :=
  {| nl_members := l; nl_stale := false; nl_member_stale := false; nl_ref := (1, 1) |}.

Definition was_added (r : InsertRes) : bool :=
  match fst (fst r) with
  | IoAdded => true
  | _ => false
  end.

Definition contract___label_insert : Contract :=
  functional 5 "__label_insert" InsertIn InsertRes label_inserted
    (varies_on _ ([], new_label [default_of []], false)
       ([([default_of []], (false, (2, 1)))], new_label [default_of []], false)
       was_added eq_refl eq_refl).

(* P27: the labels of a tree have different members after an insertion if they
   had before it. *)
Definition members_unique (x : InsertIn) (r : InsertRes) : Prop :=
  NoDup (map fst (fst (fst x))) -> NoDup (map fst (snd r)).

Lemma insert_node_members (new : NewLabel) (replace : bool) (l : list LabelNode) :
  map fst (snd (insert_node new replace l)) = map fst l \/
  (~ In (nl_members new) (map fst l) /\
   map fst (snd (insert_node new replace l)) = map fst l ++ [nl_members new]).
Proof.
  set (m := nl_members new). induction l as [|[k [stale [a n]]] t IH]; simpl.
  - right. split; [intros H; exact H|reflexivity].
  - fold m. destruct (same_members k m) eqn:E.
    + apply same_members_eq in E. subst k. left.
      destruct (negb replace && negb stale && negb (Nat.eqb n 0)); reflexivity.
    + destruct (insert_node new replace t) as [[o r] t'] eqn:F. simpl in *.
      destruct IH as [IH|[H1 H2]]; [left; rewrite IH; reflexivity|].
      right. split; [|rewrite H2; reflexivity].
      intros [->|H]; [|exact (H1 H)].
      assert (R : same_members m m = true); [|congruence].
      unfold same_members.
      rewrite (proj2 (cmpok_eq _ (list_cmp_ok _ _ pid_cmp_ok) m m) eq_refl).
      reflexivity.
Qed.

Theorem label_insert_implies_p27 : Implies contract___label_insert members_unique.
Proof.
  split.
  - intros [[l new] replace] r _ Hr H. simpl in Hr. subst r.
    unfold label_inserted. simpl in *.
    destruct (insert_node_members new replace l) as [->|[Hn ->]]; [exact H|].
    apply NoDup_app; [exact H|constructor; [intros K; exact K|constructor]|].
    intros x Hx [<-|[]]. exact (Hn Hx).
  - exists ([], new_label [], false),
      (IoAdded, (1, 2), [([], (false, (1, 1))); ([], (false, (1, 1)))]).
    split; [exact I|]. intros H. specialize (H (NoDup_nil _)). simpl in H.
    inversion H as [|x l Hx _]. apply Hx. left. reflexivity.
Qed.

Definition find_label (x : LabelSet * list ProfileId) : option Ref :=
  match find (fun e => same_members (fst e) (snd x)) (fst x) with
  | Some e => ref_get_live (Some (snd e))
  | None => None
  end.

Definition one_set : LabelSet := [([default_of []], (1, 1))].

Lemma find_label_varies : exists x y, find_label x <> find_label y.
Proof.
  apply (varies_on find_label (one_set, [default_of []]) (one_set, []) is_some);
    reflexivity.
Qed.

Definition contract___vec_find : Contract :=
  functional 5 "__vec_find" (LabelSet * list ProfileId) (option Ref) find_label
    find_label_varies.
Definition contract_vec_find : Contract :=
  functional 5 "vec_find" (LabelSet * list ProfileId) (option Ref) find_label
    find_label_varies.
Definition contract___label_find : Contract :=
  functional 5 "__label_find" (LabelSet * list ProfileId) (option Ref) find_label
    find_label_varies.

Definition find_merge (x : LabelSet * list ProfileId * list ProfileId) : option Ref :=
  find_label (fst (fst x), vector_of (snd (fst x) ++ snd x)).

Definition contract___label_find_merge : Contract :=
  functional 5 "__label_find_merge" (LabelSet * list ProfileId * list ProfileId)
    (option Ref) find_merge
    (varies_on _ (one_set, [default_of []], []) (one_set, [], []) is_some
       eq_refl eq_refl).
Definition contract_aa_label_find_merge : Contract :=
  functional 5 "aa_label_find_merge" (LabelSet * list ProfileId * list ProfileId)
    (option Ref) find_merge
    (varies_on _ (one_set, [default_of []], []) (one_set, [], []) is_some
       eq_refl eq_refl).

(* P26 for these lookups. *)
Definition found_live (x : LabelSet * list ProfileId) (r : option Ref) : Prop :=
  forall a n, r = Some (a, n) -> exists k, In (snd x, (a, S k)) (fst x).

Theorem vec_find_implies_p26 : Implies contract___vec_find found_live.
Proof.
  split.
  - intros [l ids] r _ Hr a n E. simpl in Hr. subst r. unfold find_label in E.
    simpl in *.
    destruct (find _ l) as [[m [b [|k]]]|] eqn:F; try discriminate.
    simpl in E. injection E as <- _. apply find_some in F. destruct F as [F1 F2].
    simpl in F2. apply same_members_eq in F2. subst m. eauto.
  - exists ([], []), (Some (1, 1)). split; [exact I|]. intros H.
    destruct (H 1 1 eq_refl) as [k []].
Qed.

Theorem locked_find_implies_p26 : Implies contract_vec_find found_live.
Proof. exact vec_find_implies_p26. Qed.

(* The same lookup for the members of a label. *)
Theorem label_find_implies_p26 : Implies contract___label_find found_live.
Proof. exact vec_find_implies_p26. Qed.

Theorem find_merge_implies_p26 :
  Implies contract___label_find_merge
    (fun (x : LabelSet * list ProfileId * list ProfileId) (r : option Ref) =>
       found_live (fst (fst x), vector_of (snd (fst x) ++ snd x)) r).
Proof.
  split.
  - intros x r _ Hr. exact (proj1 vec_find_implies_p26 _ r I Hr).
  - exists ([], [], []), (Some (1, 1)). split; [exact I|]. intros H.
    destruct (H 1 1 eq_refl) as [k []].
Qed.

(* The two labels are given by the members that their newest versions have; the
   lookup is the one above. *)
Theorem locked_merge_implies_p26 :
  Implies contract_aa_label_find_merge
    (fun (x : LabelSet * list ProfileId * list ProfileId) (r : option Ref) =>
       found_live (fst (fst x), vector_of (snd (fst x) ++ snd x)) r).
Proof. exact find_merge_implies_p26. Qed.

(* The labels in order, stale or with a stale member, each with its count: the
   first one of these that has a reference left. *)
Definition next_stale (l : list (bool * Ref)) : option Ref :=
  match find (fun e => fst e && negb (Nat.eqb (snd (snd e)) 0)) l with
  | Some e => Base.ref_get (Some (snd e))
  | None => None
  end.

Definition contract_labelset_next_stale : Contract :=
  functional 5 "labelset_next_stale" (list (bool * Ref)) (option Ref) next_stale
    (varies_on _ [(true, (1, 1))] [(true, (1, 0))] is_some eq_refl eq_refl).

Theorem next_stale_implies_p26 :
  Implies contract_labelset_next_stale
    (fun (l : list (bool * Ref)) (r : option Ref) =>
       forall a n, r = Some (a, n) -> exists b k, In (b, (a, S k)) l).
Proof.
  split.
  - intros l r _ Hr a n E. simpl in Hr. subst r. unfold next_stale in E.
    match type of E with
    | context [find ?f ?k] => destruct (find f k) as [[b [c m]]|] eqn:F
    end; [|discriminate].
    simpl in E. injection E as <- _. apply find_some in F. destruct F as [F1 F2].
    simpl in F2. apply andb_true_iff in F2. destruct F2 as [_ F2].
    destruct m as [|k]; [discriminate|]. eauto.
  - exists [], (Some (1, 1)). split; [exact I|]. intros H.
    destruct (H 1 1 eq_refl) as [b [k []]].
Qed.

(* The set of the first label when its namespace orders before the other. *)
Definition contract_labelset_of_merge : Contract :=
  functional 5 "labelset_of_merge" (NsPath * NsPath) NsPath
    (fun x => match space_order x with
              | Gt => snd x
              | _ => fst x
              end)
    (varies_on _ (["a"], []) (["a"], ["a"]) is_nil eq_refl eq_refl).

(* The merged vector of two labels, each profile at its newest version. *)
Definition contract_label_merge_insert : Contract :=
  functional 5 "label_merge_insert"
    (list ProfileId * list ProfileId * (ProfileId -> ProfileId)) (list ProfileId)
    (fun x => vector_of (map (snd x) (fst (fst x) ++ snd (fst x))))
    (varies_on _ ([], [], fun p => p) ([], [default_of []], fun p => p) is_nil
       eq_refl eq_refl).

(* P33: no profile is twice in the merge, two versions of one profile having one
   newest version. *)
Theorem merge_insert_implies_p33 :
  Implies contract_label_merge_insert
    (fun (x : list ProfileId * list ProfileId * (ProfileId -> ProfileId))
         (r : list ProfileId) => NoDup r).
Proof.
  split.
  - intros x r _ ->. apply name_sorted_nodup. apply vector_sorted.
  - exists ([], [], fun p => p), [default_of []; default_of []]. split; [exact I|].
    intros H. inversion H as [|y t Hy _]. apply Hy. left. reflexivity.
Qed.

(* P36: the vector of the merge is in the order of the strings. *)
Theorem merge_insert_differs_p36 :
  Differs contract_label_merge_insert
    (fun (x : list ProfileId * list ProfileId * (ProfileId -> ProfileId))
         (r : list ProfileId) => Canonical_order r).
Proof.
  exists ([child_ab], [dashed_ab], fun p => p), [dashed_ab; child_ab].
  split; [exact I|]. split; [vm_compute; reflexivity|]. intros H.
  inversion H as [|a l _ Ha]. inversion Ha as [|b m Hb _].
  vm_compute in Hb. discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* The newest version.                                                 *)

(* The label of a profile that was replaced is stale, and its proxy leads to
   the one that took its place: in the states of the loader, the end of its
   replacements. The label of a profile that was removed is stale too, and the
   removal made its proxy lead to the unconfined label of the namespace. *)
Definition is_stale (s : LoaderState) (a : nat) : bool :=
  match st_heap (ls_store s) a with
  | Some c => negb (is_live c)
  | None => false
  end.

Definition newest_of (s : LoaderState) (a : nat) : nat :=
  let e := newest (st_next (ls_store s)) (st_heap (ls_store s)) a in
  match st_heap (ls_store s) e with
  | Some c =>
      match pc_stage c with
      | StRemoved =>
          match st_live (ls_store s) (unconfined_of (pid_ns (pc_id c))) with
          | Some u => u
          | None => e
          end
      | _ => e
      end
  | None => e
  end.

(* The label is one that something holds. *)
Definition newest_pre (x : LoaderState * nat) : Prop :=
  Reachable PolicyLoaderSystem (fst x) /\ referenced (fst x) (snd x).

Definition newest_post (x : LoaderState * nat) (r : nat) : Prop :=
  r = newest_of (fst x) (snd x).

Lemma setup_newest_pre (a : nat) : a < 2 -> newest_pre (setup_state, a).
Proof.
  intros H. split; [exact setup_reachable|].
  destruct a as [|[|a]]; [| |lia].
  - apply (live_referenced _ (unconfined_of ns_root)). reflexivity.
  - apply (live_referenced _ (default_of ns_root)). reflexivity.
Qed.

Lemma newest_binds : RelatesBinds newest_pre newest_post.
Proof.
  exists (setup_state, 0), 0, (setup_state, 1), 1.
  split; [apply setup_newest_pre; lia|]. split; [reflexivity|].
  split; [apply setup_newest_pre; lia|]. split; [reflexivity|]. discriminate.
Qed.

(* P25 as the system has it: the version given is the end of the replacements,
   itself replaced by none; a profile that was removed is that end. *)
Definition p25_holds (x : LoaderState * nat) (r : nat) : Prop :=
  Replacement (st_heap (ls_store (fst x))) (snd x) r /\
  forall c b, st_heap (ls_store (fst x)) r = Some c -> pc_stage c <> StReplaced b.

(* A task was confined by the default profile of the root, which was then
   removed: the task still refers to it. *)
Definition confined_state : LoaderState :=
  set_task setup_state (upd (ls_task setup_state) 0 1) None.

Definition removed_state : LoaderState :=
  set_store confined_state (remove_profile setup_store (default_of ns_root) 1).

Lemma removed_pre : newest_pre (removed_state, 1).
Proof.
  split; [|exact (task_referenced removed_state 0)].
  apply (R_step PolicyLoaderSystem confined_state (LRemove 0 (default_of ns_root)));
    [|apply LS_remove; reflexivity].
  apply (R_step PolicyLoaderSystem setup_state (LConfine 0 1)); [exact setup_reachable|].
  eapply (LS_confine setup_state 0 1); reflexivity.
Qed.

(* The entries lead from it to the unconfined profile, which did not replace
   it. *)
Lemma removed_newest : newest_post (removed_state, 1) 0.
Proof. vm_compute. reflexivity. Qed.

Lemma removed_refuses : ~ p25_holds (removed_state, 1) 0.
Proof.
  intros [H _]. inversion H as [|a b x c Hc Hs Hx]; subst.
  vm_compute in Hc. injection Hc as <-. discriminate.
Qed.

Definition contract_aa_get_newest_profile : Contract :=
  relates 5 "aa_get_newest_profile" (LoaderState * nat) nat newest_pre newest_post
    newest_binds.

Theorem newest_profile_differs_p25 : Differs contract_aa_get_newest_profile p25_holds.
Proof.
  exists (removed_state, 1), 0.
  split; [exact removed_pre|]. split; [exact removed_newest|exact removed_refuses].
Qed.

(* A null label gives a null label. *)
Definition some_pre (x : LoaderState * option nat) : Prop :=
  forall a, snd x = Some a -> newest_pre (fst x, a).

Definition some_newest (x : LoaderState * option nat) (r : option nat) : Prop :=
  r = option_map (newest_of (fst x)) (snd x).

Lemma some_newest_binds : RelatesBinds some_pre some_newest.
Proof.
  exists (setup_state, Some 0), (Some 0), (setup_state, None), None.
  split; [intros a H; injection H as <-; apply setup_newest_pre; lia|].
  split; [reflexivity|]. split; [intros a H; discriminate|].
  split; [reflexivity|]. discriminate.
Qed.

Definition contract_aa_get_newest_label : Contract :=
  relates 5 "aa_get_newest_label" (LoaderState * option nat) (option nat) some_pre
    some_newest some_newest_binds.

Lemma removed_some_pre : some_pre (removed_state, Some 1).
Proof. intros a H. injection H as <-. exact removed_pre. Qed.

Theorem newest_label_differs_p25 :
  Differs contract_aa_get_newest_label
    (fun (x : LoaderState * option nat) (r : option nat) =>
       forall a b, snd x = Some a -> r = Some b -> p25_holds (fst x, a) b).
Proof.
  exists (removed_state, Some 1), (Some 0). split; [exact removed_some_pre|].
  split; [vm_compute; reflexivity|]. intros H.
  exact (removed_refuses (H 1 0 eq_refl eq_refl)).
Qed.

(* A label, or none; the second part of the result: a reference was taken. *)
Definition some_condref (x : LoaderState * option nat) (r : option nat * bool) : Prop :=
  r = (option_map (newest_of (fst x)) (snd x),
       match snd x with
       | Some a => is_stale (fst x) a
       | None => false
       end).

Lemma some_condref_binds : RelatesBinds some_pre some_condref.
Proof.
  exists (setup_state, Some 0), (Some 0, false), (setup_state, None), (None, false).
  split; [intros a H; injection H as <-; apply setup_newest_pre; lia|].
  split; [reflexivity|]. split; [intros a H; discriminate|].
  split; [reflexivity|]. discriminate.
Qed.

Definition contract_aa_get_newest_label_condref : Contract :=
  relates 5 "aa_get_newest_label_condref" (LoaderState * option nat)
    (option nat * bool) some_pre some_condref some_condref_binds.

Theorem newest_condref_differs_p25 :
  Differs contract_aa_get_newest_label_condref
    (fun (x : LoaderState * option nat) (r : option nat * bool) =>
       forall a b, snd x = Some a -> fst r = Some b -> p25_holds (fst x, a) b).
Proof.
  exists (removed_state, Some 1), (Some 0, true). split; [exact removed_some_pre|].
  split; [vm_compute; reflexivity|]. intros H.
  exact (removed_refuses (H 1 0 eq_refl eq_refl)).
Qed.

(* The same for the label of a credential, which has one. *)
Definition condref_post (x : LoaderState * nat) (r : nat * bool) : Prop :=
  r = (newest_of (fst x) (snd x), is_stale (fst x) (snd x)).

Lemma condref_binds : RelatesBinds newest_pre condref_post.
Proof.
  exists (setup_state, 0), (0, false), (setup_state, 1), (1, false).
  split; [apply setup_newest_pre; lia|]. split; [reflexivity|].
  split; [apply setup_newest_pre; lia|]. split; [reflexivity|]. discriminate.
Qed.

Lemma removed_condref : condref_post (removed_state, 1) (0, true).
Proof. vm_compute. reflexivity. Qed.

(* ------------------------------------------------------------------ *)
(* Creation and release.                                               *)

(* The proxy and its count, and the label it leads to; None: no memory. *)
Definition contract_aa_alloc_proxy : Contract :=
  relates 5 "aa_alloc_proxy" (option Ref) (option (option Ref * nat)) any_input
    (may_fail [None] (fun l => Some (Base.ref_get l, 1)))
    (may_fail_binds _ _ None live_ref
       (fun r => match r with
                 | Some (None, _) => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).
Definition contract_aa_get_proxy : Contract :=
  functional 5 "aa_get_proxy" (option Ref) (option Ref) Base.ref_get ref_get_varies.
Definition contract_aa_put_proxy : Contract :=
  functional 5 "aa_put_proxy" (option Ref) (option nat * bool) Base.ref_put
    ref_put_varies.
Definition contract_aa_proxy_kref : Contract := opaque 5 "aa_proxy_kref".
Definition contract_free_proxy : Contract :=
  functional 5 "free_proxy" (option nat) (list nat) frees frees_varies.

(* The size, the count, and whether a proxy was given; None: a failure. *)
Definition contract_aa_label_alloc : Contract :=
  relates 5 "aa_label_alloc" (nat * bool) (option (nat * nat * bool)) any_input
    (may_fail [None] (fun x => Some (fst x, 1, snd x)))
    (may_fail_binds _ _ (1, true) (2, true)
       (fun r => match r with
                 | Some (n, _, _) => Nat.eqb n 1
                 | None => false
                 end) eq_refl eq_refl eq_refl).
Definition contract_aa_label_init : Contract :=
  relates 5 "aa_label_init" nat (option (nat * nat)) any_input
    (may_fail [None] (fun n => Some (n, 1)))
    (may_fail_binds _ _ 1 2
       (fun r => match r with
                 | Some (n, _) => Nat.eqb n 1
                 | None => false
                 end) eq_refl eq_refl eq_refl).
Definition contract_aa_label_free : Contract :=
  functional 5 "aa_label_free" (option nat) (list nat) frees frees_varies.

(* The object that is released with a label: its namespace, its profile, or the
   label alone. *)
Inductive LabelKind : Type :=
  | LkNamespace
  | LkProfile
  | LkLabel.

Definition free_kind (x : bool * bool) : LabelKind :=
  if fst x then LkNamespace else if snd x then LkProfile else LkLabel.

Definition contract_label_free_switch : Contract :=
  functional 5 "label_free_switch" (bool * bool) LabelKind free_kind
    (varies_on _ (true, true) (false, true)
       (fun k => match k with
                 | LkNamespace => true
                 | _ => false
                 end) eq_refl eq_refl).

(* The end of a label whose last reference was dropped: what is done, in order. A
   label without a namespace is freed at once; one that has a namespace after a
   grace period, and is first taken out of the tree when it is still there.
   ke_kind: the flags that tell what is freed. *)
Inductive EndStep : Type :=
  | EsGrace
  | EsUnlink
  | EsFree (k : LabelKind).

Record LabelEnd : Type := {
  ke_ns : bool;
  ke_in_tree : bool;
  ke_kind : bool * bool }.

Definition label_end (x : LabelEnd) : list EndStep :=
  (if ke_ns x then EsGrace :: (if ke_in_tree x then [EsUnlink] else []) else []) ++
  [EsFree (free_kind (ke_kind x))].

Definition ending (ns : bool) : LabelEnd :=
  {| ke_ns := ns; ke_in_tree := true; ke_kind := (false, false) |}.

Definition contract_aa_label_kref : Contract :=
  functional 5 "aa_label_kref" LabelEnd (list EndStep) label_end
    (varies_on _ (ending false) (ending true) (fun l => Nat.eqb (length l) 1)
       eq_refl eq_refl).

(* P26, relative to A5: a lockless reader can point only to a label of a set, which
   has a namespace; the memory of such a label is not freed before the readers that
   were there have left their read sections. *)
Theorem label_kref_implies_p26 :
  Implies contract_aa_label_kref
    (fun (x : LabelEnd) (r : list EndStep) =>
       ke_ns x = true -> forall before k rest, r = before ++ EsFree k :: rest ->
         In EsGrace before).
Proof.
  split.
  - intros x r _ Hr Hn before k rest E. simpl in Hr. subst r. unfold label_end in E.
    rewrite Hn in E. destruct before as [|b before]; simpl in E; [discriminate|].
    injection E as <- _. left. reflexivity.
  - exists (ending true), [EsFree LkLabel]. split; [exact I|]. intros H.
    destruct (H eq_refl [] LkLabel [] eq_refl).
Qed.

(* In the tree: it is first removed from it. *)
Definition contract_label_free_rcu : Contract := opaque 5 "label_free_rcu".

(* The label that came back, and the new one: the new one is freed, or its
   extra reference dropped. *)
Definition contract_label_free_or_put_new : Contract :=
  functional 5 "label_free_or_put_new" (nat * Ref) (option nat)
    (fun x => if Nat.eqb (fst x) (fst (snd x)) then Some (pred (snd (snd x))) else None)
    (varies_on _ (1, (1, 2)) (2, (1, 2)) is_some eq_refl eq_refl).

Definition contract_aa_labelset_init : Contract := opaque 5 "aa_labelset_init".

(* A label of a set, as its namespace and its members. *)
Definition SetLabel : Type := (NsPath * list ProfileId)%type.

(* The labels of the set, the first of the tree first. The labels that are left in the
   tree, none; and each label that was removed, with the profile whose own label its proxy
   leads to then: the unconfined one of the parent namespace, None for a label of the root,
   whose proxy stays as it was. Each of them is stale, as __label_remove has it. *)
Definition set_destroyed (l : list SetLabel)
    : list SetLabel * list (SetLabel * option ProfileId) :=
  ([], map (fun e => (e, if is_nil (fst e) then None
                         else Some (unconfined_of (ns_parent (fst e))))) l).

Definition contract_aa_labelset_destroy : Contract :=
  functional 5 "aa_labelset_destroy" (list SetLabel)
    (list SetLabel * list (SetLabel * option ProfileId)) set_destroyed
    (varies_on _ [] [(ns_root, [default_of ns_root])] (fun r => is_nil (snd r))
       eq_refl eq_refl).

(* The locks taken, in order: one, or the one of the lower level first. For two
   of one level the order is that of the addresses, given with them. *)
Definition lock_order (x : (nat * nat) * (nat * nat)) : list nat :=
  let '((la, a), (lb, b)) := x in
  if Nat.eqb a b then [a]
  else if Nat.ltb la lb || (Nat.eqb la lb && Nat.ltb a b) then [a; b] else [b; a].

Definition contract_ns_ls_double_lock : Contract :=
  functional 5 "ns_ls_double_lock" ((nat * nat) * (nat * nat)) (list nat) lock_order
    (varies_on _ ((0, 1), (0, 1)) ((0, 1), (0, 2)) (fun l => Nat.eqb (length l) 1)
       eq_refl eq_refl).
Definition contract_ns_ls_double_unlock : Contract :=
  functional 5 "ns_ls_double_unlock" ((nat * nat) * (nat * nat)) (list nat)
    (fun x => rev (lock_order x))
    (varies_on _ ((0, 1), (0, 1)) ((0, 1), (0, 2)) (fun l => Nat.eqb (length l) 1)
       eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Text.                                                               *)

(* The name of a profile, without its mode. pt_view: the viewer, that of the
   profile when none is given; pt_sub: namespaces below are shown; pt_last: the
   namespace printed last, when a pointer to it is given. The name of the
   namespace is left out, which is written ShownOwn, when it is that of the
   viewer or the one printed last. *)
Record PrintIn : Type := {
  pt_view : option NsPath;
  pt_profile : ProfileId;
  pt_sub : bool;
  pt_last : option (option NsPath) }.

Definition viewer (x : PrintIn) : NsPath :=
  match pt_view x with
  | Some v => v
  | None => pid_ns (pt_profile x)
  end.

Definition printed_last (x : PrintIn) : bool :=
  match pt_last x with
  | Some (Some n) => ns_eqb n (pid_ns (pt_profile x))
  | _ => false
  end.

(* What is printed, and the pointer afterwards. *)
Definition print_profile (x : PrintIn) : (ShownName * PName) * option (option NsPath) :=
  let own := pid_ns (pt_profile x) in
  if negb (ns_eqb (viewer x) own) && negb (printed_last x)
  then let n := name_shown (viewer x, own, pt_sub x) in
       ((n, match n with
            | ShownHidden => []
            | _ => pid_name (pt_profile x)
            end),
        option_map (fun _ => Some own) (pt_last x))
  else ((ShownOwn, pid_name (pt_profile x)), pt_last x).

Definition print_in (view own : NsPath) : PrintIn :=
  {| pt_view := Some view; pt_profile := default_of own; pt_sub := true;
     pt_last := None |}.

Definition contract_aa_profile_snxprint : Contract :=
  functional 5 "aa_profile_snxprint" PrintIn
    ((ShownName * PName) * option (option NsPath)) print_profile
    (varies_on _ (print_in [] ["a"]) (print_in ["a"] [])
       (fun r => is_shown (fst (fst r))) eq_refl eq_refl).

(* P32 for the name of a profile. *)
Theorem profile_print_implies_p32 :
  Implies contract_aa_profile_snxprint
    (fun (x : PrintIn) (r : (ShownName * PName) * option (option NsPath)) =>
       name_is_child (viewer x, pid_ns (pt_profile x), pt_sub x) (fst (fst r))).
Proof.
  split.
  - intros x r _ Hr. simpl in Hr. subst r. unfold print_profile.
    destruct (negb (ns_eqb (viewer x) (pid_ns (pt_profile x))) &&
              negb (printed_last x)); [|intros rel H; discriminate].
    exact (proj1 ns_name_implies_p32 (viewer x, pid_ns (pt_profile x), pt_sub x) _ I
      eq_refl).
  - exists (print_in ["a"] []), ((ShownAs [], []), None). split; [exact I|].
    intros H. discriminate (H [] eq_refl).
Qed.

(* A label as text, without its mode. ll_view: the viewer, the namespace of the
   label when none is given; ll_root: the debug option and the flag that make
   the view that of the root, whoever the viewer is. The result: a fixed text
   when no member is visible; else whether an underscore is put first, and each
   visible member with what is shown of its namespace, which can be left out. *)
Record LabelPrint : Type := {
  ll_view : option NsPath;
  ll_own : NsPath;
  ll_root : bool;
  ll_sub : bool;
  ll_hide : bool;
  ll_members : list ProfileId }.

Definition LabelText : Type := (string + (bool * list (ProfileId * ShownName)))%type.

Definition asked_view (x : LabelPrint) : NsPath :=
  match ll_view x with
  | Some v => v
  | None => ll_own x
  end.

Definition used_view (x : LabelPrint) : NsPath :=
  if ll_root x then ns_root else asked_view x.

Definition seen_members (x : LabelPrint) : list ProfileId :=
  filter (fun p => visible (used_view x, pid_ns p, ll_sub x)) (ll_members x).

Definition label_print_post (x : LabelPrint) (r : LabelText) : Prop :=
  match r with
  | inl t => seen_members x = [] /\ t = if ll_hide x then "unconfined" else "---"
  | inr (mark, items) =>
      seen_members x <> [] /\ mark = ll_root x /\ map fst items = seen_members x /\
      forall p n, In (p, n) items ->
        n = ShownOwn \/ n = name_shown (used_view x, pid_ns p, ll_sub x)
  end.

Definition print_label (view : NsPath) (root : bool) (l : list ProfileId) : LabelPrint :=
  {| ll_view := Some view; ll_own := view; ll_root := root; ll_sub := true;
     ll_hide := true; ll_members := l |}.

Lemma label_print_binds : RelatesBinds any_input label_print_post.
Proof.
  exists (print_label [] false []), (inl "unconfined"),
    (print_label [] false [default_of []]), (inr (false, [(default_of [], ShownOwn)])).
  split; [exact I|]. split; [split; reflexivity|]. split; [exact I|]. split.
  - split; [discriminate|]. split; [reflexivity|]. split; [reflexivity|].
    intros p n [H|[]]. injection H as <- <-. left. reflexivity.
  - intros [H _]. discriminate.
Qed.

Definition contract_aa_label_snxprint : Contract :=
  relates 5 "aa_label_snxprint" LabelPrint LabelText any_input label_print_post
    label_print_binds.

(* A viewer inside a shown a label of b, with the view of the root. *)
Lemma root_view_shows :
  label_print_post (print_label ["a"] true [default_of ["b"]])
    (inr (true, [(default_of ["b"], ShownAs ["b"])])).
Proof.
  split; [discriminate|]. split; [reflexivity|]. split; [reflexivity|].
  intros p n [H|[]]. injection H as <- <-. right. reflexivity.
Qed.

(* P28: the profiles printed are of the namespace of the viewer or below it. *)
Theorem label_print_differs_p28 :
  Differs contract_aa_label_snxprint
    (fun (x : LabelPrint) (r : LabelText) =>
       forall mark items p n, r = inr (mark, items) -> In (p, n) items ->
         ns_below (asked_view x) (pid_ns p) = true).
Proof.
  eexists _, _. split; [exact I|]. split; [exact root_view_shows|]. intros H.
  discriminate (H _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.

(* P32: the names shown are of namespaces below the viewer. *)
Theorem label_print_differs_p32 :
  Differs contract_aa_label_snxprint
    (fun (x : LabelPrint) (r : LabelText) =>
       forall mark items p rel, r = inr (mark, items) -> In (p, ShownAs rel) items ->
         ns_child (asked_view x) (pid_ns p) = true).
Proof.
  eexists _, _. split; [exact I|]. split; [exact root_view_shows|]. intros H.
  discriminate (H _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.

(* The same print in a buffer made for it: the text, or an error, of the print or of the
   allocation. *)
Definition alloc_print_post (x : LabelPrint) (r : Z + LabelText) : Prop :=
  match r with
  | inl e => (e < 0)%Z
  | inr t => label_print_post x t
  end.

Lemma alloc_print_binds : RelatesBinds any_input alloc_print_post.
Proof.
  destruct label_print_binds as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists a, (inr b), a', (inr b'). unfold any_input. auto.
Qed.

Definition contract_aa_label_asxprint : Contract :=
  relates 5 "aa_label_asxprint" LabelPrint (Z + LabelText) any_input alloc_print_post
    alloc_print_binds.

Theorem alloc_print_differs_p28 :
  Differs contract_aa_label_asxprint
    (fun (x : LabelPrint) (r : Z + LabelText) =>
       forall mark items p n, r = inr (inr (mark, items)) -> In (p, n) items ->
         ns_below (asked_view x) (pid_ns p) = true).
Proof.
  eexists _, (inr _). split; [exact I|]. split; [exact root_view_shows|]. intros H.
  discriminate (H _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.

Theorem alloc_print_differs_p32 :
  Differs contract_aa_label_asxprint
    (fun (x : LabelPrint) (r : Z + LabelText) =>
       forall mark items p rel, r = inr (inr (mark, items)) ->
         In (p, ShownAs rel) items -> ns_child (asked_view x) (pid_ns p) = true).
Proof.
  eexists _, (inr _). split; [exact I|]. split; [exact root_view_shows|]. intros H.
  discriminate (H _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.

(* The same, the buffer being that of a counted string. *)
Definition contract_aa_label_acntsxprint : Contract :=
  relates 5 "aa_label_acntsxprint" LabelPrint (Z + LabelText) any_input alloc_print_post
    alloc_print_binds.

Theorem counted_print_differs_p28 :
  Differs contract_aa_label_acntsxprint
    (fun (x : LabelPrint) (r : Z + LabelText) =>
       forall mark items p n, r = inr (inr (mark, items)) -> In (p, n) items ->
         ns_below (asked_view x) (pid_ns p) = true).
Proof. exact alloc_print_differs_p28. Qed.

Theorem counted_print_differs_p32 :
  Differs contract_aa_label_acntsxprint
    (fun (x : LabelPrint) (r : Z + LabelText) =>
       forall mark items p rel, r = inr (inr (mark, items)) ->
         In (p, ShownAs rel) items -> ns_child (asked_view x) (pid_ns p) = true).
Proof. exact alloc_print_differs_p32. Qed.

(* A line of the list of the profiles: the root of the walk, which is kept in the file,
   and the profile. Its label is printed as that root sees it, with the namespaces below
   shown; neither the view of the root namespace nor the text that hides an unconfined
   label is among the flags that the entry names. The mode is not told here. *)
Definition line_print (x : NsPath * ProfileId) : LabelPrint :=
  {| ll_view := Some (fst x);
     ll_own := pid_ns (snd x);
     ll_root := false;
     ll_sub := true;
     ll_hide := false;
     ll_members := [snd x] |}.

(* The result is 0 in any case; None: the print failed, and the line has no label. *)
Definition line_post (x : NsPath * ProfileId) (r : Z * option LabelText) : Prop :=
  fst r = 0%Z /\ forall t, snd r = Some t -> label_print_post (line_print x) t.

Definition line_of (n : NsPath) : LabelText := inr (false, [(default_of n, ShownAs n)]).

Lemma line_shown (a : string) :
  line_post (ns_root, default_of [a]) (0%Z, Some (line_of [a])).
Proof.
  split; [reflexivity|]. intros t E. injection E as <-.
  split; [discriminate|]. split; [reflexivity|]. split; [reflexivity|].
  intros p m [K|[]]. injection K as <- <-. right. reflexivity.
Qed.

Lemma line_binds : RelatesBinds any_input line_post.
Proof.
  exists (ns_root, default_of ["a"]), (0%Z, Some (line_of ["a"])),
    (ns_root, default_of ["b"]), (0%Z, Some (line_of ["b"])).
  split; [exact I|]. split; [apply line_shown|]. split; [exact I|].
  split; [apply line_shown|]. intros [_ H].
  destruct (H _ eq_refl) as [_ [_ [K _]]]. discriminate.
Qed.

Definition contract_seq_show_profile : Contract :=
  relates 4 "seq_show_profile" (NsPath * ProfileId) (Z * option LabelText) any_input
    line_post line_binds.

(* P32: the reader is the task whose namespace is the root of the walk; the names shown
   are of namespaces below it. *)
Theorem show_profile_implies_p32 :
  Implies contract_seq_show_profile
    (fun (x : NsPath * ProfileId) (r : Z * option LabelText) =>
       forall mark items p rel, snd r = Some (inr (mark, items)) ->
         In (p, ShownAs rel) items -> ns_child (fst x) (pid_ns p) = true).
Proof.
  split.
  - intros x r _ [_ H] mark items p rel E Hin.
    destruct (H _ E) as [_ [_ [_ K]]]. destruct (K _ _ Hin) as [F|F]; [discriminate|].
    exact (proj1 ns_name_implies_p32 (fst x, pid_ns p, true) _ I F rel eq_refl).
  - exists (["a"], default_of ["b"]), (0%Z, Some (line_of ["b"])).
    split; [exact I|]. intros H.
    discriminate (H _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.

(* The functions that write a label to an audit record, to the kernel log or to a seq
   file. pr_print: the view, the label and the flags. pr_kept: the name that is kept in
   the label can be used for this print, which use_label_hname answers. pr_mode: the
   mode is to be shown, which display_mode answers. *)
Record PrinterIn : Type := {
  pr_print : LabelPrint;
  pr_kept : bool;
  pr_mode : bool }.

(* The kept name is used only for the namespace of the label itself, when the print is
   asked for no other or names it, and with no flag but the one of the mode. *)
Definition printer_pre (x : PrinterIn) : Prop :=
  pr_kept x = true ->
  asked_view (pr_print x) = ll_own (pr_print x) /\ ll_root (pr_print x) = false /\
  ll_sub (pr_print x) = false /\ ll_hide (pr_print x) = false.

(* What is written, None when the text has to be made and that fails: nothing is written
   then. mode_made: the text is made also when only the mode is to be shown. The kept
   name is the print of the label for its own namespace without flags, by the entry of
   aa_update_label_name: it is the text that a print would make. That the mode may follow
   the text is not told here. *)
Definition printer_post (mode_made : bool) (x : PrinterIn) (r : option LabelText)
    : Prop :=
  match r with
  | Some t => label_print_post (pr_print x) t
  | None => pr_kept x = false \/ (mode_made = true /\ pr_mode x = true)
  end.

Definition made_print (p : LabelPrint) : PrinterIn :=
  {| pr_print := p; pr_kept := false; pr_mode := false |}.

Lemma made_pre (p : LabelPrint) : printer_pre (made_print p).
Proof. intros H. discriminate. Qed.

Lemma printer_binds (mode_made : bool) :
  RelatesBinds printer_pre (printer_post mode_made).
Proof.
  destruct label_print_binds as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists (made_print a), (Some b), (made_print a'), (Some b').
  split; [apply made_pre|]. split; [exact H1|]. split; [apply made_pre|].
  split; [exact H2|exact H3].
Qed.

Definition contract_aa_label_seq_xprint : Contract :=
  relates 5 "aa_label_seq_xprint" PrinterIn (option LabelText) printer_pre
    (printer_post false) (printer_binds false).
Definition contract_aa_label_xaudit : Contract :=
  relates 5 "aa_label_xaudit" PrinterIn (option LabelText) printer_pre
    (printer_post true) (printer_binds true).
Definition contract_aa_label_xprintk : Contract :=
  relates 5 "aa_label_xprintk" PrinterIn (option LabelText) printer_pre
    (printer_post false) (printer_binds false).

(* The namespace of the current task, and the label, as its namespace and its members. It
   is printed to the log for that namespace, with those below shown, a flag for which no
   kept name is used. None: the print failed. *)
Definition PrintkIn : Type := (NsPath * (NsPath * list ProfileId))%type.

Definition printk_print (x : PrintkIn) : LabelPrint :=
  {| ll_view := Some (fst x);
     ll_own := fst (snd x);
     ll_root := false;
     ll_sub := true;
     ll_hide := false;
     ll_members := snd (snd x) |}.

Definition printk_post (x : PrintkIn) (r : option LabelText) : Prop :=
  forall t, r = Some t -> label_print_post (printk_print x) t.

Definition printk_of (a : string) : PrintkIn := (ns_root, ([a], [default_of [a]])).

Lemma printk_shown (a : string) : printk_post (printk_of a) (Some (line_of [a])).
Proof.
  intros t E. injection E as <-.
  split; [discriminate|]. split; [reflexivity|]. split; [reflexivity|].
  intros p m [K|[]]. injection K as <- <-. right. reflexivity.
Qed.

Lemma printk_binds : RelatesBinds any_input printk_post.
Proof.
  exists (printk_of "a"), (Some (line_of ["a"])), (printk_of "b"), (Some (line_of ["b"])).
  split; [exact I|]. split; [apply printk_shown|]. split; [exact I|].
  split; [apply printk_shown|]. intros H.
  destruct (H _ eq_refl) as [_ [_ [K _]]]. discriminate.
Qed.

Definition contract_aa_label_printk : Contract :=
  relates 5 "aa_label_printk" PrintkIn (option LabelText) any_input printk_post
    printk_binds.

(* P32 for a seq file: the names shown are of namespaces below the viewer that the print
   is asked for. The option and the flag for the view of the root are those of the print
   that is called. *)
Theorem seq_xprint_differs_p32 :
  Differs contract_aa_label_seq_xprint
    (fun (x : PrinterIn) (r : option LabelText) =>
       forall mark items p rel, r = Some (inr (mark, items)) ->
         In (p, ShownAs rel) items ->
         ns_child (asked_view (pr_print x)) (pid_ns p) = true).
Proof.
  eexists (made_print _), (Some _). split; [apply made_pre|].
  split; [exact root_view_shows|]. intros H.
  discriminate (H _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.

(* P32 for a log: a name is shown only of a namespace below the viewer, whoever reads. *)
Definition log_hides (r : option LabelText) : Prop :=
  forall viewer mark items p rel, r = Some (inr (mark, items)) ->
    In (p, ShownAs rel) items -> ns_child viewer (pid_ns p) = true.

(* A reader inside the namespace a is shown the name of b. *)
Lemma log_shows : ~ log_hides (Some (line_of ["b"])).
Proof. intros H. discriminate (H ["a"] _ _ _ _ eq_refl (or_introl eq_refl)). Qed.

Lemma log_line (mode_made : bool) :
  printer_post mode_made (made_print (printk_print (printk_of "b")))
    (Some (line_of ["b"])).
Proof. exact (printk_shown "b" _ eq_refl). Qed.

Theorem xaudit_differs_p32 :
  Differs contract_aa_label_xaudit
    (fun (x : PrinterIn) (r : option LabelText) => log_hides r).
Proof.
  eexists _, _. split; [apply made_pre|]. split; [exact (log_line true)|exact log_shows].
Qed.

Theorem xprintk_differs_p32 :
  Differs contract_aa_label_xprintk
    (fun (x : PrinterIn) (r : option LabelText) => log_hides r).
Proof.
  eexists _, _. split; [apply made_pre|]. split; [exact (log_line false)|exact log_shows].
Qed.

Theorem printk_differs_p32 :
  Differs contract_aa_label_printk
    (fun (x : PrintkIn) (r : option LabelText) => log_hides r).
Proof.
  eexists _, _. split; [exact I|]. split; [exact (printk_shown "b")|exact log_shows].
Qed.

(* Each profile: visible, the unconfined one of its namespace. *)
Definition contract_display_mode : Contract :=
  functional 5 "display_mode" (bool * list (bool * bool)) bool
    (fun x => fst x && existsb (fun p => fst p && negb (snd p)) (snd x))
    (varies_on _ (true, [(true, false)]) (false, [(true, false)]) (fun b => b)
       eq_refl eq_refl).

(* The modes of the visible profiles. *)
Definition label_mode (l : list (bool * PMode)) : string :=
  let vis := map snd (filter fst l) in
  match filter (fun m => negb (mode_is m PmUnconfined)) vis with
  | [] => if is_nil vis then "-" else "unconfined"
  | m :: r => if forallb (mode_is m) r then mode_name m else "mixed"
  end.

Definition contract_label_modename : Contract :=
  functional 5 "label_modename" (list (bool * PMode)) string label_mode
    (varies_on _ [] [(true, PmKill)] (String.eqb "-") eq_refl eq_refl).

(* The cached name: there; no namespace is given or it is that of the label; no
   other flag than the mode. *)
Definition contract_use_label_hname : Contract :=
  functional 5 "use_label_hname" (bool * option NsPath * NsPath * bool) bool
    (fun x => let '(cached, n, own, other) := x in
              cached && match n with
                        | Some m => ns_eqb m own
                        | None => true
                        end && negb other)
    (varies_on _ (true, None, [], false) (false, None, [], false) (fun b => b)
       eq_refl eq_refl).

(* A label with the name that is kept in it, None until one is stored. *)
Record NamedLabel : Type := {
  nm_cell : LCell;
  nm_hname : option string }.

(* The namespace given, and the label. A name is stored only for a label that has none,
   is of that namespace and is in the tree; then the call answers true. Else, or when
   the string cannot be made, the label stays as it is. Which string is stored is that
   of the print of the label, which is not told here. *)
Definition name_post (x : NsPath * NamedLabel) (r : bool * NamedLabel) : Prop :=
  r = (false, snd x) \/
  (fst r = true /\ nm_hname (snd x) = None /\ lc_ns (nm_cell (snd x)) = fst x /\
   lc_in_tree (nm_cell (snd x)) = true /\ nm_cell (snd r) = nm_cell (snd x) /\
   nm_hname (snd r) <> None).

Definition named_with (n : option string) : NamedLabel :=
  {| nm_cell := {| lc_ns := ns_root;
                   lc_label := make_label all_enforce [default_of ns_root];
                   lc_in_tree := true;
                   lc_refs := 1;
                   lc_current := None |};
     nm_hname := n |}.

Lemma name_is_stored :
  name_post (ns_root, named_with None) (true, named_with (Some "default")).
Proof. right. repeat split. discriminate. Qed.

Lemma name_binds : RelatesBinds any_input name_post.
Proof.
  exists (ns_root, named_with None), (true, named_with (Some "default")),
    (ns_root, named_with (Some "a")), (false, named_with (Some "a")).
  split; [exact I|]. split; [exact name_is_stored|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|[_ [H _]]]; discriminate.
Qed.

Definition contract_aa_update_label_name : Contract :=
  relates 5 "aa_update_label_name" (NsPath * NamedLabel) (bool * NamedLabel) any_input
    name_post name_binds.

(* P34: of a label that exists nothing changes but its invalid flag. The namespace, the
   members and the unconfined flag stay; the name that is kept in the label is
   written. *)
Definition only_flag_changes (x : NsPath * NamedLabel) (r : bool * NamedLabel) : Prop :=
  same_cell (nm_cell (snd x)) (nm_cell (snd r)) /\
  nm_hname (snd r) = nm_hname (snd x).

Theorem update_name_differs_p34 : Differs contract_aa_update_label_name only_flag_changes.
Proof.
  exists (ns_root, named_with None), (true, named_with (Some "default")).
  split; [exact I|]. split; [exact name_is_stored|]. intros [_ H]. discriminate.
Qed.

Fixpoint count_separators (fuel : nat) (s : string) : nat :=
  match fuel with
  | O => 1
  | S f =>
      match String.index 0 "//&" s with
      | Some i => S (count_separators f
          (substring (i + 3) (String.length s - (i + 3)) s))
      | None => 1
      end
  end.

Definition contract_label_count_strn_entries : Contract :=
  functional 5 "label_count_strn_entries" (string * nat) nat
    (fun x => count_separators (snd x) (substring 0 (snd x) (fst x)))
    (varies_on _ ("a//&b", 5) ("a//&b", 1) (Nat.eqb 2) eq_refl eq_refl).

(* The components of the text, none for an empty one, each with the profile it names;
   the profiles of the base when the text begins with an ampersand or stacking is asked
   for; the label may be created. pa_absolute: the debug option by which an underscore
   stands for the absolute root; pa_mark: the text begins with an underscore;
   pa_root_base: the base is the one of the root. *)
Record ParseIn : Type := {
  pa_base : list ProfileId;
  pa_root_base : bool;
  pa_stack : bool;
  pa_absolute : bool;
  pa_mark : bool;
  pa_parts : list (option ProfileId);
  pa_create : bool }.

Fixpoint all_some {A : Type} (l : list (option A)) : option (list A) :=
  match l with
  | [] => Some []
  | Some a :: r => option_map (cons a) (all_some r)
  | None :: _ => None
  end.

(* The text is refused before any name is looked up. *)
Definition parse_refused (x : ParseIn) : bool :=
  is_nil (pa_parts x) || (pa_absolute x && pa_mark x && negb (pa_root_base x)).

(* The members of the label that the text names, None when a name is unknown. *)
Definition parsed (x : ParseIn) : option (list ProfileId) :=
  option_map (fun l => vector_of ((if pa_stack x then pa_base x else []) ++ l))
    (all_some (pa_parts x)).

(* The set-up of the vector is an allocation, which can fail for any text that is not
   refused. The label of one profile is there; one of several is made, or, when it may
   not be created, has to be found. *)
Definition parse_post (x : ParseIn) (r : Z + list ProfileId) : Prop :=
  if parse_refused x then r = inl e_inval
  else r = inl e_nomem \/
    match parsed x with
    | Some l => r = inr l \/ (pa_create x = false /\ 1 < length l /\ r = inl e_noent)
    | None => r = inl e_noent
    end.

Definition parse_of (l : list (option ProfileId)) : ParseIn :=
  {| pa_base := []; pa_root_base := true; pa_stack := false; pa_absolute := false;
     pa_mark := false; pa_parts := l; pa_create := true |}.

Lemma parse_binds : RelatesBinds any_input parse_post.
Proof.
  exists (parse_of [Some (default_of [])]), (inr [default_of []]),
    (parse_of [None]), (inl e_noent).
  split; [exact I|]. split; [right; left; reflexivity|]. split; [exact I|].
  split; [right; reflexivity|]. intros [H|H]; discriminate.
Qed.

Definition contract_aa_label_strn_parse : Contract :=
  relates 5 "aa_label_strn_parse" ParseIn (Z + list ProfileId) any_input parse_post
    parse_binds.
Definition contract_aa_label_parse : Contract :=
  relates 5 "aa_label_parse" ParseIn (Z + list ProfileId) any_input parse_post
    parse_binds.

(* P33: a profile that the text names twice, or that the base has too, is once in the
   label. *)
Theorem strn_parse_implies_p33 :
  Implies contract_aa_label_strn_parse
    (fun (_ : ParseIn) (r : Z + list ProfileId) => forall l, r = inr l -> NoDup l).
Proof.
  split.
  - intros x r _ Hr l E. simpl in Hr. subst r. unfold parse_post in Hr.
    destruct (parse_refused x); [discriminate|]. destruct Hr as [Hr|Hr]; [discriminate|].
    unfold parsed in Hr. destruct (all_some (pa_parts x)); [|discriminate].
    destruct Hr as [Hr|[_ [_ Hr]]]; [|discriminate]. injection Hr as ->.
    apply name_sorted_nodup. apply vector_sorted.
  - exists (parse_of []), (inr [default_of []; default_of []]). split; [exact I|].
    intros H. specialize (H _ eq_refl). inversion H as [|y t Hy _]. apply Hy.
    left. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* Security identifiers.                                               *)

Definition is_create (a : SecidAction) : Prop := exists l id t, a = ICreate l id t.
Definition is_report (a : SecidAction) : Prop := exists id, a = IReport id.

Definition with_secid (s : SecidState) (l id : nat) (t : string) : SecidState :=
  {| sd_labels := upd (sd_labels s) l
       (Some {| sl_secid := id;
                sl_text := t;
                sl_valid := true;
                sl_refs := 1;
                sl_other := 1 |});
     sd_table := upd (sd_table s) id (Some l);
     sd_placed := sd_placed s;
     sd_outputs := sd_outputs s |}.

(* The label is new, and is given with its text. *)
Definition alloc_pre (i : nat * string) (s : SecidState) : Prop :=
  sd_labels s (fst i) = None.

Definition secid_max : Z := 2147483647.

(* The index that is given maps to nothing, and no label has it. *)
Definition alloc_rel (i : nat * string) (s s' : SecidState) (r : Z) : Prop :=
  (r = 0%Z /\ exists id, 2 <= id /\ (Z.of_nat id <= secid_max)%Z /\
     sd_table s id = None /\
     (forall x q, sd_labels s x = Some q -> sl_secid q <> id) /\
     s' = with_secid s (fst i) id (snd i)) \/
  ((r < 0)%Z /\ s' = s).

Lemma alloc_sound (i : nat * string) (s s' : SecidState) (r : Z) :
  Reachable SecidSystem s -> alloc_pre i s -> alloc_rel i s s' r ->
  Steps SecidSystem is_create s s'.
Proof.
  intros _ Hp [[_ [id [_ [_ [Ht [Hu ->]]]]]]|[_ ->]]; [|apply S_refl].
  apply (S_tail SecidSystem is_create s s _ (ICreate (fst i) id (snd i)));
    [apply S_refl|repeat eexists|].
  exact (IS_create s (fst i) id (snd i) Hp Ht Hu).
Qed.

Lemma create_narrows : exists a, ~ is_create a.
Proof. exists (IGet 0). intros [l [id [t H]]]. discriminate. Qed.
Lemma report_narrows : exists a, ~ is_report a.
Proof. exists (IGet 0). intros [l H]. discriminate. Qed.

Definition no_secids : SecidState :=
  {| sd_labels := fun _ => None;
     sd_table := fun _ => None;
     sd_placed := [];
     sd_outputs := [] |}.

Lemma no_secids_reachable : Reachable SecidSystem no_secids.
Proof. apply R_init. repeat split. Qed.

Lemma alloc_sat : exists i s s' r, Reachable SecidSystem s /\ alloc_pre i s /\
  alloc_rel i s s' r.
Proof.
  exists (0, "a"), no_secids, no_secids, e_nomem.
  split; [exact no_secids_reachable|]. split; [reflexivity|].
  right. split; reflexivity.
Qed.

Lemma first_alloc : alloc_rel (0, "a") no_secids (with_secid no_secids 0 2 "a") 0%Z.
Proof.
  left. split; [reflexivity|]. exists 2. split; [lia|].
  split; [unfold secid_max; simpl; lia|]. split; [reflexivity|].
  split; [intros x q H; discriminate|reflexivity].
Qed.

Lemma alloc_binds : PerformsBinds SecidSystem is_create alloc_pre alloc_rel.
Proof.
  right. exists (0, "a"), no_secids, (with_secid no_secids 0 2 "a"), 0%Z,
    (0, "a"), no_secids, no_secids, e_nomem.
  split; [exact no_secids_reachable|]. split; [reflexivity|].
  split; [exact first_alloc|]. split; [exact no_secids_reachable|].
  split; [reflexivity|]. split; [right; split; reflexivity|].
  intros [[_ [id [_ [_ [_ [_ H]]]]]]|[H _]]; [|discriminate].
  apply (f_equal (fun s => sd_labels s 0)) in H. discriminate.
Qed.

Definition contract_aa_alloc_secid : Contract :=
  performs 11 "aa_alloc_secid" SecidSystem (nat * string) Z is_create alloc_pre
    alloc_rel alloc_sound create_narrows alloc_sat alloc_binds.

(* A label whose last reference was dropped, still in the table. *)
Definition one_secid : SecidState := with_secid no_secids 0 2 "a".

Lemma one_secid_reachable : Reachable SecidSystem one_secid.
Proof.
  apply (R_step SecidSystem no_secids (ICreate 0 2 "a")); [exact no_secids_reachable|].
  apply (IS_create no_secids 0 2 "a"); [reflexivity|reflexivity|].
  intros x r H. discriminate.
Qed.

Definition dropped_label : SecLabel :=
  {| sl_secid := 2; sl_text := "a"; sl_valid := true; sl_refs := 0; sl_other := 0 |}.

Definition dropped_secid : SecidState := put_label one_secid 0 dropped_label [].

Lemma dropped_reachable : Reachable SecidSystem dropped_secid.
Proof.
  apply (R_step SecidSystem one_secid (IPut 0)); [exact one_secid_reachable|].
  apply (IS_put one_secid 0
    {| sl_secid := 2; sl_text := "a"; sl_valid := true; sl_refs := 1; sl_other := 1 |} 0);
    reflexivity.
Qed.

(* The entry of the table at an index is erased, whatever label it leads to, and no other
   entry is looked at. *)
Definition erase_entry (t : nat -> option nat) (id : nat) : nat -> option nat :=
  upd t id None.

(* The table and an index. No label changes, and none is removed: the system frees an
   identifier only in the step that destroys its label, so that this is no step of it, and
   is a relation on its states. *)
Definition free_pre (x : SecidState * nat) : Prop := Reachable SecidSystem (fst x).

Definition entry_freed (x : SecidState * nat) : SecidState :=
  {| sd_labels := sd_labels (fst x);
     sd_table := erase_entry (sd_table (fst x)) (snd x);
     sd_placed := sd_placed (fst x);
     sd_outputs := sd_outputs (fst x) |}.

Definition free_post (x : SecidState * nat) (r : SecidState) : Prop := r = entry_freed x.

Lemma free_binds : RelatesBinds free_pre free_post.
Proof.
  exists (one_secid, 2), (entry_freed (one_secid, 2)), (one_secid, 3),
    (entry_freed (one_secid, 3)).
  split; [exact one_secid_reachable|]. split; [reflexivity|].
  split; [exact one_secid_reachable|]. split; [reflexivity|].
  intros H. apply (f_equal (fun s => sd_table s 2)) in H. discriminate.
Qed.

Definition contract_aa_free_secid : Contract :=
  relates 11 "aa_free_secid" (SecidState * nat) SecidState free_pre free_post free_binds.

(* P65, the invariant of the table on the state after: the index maps to nothing, and
   every other one to what it did, a valid label or nothing. *)
Theorem free_secid_implies_p65 :
  Implies contract_aa_free_secid
    (fun (_ : SecidState * nat) (r : SecidState) => mapping_valid r).
Proof.
  split.
  - intros [s i] r Hs Hr id. simpl in Hs, Hr. unfold free_post in Hr. subst r.
    simpl. unfold erase_entry, upd. destruct (Nat.eqb id i); [left; reflexivity|].
    exact (mapping_valid_holds s Hs id).
  - destruct mapping_valid_excludes as [s Hs]. exists (one_secid, 2), s.
    split; [exact one_secid_reachable|exact Hs].
Qed.

(* The destruction of a label: what it holds is let go, and its identifier is freed. The
   input: the table; the label, and whether it is the own label of a profile; the name
   that is kept in it; its vector, a slot that was never filled holding no profile; and
   its proxy, None when it has none, as the label that the proxy points to and the count
   of the proxy. *)
Record DestroyIn : Type := {
  de_state : SecidState;
  de_label : nat;
  de_own : bool;
  de_name : option string;
  de_slots : list (option Ref);
  de_proxy : option (option nat * nat) }.

Inductive VectorSlot : Type :=
  | SlotKept (r : option Ref)
  | SlotPoison (index : nat).

(* The name that is dropped; for each reference to a profile that is dropped, the count
   left and whether the profile is released; the vector; the proxy; the table. The
   pointer of the label to its proxy is a poison value in every case. *)
Record DestroyOut : Type := {
  do_name : option string;
  do_puts : list (option nat * bool);
  do_slots : list VectorSlot;
  do_proxy : option (option nat * nat);
  do_state : SecidState }.

Definition proxy_left (l : nat) (p : option nat * nat) : option nat * nat :=
  (match fst p with
   | Some x => if Nat.eqb x l then None else Some x
   | None => None
   end, pred (snd p)).

(* The entry at the index of the identifier is erased, as aa_free_secid has it.
   The label is no label of the table's state any more: its proxy, and its members but
   for the own label of a profile, are gone. That its memory is not freed here is not
   told by these states. A label that never got an identifier is in no state: nothing is
   erased for it. *)
Definition secid_freed (s : SecidState) (l : nat) : SecidState :=
  {| sd_labels := upd (sd_labels s) l None;
     sd_table := match sd_labels s l with
                 | Some q => erase_entry (sd_table s) (sl_secid q)
                 | None => sd_table s
                 end;
     sd_placed := sd_placed s;
     sd_outputs := sd_outputs s |}.

Definition label_destroyed (x : DestroyIn) : DestroyOut :=
  {| do_name := if de_own x then None else de_name x;
     do_puts := if de_own x then [] else map Base.ref_put (de_slots x);
     do_slots := if de_own x then map SlotKept (de_slots x)
                 else map SlotPoison (seq 0 (length (de_slots x)));
     do_proxy := option_map (proxy_left (de_label x)) (de_proxy x);
     do_state := secid_freed (de_state x) (de_label x) |}.

(* No other code uses the label: no object holds it through an identifier. Its count is
   not asked to be zero, as a new label that was not needed is destroyed too. *)
Definition destroy_pre (x : DestroyIn) : Prop :=
  Reachable SecidSystem (de_state x) /\
  forall p, In p (sd_placed (de_state x)) -> pl_label p <> de_label x.

Definition destroy_post (x : DestroyIn) (r : DestroyOut) : Prop := r = label_destroyed x.

Definition destroy_of (s : SecidState) (l : nat) (own : bool) : DestroyIn :=
  {| de_state := s; de_label := l; de_own := own; de_name := None;
     de_slots := [live_ref]; de_proxy := Some (Some l, 1) |}.

Lemma dropped_destroy_pre (own : bool) : destroy_pre (destroy_of dropped_secid 0 own).
Proof. split; [exact dropped_reachable|]. intros p []. Qed.

Lemma destroy_binds : RelatesBinds destroy_pre destroy_post.
Proof.
  exists (destroy_of dropped_secid 0 true), (label_destroyed (destroy_of dropped_secid 0 true)),
    (destroy_of dropped_secid 0 false),
    (label_destroyed (destroy_of dropped_secid 0 false)).
  split; [apply dropped_destroy_pre|]. split; [reflexivity|].
  split; [apply dropped_destroy_pre|]. split; [reflexivity|].
  intros H. apply (f_equal do_puts) in H. discriminate.
Qed.

(* The entry erases one index and the system every entry that leads to the label, so that
   this is no step of it: it is a relation on its states. *)
Definition contract_aa_label_destroy : Contract :=
  relates 5 "aa_label_destroy" DestroyIn DestroyOut destroy_pre destroy_post
    destroy_binds.

(* The identifier of the label maps to nothing afterwards. Where no other identifier led
   to the label, the table is as P65 asks: each one maps to a valid label or to nothing. *)
Theorem destroy_frees_identifier (x : DestroyIn) (r : DestroyOut) (q : SecLabel) :
  destroy_post x r -> sd_labels (de_state x) (de_label x) = Some q ->
  sd_table (do_state r) (sl_secid q) = None.
Proof. intros -> H. simpl. rewrite H. apply upd_same. Qed.

Theorem destroy_maps_valid (x : DestroyIn) (r : DestroyOut) :
  destroy_pre x -> destroy_post x r ->
  (forall id, sd_table (de_state x) id = Some (de_label x) ->
     exists q, sd_labels (de_state x) (de_label x) = Some q /\ sl_secid q = id) ->
  mapping_valid (do_state r).
Proof.
  intros [Hs _] -> Hown id. simpl.
  destruct (mapping_valid_holds _ Hs id) as [E|[m [w [E [Hm V]]]]].
  - left. destruct (sd_labels (de_state x) (de_label x)) as [q|]; [|exact E].
    unfold erase_entry, upd. destruct (Nat.eqb id (sl_secid q)); [reflexivity|exact E].
  - destruct (Nat.eq_dec m (de_label x)) as [->|Hne].
    + destruct (Hown id E) as [q [Hq <-]]. left. rewrite Hq. apply upd_same.
    + assert (K : upd (sd_labels (de_state x)) (de_label x) None m = Some w)
        by (rewrite upd_other by exact Hne; exact Hm).
      destruct (sd_labels (de_state x) (de_label x)) as [q|]; [|right; eauto].
      unfold erase_entry. destruct (Nat.eq_dec id (sl_secid q)) as [->|Hi].
      * left. apply upd_same.
      * right. exists m, w. rewrite upd_other by exact Hi. auto.
Qed.

(* Two labels; the first was outdated and its identifier leads to the second, whose last
   reference was then dropped. *)
Definition second_label (refs : nat) : SecLabel :=
  {| sl_secid := 3; sl_text := "b"; sl_valid := true; sl_refs := refs;
     sl_other := refs |}.

Definition two_secids : SecidState := with_secid one_secid 1 3 "b".

Definition stale_first : SecLabel :=
  {| sl_secid := 2; sl_text := "a"; sl_valid := false; sl_refs := 1; sl_other := 1 |}.

Definition led_secids : SecidState :=
  {| sd_labels := upd (sd_labels two_secids) 0 (Some stale_first);
     sd_table := redirect (sd_table two_secids) 0 (Some 1);
     sd_placed := [];
     sd_outputs := [] |}.

Definition led_dropped : SecidState := put_label led_secids 1 (second_label 0) [].

Lemma led_dropped_reachable : Reachable SecidSystem led_dropped.
Proof.
  apply (R_step SecidSystem led_secids (IPut 1)).
  - apply (R_step SecidSystem two_secids (IInvalidate 0 (Some 1))).
    + apply (R_step SecidSystem one_secid (ICreate 1 3 "b")); [exact one_secid_reachable|].
      apply (IS_create one_secid 1 3 "b"); [reflexivity|reflexivity|].
      intros [|x] r H; [injection H as <-; discriminate|discriminate].
    + apply (IS_invalidate two_secids 0
        {| sl_secid := 2; sl_text := "a"; sl_valid := true; sl_refs := 1; sl_other := 1 |}
        (Some 1)); [reflexivity|].
      intros x E. injection E as <-. split; [discriminate|].
      eexists. split; reflexivity.
  - apply (IS_put led_secids 1 (second_label 1) 0); reflexivity.
Qed.

(* P65, the invariant of the table on the state after. In the states of the system the
   identifier of an outdated label leads to the label that took its place; the entry frees
   the identifier of the label that is destroyed and no other, so that the former one is
   left leading to a label that is gone. *)
Theorem destroy_differs_p65 :
  Differs contract_aa_label_destroy
    (fun (_ : DestroyIn) (r : DestroyOut) => mapping_valid (do_state r)).
Proof.
  exists (destroy_of led_dropped 1 false), (label_destroyed (destroy_of led_dropped 1 false)).
  split; [split; [exact led_dropped_reachable|intros p []]|]. split; [reflexivity|].
  intros H. destruct (H 2) as [E|[l [q [E [Hq _]]]]]; [discriminate|].
  injection E as <-. discriminate.
Qed.

(* The entry of the table, given without a test, whatever the count of the label is. The
   states are those that the system reaches. *)
Definition secid_pre (x : SecidState * nat) : Prop := Reachable SecidSystem (fst x).

Definition secid_entry (x : SecidState * nat) (r : option nat) : Prop :=
  r = sd_table (fst x) (snd x).

Lemma secid_binds : RelatesBinds secid_pre secid_entry.
Proof.
  exists (one_secid, 2), (Some 0), (no_secids, 2), None.
  split; [exact one_secid_reachable|]. split; [reflexivity|].
  split; [exact no_secids_reachable|]. split; [reflexivity|]. discriminate.
Qed.

Definition contract_aa_secid_to_label : Contract :=
  relates 11 "aa_secid_to_label" (SecidState * nat) (option nat) secid_pre secid_entry
    secid_binds.

(* P65: a label that is given for an identifier exists and is valid. The entry makes no
   test for it: it holds because the system never leaves a stale label in the table.
   Whether the entries that mark a label stale take it out of the table, they do not
   say. *)
Definition maps_to_valid (x : SecidState * nat) (r : option nat) : Prop :=
  forall l, r = Some l -> exists q, sd_labels (fst x) l = Some q /\ sl_valid q = true.

Theorem secid_to_label_implies_p65 : Implies contract_aa_secid_to_label maps_to_valid.
Proof.
  split.
  - intros [s id] r Hs Hr l E. simpl in Hs, Hr. unfold secid_entry in Hr.
    simpl in Hr. subst r.
    destruct (mapping_valid_holds s Hs id) as [N|[m [q [M [Hq V]]]]]; [congruence|].
    exists q. rewrite M in E. injection E as <-. split; [exact Hq|exact V].
  - exists (one_secid, 2), (Some 1). split; [exact one_secid_reachable|].
    intros H. destruct (H 1 eq_refl) as [q [E _]]. discriminate.
Qed.

(* P26: here a label without any reference left is given too. *)
Definition gives_referenced (x : SecidState * nat) (r : option nat) : Prop :=
  forall l, r = Some l -> exists q, sd_labels (fst x) l = Some q /\ sl_refs q > 0.

Theorem secid_to_label_differs_p26 :
  Differs contract_aa_secid_to_label gives_referenced.
Proof.
  exists (dropped_secid, 2), (Some 0).
  split; [exact dropped_reachable|].
  split; [reflexivity|]. intros H. destruct (H 0 eq_refl) as [q [E Hq]].
  injection E as <-. simpl in Hq. lia.
Qed.

(* The text of a label as a security context, without its mode: the label is
   printed for the root namespace, with the namespaces below it, whoever asks. The
   input: the label, None for no label, as its namespace and its members; and the
   debug option that puts an underscore first. *)
Definition ContextIn : Type := (option (NsPath * list ProfileId) * bool)%type.

Definition root_print (own : NsPath) (l : list ProfileId) (mark : bool) : LabelPrint :=
  {| ll_view := Some ns_root;
     ll_own := own;
     ll_root := mark;
     ll_sub := true;
     ll_hide := true;
     ll_members := l |}.

Definition context_post (x : ContextIn) (r : Z + LabelText) : Prop :=
  match fst x with
  | None => r = inl e_inval
  | Some (own, l) => r = inl e_nomem \/
      exists t, r = inr t /\ label_print_post (root_print own l (snd x)) t
  end.

Lemma context_binds : RelatesBinds any_input context_post.
Proof.
  exists (None, false), (inl e_inval), (Some ([], []), false), (inl e_nomem).
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|[t [H _]]]; discriminate.
Qed.

Definition contract_apparmor_label_to_secctx : Contract :=
  relates 11 "apparmor_label_to_secctx" ContextIn (Z + LabelText) any_input context_post
    context_binds.
Definition contract_apparmor_lsmprop_to_secctx : Contract :=
  relates 11 "apparmor_lsmprop_to_secctx" ContextIn (Z + LabelText) any_input
    context_post context_binds.

(* P32: a name is shown only of a namespace below the viewer. The entry names no
   viewer, so the text is the same for one inside another namespace. *)
Definition context_hides (x : ContextIn) (r : Z + LabelText) : Prop :=
  forall viewer mark items p rel, r = inr (inr (mark, items)) ->
    In (p, ShownAs rel) items -> ns_child viewer (pid_ns p) = true.

Theorem label_to_secctx_differs_p32 :
  Differs contract_apparmor_label_to_secctx context_hides.
Proof.
  exists (Some (["b"], [default_of ["b"]]), false),
    (inr (inr (false, [(default_of ["b"], ShownAs ["b"])]))).
  split; [exact I|]. split.
  - right. eexists. split; [reflexivity|]. split; [discriminate|].
    split; [reflexivity|]. split; [reflexivity|].
    intros p n [H|[]]. injection H as <- <-. right. reflexivity.
  - intros H. discriminate (H ["a"] _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.

Theorem lsmprop_to_secctx_differs_p32 :
  Differs contract_apparmor_lsmprop_to_secctx context_hides.
Proof. exact label_to_secctx_differs_p32. Qed.

(* The context of the label of an identifier: that of the function above, for the
   label that the table gives; an identifier without a label is an error. The states
   of the table have the text of a label and not its members: rp_label gives, for each
   label, its namespace and its members. rp_mark: the debug option that puts an
   underscore first. *)
Record ReportIn : Type := {
  rp_id : nat;
  rp_label : nat -> NsPath * list ProfileId;
  rp_mark : bool }.

Definition reported (s : SecidState) (id : nat) : SecidState :=
  {| sd_labels := sd_labels s;
     sd_table := sd_table s;
     sd_placed := sd_placed s;
     sd_outputs := show_label s id :: sd_outputs s |}.

(* The text that is handed on, and what it shows of each member of the label. *)
Definition report_rel (i : ReportIn) (s s' : SecidState) (r : Z + string * LabelText)
    : Prop :=
  match r with
  | inr (t, shown) =>
      s' = reported s (rp_id i) /\ show_label s (rp_id i) = OutLabel t /\
      exists l, sd_table s (rp_id i) = Some l /\
        label_print_post
          (root_print (fst (rp_label i l)) (snd (rp_label i l)) (rp_mark i)) shown
  | inl e => s' = s /\ (e = e_nomem \/ (e = e_inval /\ sd_table s (rp_id i) = None))
  end.

Lemma report_sound (i : ReportIn) (s s' : SecidState) (r : Z + string * LabelText) :
  Reachable SecidSystem s -> True -> report_rel i s s' r ->
  Steps SecidSystem is_report s s'.
Proof.
  intros _ _ H. destruct r as [e|[t shown]]; destruct H as [-> _]; [apply S_refl|].
  apply (S_tail SecidSystem is_report s s _ (IReport (rp_id i)));
    [apply S_refl|eexists; reflexivity|]. exact (IS_report s (rp_id i)).
Qed.

(* The first identifier, of a label of the namespace b. *)
Definition report_first : ReportIn :=
  {| rp_id := 2; rp_label := fun _ => (["b"], [default_of ["b"]]); rp_mark := false |}.

Definition shown_first : LabelText := inr (false, [(default_of ["b"], ShownAs ["b"])]).

Lemma first_reported :
  report_rel report_first one_secid (reported one_secid 2) (inr ("a", shown_first)).
Proof.
  split; [reflexivity|]. split; [reflexivity|]. exists 0. split; [reflexivity|].
  split; [discriminate|]. split; [reflexivity|]. split; [reflexivity|].
  intros p n [H|[]]. injection H as <- <-. right. reflexivity.
Qed.

Lemma report_sat : exists i s s' r, Reachable SecidSystem s /\ True /\
  report_rel i s s' r.
Proof.
  exists report_first, one_secid, (reported one_secid 2), (inr ("a", shown_first)).
  split; [exact one_secid_reachable|]. split; [exact I|exact first_reported].
Qed.

Lemma report_binds :
  PerformsBinds SecidSystem is_report (fun (_ : ReportIn) (_ : SecidState) => True)
    report_rel.
Proof.
  right. exists report_first, one_secid, (reported one_secid 2), (inr ("a", shown_first)),
    report_first, no_secids, no_secids, (inl e_inval).
  split; [exact one_secid_reachable|]. split; [exact I|].
  split; [exact first_reported|]. split; [exact no_secids_reachable|].
  split; [exact I|]. split; [split; [reflexivity|right; split; reflexivity]|].
  intros [_ [H _]]. discriminate.
Qed.

Definition contract_apparmor_secid_to_secctx : Contract :=
  performs 11 "apparmor_secid_to_secctx" SecidSystem ReportIn (Z + string * LabelText)
    is_report (fun _ _ => True) report_rel report_sound report_narrows report_sat
    report_binds.

(* P32: the text is that for the root namespace, whoever asks. *)
Theorem secid_to_secctx_differs_p32 :
  Differs contract_apparmor_secid_to_secctx
    (fun (x : ReportIn * SecidState) (y : SecidState * (Z + string * LabelText)) =>
       forall viewer t mark items p rel, snd y = inr (t, inr (mark, items)) ->
         In (p, ShownAs rel) items -> ns_child viewer (pid_ns p) = true).
Proof.
  exists (report_first, one_secid), (reported one_secid 2, inr ("a", shown_first)).
  split; [split; [exact one_secid_reachable|exact I]|]. split.
  - split; [|exact first_reported].
    exact (report_sound report_first _ _ _ one_secid_reachable I first_reported).
  - intros H. discriminate (H ["a"] _ _ _ _ _ eq_refl (or_introl eq_refl)).
Qed.

(* The context is that of this module; its text. *)
Definition contract_apparmor_release_secctx : Contract :=
  functional 11 "apparmor_release_secctx" (bool * option nat) (bool * option nat)
    (fun x => if fst x then (false, None) else x)
    (varies_on _ (false, Some 1) (true, Some 1) (fun r => is_some (snd r))
       eq_refl eq_refl).

(* The mark of a packet rule: the table when the text was parsed, the mark, its
   text, and the answer of the parser: an error, or a label on which it took a
   reference for the caller. *)
Record MarkIn : Type := {
  mk_state : SecidState;
  mk_object : nat;
  mk_text : string;
  mk_parse : Z + nat }.

Definition mark_pre (x : MarkIn) : Prop :=
  Reachable SecidSystem (mk_state x) /\
  forall l, mk_parse x = inr l ->
    exists q n, sd_labels (mk_state x) l = Some q /\ sl_other q = S n.

(* The identifier is placed on the mark, and the reference of the parser is
   dropped: the mark holds none. *)
Definition mark_placed (x : MarkIn) (l : nat) (q : SecLabel) : SecidState :=
  put_label (mk_state x) l (set_counts q (pred (sl_refs q)) (pred (sl_other q)))
    ({| pl_object := mk_object x; pl_secid := sl_secid q; pl_label := l |}
       :: sd_placed (mk_state x)).

(* The result, the identifier that the mark is given, Some None for the one that
   stands for any mark, and the table. *)
Definition mark_post (x : MarkIn) (r : Z * option (option nat) * SecidState) : Prop :=
  if String.prefix "*" (mk_text x) then r = (0%Z, Some None, mk_state x)
  else match mk_parse x with
       | inl e => r = (e, None, mk_state x)
       | inr l => exists q, sd_labels (mk_state x) l = Some q /\
           r = (0%Z, Some (Some (sl_secid q)), mark_placed x l q)
       end.

Definition mark_named (text : string) : MarkIn :=
  {| mk_state := one_secid; mk_object := 1; mk_text := text; mk_parse := inr 0 |}.

Lemma mark_named_pre (text : string) : mark_pre (mark_named text).
Proof.
  split; [exact one_secid_reachable|]. intros l H. injection H as <-.
  eexists _, 0. split; reflexivity.
Qed.

Lemma mark_binds : RelatesBinds mark_pre mark_post.
Proof.
  eexists (mark_named "*"), (0%Z, Some None, one_secid), (mark_named "a"), _.
  split; [apply mark_named_pre|]. split; [reflexivity|].
  split; [apply mark_named_pre|].
  split; [eexists; split; reflexivity|]. intros [q [_ H]]. discriminate.
Qed.

Definition contract_apparmor_secmark_init : Contract :=
  relates 11 "apparmor_secmark_init" MarkIn (Z * option (option nat) * SecidState)
    mark_pre mark_post mark_binds.

(* P67, the invariant of the table on the state after: a label that nothing else
   holds has no reference left, its identifier being on the mark. *)
Theorem secmark_init_differs_p67 :
  Differs contract_apparmor_secmark_init
    (fun (x : MarkIn) (r : Z * option (option nat) * SecidState) =>
       placed_pins_label (snd r)).
Proof.
  eexists (mark_named "a"), _. split; [apply mark_named_pre|].
  split; [eexists; split; reflexivity|]. intros H.
  destruct (H _ (or_introl eq_refl)) as [q [E Hq]]. injection E as <-.
  simpl in Hq. lia.
Qed.

(* The label that the text names, with its identifier, or the error. *)
Definition contract_apparmor_secctx_to_secid : Contract :=
  functional 11 "apparmor_secctx_to_secid" (Z + nat) (Z * option nat)
    (fun x => match x with
              | inr id => (0%Z, Some id)
              | inl e => (e, None)
              end)
    (varies_on _ (inr 2) (inl e_inval) (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).
