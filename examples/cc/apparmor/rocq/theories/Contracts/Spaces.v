(* The policy namespaces (C4), the files that show and manage policy, the
   parameters of the module, and the query interface that a trusted helper
   uses (C9). *)
From Stdlib Require Import String List Arith Bool ZArith NArith Lia.
From AppArmor Require Import PermissionCheck PolicyLoader Contracts.Loader.
From AppArmor Require Import Cleanroom DataModel Namespaces.
From AppArmor Require Import Contracts.Base Contracts.Perms.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* What a namespace sees.                                              *)

Definition contract_aa_ns_visible : Contract :=
  functional 4 "aa_ns_visible" (NsPath * NsPath * bool) bool visible
    (varies_on _ ([], ["a"], true) (["a"], [], true) (fun b => b) eq_refl eq_refl).

(* P28: a namespace that is seen is the viewer's or below it. *)
Definition seen_is_below (x : NsPath * NsPath * bool) (r : bool) : Prop :=
  r = true -> ns_below (fst (fst x)) (snd (fst x)) = true.

Theorem ns_visible_implies_p28 : Implies contract_aa_ns_visible seen_is_below.
Proof.
  split.
  - intros [[c v] sub] r _ Hr E. simpl in Hr. subst r. unfold visible in E.
    simpl in *. apply orb_true_iff in E. destruct E as [E|E].
    + apply ns_eqb_eq in E. subst v. apply ns_below_refl.
    + apply andb_true_iff in E. destruct E as [_ E].
      apply ns_child_spec in E. exact (proj1 E).
  - exists (["a"], [], true), true. split; [exact I|]. intros H.
    discriminate (H eq_refl).
Qed.

(* The name shown: nothing for the viewer's own, the part below the viewer for
   one that is visible, the hidden name otherwise. *)
Definition name_shown (x : NsPath * NsPath * bool) : ShownName :=
  if ns_eqb (fst (fst x)) (snd (fst x)) then ShownOwn
  else if visible x then ShownAs (skipn (length (fst (fst x))) (snd (fst x)))
  else ShownHidden.

Definition is_shown (n : ShownName) : bool :=
  match n with
  | ShownAs _ => true
  | _ => false
  end.

Definition contract_aa_ns_name : Contract :=
  functional 4 "aa_ns_name" (NsPath * NsPath * bool) ShownName name_shown
    (varies_on _ ([], ["a"], true) (["a"], [], true) is_shown eq_refl eq_refl).

(* P32: a name is shown only of a namespace below the viewer. *)
Definition name_is_child (x : NsPath * NsPath * bool) (r : ShownName) : Prop :=
  forall rel, r = ShownAs rel -> ns_child (fst (fst x)) (snd (fst x)) = true.

Theorem ns_name_implies_p32 : Implies contract_aa_ns_name name_is_child.
Proof.
  split.
  - intros [[c v] sub] r _ Hr rel E. simpl in Hr. subst r. unfold name_shown in E.
    simpl in *. destruct (ns_eqb c v) eqn:F; [discriminate|].
    unfold visible in E. simpl in E. rewrite F in E. simpl in E.
    destruct (ns_child c v); [reflexivity|]. rewrite andb_false_r in E. discriminate.
  - exists (["a"], [], true), (ShownAs []). split; [exact I|]. intros H.
    discriminate (H [] eq_refl).
Qed.

(* The current namespace shows its own base name to its tasks: what is printed,
   as a display of the system. *)
Definition own_display (cur : NsPath) : Display :=
  {| sh_viewer := cur; sh_ns := cur; sh_name := ShownAs [last cur "root"] |}.

Definition contract_seq_ns_name_show : Contract :=
  functional 4 "seq_ns_name_show" NsPath Display own_display
    (varies_on _ [] ["a"] (fun d => is_nil (sh_ns d)) eq_refl eq_refl).

Definition display_is_child (x : NsPath) (d : Display) : Prop :=
  forall rel, sh_name d = ShownAs rel -> ns_child (sh_viewer d) (sh_ns d) = true.

Theorem ns_name_show_differs_p32 : Differs contract_seq_ns_name_show display_is_child.
Proof.
  exists ["a"], (own_display ["a"]). split; [exact I|]. split; [reflexivity|].
  intros H. discriminate (H _ eq_refl).
Qed.

Definition contract_seq_ns_level_show : Contract :=
  functional 4 "seq_ns_level_show" NsPath nat ns_level
    (varies_on _ [] ["a"] (Nat.eqb 0) eq_refl eq_refl).

Definition contract_seq_ns_stacked_show : Contract :=
  functional 4 "seq_ns_stacked_show" (list ProfileId) string
    (fun l => yes_no (Nat.ltb 1 (length l)))
    (varies_on _ [] [default_of []; unconfined_of []] (String.eqb "no")
       eq_refl eq_refl).

(* The namespace of the label, and the profiles. *)
Definition contract_seq_ns_nsstacked_show : Contract :=
  functional 4 "seq_ns_nsstacked_show" (NsPath * list ProfileId) string
    (fun x => yes_no (Nat.ltb 1 (length (snd x)) &&
       existsb (fun p => negb (ns_eqb (pid_ns p) (fst x))) (snd x)))
    (varies_on _ ([], []) ([], [default_of []; default_of ["a"]]) (String.eqb "no")
       eq_refl eq_refl).

(* A viewer inside a, who is root or not. *)
Definition view_by (root : bool) (ns : NsPath) : ViewIn :=
  {| vw_root := root; vw_label_ns := ["a"]; vw_ns := Some ns; vw_init_user_ns := true;
     vw_setting := false; vw_user_level := 0 |}.

Definition contract_aa_policy_view_capable : Contract :=
  functional 4 "aa_policy_view_capable" ViewIn bool view_capable
    (varies_on _ (view_by true ["a"]) (view_by false ["a"]) (fun b => b)
       eq_refl eq_refl).

Definition contract_aa_current_policy_view_capable : Contract :=
  functional 4 "aa_current_policy_view_capable" ViewIn bool view_capable
    (varies_on _ (view_by true ["a"]) (view_by false ["a"]) (fun b => b)
       eq_refl eq_refl).

Definition view_is_below (x : ViewIn) (r : bool) : Prop :=
  r = true -> ns_below (vw_label_ns x) (view_target x) = true.

Theorem view_capable_implies_p28 :
  Implies contract_aa_policy_view_capable view_is_below.
Proof.
  split.
  - intros x r _ Hr E. simpl in Hr. subst r. exact (view_capable_below x E).
  - exists (view_by true []), true. split; [exact I|]. intros H.
    discriminate (H eq_refl).
Qed.

Theorem current_view_implies_p28 :
  Implies contract_aa_current_policy_view_capable view_is_below.
Proof. exact view_capable_implies_p28. Qed.

Definition admin_with (cap : bool) (ns : NsPath) : AdminIn :=
  {| ad_view := view_by true ns; ad_cap := cap; ad_locked := false |}.

Definition contract_aa_policy_admin_capable : Contract :=
  functional 3 "aa_policy_admin_capable" AdminIn bool admin_capable
    (varies_on _ (admin_with true ["a"]) (admin_with false ["a"]) (fun b => b)
       eq_refl eq_refl).

Definition contract_aa_current_policy_admin_capable : Contract :=
  functional 3 "aa_current_policy_admin_capable" AdminIn bool admin_capable
    (varies_on _ (admin_with true ["a"]) (admin_with false ["a"]) (fun b => b)
       eq_refl eq_refl).

Definition admin_has_cap (x : AdminIn) (r : bool) : Prop := r = true -> ad_cap x = true.

Theorem admin_capable_implies_p21 :
  Implies contract_aa_policy_admin_capable admin_has_cap.
Proof.
  split.
  - intros x r _ Hr E. simpl in Hr. subst r. unfold admin_capable in E.
    apply andb_true_iff in E. destruct E as [E _]. apply andb_true_iff in E.
    exact (proj2 E).
  - exists (admin_with false ["a"]), true. split; [exact I|]. intros H.
    discriminate (H eq_refl).
Qed.

Theorem current_admin_implies_p21 :
  Implies contract_aa_current_policy_admin_capable admin_has_cap.
Proof. exact admin_capable_implies_p21. Qed.

(* P29: policy is managed only in the namespace of the label or below it. *)
Definition admin_is_below (x : AdminIn) (r : bool) : Prop :=
  r = true -> ns_below (vw_label_ns (ad_view x)) (view_target (ad_view x)) = true.

Theorem admin_capable_implies_p29 :
  Implies contract_aa_policy_admin_capable admin_is_below.
Proof.
  split.
  - intros x r _ Hr E. simpl in Hr. subst r. exact (admin_capable_below x E).
  - exists (admin_with true []), true. split; [exact I|]. intros H.
    discriminate (H eq_refl).
Qed.

Theorem current_admin_implies_p29 :
  Implies contract_aa_current_policy_admin_capable admin_is_below.
Proof. exact admin_capable_implies_p29. Qed.

(* ------------------------------------------------------------------ *)
(* Lookups of namespaces.                                              *)

(* The namespaces that exist, the view, the components of the name. *)
Definition ns_lookup (x : (NsPath -> bool) * NsPath * list string) : option NsPath :=
  let '(there, view, rel) := x in
  if negb (String.eqb (last rel "") "") &&
     forallb (fun k => there (view ++ firstn k rel)) (seq 1 (length rel))
  then Some (view ++ rel) else None.

Definition contract___aa_lookupn_ns : Contract :=
  functional 4 "__aa_lookupn_ns" ((NsPath -> bool) * NsPath * list string)
    (option NsPath) ns_lookup
    (varies_on _ (fun _ => true, [], ["a"]) (fun _ => false, [], ["a"]) is_some
       eq_refl eq_refl).

(* The last part of the input: the namespace found still has a reference. *)
Definition ns_lookup_live (x : (NsPath -> bool) * NsPath * list string * bool)
    : option NsPath :=
  if snd x then ns_lookup (fst x) else None.

Definition contract_aa_lookupn_ns : Contract :=
  functional 4 "aa_lookupn_ns" ((NsPath -> bool) * NsPath * list string * bool)
    (option NsPath) ns_lookup_live
    (varies_on _ (fun _ => true, [], ["a"], true) (fun _ => true, [], ["a"], false)
       is_some eq_refl eq_refl).

(* P29: a name leads only to namespaces below the view. *)
Definition found_below (x : (NsPath -> bool) * NsPath * list string)
    (r : option NsPath) : Prop :=
  forall n, r = Some n -> ns_below (snd (fst x)) n = true.

Lemma ns_lookup_below (x : (NsPath -> bool) * NsPath * list string) :
  found_below x (ns_lookup x).
Proof.
  destruct x as [[t v] rel]. intros n H. unfold ns_lookup in H.
  destruct (_ && _); [|discriminate]. injection H as <-. simpl.
  apply ns_below_app. eauto.
Qed.

Lemma found_below_refuses :
  ~ found_below (fun _ => true, ["a"], ["b"]) (Some []).
Proof. intros H. discriminate (H [] eq_refl). Qed.

Theorem lookupn_ns_implies_p29 : Implies contract___aa_lookupn_ns found_below.
Proof.
  split; [intros x r _ ->; apply ns_lookup_below|].
  eexists _, _. split; [exact I|exact found_below_refuses].
Qed.

Theorem lookup_ns_implies_p28 :
  Implies contract_aa_lookupn_ns
    (fun (x : (NsPath -> bool) * NsPath * list string * bool) (r : option NsPath) =>
       found_below (fst x) r).
Proof.
  split.
  - intros x r _ Hr. simpl in Hr. subst r. unfold ns_lookup_live.
    destruct (snd x); [apply ns_lookup_below|]. intros n H. discriminate.
  - exists (fun _ => true, ["a"], ["b"], true), (Some []).
    split; [exact I|exact found_below_refuses].
Qed.

Definition child_named (x : list string * string) : option string :=
  find (String.eqb (snd x)) (fst x).

Definition contract___aa_find_ns : Contract :=
  functional 4 "__aa_find_ns" (list string * string) (option string) child_named
    (varies_on _ (["a"], "a") ([], "a") is_some eq_refl eq_refl).

Definition contract___aa_findn_ns : Contract :=
  functional 4 "__aa_findn_ns" (list string * string * nat) (option string)
    (fun x => child_named (fst (fst x), substring 0 (snd x) (snd (fst x))))
    (varies_on _ (["a"], "ab", 1) (["a"], "ab", 2) is_some eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Creation and removal of namespaces.                                 *)

(* A namespace has its unconfined profile from its creation; no entry makes a
   default profile, which the namespaces of the system have too. So these
   changes are no step of that system, and are given as relations on its
   states. *)
Definition only_unconfined : Policy := [(unconfined_name, builtin_content)].

Definition with_new_ns (s : NsState) (n : NsPath) : NsState :=
  with_policy s (n :: ne_spaces s) (n :: ne_listed s) n only_unconfined.

(* The state, the parent, and the name. *)
Definition CreateIn : Type := (NsState * NsPath * string)%type.

Definition new_path (x : CreateIn) : NsPath := snd (fst x) ++ [snd x].

Definition create_pre (x : CreateIn) : Prop :=
  Reachable NamespaceSystem (fst (fst x)) /\
  In (snd (fst x)) (ne_spaces (fst (fst x))).

(* The name is not on the list of the parent. A namespace that was taken off that
   list and is still referenced can have it: the state has one place for a
   name, so the profiles there are then those of the new one. *)
Definition create_fresh_pre (x : CreateIn) : Prop :=
  create_pre x /\ ~ In (new_path x) (ne_listed (fst (fst x))).

Definition created (x : CreateIn) (r : Z * NsState) : Prop :=
  (fst r = 0%Z /\ snd r = with_new_ns (fst (fst x)) (new_path x)) \/
  ((fst r < 0)%Z /\ snd r = fst (fst x)).

(* The name may be on the list: the namespace is then given, or the call
   fails. *)
Definition create_or (found : Z) (x : CreateIn) (r : Z * NsState) : Prop :=
  (In (new_path x) (ne_listed (fst (fst x))) -> r = (found, fst (fst x))) /\
  (~ In (new_path x) (ne_listed (fst (fst x))) -> created x r).

Definition root_only : NsState :=
  {| ne_spaces := [ns_root];
     ne_listed := [ns_root];
     ne_policy := fun n => if ns_eqb n ns_root then new_policy else [];
     ne_labels := fun _ => [];
     ne_task := fun _ => {| tv_current := ns_root;
                            tv_stack := [unconfined_of ns_root] |};
     ne_shown := [] |}.

Lemma root_only_reachable : Reachable NamespaceSystem root_only.
Proof. apply R_init. repeat split. Qed.

Lemma root_create_pre (n : string) : create_fresh_pre (root_only, ns_root, n).
Proof.
  split; [split; [exact root_only_reachable|left; reflexivity]|].
  intros [H|[]]. discriminate.
Qed.

Lemma new_ns_differs (n m : string) :
  n <> m -> with_new_ns root_only [n] <> with_new_ns root_only [m].
Proof.
  intros H E. apply (f_equal ne_spaces) in E. injection E as E. contradiction.
Qed.

Lemma create_binds : RelatesBinds create_fresh_pre created.
Proof.
  exists (root_only, ns_root, "a"), (0%Z, with_new_ns root_only ["a"]),
    (root_only, ns_root, "b"), (0%Z, with_new_ns root_only ["b"]).
  split; [apply root_create_pre|]. split; [left; split; reflexivity|].
  split; [apply root_create_pre|]. split; [left; split; reflexivity|].
  intros [[_ H]|[H _]]; [|discriminate].
  exact (new_ns_differs "a" "b" ltac:(discriminate) H).
Qed.

Lemma create_or_binds (found : Z) : RelatesBinds create_pre (create_or found).
Proof.
  destruct create_binds as [_ _].
  exists (root_only, ns_root, "a"), (0%Z, with_new_ns root_only ["a"]),
    (root_only, ns_root, "b"), (0%Z, with_new_ns root_only ["b"]).
  destruct (root_create_pre "a") as [Pa Na]. destruct (root_create_pre "b") as [Pb Nb].
  split; [exact Pa|]. split.
  - split; [intros H; contradiction|intros _; left; split; reflexivity].
  - split; [exact Pb|]. split.
    + split; [intros H; contradiction|intros _; left; split; reflexivity].
    + intros [_ H]. destruct (H Nb) as [[_ E]|[E _]]; [|discriminate].
      exact (new_ns_differs "a" "b" ltac:(discriminate) E).
Qed.

Definition contract___aa_create_ns : Contract :=
  relates 4 "__aa_create_ns" CreateIn (Z * NsState) create_fresh_pre created
    create_binds.

Definition contract___aa_find_or_create_ns : Contract :=
  relates 4 "__aa_find_or_create_ns" CreateIn (Z * NsState) create_pre
    (create_or e_exist) (create_or_binds e_exist).

Definition contract_aa_prepare_ns : Contract :=
  relates 4 "aa_prepare_ns" CreateIn (Z * NsState) create_pre (create_or 0%Z)
    (create_or_binds 0%Z).

(* P31 on the state after. *)
Lemma created_unconfined (x : CreateIn) (r : Z * NsState) :
  create_pre x -> created x r -> unconfined_present (snd r).
Proof.
  intros [Hr _] H. pose proof (unconfined_present_holds _ Hr) as [H1 H2].
  destruct H as [[_ ->]|[_ ->]]; [|split; assumption].
  split; [right; exact H1|]. intros m Hm. simpl. unfold at_ns.
  destruct (ns_eqb m (new_path x)) eqn:E; [left; reflexivity|].
  destruct Hm as [<-|Hm]; [rewrite ns_eqb_refl in E; discriminate|auto].
Qed.

Lemma create_or_unconfined (found : Z) (x : CreateIn) (r : Z * NsState) :
  create_pre x -> create_or found x r -> unconfined_present (snd r).
Proof.
  intros Hp [H1 H2]. destruct (in_dec ns_dec (new_path x) (ne_listed (fst (fst x))))
    as [Hi|Hi].
  - rewrite (H1 Hi). exact (unconfined_present_holds _ (proj1 Hp)).
  - exact (created_unconfined x r Hp (H2 Hi)).
Qed.

Definition after_unconfined (x : CreateIn) (r : Z * NsState) : Prop :=
  unconfined_present (snd r).

Definition after_unique (x : CreateIn) (r : Z * NsState) : Prop :=
  unique_names (snd r).

Lemma no_spaces_refused : ~ unconfined_present (sample_spaces [] []).
Proof. intros [H _]. destruct H. Qed.

Theorem create_ns_implies_p31 : Implies contract___aa_create_ns after_unconfined.
Proof.
  split; [intros x r [Hp _] H; exact (created_unconfined x r Hp H)|].
  exists (root_only, ns_root, "a"), (0%Z, sample_spaces [] []).
  split; [apply root_create_pre|exact no_spaces_refused].
Qed.

Theorem find_or_create_implies_p31 :
  Implies contract___aa_find_or_create_ns after_unconfined.
Proof.
  split; [intros x r Hp H; exact (create_or_unconfined e_exist x r Hp H)|].
  exists (root_only, ns_root, "a"), (0%Z, sample_spaces [] []).
  split; [apply root_create_pre|exact no_spaces_refused].
Qed.

Theorem prepare_ns_implies_p31 : Implies contract_aa_prepare_ns after_unconfined.
Proof.
  split; [intros x r Hp H; exact (create_or_unconfined 0%Z x r Hp H)|].
  exists (root_only, ns_root, "a"), (0%Z, sample_spaces [] []).
  split; [apply root_create_pre|exact no_spaces_refused].
Qed.

(* The policy a new namespace comes with, or none. *)
Definition contract_alloc_ns : Contract :=
  relates 4 "alloc_ns" (option string * string) (option (string * Policy)) any_input
    (may_fail [None] (fun x =>
       Some (match fst x with
             | Some p => (p ++ "//" ++ snd x)%string
             | None => snd x
             end, only_unconfined)))
    (may_fail_binds _ _ (None, "a") (None, "b")
       (fun r => match r with
                 | Some (n, _) => String.eqb n "a"
                 | None => false
                 end) eq_refl eq_refl eq_refl).

(* P31: a namespace that is allocated has its unconfined profile. *)
Theorem alloc_ns_implies_p31 :
  Implies contract_alloc_ns
    (fun (x : option string * string) (r : option (string * Policy)) =>
       forall n p, r = Some (n, p) -> In (unconfined_name, builtin_content) p).
Proof.
  split.
  - intros x r _ Hr n p E. simpl in Hr. destruct Hr as [->|[<-|[]]]; [|discriminate].
    injection E as _ <-. left. reflexivity.
  - exists (None, "a"), (Some ("a", [])). split; [exact I|]. intros H.
    destruct (H _ _ eq_refl).
Qed.

Definition contract_alloc_unconfined : Contract :=
  relates 4 "alloc_unconfined" string (option (string * list string * PMode))
    any_input
    (may_fail [None] (fun n =>
       Some (n, ["ix on name error"; "immutable"; "counts a namespace"; "unconfined"],
             PmUnconfined)))
    (may_fail_binds _ _ "a" "b"
       (fun r => match r with
                 | Some (n, _, _) => String.eqb n "a"
                 | None => false
                 end) eq_refl eq_refl eq_refl).

(* The profiles of a namespace that was emptied: its unconfined profile is on no
   list, and is released with the namespace itself. *)
Definition emptied (l : Policy) : Policy :=
  filter (fun e => if pname_dec (fst e) unconfined_name then true else false) l.

(* A state after the removal of a namespace that nothing refers to: it is gone, and
   those below it, with their profiles. *)
Definition ns_wiped (s : NsState) (n : NsPath) : NsState :=
  {| ne_spaces := filter (fun m => negb (ns_below n m)) (ne_spaces s);
     ne_listed := filter (fun m => negb (ns_below n m)) (ne_listed s);
     ne_policy := fun m => if ns_below n m then [] else ne_policy s m;
     ne_labels := fun m => if ns_below n m then [] else ne_labels s m;
     ne_task := ne_task s;
     ne_shown := ne_shown s |}.

Definition remove_pre (x : NsState * NsPath) : Prop :=
  Reachable NamespaceSystem (fst x) /\ In (snd x) (ne_spaces (fst x)) /\
  snd x <> ns_root.

(* The namespace and those below it are taken off the lists of their parents and
   emptied, and one reference to each is dropped. One that a task, a stack or a
   namespace below it still refers to is there afterwards, with its unconfined
   profile alone; the others can be freed. No other namespace is touched. What is
   said is of the namespaces and their profiles; the labels are left to the label
   store. *)
Definition removed_post (x : NsState * NsPath) (s' : NsState) : Prop :=
  let s := fst x in
  let n := snd x in
  ne_listed s' = filter (fun m => negb (ns_below n m)) (ne_listed s) /\
  (forall t, ne_task s' t = ne_task s t) /\
  (forall m, In m (ne_spaces s') -> In m (ne_spaces s)) /\
  (forall m, In m (ne_spaces s) -> ns_below n m = false \/ ns_referenced s' m ->
     In m (ne_spaces s')) /\
  (forall m, ns_below n m = false -> ne_policy s' m = ne_policy s m) /\
  (forall m, ns_below n m = true -> In m (ne_spaces s') ->
     ne_policy s' m = emptied (ne_policy s m)) /\
  (forall m, ns_below n m = true -> ~ In m (ne_spaces s') -> ne_policy s' m = []).

Lemma wiped_removed (s : NsState) (n : NsPath) :
  (forall t, ns_below n (current_of s t) = false) ->
  (forall t p, In p (tv_stack (ne_task s t)) -> ns_below n (pid_ns p) = false) ->
  removed_post (s, n) (ns_wiped s n).
Proof.
  intros Hc Hs.
  split; [reflexivity|]. split; [reflexivity|]. simpl.
  split; [intros m Hm; apply filter_In in Hm; exact (proj1 Hm)|]. split.
  - intros m Hm H. apply filter_In. split; [exact Hm|]. apply negb_true_iff.
    destruct H as [H|[[t H]|[[t [p [Hp H]]]|[k [Hk H]]]]]; [exact H| | |].
    + change (current_of s t = m) in H. subst m. exact (Hc t).
    + change (In p (tv_stack (ne_task s t))) in Hp. subst m. exact (Hs t p Hp).
    + simpl in Hk. apply filter_In in Hk. destruct Hk as [_ Hk].
      apply negb_true_iff in Hk. apply ns_child_spec in H. destruct H as [H _].
      destruct (ns_below n m) eqn:E; [|reflexivity].
      rewrite (ns_below_trans _ _ _ E H) in Hk. discriminate.
  - split; [intros m E; rewrite E; reflexivity|]. split.
    + intros m E Hm. apply filter_In in Hm. rewrite E in Hm. destruct Hm. discriminate.
    + intros m E _. rewrite E. reflexivity.
Qed.

(* Two namespaces, one below the other. *)
Definition one_child : NsState :=
  with_policy root_only [["a"]; ns_root] [["a"]; ns_root] ["a"]
    (put_profile ["p"] 1 new_policy).

Definition two_levels : NsState :=
  with_policy one_child [["a"; "b"]; ["a"]; ns_root] [["a"; "b"]; ["a"]; ns_root]
    ["a"; "b"] (put_profile ["p"] 1 new_policy).

Lemma one_child_reachable : Reachable NamespaceSystem one_child.
Proof.
  apply (R_step NamespaceSystem root_only (NLoad 0 ["a"] ["p"] 1));
    [exact root_only_reachable|].
  apply (NS_load_create root_only 0 ["a"] ["p"] 1);
    [reflexivity|discriminate| |discriminate|left; reflexivity].
  intros [H|[]]. discriminate.
Qed.

(* A namespace that a task is in was taken off the list of its parent. *)
Definition task_inside : NsState :=
  with_task one_child 0 {| tv_current := ["a"]; tv_stack := [unconfined_of ns_root] |}.

Definition off_list : NsState :=
  with_policy task_inside (ne_spaces task_inside)
    (remove ns_dec ["a"] (ne_listed task_inside)) ["a"] (ne_policy task_inside ["a"]).

Lemma off_list_reachable : Reachable NamespaceSystem off_list.
Proof.
  apply (R_step NamespaceSystem task_inside (NUnlist 1 ["a"])).
  - apply (R_step NamespaceSystem one_child (NEnter 0 ["a"])); [exact one_child_reachable|].
    apply (NS_enter one_child 0 ["a"]); [left; reflexivity|reflexivity].
  - apply (NS_unlist task_inside 1 ["a"]). reflexivity.
Qed.

Lemma off_list_pre : create_fresh_pre (off_list, ns_root, "a").
Proof.
  split; [split; [exact off_list_reachable|right; left; reflexivity]|].
  exact (remove_In ns_dec (ne_listed task_inside) ["a"]).
Qed.

Lemma second_created :
  created (off_list, ns_root, "a") (0%Z, with_new_ns off_list ["a"]).
Proof. left. split; reflexivity. Qed.

Lemma second_refused : ~ after_unique (off_list, ns_root, "a")
  (0%Z, with_new_ns off_list ["a"]).
Proof. intros [H _]. inversion H as [|x l Hx _]. apply Hx. left. reflexivity. Qed.

(* P27: the lookup is made in the list of the parent, so that a second namespace
   of one name can be made. *)
Theorem create_ns_differs_p27 : Differs contract___aa_create_ns after_unique.
Proof.
  eexists _, _. split; [exact off_list_pre|].
  split; [exact second_created|exact second_refused].
Qed.

Lemma create_or_second (found : Z) :
  create_or found (off_list, ns_root, "a") (0%Z, with_new_ns off_list ["a"]).
Proof.
  split; [intros H; exfalso; exact (proj2 off_list_pre H)|].
  intros _. exact second_created.
Qed.

Theorem find_or_create_differs_p27 :
  Differs contract___aa_find_or_create_ns after_unique.
Proof.
  eexists _, _. split; [exact (proj1 off_list_pre)|].
  split; [exact (create_or_second e_exist)|exact second_refused].
Qed.

Theorem prepare_ns_differs_p27 : Differs contract_aa_prepare_ns after_unique.
Proof.
  eexists _, _. split; [exact (proj1 off_list_pre)|].
  split; [exact (create_or_second 0%Z)|exact second_refused].
Qed.

Lemma two_levels_reachable : Reachable NamespaceSystem two_levels.
Proof.
  apply (R_step NamespaceSystem one_child (NLoad 0 ["a"; "b"] ["p"] 1)).
  - exact one_child_reachable.
  - apply (NS_load_create one_child 0 ["a"; "b"] ["p"] 1);
      [reflexivity|discriminate| |discriminate|left; reflexivity].
    intros [H|[H|[]]]; discriminate.
Qed.

(* Nothing refers to these two: every task is in the root namespace. *)
Lemma two_levels_removed (n : NsPath) :
  n <> ns_root -> removed_post (two_levels, n) (ns_wiped two_levels n).
Proof.
  intros Hn.
  assert (R : ns_below n ns_root = false)
    by (destruct n; [contradiction Hn; reflexivity|reflexivity]).
  apply wiped_removed; [intros t; exact R|]. intros t p [<-|[]]. exact R.
Qed.

(* Where the proxy of a profile's own label leads once the namespace n is destroyed: that
   of the unconfined profile of n, and of each namespace below it, is redirected to the
   unconfined label of the parent; the root has no parent. None: this destruction says
   nothing of the label. That the label of a profile that is removed leads to the
   unconfined one of its namespace is told by aa_label_remove. *)
Definition led_up (n : NsPath) (p : ProfileId) : option ProfileId :=
  if pid_eqb p (unconfined_of (pid_ns p)) && ns_below n (pid_ns p) &&
     negb (is_nil (pid_ns p))
  then Some (unconfined_of (ns_parent (pid_ns p))) else None.

(* The state after, and where the labels lead. *)
Definition RemovedOut : Type := (NsState * (ProfileId -> option ProfileId))%type.

Definition remove_ns_post (x : NsState * NsPath) (r : RemovedOut) : Prop :=
  removed_post x (fst r) /\ forall p, snd r p = led_up (snd x) p.

Lemma two_levels_out (n : NsPath) :
  n <> ns_root -> remove_ns_post (two_levels, n) (ns_wiped two_levels n, led_up n).
Proof. intros H. split; [exact (two_levels_removed n H)|reflexivity]. Qed.

Lemma remove_binds : RelatesBinds remove_pre remove_ns_post.
Proof.
  exists (two_levels, ["a"]), (ns_wiped two_levels ["a"], led_up ["a"]),
    (two_levels, ["a"; "b"]), (ns_wiped two_levels ["a"; "b"], led_up ["a"; "b"]).
  split; [split; [exact two_levels_reachable|split; [right; left; reflexivity|discriminate]]|].
  split; [apply two_levels_out; discriminate|].
  split; [split; [exact two_levels_reachable|split; [left; reflexivity|discriminate]]|].
  split; [apply two_levels_out; discriminate|]. intros [[H _] _]. discriminate.
Qed.

Definition contract___aa_remove_ns : Contract :=
  relates 4 "__aa_remove_ns" (NsState * NsPath) RemovedOut remove_pre remove_ns_post
    remove_binds.

(* P31: the namespaces that are left keep their unconfined profile, one that was
   removed and is still referenced too. *)
Theorem remove_ns_implies_p31 :
  Implies contract___aa_remove_ns
    (fun (x : NsState * NsPath) (r : RemovedOut) => unconfined_present (fst r)).
Proof.
  split.
  - intros [s n] [s' f] [Hr [_ Hn]] [[_ [_ [E1 [E2 [E3 [E4 _]]]]]] _]. simpl in *.
    destruct (unconfined_present_holds s Hr) as [H1 H2]. split.
    + apply (E2 ns_root H1). left.
      destruct n; [contradiction Hn; reflexivity|reflexivity].
    + intros m Hm. pose proof (H2 m (E1 m Hm)) as K.
      destruct (ns_below n m) eqn:B; [|rewrite (E3 m B); exact K].
      rewrite (E4 m B Hm). unfold emptied. apply filter_In. split; [exact K|].
      reflexivity.
  - exists (two_levels, ["a"]), (sample_spaces [] [], fun _ => None).
    split; [|exact no_spaces_refused].
    split; [exact two_levels_reachable|split; [right; left; reflexivity|discriminate]].
Qed.

(* P30, read of a change of policy: when the policy of one namespace changes,
   that of no other does. *)
Definition p30_holds (x : NsState * NsPath) (s' : NsState) : Prop :=
  forall n, ne_policy s' n <> ne_policy (fst x) n ->
    forall m, m <> n -> ne_policy s' m = ne_policy (fst x) m.

Theorem remove_ns_differs_p30 :
  Differs contract___aa_remove_ns
    (fun (x : NsState * NsPath) (r : RemovedOut) => p30_holds x (fst r)).
Proof.
  exists (two_levels, ["a"]), (ns_wiped two_levels ["a"], led_up ["a"]).
  split; [split; [exact two_levels_reachable|split; [right; left; reflexivity|discriminate]]|].
  split; [apply two_levels_out; discriminate|]. intros H.
  specialize (H ["a"] ltac:(discriminate) ["a"; "b"] ltac:(discriminate)).
  discriminate.
Qed.

(* The directory of namespaces: a directory made or removed in it. dr_manage: the
   task that asks for the management of policy. dr_dir: the state, the namespace that
   the directory stands for, which is read from its inode, and the name. Nothing
   relates that namespace to the one of the task. *)
Record DirIn : Type := {
  dr_manage : Loader.ManageIn;
  dr_dir : CreateIn }.

Definition dir_state (x : DirIn) : NsState := fst (fst (dr_dir x)).

Definition dir_task (x : DirIn) : nat := Loader.mg_task (dr_manage x).

(* The states of the two systems are of one time: the task is in one namespace in
   both. *)
Definition dir_pre (x : DirIn) : Prop :=
  create_pre (dr_dir x) /\
  Reachable PolicyLoader.PolicyLoaderSystem (Loader.mg_state (dr_manage x)) /\
  Loader.task_space (dr_manage x) = current_of (dir_state x) (dir_task x).

(* A refusal of the management check is returned, and changes nothing. n: the namespace
   that the check is asked about, which the entries do not say. *)
Definition dir_refused (x : DirIn) (n : option NsPath) (r : Z * NsState) : Prop :=
  Loader.may_manage (dr_manage x) n <> 0%Z ->
  r = (Loader.may_manage (dr_manage x) n, dir_state x).

(* The inode is set up before the name is looked up, and can fail first; a name that
   is on the list is an error. *)
Definition mkdir_post (x : DirIn) (r : Z * NsState) : Prop :=
  exists n,
    dir_refused x n r /\
    (Loader.may_manage (dr_manage x) n = 0%Z ->
     ((fst r < 0)%Z /\ snd r = dir_state x) \/
     (~ In (new_path (dr_dir x)) (ne_listed (dir_state x)) /\ created (dr_dir x) r)).

Definition rmdir_post (x : DirIn) (r : Z * NsState) : Prop :=
  exists n,
    dir_refused x n r /\
    (Loader.may_manage (dr_manage x) n = 0%Z ->
     if in_dec ns_dec (new_path (dr_dir x)) (ne_listed (dir_state x))
     then fst r = 0%Z /\ removed_post (dir_state x, new_path (dr_dir x)) (snd r)
     else r = (e_noent, dir_state x)).

(* A task that is inside a namespace, whose sibling b is there too. *)
Definition two_siblings : NsState :=
  with_policy one_child [["b"]; ["a"]; ns_root] [["b"]; ["a"]; ns_root] ["b"]
    (put_profile ["p"] 1 new_policy).

Definition beside_task : NsState :=
  with_task two_siblings 0
    {| tv_current := ["a"]; tv_stack := [unconfined_of ns_root] |}.

Lemma two_siblings_reachable : Reachable NamespaceSystem two_siblings.
Proof.
  apply (R_step NamespaceSystem one_child (NLoad 0 ["b"] ["p"] 1));
    [exact one_child_reachable|].
  apply (NS_load_create one_child 0 ["b"] ["p"] 1);
    [reflexivity|discriminate| |discriminate|right; left; reflexivity].
  intros [H|[H|[]]]; discriminate.
Qed.

Lemma beside_task_reachable : Reachable NamespaceSystem beside_task.
Proof.
  apply (R_step NamespaceSystem two_siblings (NEnter 0 ["a"]));
    [exact two_siblings_reachable|].
  apply (NS_enter two_siblings 0 ["a"]); [right; left; reflexivity|reflexivity].
Qed.

(* A task inside a that may manage the policy of a, and a task of the root namespace
   that may manage none. Both name an entry of the directory of the root namespace. *)
Definition dir_inside (name : string) : DirIn :=
  {| dr_manage := Loader.manage_as Loader.task_in_space;
     dr_dir := (beside_task, ns_root, name) |}.

Definition dir_denied (name : string) : DirIn :=
  {| dr_manage := Loader.manage_as Loader.no_admin;
     dr_dir := (two_siblings, ns_root, name) |}.

Lemma dir_inside_pre (name : string) : dir_pre (dir_inside name).
Proof.
  split; [split; [exact beside_task_reachable|right; right; left; reflexivity]|].
  split; [exact Loader.task_in_space_reachable|reflexivity].
Qed.

Lemma dir_denied_pre (name : string) : dir_pre (dir_denied name).
Proof.
  split; [split; [exact two_siblings_reachable|right; right; left; reflexivity]|].
  split; [exact Loader.no_admin_reachable|reflexivity].
Qed.

(* The leave that is asked for the namespace of the task itself. *)
Lemma allowed_dir (name : string) (r : Z * NsState) :
  dir_refused (dir_inside name) None r.
Proof. intros H. contradiction H. reflexivity. Qed.

Lemma third_created :
  mkdir_post (dir_inside "c") (0%Z, with_new_ns beside_task ["c"]).
Proof.
  exists None. split; [apply allowed_dir|]. intros _. right. split.
  - intros [H|[H|[H|[]]]]; discriminate.
  - left. split; reflexivity.
Qed.

Lemma mkdir_binds : RelatesBinds dir_pre mkdir_post.
Proof.
  exists (dir_inside "c"), (0%Z, with_new_ns beside_task ["c"]),
    (dir_denied "c"), (e_acces, two_siblings).
  split; [apply dir_inside_pre|]. split; [exact third_created|].
  split; [apply dir_denied_pre|].
  split; [exists None; split; [intros _; reflexivity|intros H; discriminate]|].
  intros [n [H _]].
  assert (E : (0%Z, with_new_ns beside_task ["c"]) = (e_acces, two_siblings))
    by exact (Loader.refused_result n _ _ H).
  discriminate.
Qed.

Lemma sibling_removed :
  rmdir_post (dir_inside "b") (0%Z, ns_wiped beside_task ["b"]).
Proof.
  exists None. split; [apply allowed_dir|]. intros _.
  destruct (in_dec ns_dec _ _) as [H|H]; [|contradiction H; left; reflexivity].
  split; [reflexivity|]. apply wiped_removed.
  - intros [|t]; reflexivity.
  - intros [|t] p [<-|[]]; reflexivity.
Qed.

Lemma rmdir_binds : RelatesBinds dir_pre rmdir_post.
Proof.
  exists (dir_inside "b"), (0%Z, ns_wiped beside_task ["b"]),
    (dir_denied "b"), (e_acces, two_siblings).
  split; [apply dir_inside_pre|]. split; [exact sibling_removed|].
  split; [apply dir_denied_pre|].
  split; [exists None; split; [intros _; reflexivity|intros H; discriminate]|].
  intros [n [H _]].
  assert (E : (0%Z, ns_wiped beside_task ["b"]) = (e_acces, two_siblings))
    by exact (Loader.refused_result n _ _ H).
  discriminate.
Qed.

Definition contract_ns_mkdir_op : Contract :=
  relates 4 "ns_mkdir_op" DirIn (Z * NsState) dir_pre mkdir_post mkdir_binds.
Definition contract_ns_rmdir_op : Contract :=
  relates 4 "ns_rmdir_op" DirIn (Z * NsState) dir_pre rmdir_post rmdir_binds.

(* P21: nothing is made or removed for a task that lacks the privilege. *)
Definition dir_p21 (x : DirIn) (r : Z * NsState) : Prop :=
  Loader.p21_holds (dr_manage x) (fst r).

Lemma refused_p21 (x : DirIn) (n : option NsPath) (r : Z * NsState) :
  dir_refused x n r -> dir_p21 x r.
Proof.
  intros H. apply (Loader.managed_p21 _ n). intros N. rewrite (H N). reflexivity.
Qed.

Theorem ns_mkdir_implies_p21 : Implies contract_ns_mkdir_op dir_p21.
Proof.
  split; [intros x r _ [n [H _]]; exact (refused_p21 x n r H)|].
  exists (dir_denied "c"), (0%Z, two_siblings).
  split; [apply dir_denied_pre|exact Loader.p21_refuses].
Qed.

Theorem ns_rmdir_implies_p21 : Implies contract_ns_rmdir_op dir_p21.
Proof.
  split; [intros x r _ [n [H _]]; exact (refused_p21 x n r H)|].
  exists (dir_denied "b"), (0%Z, two_siblings).
  split; [apply dir_denied_pre|exact Loader.p21_refuses].
Qed.

(* P29, as the system has it: what a task changes is in its current namespace or
   below it. A task that may manage the policy of its own namespace changes that of the
   directory, wherever that one is: the entries do not say that the leave is asked for
   the namespace that is changed. *)
Definition dir_p29 (x : DirIn) (r : Z * NsState) : Prop :=
  forall n, ne_policy (snd r) n <> ne_policy (dir_state x) n \/
            ~ (In n (ne_listed (snd r)) <-> In n (ne_listed (dir_state x))) ->
    ns_below (current_of (dir_state x) (dir_task x)) n = true.

Theorem ns_mkdir_differs_p29 : Differs contract_ns_mkdir_op dir_p29.
Proof.
  eexists _, _. split; [exact (dir_inside_pre "c")|].
  split; [exact third_created|]. intros H.
  assert (E : ns_below ["a"] ["c"] = true); [|discriminate].
  apply (H ["c"]). left. discriminate.
Qed.

Theorem ns_rmdir_differs_p29 : Differs contract_ns_rmdir_op dir_p29.
Proof.
  eexists _, _. split; [exact (dir_inside_pre "b")|].
  split; [exact sibling_removed|]. intros H.
  assert (E : ns_below ["a"] ["b"] = true); [|discriminate].
  apply (H ["b"]). left. discriminate.
Qed.

(* The namespaces that are on the lists of their parents, and the list that is
   released: what is left on the lists, each namespace being taken off with those
   below it. Whether one is freed is not said. *)
Definition contract___ns_list_release : Contract :=
  functional 4 "__ns_list_release" (list NsPath * list NsPath) (list NsPath)
    (fun x => filter (fun m => negb (existsb (fun n => ns_below n m) (snd x))) (fst x))
    (varies_on _ ([["a"; "b"]], [["a"]]) ([["b"]], [["a"]]) is_nil eq_refl eq_refl).

(* The namespace is emptied, not freed: the profiles that are left on the lists, those on
   its list and on those of the namespaces below it being gone; and where the unconfined
   labels lead. The namespaces below are removed as __aa_remove_ns has it, each by a
   destruction of its own. *)
Definition DestroyedOut : Type := (list ProfileId * (ProfileId -> option ProfileId))%type.

Definition contract_destroy_ns : Contract :=
  functional 4 "destroy_ns" (option NsPath * list ProfileId) DestroyedOut
    (fun x => match fst x with
              | Some n => (filter (fun p => negb (ns_below n (pid_ns p))) (snd x), led_up n)
              | None => (snd x, fun _ => None)
              end)
    (varies_on _ (Some [], [default_of []]) (None, [default_of []])
       (fun r => is_nil (fst r)) eq_refl eq_refl).

(* P30 for the profiles that are left: when those of one namespace change, those
   of no other do. *)
Definition profiles_in (n : NsPath) (l : list ProfileId) : list ProfileId :=
  filter (fun p => ns_eqb (pid_ns p) n) l.

Theorem destroy_ns_differs_p30 :
  Differs contract_destroy_ns
    (fun (x : option NsPath * list ProfileId) (r : DestroyedOut) =>
       forall n, profiles_in n (fst r) <> profiles_in n (snd x) ->
         forall m, m <> n -> profiles_in m (fst r) = profiles_in m (snd x)).
Proof.
  exists (Some ["a"], [default_of ["a"]; default_of ["a"; "b"]]), ([], led_up ["a"]).
  split; [exact I|]. split; [reflexivity|]. intros H.
  specialize (H ["a"] ltac:(discriminate) ["a"; "b"] ltac:(discriminate)).
  discriminate.
Qed.

Definition contract___aa_bump_ns_revision : Contract :=
  functional 4 "__aa_bump_ns_revision" nat nat S
    (varies_on _ 0 1 (Nat.eqb 1) eq_refl eq_refl).

Definition contract_aa_alloc_root_ns : Contract :=
  codes 4 "aa_alloc_root_ns" 0 [-12]%Z.
Definition contract_aa_free_root_ns : Contract := opaque 4 "aa_free_root_ns".

Definition contract_aa_free_ns : Contract :=
  functional 4 "aa_free_ns" (option nat) (list nat) frees frees_varies.
Definition contract_aa_get_ns : Contract :=
  functional 4 "aa_get_ns" (option Ref) (option Ref) ref_get ref_get_varies.
Definition contract_aa_put_ns : Contract :=
  functional 4 "aa_put_ns" (option Ref) (option nat * bool) ref_put ref_put_varies.
Definition contract_aa_get_ns_not0 : Contract :=
  functional 4 "aa_get_ns_not0" (option Ref) (option Ref) ref_get_live
    ref_get_live_varies.

(* ------------------------------------------------------------------ *)
(* The walk over the profiles.                                         *)

(* The namespaces under the root of the walk, in depth-first order, each with
   its profiles in order: the first profile from a place on. *)
Definition contract___first_profile : Contract :=
  functional 4 "__first_profile" (list (list nat)) (option nat)
    (fun l => hd_error (concat l))
    (varies_on _ [[]; [1]] [[]; []] is_some eq_refl eq_refl).

(* The one after an element of a list. *)
Fixpoint after {A : Type} (eqb : A -> A -> bool) (a : A) (l : list A) : option A :=
  match l with
  | [] => None
  | x :: r => if eqb x a then hd_error r else after eqb a r
  end.

Definition contract___next_ns : Contract :=
  functional 4 "__next_ns" (NsPath * list NsPath) (option NsPath)
    (fun x => after ns_eqb (fst x) (snd x))
    (varies_on _ ([], [[]; ["a"]]) (["a"], [[]; ["a"]]) is_some eq_refl eq_refl).

Definition contract___next_profile : Contract :=
  functional 4 "__next_profile" (nat * list nat) (option nat)
    (fun x => after Nat.eqb (fst x) (snd x))
    (varies_on _ (1, [1; 2]) (2, [1; 2]) is_some eq_refl eq_refl).

Definition contract_next_profile : Contract :=
  functional 4 "next_profile" (nat * list (list nat)) (option nat)
    (fun x => after Nat.eqb (fst x) (concat (snd x)))
    (varies_on _ (1, [[1]; [2]]) (2, [[1]; [2]]) is_some eq_refl eq_refl).

Definition contract_p_next : Contract :=
  functional 4 "p_next" (nat * list (list nat) * nat) (option nat * nat)
    (fun x => (after Nat.eqb (fst (fst x)) (concat (snd (fst x))), S (snd x)))
    (varies_on _ (1, [[1]; [2]], 0) (2, [[1]; [2]], 0) (fun r => is_some (fst r))
       eq_refl eq_refl).

(* The start of the walk: the namespace of the current task; every namespace in
   depth-first order, each with the names on its list; and the position. The walk is
   over the namespace of the task and those below it. *)
Record WalkIn : Type := {
  wk_task_ns : NsPath;
  wk_lists : list (NsPath * list PName);
  wk_position : nat }.

Definition walked (x : WalkIn) : list ProfileId :=
  flat_map (fun e => map (fun n => {| pid_ns := fst e; pid_name := n |}) (snd e))
    (filter (fun e => ns_below (wk_task_ns x) (fst e)) (wk_lists x)).

(* The root of the walk, which is kept in the file, and the profile. *)
Definition walk_start (x : WalkIn) : NsPath * option ProfileId :=
  (wk_task_ns x, nth_error (walked x) (wk_position x)).

Definition walk_at (n : nat) : WalkIn :=
  {| wk_task_ns := ["a"];
     wk_lists := [([], [["p"]]); (["a"], [["q"]])];
     wk_position := n |}.

Definition contract_p_start : Contract :=
  functional 4 "p_start" WalkIn (NsPath * option ProfileId) walk_start
    (varies_on _ (walk_at 0) (walk_at 1) (fun r => is_some (snd r)) eq_refl eq_refl).

(* P28: the walk gives no profile of a namespace that is not that of the task, nor below
   it. *)
Theorem p_start_implies_p28 :
  Implies contract_p_start
    (fun (x : WalkIn) (r : NsPath * option ProfileId) =>
       forall p, snd r = Some p -> ns_below (wk_task_ns x) (pid_ns p) = true).
Proof.
  split.
  - intros x r _ Hr p E. simpl in Hr. subst r. simpl in E. apply nth_error_In in E.
    unfold walked in E. apply in_flat_map in E. destruct E as [e [He Hp]].
    apply filter_In in He. apply in_map_iff in Hp. destruct Hp as [n [<- _]].
    exact (proj2 He).
  - exists (walk_at 0), (["a"], Some (default_of ns_root)). split; [exact I|].
    intros H. discriminate (H _ eq_refl).
Qed.

(* The locks that are released: the namespaces from that of the profile up to
   the root of the walk. *)
Definition contract_p_stop : Contract :=
  functional 4 "p_stop" (NsPath * option NsPath) (list NsPath)
    (fun x => match snd x with
              | Some n => map (fun k => firstn k n)
                  (rev (seq (S (length (fst x))) (length n - length (fst x)))) ++ [fst x]
              | None => [fst x]
              end)
    (varies_on _ ([], None) ([], Some ["a"]) (fun l => Nat.eqb (length l) 1)
       eq_refl eq_refl).

Definition contract_profile_depth : Contract :=
  functional 4 "profile_depth" (option PName) nat
    (fun p => match p with
              | Some n => length n
              | None => 0
              end)
    (varies_on _ None (Some ["a"]) (Nat.eqb 0) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* The files of the policy file system.                                *)

(* A slot for an entry: none, an error value, or an entry. *)
Inductive Slot : Type :=
  | SlNone
  | SlError
  | SlEntry (a : nat).

Definition cleared (l : list Slot) : list Slot :=
  map (fun s => match s with
                | SlEntry _ => SlNone
                | x => x
                end) l.

Definition has_entry (l : list Slot) : bool :=
  existsb (fun s => match s with
                    | SlEntry _ => true
                    | _ => false
                    end) l.

Definition contract_remove_rawdata_dents : Contract :=
  functional 4 "remove_rawdata_dents" (list Slot) (list Slot) cleared
    (varies_on _ [] [SlError] is_nil eq_refl eq_refl).

Definition contract___aafs_profile_migrate_dents : Contract :=
  functional 4 "__aafs_profile_migrate_dents" (list Slot) (list Slot * list Slot)
    (fun old => (map (fun _ => SlNone) old, old))
    (varies_on _ [SlEntry 1] [] (fun r => has_entry (snd r)) eq_refl eq_refl).

(* The raw data on a list, those that have a namespace: what is left. *)
Definition contract___aa_fs_remove_rawdata : Contract :=
  functional 4 "__aa_fs_remove_rawdata" (option nat * list Slot)
    (option nat * list Slot)
    (fun x => match fst x with
              | Some _ => (None, cleared (snd x))
              | None => x
              end)
    (varies_on _ (Some 1, [SlEntry 1]) (None, [SlEntry 1])
       (fun r => negb (has_entry (snd r))) eq_refl eq_refl).

Definition contract___aa_fs_list_remove_rawdata : Contract :=
  opaque 4 "__aa_fs_list_remove_rawdata".
Definition contract___aa_remove_rawdata_symlink_dents : Contract :=
  opaque 4 "__aa_remove_rawdata_symlink_dents".

(* What is asked for: the profile has raw data; its three links are there; and
   the first error of their creation. *)
Definition contract___aa_create_rawdata_symlink_dents : Contract :=
  functional 4 "__aa_create_rawdata_symlink_dents" (bool * bool * list Z) Z
    (fun x => if negb (fst (fst x)) || snd (fst x) then 0%Z else first_error (snd x))
    (varies_on _ (false, false, [e_nomem]) (true, false, [e_nomem]) (Z.eqb 0)
       eq_refl eq_refl).

(* A creation of several entries: the results of each. On the first failure
   what was made is removed again. *)
Definition made_or_undone (l : list Z) : Z * nat :=
  let e := first_error l in (e, if Z.eqb e 0 then length l else 0).

Lemma made_varies : exists x y, made_or_undone x <> made_or_undone y.
Proof.
  apply (varies_on made_or_undone [0%Z] [e_nomem] (fun r => Z.eqb (fst r) 0));
    reflexivity.
Qed.

Definition contract___aa_fs_create_rawdata : Contract :=
  functional 4 "__aa_fs_create_rawdata" (list Z) (Z * nat) made_or_undone made_varies.
Definition contract___aafs_ns_mkdir : Contract :=
  functional 4 "__aafs_ns_mkdir" (list Z) (Z * nat) made_or_undone made_varies.
Definition contract___aafs_profile_mkdir : Contract :=
  functional 4 "__aafs_profile_mkdir" (list Z) (Z * nat) made_or_undone made_varies.
Definition contract_entry_create_dir : Contract :=
  functional 4 "entry_create_dir" (list Z) (Z * nat) made_or_undone made_varies.

(* Here what was made before the failure stays. *)
Fixpoint made_before (l : list Z) : nat :=
  match l with
  | [] => 0
  | e :: r => if Z.eqb e 0 then S (made_before r) else 0
  end.

Definition contract___aafs_ns_mkdir_entries : Contract :=
  functional 4 "__aafs_ns_mkdir_entries" (list Z) (Z * nat)
    (fun l => (first_error l, made_before l))
    (varies_on _ [0%Z] [e_nomem] (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

Definition contract___aafs_ns_rmdir : Contract := opaque 4 "__aafs_ns_rmdir".
Definition contract___aafs_profile_rmdir : Contract := opaque 4 "__aafs_profile_rmdir".
Definition contract___aafs_setup_d_inode : Contract :=
  codes 4 "__aafs_setup_d_inode" 0 [-12]%Z.
Definition contract_aa_create_aafs : Contract := opaque 4 "aa_create_aafs".
Definition contract_aa_destroy_aafs : Contract := opaque 4 "aa_destroy_aafs".
Definition contract_aa_mk_null_file : Contract := opaque 4 "aa_mk_null_file".
Definition contract_aafs_create : Contract := opaque 4 "aafs_create".
Definition contract_aafs_create_dir : Contract := opaque 4 "aafs_create_dir".
Definition contract_aafs_create_file : Contract := opaque 4 "aafs_create_file".
Definition contract_create_profile_file : Contract := opaque 4 "create_profile_file".
Definition contract_aafs_evict : Contract := opaque 4 "aafs_evict".
Definition contract_aafs_free_inode : Contract := opaque 4 "aafs_free_inode".
Definition contract_apparmorfs_fill_super : Contract :=
  opaque 4 "apparmorfs_fill_super".
Definition contract_apparmorfs_get_tree : Contract := opaque 4 "apparmorfs_get_tree".
Definition contract_apparmorfs_init_fs_context : Contract :=
  codes 4 "apparmorfs_init_fs_context" 0 [].

(* What is removed: nothing for a null pointer or an error value, nothing when
   a directory is not empty. *)
Definition contract_aafs_remove : Contract :=
  functional 4 "aafs_remove" (Slot * bool) (option nat)
    (fun x => match fst x with
              | SlEntry a => if snd x then Some a else None
              | _ => None
              end)
    (varies_on _ (SlEntry 1, true) (SlNone, true) is_some eq_refl eq_refl).

(* The inode number is given as text. *)
Definition contract_aafs_show_path : Contract :=
  functional 4 "aafs_show_path" string string
    (fun ino => ("apparmorfs:[" ++ ino ++ "]")%string)
    (varies_on _ "1" "2" (String.eqb "apparmorfs:[1]") eq_refl eq_refl).

(* The text must fit in the local buffer of 32 bytes. *)
Definition contract_policy_readlink : Contract :=
  functional 4 "policy_readlink" string (option string)
    (fun ino => let s := ("apparmorfs:[" ++ ino ++ "]")%string in
                if Nat.ltb (String.length s) 32 then Some s else None)
    (varies_on _ "1" "12345678901234567890" is_some eq_refl eq_refl).

(* The slot of the profile, and the result of the creation. *)
Definition contract_create_symlink_dent : Contract :=
  functional 4 "create_symlink_dent" (option nat * (Z + nat)) (Z * option nat)
    (fun x => match fst x, snd x with
              | Some a, _ => (0%Z, Some a)
              | None, inr a => (0%Z, Some a)
              | None, inl e => (e, None)
              end)
    (varies_on _ (None, inr 1) (None, inl e_nomem) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl).

Definition contract_entry_create_file : Contract :=
  functional 4 "entry_create_file" (Z + nat) (Z * option nat)
    (fun x => match x with
              | inr a => (0%Z, Some a)
              | inl e => (e, None)
              end)
    (varies_on _ (inr 1) (inl e_nomem) (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

Definition contract_entry_remove_file : Contract :=
  functional 4 "entry_remove_file" (option nat) (list nat) frees frees_varies.

(* The entries of a directory that are there, its own last. *)
Definition contract_entry_remove_dir : Contract :=
  functional 4 "entry_remove_dir" (list (option nat) * option nat) (list nat)
    (fun x => flat_map frees (fst x) ++ frees (snd x))
    (varies_on _ ([], None) ([], Some 1) is_nil eq_refl eq_refl).

Definition contract_get_loaddata_common_ref : Contract :=
  functional 4 "get_loaddata_common_ref" (option Ref) (option Ref) ref_get
    ref_get_varies.
Definition contract_get_ns_common_ref : Contract :=
  functional 4 "get_ns_common_ref" (option Ref) (option Ref) ref_get ref_get_varies.
Definition contract_get_proxy_common_ref : Contract :=
  functional 4 "get_proxy_common_ref" (option Ref) (option Ref) ref_get ref_get_varies.
Definition contract_aa_put_common_ref : Contract :=
  functional 4 "aa_put_common_ref" (option Ref) (option nat * bool) ref_put
    ref_put_varies.
Definition contract_aa_get_common_ref : Contract :=
  functional 4 "aa_get_common_ref" nat nat S
    (varies_on _ 1 2 (Nat.eqb 2) eq_refl eq_refl).

(* The name without its first slashes and dots; a slash becomes a dot, a blank
   an underscore, and what is no letter, digit, dot, underscore or hyphen
   goes. *)
Definition code_of (c : Ascii.ascii) : nat := Ascii.nat_of_ascii c.

Definition between (a b n : nat) : bool := Nat.leb a n && Nat.leb n b.

Definition kept_char (c : Ascii.ascii) : bool :=
  let n := code_of c in
  between 48 57 n || between 65 90 n || between 97 122 n || Nat.eqb n 45 ||
  Nat.eqb n 46 || Nat.eqb n 95.

Fixpoint mangled (s : string) : string :=
  match s with
  | EmptyString => EmptyString
  | String c r =>
      let n := code_of c in
      if Nat.eqb n 47 then String (Ascii.ascii_of_nat 46) (mangled r)
      else if Nat.eqb n 32 || between 9 13 n
      then String (Ascii.ascii_of_nat 95) (mangled r)
      else if kept_char c then String c (mangled r) else mangled r
  end.

Fixpoint no_lead (s : string) : string :=
  match s with
  | String c r => if Nat.eqb (code_of c) 47 || Nat.eqb (code_of c) 46
                  then no_lead r else s
  | EmptyString => EmptyString
  end.

Definition contract_mangle_name : Contract :=
  functional 4 "mangle_name" string string (fun s => mangled (no_lead s))
    (varies_on _ "/usr/bin" "/etc" (String.eqb "usr.bin") eq_refl eq_refl).

Definition link_target (depth : nat) (dir file : string) : string :=
  (String.concat "" (repeat "../../" depth) ++ "raw_data/" ++ dir ++ "/" ++ file)%string.

Definition contract_gen_symlink_name : Contract :=
  relates 4 "gen_symlink_name" (nat * string * string) (Z + string) any_input
    (may_fail [inl e_nomem; inl e_nametoolong]
       (fun x => inr (link_target (fst (fst x)) (snd (fst x)) (snd x))))
    (may_fail_binds _ _ (0, "1", "abi") (0, "2", "abi")
       (fun r => match r with
                 | inr s => String.eqb s "raw_data/1/abi"
                 | inl _ => false
                 end) eq_refl eq_refl eq_refl).

(* The call has a dentry; the profile's depth and its raw data. *)
Definition raw_link (file : string) (x : bool * nat * option string) : Z + string :=
  if fst (fst x)
  then match snd x with
       | Some d => inr (link_target (snd (fst x)) d file)
       | None => inl e_noent
       end
  else inl e_child.

Definition is_link (r : Z + string) : bool :=
  match r with
  | inr _ => true
  | inl _ => false
  end.

Lemma raw_link_binds (file : string) :
  RelatesBinds any_input
    (may_fail [inl e_nomem; inl e_nametoolong] (raw_link file)).
Proof.
  apply (may_fail_binds _ _ (true, 1, Some "1") (true, 1, None) is_link);
    reflexivity.
Qed.

Definition contract_rawdata_get_link_abi : Contract :=
  relates 4 "rawdata_get_link_abi" (bool * nat * option string) (Z + string) any_input
    (may_fail [inl e_nomem; inl e_nametoolong] (raw_link "abi"))
    (raw_link_binds "abi").
Definition contract_rawdata_get_link_data : Contract :=
  relates 4 "rawdata_get_link_data" (bool * nat * option string) (Z + string) any_input
    (may_fail [inl e_nomem; inl e_nametoolong] (raw_link "raw_data"))
    (raw_link_binds "raw_data").
Definition contract_rawdata_get_link_sha256 : Contract :=
  relates 4 "rawdata_get_link_sha256" (bool * nat * option string) (Z + string)
    any_input (may_fail [inl e_nomem; inl e_nametoolong] (raw_link "sha256"))
    (raw_link_binds "sha256").

Definition base_post (x : string * (bool * nat * option string)) (r : Z + string)
    : Prop :=
  may_fail [inl e_nomem; inl e_nametoolong] (raw_link (fst x)) (snd x) r.

Lemma base_binds : RelatesBinds any_input base_post.
Proof.
  destruct (raw_link_binds "abi") as [a [b [a' [b' [_ [H1 [_ [H2 H3]]]]]]]].
  exists ("abi", a), b, ("abi", a'), b'. unfold any_input. auto.
Qed.

Definition contract_rawdata_get_link_base : Contract :=
  relates 4 "rawdata_get_link_base" (string * (bool * nat * option string))
    (Z + string) any_input base_post base_binds.

(* ro_view: what the current task may view, as the test for it reads it. ro_data: the
   data that the inode refers to: its namespace, whether it has a reference left, and
   whether it can be decompressed. The entry does not say that the namespace that the
   test is asked about is that of the data. *)
Record RawOpen : Type := {
  ro_view : ViewIn;
  ro_data_ns : NsPath;
  ro_live : bool;
  ro_inflates : bool }.

Definition raw_opened (x : RawOpen) : Z :=
  if negb (view_capable (ro_view x)) then e_acces
  else if negb (ro_live x) then e_noent
  else if ro_inflates x then 0%Z else e_inval.

(* A viewer inside a, who may view policy or not, and the data of a namespace. *)
Definition raw_of (root : bool) (n : NsPath) : RawOpen :=
  {| ro_view := view_by root ["a"]; ro_data_ns := n; ro_live := true;
     ro_inflates := true |}.

Definition contract_rawdata_open : Contract :=
  relates 4 "rawdata_open" RawOpen Z any_input (may_fail [e_nomem] raw_opened)
    (may_fail_binds _ _ (raw_of true ["a"]) (raw_of false ["a"]) (Z.eqb 0)
       eq_refl eq_refl eq_refl).

(* P28: the data that is opened is that of the namespace of the viewer or of one below
   it. A viewer inside a opens the data of the root. *)
Theorem rawdata_open_differs_p28 :
  Differs contract_rawdata_open
    (fun (x : RawOpen) (r : Z) =>
       r = 0%Z -> ns_below (vw_label_ns (ro_view x)) (ro_data_ns x) = true).
Proof.
  exists (raw_of true []), 0%Z. split; [exact I|]. split; [left; reflexivity|].
  intros H. discriminate (H eq_refl).
Qed.

(* The bytes from the position on, as many as asked. *)
Definition read_from (x : list nat * nat * nat) : list nat :=
  firstn (snd x) (skipn (snd (fst x)) (fst (fst x))).

Definition contract_rawdata_read : Contract :=
  relates 4 "rawdata_read" (list nat * nat * nat) (Z + list nat) any_input
    (may_fail [inl e_fault; inl e_inval] (fun x => inr (read_from x)))
    (may_fail_binds _ _ ([1], 0, 0) ([1], 0, 1)
       (fun r => match r with
                 | inr [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

Definition contract_rawdata_release : Contract := codes 4 "rawdata_release" 0 [].

(* The size with the header, and the largest size; None: it does not fit. *)
Definition contract_rawdata_f_data_alloc : Contract :=
  relates 4 "rawdata_f_data_alloc" (N * N * N) Z any_input
    (may_fail [e_nomem] (fun x => if N.ltb (snd x) (fst (fst x) + snd (fst x))
                                  then e_inval else 0%Z))
    (may_fail_binds _ _ (1%N, 1%N, 9%N) (9%N, 1%N, 9%N) (Z.eqb 0)
       eq_refl eq_refl eq_refl).

Definition contract_rawdata_f_data_free : Contract :=
  functional 4 "rawdata_f_data_free" (option nat) (list nat) frees frees_varies.

(* The call has a dentry; the namespace of the current task. The path goes on at the
   directory of that namespace, or the jump to it fails, with any error. *)
Definition policy_link_post (x : bool * NsPath) (r : Z + NsPath) : Prop :=
  if fst x then r = inr (snd x) \/ exists e, (e < 0)%Z /\ r = inl e
  else r = inl e_child.

Lemma policy_link_binds : RelatesBinds any_input policy_link_post.
Proof.
  exists (true, ["a"]), (inr ["a"]), (true, ["b"]), (inr ["b"]).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|[e [_ H]]]; discriminate.
Qed.

Definition contract_policy_get_link : Contract :=
  relates 4 "policy_get_link" (bool * NsPath) (Z + NsPath) any_input policy_link_post
    policy_link_binds.

(* P28: the link leads to the namespace of the task, never above it. *)
Theorem policy_link_implies_p28 :
  Implies contract_policy_get_link
    (fun (x : bool * NsPath) (r : Z + NsPath) =>
       forall n, r = inr n -> ns_below (snd x) n = true).
Proof.
  split.
  - intros [[|] c] r _ Hr n E; simpl in Hr; unfold policy_link_post in Hr; simpl in Hr;
      subst r; [|discriminate].
    destruct Hr as [H|[e [_ H]]]; [|discriminate]. injection H as ->.
    apply ns_below_refl.
  - exists (true, ["a"]), (inr []). split; [exact I|]. intros H.
    discriminate (H [] eq_refl).
Qed.

(* The list of the profiles: what the current task may view, as the test for it reads
   it. Which namespace is asked about is a part of that. *)
Definition list_opened (v : ViewIn) : Z := if view_capable v then 0%Z else e_acces.

Definition contract_profiles_open : Contract :=
  relates 4 "profiles_open" ViewIn Z any_input (may_fail [e_nomem] list_opened)
    (may_fail_binds _ _ (view_by true ["a"]) (view_by false ["a"]) (Z.eqb 0)
       eq_refl eq_refl eq_refl).

(* P28: the list is opened only for a task that sees the namespace. *)
Theorem profiles_open_implies_p28 :
  Implies contract_profiles_open
    (fun (x : ViewIn) (r : Z) => view_is_below x (Z.eqb r 0)).
Proof.
  split.
  - intros v r _ H E. apply Z.eqb_eq in E. subst r.
    destruct H as [H|[H|[]]]; [|discriminate]. unfold list_opened in H.
    destruct (view_capable v) eqn:F; [|discriminate].
    exact (proj1 view_capable_implies_p28 v true I (eq_sym F) eq_refl).
  - exists (view_by true []), 0%Z. split; [exact I|]. intros H.
    discriminate (H eq_refl).
Qed.
Definition contract_profiles_release : Contract := opaque 4 "profiles_release".

(* The revision of a namespace: that of the inode, or that of the task. *)
Definition contract_ns_revision_open : Contract :=
  relates 4 "ns_revision_open" (option NsPath * NsPath) (option NsPath) any_input
    (may_fail [None] (fun x => Some (match fst x with
                                     | Some n => n
                                     | None => snd x
                                     end)))
    (may_fail_binds _ _ (None, []) (None, ["a"])
       (fun r => match r with
                 | Some [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* The last value read, and the revision. *)
Definition contract_ns_revision_poll : Contract :=
  functional 4 "ns_revision_poll" (option (nat * nat)) bool
    (fun x => match x with
              | Some (l, r) => Nat.ltb l r
              | None => false
              end)
    (varies_on _ (Some (1, 2)) (Some (2, 2)) (fun b => b) eq_refl eq_refl).

(* The third part: the file does not block. A reader that waits is answered
   with a revision that differs from the last one, or is interrupted. *)
Definition revision_post (x : nat * nat * bool) (r : Z + nat) : Prop :=
  let '(l, v, nonblock) := x in
  match r with
  | inr n => n <> l /\ (l <> v -> n = v)
  | inl e => if Nat.eqb l v && nonblock then e = e_again
             else e = e_restartsys \/ e = e_fault
  end.

Lemma revision_binds : RelatesBinds any_input revision_post.
Proof.
  exists (1, 2, true), (inr 2), (2, 2, true), (inl e_again).
  split; [exact I|]. split; [split; [discriminate|reflexivity]|].
  split; [exact I|]. split; [reflexivity|]. intros [H _]. apply H. reflexivity.
Qed.

Definition contract_ns_revision_read : Contract :=
  relates 4 "ns_revision_read" (nat * nat * bool) (Z + nat) any_input revision_post
    revision_binds.
Definition contract_ns_revision_release : Contract :=
  codes 4 "ns_revision_release" 0 [].

(* The files of a profile. *)
Definition mode_name (m : PMode) : string :=
  match m with
  | PmEnforce => "enforce"
  | PmComplain => "complain"
  | PmKill => "kill"
  | PmUnconfined => "unconfined"
  | PmUser => "user"
  end.

Definition contract_seq_profile_mode_show : Contract :=
  functional 4 "seq_profile_mode_show" PMode string mode_name
    (varies_on _ PmEnforce PmKill (String.eqb "enforce") eq_refl eq_refl).
Definition contract_seq_profile_name_show : Contract :=
  functional 4 "seq_profile_name_show" (list string) string (fun n => last n "")
    (varies_on _ ["a"] ["b"] (String.eqb "a") eq_refl eq_refl).

(* The attachment text, whether there is an attachment machine, the name. *)
Definition contract_seq_profile_attach_show : Contract :=
  functional 4 "seq_profile_attach_show" (option string * bool * string) string
    (fun x => match fst (fst x) with
              | Some s => s
              | None => if snd (fst x) then "<unknown>" else snd x
              end)
    (varies_on _ (None, false, "a") (None, true, "a") (String.eqb "a")
       eq_refl eq_refl).

(* The bytes of a hash, None when there is none: the line shown. *)
Definition contract_seq_profile_hash_show : Contract :=
  functional 4 "seq_profile_hash_show" (option (list nat)) (option (list nat))
    (fun h => h)
    (varies_on _ (Some [1]) None is_some eq_refl eq_refl).
Definition contract_seq_rawdata_hash_show : Contract :=
  functional 4 "seq_rawdata_hash_show" (option (list nat)) (option (list nat))
    (fun h => h)
    (varies_on _ (Some [1]) None is_some eq_refl eq_refl).
Definition contract_seq_rawdata_abi_show : Contract :=
  functional 4 "seq_rawdata_abi_show" string string (fun s => ("v" ++ s)%string)
    (varies_on _ "7" "8" (String.eqb "v7") eq_refl eq_refl).
Definition contract_seq_rawdata_compressed_size_show : Contract :=
  functional 4 "seq_rawdata_compressed_size_show" N N (fun n => n)
    (varies_on _ 0%N 1%N (N.eqb 0) eq_refl eq_refl).
Definition contract_seq_rawdata_revision_show : Contract :=
  functional 4 "seq_rawdata_revision_show" Z Z (fun n => n)
    (varies_on _ 0%Z 1%Z (Z.eqb 0) eq_refl eq_refl).
Definition contract_seq_profile_open : Contract := opaque 4 "seq_profile_open".
Definition contract_seq_profile_release : Contract := opaque 4 "seq_profile_release".
Definition contract_seq_rawdata_release : Contract := opaque 4 "seq_rawdata_release".

(* The data has a reference left; then the result of the opening. *)
Definition contract_seq_rawdata_open : Contract :=
  functional 4 "seq_rawdata_open" (bool * Z) Z
    (fun x => if fst x then snd x else e_noent)
    (varies_on _ (true, 0%Z) (false, 0%Z) (Z.eqb 0) eq_refl eq_refl).

Definition contract_seq_ns_compress_max_show : Contract :=
  codes 4 "seq_ns_compress_max_show" 0 [].
Definition contract_seq_ns_compress_min_show : Contract :=
  codes 4 "seq_ns_compress_min_show" 0 [].

(* The values of the static files. *)
Inductive FileValue : Type :=
  | FvBool (b : bool)
  | FvString (s : string)
  | FvHex (digits : string)
  | FvOther.

Definition contract_aa_sfs_seq_show : Contract :=
  functional 4 "aa_sfs_seq_show" (option FileValue) (option string)
    (fun x => match x with
              | Some (FvBool b) => Some (yes_no b)
              | Some (FvString s) => Some s
              | Some (FvHex d) => Some ("0x" ++ d)%string
              | _ => None
              end)
    (varies_on _ (Some (FvBool true)) None is_some eq_refl eq_refl).
Definition contract_aa_sfs_seq_open : Contract := opaque 4 "aa_sfs_seq_open".

(* ------------------------------------------------------------------ *)
(* The parameters of the module.                                       *)

(* The module is enabled; it is initialized; the task may view, or manage,
   policy. *)
Record ParamGate : Type := {
  pg_enabled : bool;
  pg_initialized : bool;
  pg_capable : bool }.

Definition gate_code (g : ParamGate) : Z :=
  if negb (pg_enabled g) then e_inval
  else if pg_initialized g && negb (pg_capable g) then e_perm else 0%Z.

Definition open_gate : ParamGate :=
  {| pg_enabled := true; pg_initialized := true; pg_capable := true |}.
Definition shut_gate : ParamGate :=
  {| pg_enabled := true; pg_initialized := true; pg_capable := false |}.

(* A read: refused, or the value is given. *)
Definition param_read {A : Type} (x : ParamGate * A) : Z + A :=
  if Z.eqb (gate_code (fst x)) 0 then inr (snd x) else inl (gate_code (fst x)).

Definition is_value {A : Type} (r : Z + A) : bool :=
  match r with
  | inr _ => true
  | inl _ => false
  end.

Lemma param_read_varies {A : Type} (v : A) :
  exists x y, @param_read A x <> param_read y.
Proof. exists (open_gate, v), (shut_gate, v). discriminate. Qed.

Definition contract_param_get_aabool : Contract :=
  functional 4 "param_get_aabool" (ParamGate * bool) (Z + bool) param_read
    (param_read_varies true).
Definition contract_param_get_aalockpolicy : Contract :=
  functional 4 "param_get_aalockpolicy" (ParamGate * bool) (Z + bool) param_read
    (param_read_varies true).
Definition contract_param_get_aacompressionlevel : Contract :=
  functional 4 "param_get_aacompressionlevel" (ParamGate * Z) (Z + Z) param_read
    (param_read_varies 0%Z).
Definition contract_param_get_aauint : Contract :=
  functional 4 "param_get_aauint" (ParamGate * N) (Z + N) param_read
    (param_read_varies 0%N).
Definition contract_param_get_audit : Contract :=
  functional 4 "param_get_audit" (ParamGate * AudMode) (Z + AudMode) param_read
    (param_read_varies AmNormal).
Definition contract_param_get_mode : Contract :=
  functional 4 "param_get_mode" (ParamGate * PMode) (Z + string)
    (fun x => param_read (fst x, mode_name (snd x)))
    (varies_on _ (open_gate, PmKill) (shut_gate, PmKill) is_value eq_refl eq_refl).
Definition contract_param_get_debug : Contract :=
  functional 4 "param_get_debug" (ParamGate * string) (Z + string) param_read
    (param_read_varies "").
Definition contract_param_get_aaintbool : Contract :=
  functional 4 "param_get_aaintbool" Z bool (fun n => negb (Z.eqb n 0))
    (varies_on _ 1%Z 0%Z (fun b => b) eq_refl eq_refl).

(* A write: the value parsed from the text, None for one that is refused, and
   the value there. The result and the value after. *)
Definition param_write {A : Type} (x : ParamGate * option A * A) : Z * A :=
  let '(g, new, old) := x in
  if Z.eqb (gate_code g) 0
  then match new with
       | Some v => (0%Z, v)
       | None => (e_inval, old)
       end
  else (gate_code g, old).

Lemma param_write_varies {A : Type} (v : A) :
  exists x y, @param_write A x <> param_write y.
Proof. exists (open_gate, Some v, v), (shut_gate, Some v, v). discriminate. Qed.

Definition contract_param_set_aabool : Contract :=
  functional 4 "param_set_aabool" (ParamGate * option bool * bool) (Z * bool)
    param_write (param_write_varies true).
Definition contract_param_set_aalockpolicy : Contract :=
  functional 4 "param_set_aalockpolicy" (ParamGate * option bool * bool) (Z * bool)
    param_write (param_write_varies true).
Definition contract_param_set_audit : Contract :=
  functional 4 "param_set_audit" (ParamGate * option AudMode * AudMode) (Z * AudMode)
    param_write (param_write_varies AmNormal).
Definition contract_param_set_debug : Contract :=
  functional 4 "param_set_debug" (ParamGate * option N * N) (Z * N)
    param_write (param_write_varies 0%N).
Definition contract_param_set_mode : Contract :=
  functional 4 "param_set_mode" (ParamGate * option PMode * PMode) (Z * PMode)
    param_write (param_write_varies PmEnforce).

(* The parameters of the boot: enabled, initialized. *)
Definition boot_code (x : bool * bool) : Z :=
  if negb (fst x) then e_inval else if snd x then e_perm else 0%Z.

(* The value is clamped whether or not the text is a number. *)
Definition clamp (lo hi v : Z) : Z := Z.max lo (Z.min hi v).

Definition level_write (x : bool * bool * option Z * Z * (Z * Z)) : Z * Z :=
  let '(g, new, old, (lo, hi)) := x in
  if Z.eqb (boot_code g) 0
  then match new with
       | Some v => (0%Z, clamp lo hi v)
       | None => (e_inval, clamp lo hi old)
       end
  else (boot_code g, old).

Definition contract_param_set_aacompressionlevel : Contract :=
  functional 4 "param_set_aacompressionlevel"
    (bool * bool * option Z * Z * (Z * Z)) (Z * Z) level_write
    (varies_on _ (true, false, Some 3%Z, 1%Z, (0%Z, 9%Z))
       (true, true, Some 3%Z, 1%Z, (0%Z, 9%Z)) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl).

(* The last part: the least size of a path buffer. *)
Definition contract_param_set_aauint : Contract :=
  functional 4 "param_set_aauint" (bool * bool * option N * N * N) (Z * N)
    (fun x : bool * bool * option N * N * N =>
              let '(g, new, old, least) := x in
              if Z.eqb (boot_code g) 0
              then match new with
                   | Some v => (0%Z, N.max least v)
                   | None => (e_inval, N.max least old)
                   end
              else (boot_code g, old))
    (varies_on _ (true, false, Some 3%N, 1%N, 2%N) (true, true, Some 3%N, 1%N, 2%N)
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

Definition contract_param_set_aaintbool : Contract :=
  functional 4 "param_set_aaintbool" (bool * option bool * Z) (Z * Z)
    (fun x => if fst (fst x) then (e_perm, snd x)
              else match snd (fst x) with
                   | Some b => (0%Z, if b then 1%Z else 0%Z)
                   | None => (e_inval, snd x)
                   end)
    (varies_on _ (false, Some true, 0%Z) (true, Some true, 0%Z)
       (fun r => Z.eqb (fst r) 0) eq_refl eq_refl).

(* The task may manage policy; the module is enabled; then the result of the
   integer handler. *)
Definition contract_apparmor_dointvec : Contract :=
  functional 4 "apparmor_dointvec" (bool * bool * Z) Z
    (fun x => if negb (fst (fst x)) then e_perm
              else if negb (snd (fst x)) then e_inval else snd x)
    (varies_on _ (true, true, 0%Z) (false, true, 0%Z) (Z.eqb 0) eq_refl eq_refl).

Definition contract_val_table_find_ent : Contract :=
  functional 4 "val_table_find_ent" (list (string * N) * string * nat)
    (option (string * N))
    (fun x => find (fun e => String.eqb (fst e) (substring 0 (snd x) (snd (fst x))))
                (fst (fst x)))
    (varies_on _ ([("a", 1%N)], "a", 1) ([], "a", 1) is_some eq_refl eq_refl).

(* The names of the entries whose bits are all in the mask, whose bits are then
   taken away. *)
Fixpoint mask_words (l : list (string * N)) (m : N) : list string :=
  match l with
  | [] => []
  | (n, v) :: r =>
      if negb (N.eqb v 0) && N.eqb (N.land v m) v
      then n :: mask_words r (N.ldiff m v) else mask_words r m
  end.

Definition contract_val_mask_to_str : Contract :=
  functional 4 "val_mask_to_str" (list (string * N) * N) string
    (fun x => String.concat "," (mask_words (fst x) (snd x)))
    (varies_on _ ([("a", 1%N)], 1%N) ([("a", 1%N)], 0%N) (String.eqb "a")
       eq_refl eq_refl).

Definition contract_aa_print_debug_params : Contract :=
  functional 4 "aa_print_debug_params" (list (string * N) * N) string
    (fun x => if N.eqb (snd x) 0 then "N"
              else String.concat "," (mask_words (fst x) (snd x)))
    (varies_on _ ([("a", 1%N)], 0%N) ([("a", 1%N)], 1%N) (String.eqb "N")
       eq_refl eq_refl).

(* The pieces of the text, already split. *)
Definition contract_aa_parse_debug_params : Contract :=
  functional 4 "aa_parse_debug_params" (list (string * N) * list string) N
    (fun x => fold_right (fun w m =>
       match find (fun e => String.eqb (fst e) w) (fst x) with
       | Some e => N.lor (snd e) m
       | None => m
       end) 0%N (snd x))
    (varies_on _ ([("a", 1%N)], []) ([("a", 1%N)], ["a"]) (N.eqb 0) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Queries (C9).                                                       *)

Inductive QueryKind : Type :=
  | QkLabelView
  | QkLabelAll
  | QkData.

(* The word before the first null byte, None when there is none. A label query
   and a profile query are both made in view-only mode. *)
Definition query_kind (w : option string) : option QueryKind :=
  match w with
  | Some "profile" => Some QkLabelView
  | Some "label" => Some QkLabelView
  | Some "labelall" => Some QkLabelAll
  | Some "data" => Some QkData
  | _ => None
  end.

(* A write: the position, the count of bytes, the word that they begin with, and
   the result of the query, which is the length of its reply or an error. *)
Record WriteIn : Type := {
  wr_position : nat;
  wr_count : nat;
  wr_word : option string;
  wr_answer : QueryKind -> Z }.

(* The count of bytes written, or the error; and the size of the reply that the
   file then holds, None when what it held stays. *)
Definition write_query (x : WriteIn) : Z * option Z :=
  if negb (Nat.eqb (wr_position x) 0) then (e_spipe, None)
  else match query_kind (wr_word x) with
       | Some k => if Z.ltb (wr_answer x k) 0 then (wr_answer x k, None)
                   else (Z.of_nat (wr_count x), Some (wr_answer x k))
       | None => (e_inval, None)
       end.

Definition data_write (position : nat) : WriteIn :=
  {| wr_position := position; wr_count := 9; wr_word := Some "data";
     wr_answer := fun _ => 8%Z |}.

Definition contract_aa_write_access : Contract :=
  relates 9 "aa_write_access" WriteIn (Z * option Z) any_input
    (may_fail [(e_nomem, None); (e_fault, None); (e_fbig, None)] write_query)
    (may_fail_binds _ _ (data_write 0) (data_write 1) (fun r => Z.eqb 9 (fst r))
       eq_refl eq_refl eq_refl).

(* The rules of a profile for a query. qi_ignored: they do not mediate the class of the
   query, or it is that of D-Bus and the newer network class is not mediated. qi_found:
   the permissions that the query leads to, None when it matches nothing, or no machine
   is there to match it: they are then the null ones. *)
Record QueryIn : Type := {
  qi_mode : PMode;
  qi_audit : AudMode;
  qi_ignored : bool;
  qi_found : option AaPerms }.

(* None: the answer stays as it was. *)
Definition query_perms (x : QueryIn) : option AaPerms :=
  if mode_is (qi_mode x) PmUnconfined || qi_ignored x then None
  else Some (apply_modes (qi_mode x) (qi_audit x)
               match qi_found x with
               | Some ps => ps
               | None => null_perms
               end).

Definition query_as (m : PMode) : QueryIn :=
  {| qi_mode := m; qi_audit := AmNormal; qi_ignored := false;
     qi_found := Some null_perms |}.

(* What is accumulated: an unconfined profile leaves the set as it was, and so does one
   whose rules do not mediate the class. Of the masks only that of what is allowed is
   related. *)
Definition query_cb_post (x : QueryIn * AaPerms) (r : AaPerms) : Prop :=
  match query_perms (fst x) with
  | None => r = snd x
  | Some ps => forall p, pb_allow r p = pb_allow (accum false (snd x, ps)) p
  end.

Lemma query_cb_binds : RelatesBinds any_input query_cb_post.
Proof.
  exists (query_as PmUnconfined, all_perms), all_perms,
    (query_as PmEnforce, all_perms), null_perms.
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  split; [intros p; reflexivity|]. intros H.
  specialize (H PermR). discriminate.
Qed.

Definition contract_profile_query_cb : Contract :=
  relates 9 "profile_query_cb" (QueryIn * AaPerms) AaPerms any_input query_cb_post
    query_cb_binds.

(* One permission of the query, as a request that is made of the profile. *)
Definition query_ask (x : QueryIn) (p : Perm) : PermIn :=
  {| pi_mode := qi_mode x;
     pi_audit := qi_audit x;
     pi_perms := match qi_found x with
                 | Some ps => ps
                 | None => null_perms
                 end;
     pi_request := [p] |}.

(* P12: a class that is not mediated takes nothing out of the answer; where the class
   is mediated and no rule is found, what the system denies is not in the answer. *)
Definition p12_query (x : QueryIn * AaPerms) (r : AaPerms) : Prop :=
  forall p,
    let v := dc_verdict (decided (negb (qi_ignored (fst x))) (query_ask (fst x) p) p) in
    (v = VIgnored -> pb_allow r p = pb_allow (snd x) p) /\
    (qi_found (fst x) = None -> v = VDenied -> pb_allow r p = false).

Theorem query_cb_implies_p12 : Implies contract_profile_query_cb p12_query.
Proof.
  split.
  - intros [q s] r _ Hr p. simpl in Hr |- *. unfold query_cb_post, query_perms in Hr.
    simpl in Hr. split.
    + intros V. apply decided_ignored in V. apply negb_false_iff in V.
      rewrite V, orb_true_r in Hr. rewrite Hr. reflexivity.
    + intros F V. destruct (qi_ignored q) eqn:G;
        [exfalso; exact (decided_unmediated _ _ V)|].
      destruct (denied_why (query_ask q p) p (or_introl eq_refl) V) as [U _].
      simpl in U. rewrite F in Hr.
      destruct (qi_mode q); try (contradiction U; reflexivity); simpl in Hr;
        rewrite Hr; apply andb_false_r.
  - exists ({| qi_mode := PmEnforce; qi_audit := AmNormal; qi_ignored := true;
               qi_found := None |}, all_perms), null_perms.
    split; [exact I|]. intros H. destruct (H PermR) as [K _].
    discriminate (K eq_refl).
Qed.

(* P7: an unconfined profile takes nothing out of the answer. *)
Theorem query_cb_implies_p7 :
  Implies contract_profile_query_cb
    (fun (x : QueryIn * AaPerms) (r : AaPerms) =>
       label_unconfined [as_profile true (query_ask (fst x) PermR)] = true ->
       forall p, pb_allow r p = pb_allow (snd x) p).
Proof.
  split.
  - intros [q s] r _ Hr U p. apply unconfined_mode in U. simpl in Hr, U |- *.
    unfold query_cb_post, query_perms in Hr. simpl in Hr. rewrite U in Hr. simpl in Hr.
    rewrite Hr. reflexivity.
  - exists (query_as PmUnconfined, all_perms), null_perms. split; [exact I|].
    intros H. discriminate (H eq_refl PermR).
Qed.

(* A label query: well formed, the error of the parse of the label, and each
   profile with whether it is in the scope of the label's namespace. *)
Record LabelQuery : Type := {
  lq_formed : bool;
  lq_parse : Z;
  lq_view : bool;
  lq_profiles : list (bool * QueryIn) }.

(* The permission is in the answer only if every profile asked gives it: the answers are
   accumulated from all the permissions, and a denied one is taken out of what is
   allowed. *)
Definition query_post (x : LabelQuery) (r : Z + PSet) : Prop :=
  match r with
  | inl e => (lq_formed x = false /\ e = e_inval) \/
             (lq_formed x = true /\ e = lq_parse x /\ e <> 0%Z)
  | inr allow => lq_formed x = true /\ lq_parse x = 0%Z /\
      forall p, allow p = true ->
        forall scoped q ps, In (scoped, q) (lq_profiles x) ->
          scoped = true \/ lq_view x = false ->
          query_perms q = Some ps -> pb_allow ps p = true /\ pb_deny ps p = false
  end.

Lemma query_binds : RelatesBinds any_input query_post.
Proof.
  exists {| lq_formed := false; lq_parse := 0; lq_view := true; lq_profiles := [] |},
    (inl e_inval),
    {| lq_formed := true; lq_parse := 0; lq_view := true; lq_profiles := [] |},
    (inr every_perm).
  split; [exact I|]. split; [left; split; reflexivity|]. split; [exact I|]. split.
  - split; [reflexivity|]. split; [reflexivity|]. intros p _ s q ps [].
  - intros [[H _]|[_ [H _]]]; discriminate.
Qed.

Definition contract_query_label : Contract :=
  relates 9 "query_label" LabelQuery (Z + PSet) any_input query_post query_binds.

(* P8 for the answer: a permission is in it only if no profile of the label denies it. *)
Definition query_gives (q : QueryIn) (p : Perm) : Prop :=
  dc_verdict (decided (negb (qi_ignored q)) (query_ask q p) p) <> VDenied.

Definition query_p8 (x : LabelQuery) (r : Z + PSet) : Prop :=
  forall allow, r = inr allow -> forall p, allow p = true ->
    forall e, In e (lq_profiles x) -> query_gives (snd e) p.

(* It is so when every profile is asked: not in view-only mode, or with every profile in
   the scope of the label's namespace. *)
Lemma query_all_asked (x : LabelQuery) (r : Z + PSet) :
  (forall e, In e (lq_profiles x) -> fst e = true \/ lq_view x = false) ->
  query_post x r -> query_p8 x r.
Proof.
  intros A H allow -> p Hp [s q] Hin K. destruct H as [_ [_ H]].
  specialize (H p Hp s q). simpl in K. destruct (qi_ignored q) eqn:G;
    [exact (decided_unmediated _ _ K)|].
  destruct (denied_why (query_ask q p) p (or_introl eq_refl) K) as [U W].
  simpl in U, W. unfold query_perms in H. rewrite G in H.
  destruct (qi_mode q); try (contradiction U; reflexivity); simpl in H;
    destruct (H _ Hin (A _ Hin) eq_refl) as [H1 H2]; simpl in H1, H2;
    destruct W as [W|[W _]]; congruence.
Qed.

(* In view-only mode a profile out of the scope of the label's namespace is not asked,
   and what it denies can be in the answer. *)
Theorem query_label_differs_p8 : Differs contract_query_label query_p8.
Proof.
  exists {| lq_formed := true; lq_parse := 0; lq_view := true;
            lq_profiles := [(false, query_as PmEnforce)] |}, (inr every_perm).
  split; [exact I|]. split.
  - split; [reflexivity|]. split; [reflexivity|].
    intros p _ s q ps [E|[]] [S|S]; [|discriminate]. injection E as <- _. discriminate.
  - intros H. apply (H every_perm eq_refl PermR eq_refl _ (or_introl eq_refl)).
    reflexivity.
Qed.

(* A data query: well formed with room for the header, the parse, and the
   entry of each confined profile. *)
Record DataQuery : Type := {
  dq_formed : bool;
  dq_parse : Z;
  dq_room : nat;
  dq_blocks : list (list nat) }.

(* Two counters of four bytes, then a length of four bytes and the bytes of
   each entry. *)
Definition data_size (l : list (list nat)) : nat :=
  8 + list_sum (map (fun b => 4 + length b) l).

Definition data_answer (x : DataQuery) : Z + list (list nat) :=
  if negb (dq_formed x) || Nat.ltb (dq_room x) 8 then inl e_inval
  else if negb (Z.eqb (dq_parse x) 0) then inl (dq_parse x)
  else if Nat.ltb (dq_room x) (data_size (dq_blocks x)) then inl e_inval
  else inr (dq_blocks x).

Definition data_query (room : nat) : DataQuery :=
  {| dq_formed := true; dq_parse := 0; dq_room := room; dq_blocks := [[1]] |}.

Definition contract_query_data : Contract :=
  relates 9 "query_data" DataQuery (Z + list (list nat)) any_input
    (may_fail [inl e_nomem] data_answer)
    (may_fail_binds _ _ (data_query 64) (data_query 8) is_value
       eq_refl eq_refl eq_refl).

(* The size and the limit. *)
Definition contract_multi_transaction_new : Contract :=
  relates 9 "multi_transaction_new" (nat * nat) (Z + nat) any_input
    (may_fail [inl e_nomem; inl e_fault]
       (fun x => if Nat.ltb (pred (snd x)) (fst x) then inl e_fbig else inr (fst x)))
    (may_fail_binds _ _ (1, 9) (9, 9) is_value eq_refl eq_refl eq_refl).

Definition contract_multi_transaction_read : Contract :=
  relates 9 "multi_transaction_read" (option (list nat) * nat * nat) (Z + list nat)
    any_input
    (may_fail [inl e_fault; inl e_inval]
       (fun x => match fst (fst x) with
                 | Some l => inr (read_from (l, snd (fst x), snd x))
                 | None => inr []
                 end))
    (may_fail_binds _ _ (None, 0, 1) (Some [1], 0, 1)
       (fun r => match r with
                 | inr [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* The transaction that was there is released; the new one takes its place. *)
Definition contract_multi_transaction_set : Contract :=
  functional 9 "multi_transaction_set" (option Ref * (nat * nat))
    ((nat * nat) * (option nat * bool))
    (fun x => (snd x, ref_put (fst x)))
    (varies_on _ (None, (1, 5)) (None, (2, 5)) (fun r => Nat.eqb (fst (fst r)) 1)
       eq_refl eq_refl).

Definition contract_multi_transaction_release : Contract :=
  codes 9 "multi_transaction_release" 0 [].
Definition contract_multi_transaction_kref : Contract :=
  opaque 9 "multi_transaction_kref".
Definition contract_get_multi_transaction : Contract :=
  functional 9 "get_multi_transaction" (option Ref) (option Ref) ref_get
    ref_get_varies.
Definition contract_put_multi_transaction : Contract :=
  functional 9 "put_multi_transaction" (option Ref) (option nat * bool) ref_put
    ref_put_varies.
