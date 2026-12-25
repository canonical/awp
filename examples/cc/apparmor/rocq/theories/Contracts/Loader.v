(* The policy loader (C3): the tree of profiles, its lookups, the load, the
   replacement and the removal of profiles, and who may ask for them. *)
From Stdlib Require Import String List Arith Bool ZArith NArith Lia.
From AppArmor Require Import Cleanroom DataModel MatchEngine PolicyLoader.
From AppArmor Require Import Contracts.Base Contracts.Hooks Contracts.Perms Contracts.Match.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Lookups in the tree of profiles.                                    *)

(* The profiles of a namespace by their hierarchical name, given as the list
   of its components: the address of each. A name is reached through its
   ancestors. *)
Definition Tree : Type := list string -> option nat.

Definition name_dec (a b : list string) : {a = b} + {a <> b} :=
  list_eq_dec string_dec a b.

Definition tree_of (l : list (list string)) : Tree :=
  fun n => if in_dec name_dec n l then Some 1 else None.

(* The proper prefixes of a name, the empty one left out. *)
Definition above (n : list string) : list (list string) :=
  map (fun k => firstn k n) (seq 1 (pred (length n))).

Definition reached (t : Tree) (n : list string) : bool :=
  forallb (fun a => is_some (t a)) (above n).

(* The same tree, each profile with the count of its references. *)
Definition RefTree : Type := list string -> option Ref.

Definition ref_tree_of (l : list (list string)) (n : nat) : RefTree :=
  fun m => if in_dec name_dec m l then Some (1, n) else None.

(* An empty last component names nothing. The profile is given as it is found: no
   reference is taken, and its count is not looked at. *)
Definition find_name (x : RefTree * list string) : option Ref :=
  if reached (fun n => option_map fst (fst x n)) (snd x) &&
     negb (String.eqb (last (snd x) "") "")
  then fst x (snd x) else None.

Definition contract___lookup_profile : Contract :=
  functional 3 "__lookup_profile" (RefTree * list string) (option Ref) find_name
    (varies_on _ (ref_tree_of [["a"]] 1, ["a"]) (ref_tree_of [] 1, ["a"]) is_some
       eq_refl eq_refl).

Definition contract___lookupn_profile : Contract :=
  functional 3 "__lookupn_profile" (RefTree * list string) (option Ref) find_name
    (varies_on _ (ref_tree_of [["a"]] 1, ["a"]) (ref_tree_of [] 1, ["a"]) is_some
       eq_refl eq_refl).

(* P26: what a lockless lookup gives had a reference left. Here a profile whose last
   reference was dropped, and which is still in the tree, is given too. *)
Definition named_was_live (x : RefTree * list string) (r : option Ref) : Prop :=
  forall a n, r = Some (a, n) -> exists k, fst x (snd x) = Some (a, S k).

Theorem lookupn_name_differs_p26 : Differs contract___lookupn_profile named_was_live.
Proof.
  exists (ref_tree_of [["a"]] 0, ["a"]), (Some (1, 0)). split; [exact I|].
  split; [reflexivity|]. intros H. destruct (H 1 0 eq_refl) as [k E]. discriminate.
Qed.

Theorem lookup_name_differs_p26 : Differs contract___lookup_profile named_was_live.
Proof. exact lookupn_name_differs_p26. Qed.

(* The name of the parent, the empty one for the namespace itself; None when an
   ancestor is missing. *)
Definition find_parent (x : Tree * list string) : option (list string) :=
  if reached (fst x) (snd x) then Some (removelast (snd x)) else None.

Definition contract___lookup_parent : Contract :=
  functional 3 "__lookup_parent" (Tree * list string) (option (list string))
    find_parent
    (varies_on _ (tree_of [["a"]], ["a"; "b"]) (tree_of [], ["a"; "b"]) is_some
       eq_refl eq_refl).

(* P22: the parent that is given exists. *)
Definition parent_found (x : Tree * list string) (r : option (list string)) : Prop :=
  forall p, r = Some p -> p <> [] -> fst x p <> None.

Lemma removelast_above (n : list string) :
  removelast n <> [] -> In (removelast n) (above n).
Proof.
  intros H. unfold above. apply in_map_iff. exists (pred (length n)).
  destruct n as [|a [|b l]]; [contradiction|contradiction|].
  split; [symmetry; apply removelast_firstn_len|]. apply in_seq. simpl. lia.
Qed.

Theorem lookup_parent_implies_p22 : Implies contract___lookup_parent parent_found.
Proof.
  split.
  - intros [t n] r _ Hr p Hp Hn. simpl in Hr, Hp. subst r. unfold find_parent in Hp.
    simpl in Hp. destruct (reached t n) eqn:E; [|discriminate].
    injection Hp as <-. unfold reached in E. rewrite forallb_forall in E.
    specialize (E _ (removelast_above n Hn)). simpl.
    destruct (t (removelast n)); [discriminate|discriminate E].
  - exists (tree_of [], ["a"; "b"]), (Some ["a"]). split; [exact I|]. intros H.
    apply (H ["a"] eq_refl); [discriminate|reflexivity].
Qed.

(* Placeholders are made for the ancestors that are missing: the parent, and
   the names made. *)
Definition make_parents (x : Tree * list string)
    : option (list string * list (list string)) :=
  Some (removelast (snd x),
        filter (fun a => negb (is_some (fst x a))) (above (snd x))).

Definition contract___create_missing_ancestors : Contract :=
  relates 3 "__create_missing_ancestors" (Tree * list string)
    (option (list string * list (list string))) any_input
    (may_fail [None] make_parents)
    (may_fail_binds _ _ (tree_of [["a"]], ["a"; "b"]) (tree_of [], ["a"; "b"])
       (fun r => match r with
                 | Some (_, []) => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

Definition parent_was_there (x : Tree * list string)
    (r : option (list string * list (list string))) : Prop :=
  forall p made, r = Some (p, made) -> p <> [] -> fst x p <> None.

Theorem missing_ancestors_differs_p22 :
  Differs contract___create_missing_ancestors parent_was_there.
Proof.
  exists (tree_of [], ["a"; "b"]), (Some (["a"], [["a"]])).
  split; [exact I|]. split; [left; reflexivity|]. intros H.
  apply (H ["a"] _ eq_refl); [discriminate|reflexivity].
Qed.

(* The new profiles of a set, by number, and the number of the one whose parent
   is looked for. *)
Fixpoint find_in_set (l : list (nat * list string)) (own : nat) (p : list string)
    : option nat :=
  match l with
  | [] => None
  | (i, n) :: r =>
      if negb (Nat.eqb i own) && (if name_dec n p then true else false)
      then Some i else find_in_set r own p
  end.

Definition contract___list_lookup_parent : Contract :=
  functional 3 "__list_lookup_parent" (list (nat * list string) * nat * list string)
    (option nat)
    (fun x => match removelast (snd x) with
              | [] => None
              | p => find_in_set (fst (fst x)) (snd (fst x)) p
              end)
    (varies_on _ ([(1, ["a"])], 2, ["a"; "b"]) ([(2, ["a"])], 2, ["a"; "b"]) is_some
       eq_refl eq_refl).

(* P22: the parent that is given is a profile of the set, other than the one
   whose parent is looked for, and has the name of the parent. *)
Definition parent_in_set (x : list (nat * list string) * nat * list string)
    (r : option nat) : Prop :=
  forall i, r = Some i -> i <> snd (fst x) /\ In (i, removelast (snd x)) (fst (fst x)).

Lemma find_in_set_in (l : list (nat * list string)) (own i : nat) (p : list string) :
  find_in_set l own p = Some i -> i <> own /\ In (i, p) l.
Proof.
  induction l as [|[j n] l IH]; simpl; [discriminate|].
  destruct (Nat.eqb_spec j own) as [_|E]; simpl; [intros H; destruct (IH H); auto|].
  destruct (name_dec n p) as [->|_]; [|intros H; destruct (IH H); auto].
  intros H. injection H as <-. auto.
Qed.

Theorem list_parent_implies_p22 : Implies contract___list_lookup_parent parent_in_set.
Proof.
  split.
  - intros [[l own] n] r _ Hr i Hi. simpl in Hr. subst r. simpl.
    destruct (removelast n) as [|a t] eqn:E; [discriminate|].
    exact (find_in_set_in l own i (a :: t) Hi).
  - exists ([], 2, ["a"; "b"]), (Some 1). split; [exact I|]. intros H.
    destruct (H 1 eq_refl) as [_ []].
Qed.

(* The first object of a list with a name. *)
Fixpoint first_named {A : Type} (l : list (string * A)) (n : string) : option A :=
  match l with
  | [] => None
  | (m, a) :: r => if String.eqb m n then Some a else first_named r n
  end.

(* Each object with the count of its references, which is not looked at: the object is
   given as it is found, and no reference is taken. *)
Definition by_name (x : list (string * Ref) * string) : option Ref :=
  first_named (fst x) (snd x).

(* The name is the first characters of a string. *)
Definition by_prefix (x : list (string * Ref) * string * nat) : option Ref :=
  first_named (fst (fst x)) (substring 0 (snd x) (snd (fst x))).

Definition contract___policy_find : Contract :=
  functional 3 "__policy_find" (list (string * Ref) * string) (option Ref) by_name
    (varies_on _ ([("a", (1, 1))], "a") ([], "a") is_some eq_refl eq_refl).

Definition contract___find_child : Contract :=
  functional 3 "__find_child" (list (string * Ref) * string) (option Ref) by_name
    (varies_on _ ([("a", (1, 1))], "a") ([], "a") is_some eq_refl eq_refl).

Definition contract___policy_strn_find : Contract :=
  functional 3 "__policy_strn_find" (list (string * Ref) * string * nat) (option Ref)
    by_prefix
    (varies_on _ ([("a", (1, 1))], "ab", 1) ([("a", (1, 1))], "ab", 2) is_some
       eq_refl eq_refl).

Definition contract___strn_find_child : Contract :=
  functional 3 "__strn_find_child" (list (string * Ref) * string * nat) (option Ref)
    by_prefix
    (varies_on _ ([("a", (1, 1))], "ab", 1) ([("a", (1, 1))], "ab", 2) is_some
       eq_refl eq_refl).

(* The children of a name, each with its count: the lookup goes on while the
   child found has none. *)
Definition find_child_post (x : list (string * Ref) * string) (r : option Ref)
    : Prop :=
  match r with
  | Some (a, n) => exists k, n = S (S k) /\ In (snd x, (a, S k)) (fst x)
  | None => forall a k, ~ In (snd x, (a, S k)) (fst x)
  end.

Lemma find_child_binds : RelatesBinds any_input find_child_post.
Proof.
  exists ([("a", (1, 1))], "a"), (Some (1, 2)), ([], "a"), None.
  split; [exact I|]. split; [exists 0; split; [reflexivity|left; reflexivity]|].
  split; [exact I|]. split; [intros a k H; destruct H|].
  intros [k [_ H]]. destruct H.
Qed.

Definition contract_aa_find_child : Contract :=
  relates 3 "aa_find_child" (list (string * Ref) * string) (option Ref) any_input
    find_child_post find_child_binds.

(* P26: what a lockless lookup gives had a reference left. *)
Definition child_was_live (x : list (string * Ref) * string) (r : option Ref) : Prop :=
  forall a n, r = Some (a, n) -> exists k, In (snd x, (a, S k)) (fst x).

Theorem find_child_implies_p26 : Implies contract_aa_find_child child_was_live.
Proof.
  split.
  - intros x r _ H a n E. simpl in H, E. subst r. destruct H as [k [_ H]]. eauto.
  - exists ([], "a"), (Some (1, 2)). split; [exact I|]. intros H.
    destruct (H 1 2 eq_refl) as [k []].
Qed.

(* The lookups in a list give an object whose last reference was dropped too, as long
   as it is on the list. *)
Theorem find_unreferenced_differs_p26 : Differs contract___find_child child_was_live.
Proof.
  exists ([("a", (1, 0))], "a"), (Some (1, 0)). split; [exact I|].
  split; [reflexivity|]. intros H.
  destruct (H 1 0 eq_refl) as [k [E|[]]]. discriminate.
Qed.

Theorem policy_find_differs_p26 : Differs contract___policy_find child_was_live.
Proof. exact find_unreferenced_differs_p26. Qed.

(* The same for the first characters of a string. *)
Definition prefix_was_live (x : list (string * Ref) * string * nat) (r : option Ref)
    : Prop :=
  child_was_live (fst (fst x), substring 0 (snd x) (snd (fst x))) r.

Theorem strn_find_child_differs_p26 : Differs contract___strn_find_child prefix_was_live.
Proof.
  exists ([("a", (1, 0))], "a", 1), (Some (1, 0)). split; [exact I|].
  split; [reflexivity|]. intros H.
  destruct (H 1 0 eq_refl) as [k [E|[]]]. discriminate.
Qed.

Theorem policy_strn_find_differs_p26 :
  Differs contract___policy_strn_find prefix_was_live.
Proof. exact strn_find_child_differs_p26. Qed.

(* The result of the lookup of a name in a namespace: a profile, or its
   unconfined profile. *)
Inductive FoundIn : Type :=
  | FiProfile (a : nat)
  | FiUnconfined.

(* The profiles of the namespace by their hierarchical names, each with its
   count; the name, and the number of its characters that are looked at. The
   lookup goes on while the profile found has no reference left. Any first
   characters of the word unconfined stand for the unconfined profile. *)
Definition LookupIn : Type := (list (string * Ref) * string * nat)%type.

Definition asked_name (x : LookupIn) : string := substring 0 (snd x) (snd (fst x)).

Inductive FoundRef : Type :=
  | FrProfile (r : Ref)
  | FrUnconfined.

Definition says_unconfined (x : LookupIn) : bool :=
  String.eqb (asked_name x) (substring 0 (snd x) "unconfined").

Definition no_live_named (x : LookupIn) : Prop :=
  forall a k, ~ In (asked_name x, (a, S k)) (fst (fst x)).

Definition lookupn_post (x : LookupIn) (r : option FoundRef) : Prop :=
  match r with
  | Some (FrProfile (a, n)) =>
      exists k, n = S (S k) /\ In (asked_name x, (a, S k)) (fst (fst x))
  | Some FrUnconfined => no_live_named x /\ says_unconfined x = true
  | None => no_live_named x /\ says_unconfined x = false
  end.

Lemma lookupn_binds : RelatesBinds any_input lookupn_post.
Proof.
  exists ([("a", (1, 1))], "a", 1), (Some (FrProfile (1, 2))), ([], "a", 1), None.
  split; [exact I|]. split; [exists 0; split; [reflexivity|left; reflexivity]|].
  split; [exact I|]. split; [split; [intros a k []|reflexivity]|].
  intros [k [_ []]].
Qed.

Definition contract_aa_lookupn_profile : Contract :=
  relates 3 "aa_lookupn_profile" LookupIn (option FoundRef) any_input lookupn_post
    lookupn_binds.

Theorem lookupn_profile_implies_p26 :
  Implies contract_aa_lookupn_profile
    (fun (x : LookupIn) (r : option FoundRef) =>
       forall a n, r = Some (FrProfile (a, n)) ->
         exists k, In (asked_name x, (a, S k)) (fst (fst x))).
Proof.
  split.
  - intros x r _ H a n E. simpl in H, E. subst r. destruct H as [k [_ H]]. eauto.
  - exists ([], "a", 1), (Some (FrProfile (1, 2))). split; [exact I|]. intros H.
    destruct (H 1 2 eq_refl) as [k []].
Qed.

(* The two parts of a name: the namespace, whether it exists; the profile, and
   what its lookup gives there. *)
Record FqLookup : Type := {
  fq_ns : option bool;
  fq_profile : option (option FoundIn) }.

Definition fq_result (x : FqLookup) : option FoundIn :=
  match fq_ns x with
  | Some false => None
  | _ => match fq_profile x with
         | Some r => r
         | None => Some FiUnconfined
         end
  end.

Definition contract_aa_fqlookupn_profile : Contract :=
  functional 3 "aa_fqlookupn_profile" FqLookup (option FoundIn) fq_result
    (varies_on _ {| fq_ns := None; fq_profile := None |}
       {| fq_ns := Some false; fq_profile := None |} is_some eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Names.                                                              *)

Definition space_char (c : Ascii.ascii) : bool :=
  match Ascii.nat_of_ascii c with
  | 32 | 9 | 10 | 11 | 12 | 13 => true
  | _ => false
  end.

Fixpoint left_trim (s : string) : string :=
  match s with
  | EmptyString => EmptyString
  | String c r => if space_char c then left_trim r else s
  end.

Definition not_empty (s : string) : option string :=
  if String.eqb s "" then None else Some s.

Definition from (n : nat) (s : string) : string :=
  substring n (String.length s - n) s.

(* The namespace name and the profile name. *)
Definition split_fqname (s : string) : option string * option string :=
  let t := left_trim s in
  if String.prefix ":" t
  then
    let u := left_trim (from 1 t) in
    if String.eqb u "" then (None, None)
    else match String.index 0 ":" u with
         | None => (Some u, None)
         | Some i =>
             let v := from (S i) u in
             (not_empty (substring 0 i u),
              not_empty (left_trim (if String.prefix "//" v then from 2 v else v)))
         end
  else (None, not_empty t).

Definition contract_aa_splitn_fqname : Contract :=
  functional 3 "aa_splitn_fqname" (string * nat) (option string * option string)
    (fun x => split_fqname (substring 0 (snd x) (fst x)))
    (varies_on _ (":n:a", 4) ("a", 1) (fun r => is_some (fst r)) eq_refl eq_refl).

(* None when only spaces are met. *)
Definition contract_skipn_spaces : Contract :=
  functional 3 "skipn_spaces" (string * nat) (option string)
    (fun x => not_empty (left_trim (substring 0 (snd x) (fst x))))
    (varies_on _ (" a", 2) (" a", 1) is_some eq_refl eq_refl).

(* The name relative to which the lookup is made: the base label for a name
   that begins with a colon, the current base otherwise. *)
Definition contract_fqlookupn_profile : Contract :=
  functional 3 "fqlookupn_profile" (string * option nat * option nat) (option nat)
    (fun x => if String.prefix ":" (left_trim (fst (fst x)))
              then snd (fst x) else snd x)
    (varies_on _ (":n:a", Some 1, None) ("a", Some 1, None) is_some eq_refl eq_refl).

Fixpoint right_trim (s : string) : string :=
  match s with
  | EmptyString => EmptyString
  | String c r =>
      let t := right_trim r in
      if space_char c && String.eqb t "" then EmptyString else String c t
  end.

(* What is left after the last double slash: each step goes past the first one of what
   is left, and the length of the text bounds their number. *)
Fixpoint past_slashes (steps : nat) (s : string) : string :=
  match steps with
  | O => s
  | S n => match String.index 0 "//" s with
           | Some i => past_slashes n (from (i + 2) s)
           | None => s
           end
  end.

(* The spaces around the name are dropped first. *)
Definition base_name (s : string) : string :=
  let t := left_trim (right_trim s) in past_slashes (String.length t) t.

Definition contract_basename : Contract :=
  functional 3 "basename" string string base_name
    (varies_on _ " a//b " "a" (String.eqb "b") eq_refl eq_refl).

Definition contract_aa_strneq : Contract :=
  functional 3 "aa_strneq" (string * string * nat) bool
    (fun x => String.eqb (fst (fst x)) (substring 0 (snd x) (snd (fst x))))
    (varies_on _ ("a", "ab", 1) ("a", "ab", 2) (fun b => b) eq_refl eq_refl).

(* None: no memory; the full name, and its last component. The function above, which
   finds it, drops the spaces at the end of the full name in place. *)
Definition contract_aa_policy_init : Contract :=
  relates 3 "aa_policy_init" (option string * string) (option (string * string))
    any_input
    (may_fail [None] (fun x =>
       let n := match fst x with
                | Some p => (p ++ "//" ++ snd x)%string
                | None => snd x
                end in
       Some (right_trim n, base_name n)))
    (may_fail_binds _ _ (None, "a") (None, "b")
       (fun r => match r with
                 | Some (n, _) => String.eqb n "a"
                 | None => false
                 end) eq_refl eq_refl eq_refl).

(* The name of the new profile is that of the old one; the counts of the two
   strings. *)
Definition contract_share_name : Contract :=
  functional 3 "share_name" (list string * list string * nat * nat)
    (list string * nat * nat)
    (fun x => (fst (fst (fst x)), S (snd (fst x)), pred (snd x)))
    (varies_on _ (["a"], ["a"], 1, 1) (["a"], ["a"], 2, 1)
       (fun r => Nat.eqb (snd (fst r)) 2) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Counts of profiles and of the objects of the loader.                *)

(* P26 for a lookup that takes its reference: the object had one left. *)
Definition was_live (x r : option Ref) : Prop :=
  forall a n, r = Some (a, n) -> exists k, x = Some (a, S k).

Lemma get_live_was_live (x : option Ref) : was_live x (ref_get_live x).
Proof.
  intros a n H. destruct x as [[b [|k]]|]; try discriminate.
  injection H as <- _. eauto.
Qed.

Lemma not_live : ~ was_live (Some (1, 0)) (Some (1, 1)).
Proof. intros H. destruct (H 1 1 eq_refl) as [k E]. discriminate. Qed.

Definition contract_aa_get_profile : Contract :=
  functional 3 "aa_get_profile" (option Ref) (option Ref) ref_get ref_get_varies.

Definition contract_aa_get_profile_not0 : Contract :=
  functional 3 "aa_get_profile_not0" (option Ref) (option Ref) ref_get_live
    ref_get_live_varies.

Theorem get_profile_not0_implies_p26 : Implies contract_aa_get_profile_not0 was_live.
Proof.
  split; [intros x r _ ->; apply get_live_was_live|].
  exists (Some (1, 0)), (Some (1, 1)). split; [exact I|exact not_live].
Qed.

(* The location, as what it holds at each read of the loop: a profile whose count
   is zero is read past. That the loop ends is the assumption of the entry. *)
Definition contract_aa_get_profile_rcu : Contract :=
  relates 3 "aa_get_profile_rcu" (list (option Ref)) (option Ref) loop_ends loop_post
    loop_binds.

Theorem get_profile_rcu_implies_p26 : Implies contract_aa_get_profile_rcu read_live.
Proof.
  split; [intros l r _ ->; apply first_settled_live|].
  eexists _, _. exact read_dead_refused.
Qed.

Definition contract_aa_get_pdb : Contract :=
  functional 3 "aa_get_pdb" (option Ref) (option Ref) ref_get ref_get_varies.
Definition contract_aa_put_pdb : Contract :=
  functional 3 "aa_put_pdb" (option Ref) (option nat * bool) ref_put ref_put_varies.
Definition contract_aa_get_str : Contract :=
  functional 3 "aa_get_str" (option Ref) (option Ref) ref_get ref_get_varies.
Definition contract_aa_put_str : Contract :=
  functional 3 "aa_put_str" (option Ref) (option nat * bool) ref_put ref_put_varies.
Definition contract_aa_get_i_loaddata : Contract :=
  functional 3 "aa_get_i_loaddata" (option Ref) (option Ref) ref_get ref_get_varies.
Definition contract_aa_put_i_loaddata : Contract :=
  functional 3 "aa_put_i_loaddata" (option Ref) (option nat * bool) ref_put
    ref_put_varies.
Definition contract_aa_get_profile_loaddata : Contract :=
  functional 3 "aa_get_profile_loaddata" (option Ref) (option Ref) ref_get
    ref_get_varies.
Definition contract_aa_put_profile_loaddata : Contract :=
  functional 3 "aa_put_profile_loaddata" (option Ref) (option nat * bool) ref_put
    ref_put_varies.
Definition contract_aa_get_profile_loaddata_not0 : Contract :=
  functional 3 "aa_get_profile_loaddata_not0" (option Ref) (option Ref) ref_get_live
    ref_get_live_varies.

(* The release of a reference to a profile, as a step of the loader. *)
Definition put_action (a : LoaderAction) : Prop := exists c, a = LPut c.

Definition put_profile_pre (i : option nat) (s : LoaderState) : Prop :=
  forall a, i = Some a -> In a (rd_held (ls_readers s)).

Definition put_profile_rel (i : option nat) (s s' : LoaderState) (r : unit) : Prop :=
  match i with
  | None => s' = s
  | Some a => s' = set_readers s (rd_open (ls_readers s))
                     (drop_one a (rd_held (ls_readers s))) (rd_result (ls_readers s))
  end.

Lemma put_profile_sound (i : option nat) (s s' : LoaderState) (r : unit) :
  Reachable PolicyLoaderSystem s -> put_profile_pre i s -> put_profile_rel i s s' r ->
  Steps PolicyLoaderSystem put_action s s'.
Proof.
  intros _ Hp Hr. destruct i as [a|]; simpl in Hr; subst s'; [|apply S_refl].
  apply (S_tail PolicyLoaderSystem put_action s s _ (LPut a));
    [apply S_refl|eexists; reflexivity|]. apply LS_put. apply Hp. reflexivity.
Qed.

Lemma put_narrows : exists a, ~ put_action a.
Proof. exists (LEnter 0). intros [c H]. discriminate. Qed.

Lemma put_profile_sat : exists i s s' r, Reachable PolicyLoaderSystem s /\
  put_profile_pre i s /\ put_profile_rel i s s' r.
Proof.
  exists None, setup_state, setup_state, tt. split; [exact setup_reachable|].
  split; [intros a H; discriminate|reflexivity].
Qed.

(* A reader that took a reference to the default profile of the root. *)
Definition held_state : LoaderState :=
  set_readers reader_points (rd_open (ls_readers reader_points)) [1]
    (FoundProfile 1 {| pc_id := default_of ns_root;
                       pc_origin := Builtin;
                       pc_stage := StLive |}).

Lemma held_reachable : Reachable PolicyLoaderSystem held_state.
Proof.
  apply (R_step PolicyLoaderSystem reader_points (LTake 0 1)).
  - apply (R_step PolicyLoaderSystem
      (set_readers setup_state (upd (fun _ => None) 0 (Some [])) [] FoundNothing)
      (LFind 0 1)).
    + apply (R_step PolicyLoaderSystem setup_state (LEnter 0));
        [exact setup_reachable|]. apply (LS_enter setup_state 0). reflexivity.
    + apply (LS_find
        (set_readers setup_state (upd (fun _ => None) 0 (Some [])) [] FoundNothing)
        0 1 [] (default_of ns_root)); [reflexivity|]. left. reflexivity.
  - apply (LS_take reader_points 0 1 [1] (rd_result (ls_readers held_state)));
      [reflexivity|left; reflexivity|].
    apply LE_profile; [reflexivity|]. apply (live_referenced _ (default_of ns_root)).
    reflexivity.
Qed.

Lemma put_profile_binds :
  PerformsBinds PolicyLoaderSystem put_action put_profile_pre put_profile_rel.
Proof.
  left. exists (Some 1), held_state, held_state.
  split; [exact held_reachable|].
  split; [intros a H; injection H as <-; left; reflexivity|].
  split; [apply S_refl|]. intros r H. simpl in H.
  apply (f_equal (fun s => length (rd_held (ls_readers s)))) in H. discriminate.
Qed.

Definition contract_aa_put_profile : Contract :=
  performs 3 "aa_put_profile" PolicyLoaderSystem (option nat) unit put_action
    put_profile_pre put_profile_rel put_profile_sound put_narrows put_profile_sat
    put_profile_binds.

(* Whether there is a proxy: its count, then that of the profile. *)
Definition contract_aa_put_unpublished_profile : Contract :=
  functional 3 "aa_put_unpublished_profile" (option (option nat * nat))
    (option (option nat * nat))
    (option_map (fun x => (option_map pred (fst x), pred (snd x))))
    (varies_on _ (Some (None, 1)) None is_some eq_refl eq_refl).

Definition contract_aa_deref_parent : Contract :=
  functional 3 "aa_deref_parent" (option nat) (option nat) (fun p => p)
    (varies_on _ (Some 1) None is_some eq_refl eq_refl).

(* The parent as it is, and its newest version: what the profile then has. *)
Definition contract_update_to_newest_parent : Contract :=
  functional 3 "update_to_newest_parent" (nat * nat) nat snd
    (varies_on _ (1, 1) (1, 2) (Nat.eqb 1) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Creation and release.                                               *)

(* A new profile: what it is given. None: no memory. *)
Record NewProfile : Type := {
  np_name : string;
  np_flags : list string;
  np_parent : option nat;
  np_rulesets : nat;
  np_count : nat }.

Definition new_profile (flags : list string) (x : string * option nat)
    : option NewProfile :=
  Some {| np_name := fst x;
          np_flags := flags;
          np_parent := snd x;
          np_rulesets := 1;
          np_count := 1 |}.

Definition named_like (n : string) (r : option NewProfile) : bool :=
  match r with
  | Some p => String.eqb (np_name p) n
  | None => false
  end.

Definition contract_aa_alloc_profile : Contract :=
  relates 3 "aa_alloc_profile" string (option NewProfile) any_input
    (may_fail [None] (fun n => new_profile ["profile"] (n, None)))
    (may_fail_binds _ _ "a" "b" (named_like "a") eq_refl eq_refl eq_refl).

Definition contract_aa_alloc_null : Contract :=
  relates 3 "aa_alloc_null" (string * option nat) (option NewProfile) any_input
    (may_fail [None] (new_profile ["null"; "profile"]))
    (may_fail_binds _ _ ("a", None) ("b", None) (named_like "a")
       eq_refl eq_refl eq_refl).

(* The zeroed object, or none. *)
Definition contract_aa_alloc_pdb : Contract := opaque 3 "aa_alloc_pdb".
Definition contract_aa_alloc_ruleset : Contract := opaque 3 "aa_alloc_ruleset".
Definition contract_aa_load_ent_alloc : Contract := opaque 3 "aa_load_ent_alloc".
Definition contract_aa_str_alloc : Contract := opaque 3 "aa_str_alloc".

(* The size of the buffer and the two counts; None: no memory. *)
Definition contract_aa_loaddata_alloc : Contract :=
  relates 3 "aa_loaddata_alloc" nat (option (nat * nat * nat)) any_input
    (may_fail [None] (fun n => Some (n, 1, 1)))
    (may_fail_binds _ _ 1 2
       (fun r => match r with
                 | Some (n, _, _) => Nat.eqb n 1
                 | None => false
                 end) eq_refl eq_refl eq_refl).

(* A learning profile: the name that is asked for, or one made of the counter;
   the child that has that name already, if there is one. *)
Record LearnIn : Type := {
  le_base : option string;
  le_counter : string;
  le_children : list (string * nat);
  le_hat : bool }.

Inductive LearnOut : Type :=
  | LoExisting (a : nat)
  | LoNew (name : string) (m : PMode) (hat : bool)
  | LoFailed.

(* When the allocation of the name fails, the name of the counter is used. *)
Definition learn_post (x : LearnIn) (r : LearnOut) : Prop :=
  let named n := match first_named (le_children x) n with
                 | Some a => LoExisting a
                 | None => LoNew n PmComplain (le_hat x)
                 end in
  r = LoFailed \/ r = named ("null-" ++ le_counter x)%string \/
  exists b, le_base x = Some b /\ r = named ("null-" ++ b)%string.

Definition learn (hat : bool) : LearnIn :=
  {| le_base := None; le_counter := "1"; le_children := []; le_hat := hat |}.

Lemma learn_binds : RelatesBinds any_input learn_post.
Proof.
  exists (learn true), (LoNew "null-1" PmComplain true), (learn false), LoFailed.
  split; [exact I|]. split; [right; left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|].
  intros [H|[H|[b [H _]]]]; discriminate.
Qed.

Definition contract___aa_new_learning_profile : Contract :=
  relates 3 "__aa_new_learning_profile" LearnIn LearnOut any_input learn_post
    learn_binds.

Definition contract_aa_new_learning_profile : Contract :=
  relates 3 "aa_new_learning_profile" LearnIn LearnOut any_input learn_post
    learn_binds.

(* P27: the names of the children stay distinct when a profile is added to them. *)
Definition learned_once (x : LearnIn) (r : LearnOut) : Prop :=
  forall n m h, r = LoNew n m h ->
    NoDup (map fst (le_children x)) -> NoDup (n :: map fst (le_children x)).

Lemma first_named_none (l : list (string * nat)) (n : string) :
  first_named l n = None -> ~ In n (map fst l).
Proof.
  induction l as [|[m a] l IH]; simpl; [tauto|].
  destruct (String.eqb_spec m n) as [->|E]; [discriminate|].
  intros H [K|K]; [contradiction|exact (IH H K)].
Qed.

Theorem learning_implies_p27 : Implies contract___aa_new_learning_profile learned_once.
Proof.
  split.
  - intros x r _ H n m h E D.
    assert (K : forall k, r = match first_named (le_children x) k with
                              | Some a => LoExisting a
                              | None => LoNew k PmComplain (le_hat x)
                              end -> first_named (le_children x) n = None).
    { intros k F. rewrite E in F. destruct (first_named (le_children x) k) eqn:G;
        [discriminate|]. injection F as -> _ _. exact G. }
    constructor; [|exact D]. apply first_named_none.
    destruct H as [H|[H|[b [_ H]]]]; [congruence|exact (K _ H)|exact (K _ H)].
  - exists {| le_base := None; le_counter := "1"; le_children := [("null-1", 1)];
              le_hat := false |}, (LoNew "null-1" PmComplain false).
    split; [exact I|]. intros H.
    specialize (H _ _ _ eq_refl ltac:(repeat constructor; intros [])).
    inversion H as [|a l Ha _]. apply Ha. left. reflexivity.
Qed.

Theorem locked_learning_implies_p27 :
  Implies contract_aa_new_learning_profile learned_once.
Proof. exact learning_implies_p27. Qed.

Definition contract_aa_free_data : Contract :=
  functional 3 "aa_free_data" (option nat) (list nat) frees frees_varies.
Definition contract_aa_free_pdb : Contract :=
  functional 3 "aa_free_pdb" (option nat) (list nat) frees frees_varies.
Definition contract_aa_free_profile : Contract :=
  functional 3 "aa_free_profile" (option nat) (list nat) frees frees_varies.
Definition contract_aa_load_ent_free : Contract :=
  functional 3 "aa_load_ent_free" (option nat) (list nat) frees frees_varies.
Definition contract_free_attachment : Contract :=
  opaque 3 "free_attachment".
Definition contract_free_ruleset : Contract :=
  functional 3 "free_ruleset" (option nat) (list nat) frees frees_varies.
Definition contract_aa_pdb_free_kref : Contract := opaque 3 "aa_pdb_free_kref".
Definition contract_aa_loaddata_kref : Contract := opaque 3 "aa_loaddata_kref".
Definition contract_aa_str_kref : Contract := opaque 3 "aa_str_kref".
Definition contract_do_loaddata_free : Contract := opaque 3 "do_loaddata_free".
Definition contract_aa_destroy_tags : Contract := opaque 3 "aa_destroy_tags".

(* The last profile reference queues the removal of the files. *)
Definition contract_aa_ploaddata_kref : Contract := opaque 3 "aa_ploaddata_kref".

(* The inner count, and whether the files of the data are still there; the
   second part of the input: its namespace still exists. *)
Definition contract_do_ploaddata_rmfs : Contract :=
  functional 3 "do_ploaddata_rmfs" (nat * bool) (nat * bool)
    (fun x => (pred (fst x), negb (snd x)))
    (varies_on _ (1, true) (2, true) (fun r => Nat.eqb (fst r) 0) eq_refl eq_refl).

Definition contract_aa_policy_destroy : Contract := opaque 3 "aa_policy_destroy".

(* A string table: none, or its entries. *)
Definition contract_aa_destroy_str_table : Contract :=
  functional 3 "aa_destroy_str_table" (option (list string))
    (option (list string) * list string)
    (fun x => match x with
              | Some l => (Some [], l)
              | None => (None, [])
              end)
    (varies_on _ (Some []) None (fun r => is_some (fst r)) eq_refl eq_refl).

(* The entries after the change, None for an added one; None: no memory. *)
Definition resized (x : list string * nat) : option (list (option string)) :=
  Some (firstn (snd x) (map Some (fst x) ++ repeat None (snd x))).

Definition contract_aa_resize_str_table : Contract :=
  relates 3 "aa_resize_str_table" (list string * nat)
    (option (list (option string))) any_input (may_fail [None] resized)
    (may_fail_binds _ _ (["a"], 0) (["a"], 1)
       (fun r => match r with
                 | Some [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* The raw data of a load.                                             *)

(* The revision that is stored; the times of the files are set only when the
   data has files. *)
Definition contract___aa_loaddata_update : Contract :=
  functional 3 "__aa_loaddata_update" (nat * nat * bool) (nat * bool)
    (fun x => (snd (fst x), snd x))
    (varies_on _ (1, 2, true) (1, 2, false) snd eq_refl eq_refl).

(* The bytes as they are stored, the size once uncompressed, the size
   compressed, 0 for data that is not, and the hash. *)
Record RawData : Type := {
  rd_bytes : list nat;
  rd_size : nat;
  rd_compressed : nat;
  rd_hash : list nat }.

Definition nats_eqb (a b : list nat) : bool :=
  if list_eq_dec Nat.eq_dec a b then true else false.

Definition raw_equal (x : RawData * RawData * bool) : bool :=
  let l := fst (fst x) in
  let r := snd (fst x) in
  let n := if Nat.eqb (rd_compressed r) 0 then rd_size r else rd_compressed r in
  Nat.eqb (rd_size l) (rd_size r) &&
  Nat.eqb (rd_compressed l) (rd_compressed r) &&
  (negb (snd x) || nats_eqb (rd_hash l) (rd_hash r)) &&
  nats_eqb (firstn n (rd_bytes l)) (firstn n (rd_bytes r)).

Definition raw (n : nat) : RawData :=
  {| rd_bytes := [n]; rd_size := 1; rd_compressed := 0; rd_hash := [n] |}.

Definition contract_aa_rawdata_eq : Contract :=
  functional 3 "aa_rawdata_eq" (RawData * RawData * bool) bool raw_equal
    (varies_on _ (raw 1, raw 1, true) (raw 1, raw 2, true) (fun b => b)
       eq_refl eq_refl).

(* A compression. zs_export: binary export is built in; without it nothing is
   compressed, nor can fail, and the length that is given is that of the source.
   zs_result: the size of the result when the compression works. *)
Record ZstdIn : Type := {
  zs_export : bool;
  zs_size : nat;
  zs_result : option nat }.

(* The code, and the length that is written, None when none is. *)
Definition zstd_result (x : ZstdIn) : Z * option nat :=
  if zs_export x
  then match zs_result x with
       | Some n => if Nat.ltb n (zs_size x) then (0%Z, Some n) else (e_inval, None)
       | None => (e_inval, None)
       end
  else (0%Z, Some (zs_size x)).

Definition zstd_post (x : ZstdIn) (r : Z * option nat) : Prop :=
  r = zstd_result x \/ (zs_export x = true /\ r = (e_nomem, None)).

Definition zstd_of (n : nat) : ZstdIn :=
  {| zs_export := true; zs_size := 5; zs_result := Some n |}.

Lemma zstd_binds : RelatesBinds any_input zstd_post.
Proof.
  exists (zstd_of 3), (0%Z, Some 3), (zstd_of 5), (e_inval, None).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|[_ H]]; discriminate.
Qed.

Definition contract_compress_zstd : Contract :=
  relates 3 "compress_zstd" ZstdIn (Z * option nat) any_input zstd_post zstd_binds.

(* The level, and that compression; the result and the size that is stored, which is
   that of the source after an error. *)
Definition compress_post (x : nat * ZstdIn) (r : Z * nat) : Prop :=
  if Nat.eqb (fst x) 0 then r = (0%Z, zs_size (snd x))
  else exists c, zstd_post (snd x) c /\
    r = (fst c, match snd c with
                | Some n => n
                | None => zs_size (snd x)
                end).

Lemma compress_binds : RelatesBinds any_input compress_post.
Proof.
  exists (0, zstd_of 5), (0%Z, 5), (1, zstd_of 5), (e_inval, 5).
  split; [exact I|]. split; [reflexivity|]. split; [exact I|].
  split; [exists (e_inval, None); split; [left; reflexivity|reflexivity]|].
  intros [c [[H|[_ H]] E]]; rewrite H in E; discriminate.
Qed.

Definition contract_compress_loaddata : Contract :=
  relates 3 "compress_loaddata" (nat * ZstdIn) (Z * nat) any_input
    compress_post compress_binds.

(* The two lengths, and whether the frame can be decompressed. *)
Definition contract_decompress_zstd : Contract :=
  relates 3 "decompress_zstd" (nat * nat * bool) Z any_input
    (may_fail [e_nomem]
       (fun x : nat * nat * bool => let '(s, d, ok) := x in
                 if Nat.ltb s d then (if ok then 0%Z else e_inval)
                 else if Nat.eqb s d then 0%Z else e_inval))
    (may_fail_binds _ _ (3, 5, true) (5, 3, true) (Z.eqb 0) eq_refl eq_refl eq_refl).

(* compressed_support: the option that builds the first definition. *)
Record CompressedIn : Type := {
  cz_support : bool;
  cz_buffer : bool;
  cz_position : nat;
  cz_size : option nat;
  cz_frame_ok : bool }.

Definition from_compressed (x : CompressedIn) : Z * option nat :=
  if negb (cz_support x) || negb (cz_buffer x) then (e_inval, None)
  else if negb (Nat.eqb (cz_position x) 0) then (e_spipe, None)
  else match cz_size x with
       | Some n => if cz_frame_ok x then (0%Z, Some n) else (e_inval, None)
       | None => (e_inval, None)
       end.

Definition frame (n : option nat) : CompressedIn :=
  {| cz_support := true; cz_buffer := true; cz_position := 0; cz_size := n;
     cz_frame_ok := true |}.

Definition contract_aa_get_data_from_compressed : Contract :=
  relates 3 "aa_get_data_from_compressed" CompressedIn (Z * option nat) any_input
    (may_fail [(e_nomem, None); (e_fault, None)] from_compressed)
    (may_fail_binds _ _ (frame (Some 9)) (frame None) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl eq_refl).

(* The position, and the bytes of the user. *)
Definition contract_aa_simple_write_to_buffer : Contract :=
  relates 3 "aa_simple_write_to_buffer" (nat * list nat) (Z * option (list nat))
    any_input
    (may_fail [(e_nomem, None); (e_fault, None)]
       (fun x => if Nat.eqb (fst x) 0 then (0%Z, Some (snd x)) else (e_spipe, None)))
    (may_fail_binds _ _ (0, []) (1, []) (fun r => Z.eqb (fst r) 0)
       eq_refl eq_refl eq_refl).

(* The digest is a function of the data, given with it; None: hashing is not
   built in, or there is no memory. *)
Definition contract_aa_calc_hash : Contract :=
  relates 3 "aa_calc_hash" ((list nat -> list nat) * list nat) (option (list nat))
    any_input (may_fail [None] (fun x => Some (fst x (snd x))))
    (may_fail_binds _ _ (fun l => l, []) (fun l => l, [1])
       (fun r => match r with
                 | Some [] => true
                 | _ => false
                 end) eq_refl eq_refl eq_refl).

(* The setting, then whether the profile gets a hash. *)
Definition contract_aa_calc_profile_hash : Contract :=
  relates 3 "aa_calc_profile_hash" bool (Z * bool) any_input
    (may_fail [(e_nomem, false)] (fun on => (0%Z, on)))
    (may_fail_binds _ _ true false snd eq_refl eq_refl eq_refl).

Definition contract_aa_hash_size : Contract := codes 3 "aa_hash_size" 32 [0]%Z.

Definition contract_init_profile_hash : Contract := codes 3 "init_profile_hash" 0 [].

(* Zero when the two keys are equal. *)
Definition contract_datacmp : Contract :=
  functional 3 "datacmp" (string * string) bool
    (fun x => String.eqb (fst x) (snd x))
    (varies_on _ ("a", "a") ("a", "b") (fun b => b) eq_refl eq_refl).

Definition contract_strhash : Contract := opaque 3 "strhash".

(* The audit of an operation on policy: the namespace, when one is named, and the error.
   The error is given back, with what the callback appends to the record; the common
   fields are left out. *)
Definition contract_audit_policy : Contract :=
  functional 3 "audit_policy" (option NsPath * Z) (Z * list CallbackField)
    (fun x => (snd x, callback_fields (CdPolicy (fst x))))
    (varies_on _ (None, 0%Z) (None, e_acces) (fun r => Z.eqb 0 (fst r))
       eq_refl eq_refl).

(* P32: the record names the namespace whoever reads the log. *)
Theorem audit_policy_differs_p32 :
  Differs contract_audit_policy
    (fun (x : option NsPath * Z) (r : Z * list CallbackField) =>
       callback_hidden (snd r)).
Proof.
  exists (Some ["a"], 0%Z), (0%Z, [CbNamespace ["a"]]).
  split; [exact I|]. split; [reflexivity|]. apply callback_shows. left. reflexivity.
Qed.

(* The audit of the unpacking. if_profile: the hierarchical name of the new profile.
   if_name: the name that is given, which is written when there is no new profile.
   if_offset: the read offset, None without an extent. The info string is left out. *)
Record IfaceIn : Type := {
  if_audit : AudMode;
  if_error : Z;
  if_space : option NsPath;
  if_profile : option string;
  if_name : option string;
  if_offset : option nat }.

Definition iface_data (x : IfaceIn) : CallbackData :=
  CdUnpack (if_space x)
    match if_profile x with
    | Some s => Some s
    | None => if_name x
    end
    match if_offset x with
    | Some k => k
    | None => 0
    end.

(* The result of the audit, and what the callback appends when there is a record. *)
Definition iface_result (x : IfaceIn) : Outcome * list CallbackField :=
  let o := fst (audit_result {| ai_type := AuStatus;
                                ai_mode := PmEnforce;
                                ai_audit := if_audit x;
                                ai_error := if_error x |}) in
  (o, if is_some (snd o) then callback_fields (iface_data x) else []).

Definition iface_of (m : AudMode) (n : option NsPath) : IfaceIn :=
  {| if_audit := m; if_error := 0; if_space := n; if_profile := None; if_name := None;
     if_offset := None |}.

Definition contract_audit_iface : Contract :=
  functional 3 "audit_iface" IfaceIn (Outcome * list CallbackField) iface_result
    (varies_on _ (iface_of AmNormal None) (iface_of AmQuiet None)
       (fun r => is_some (snd (fst r))) eq_refl eq_refl).

(* P32: a record names the namespace whoever reads the log. *)
Theorem audit_iface_differs_p32 :
  Differs contract_audit_iface
    (fun (x : IfaceIn) (r : Outcome * list CallbackField) => callback_hidden (snd r)).
Proof.
  exists (iface_of AmNormal (Some ["a"])), (iface_result (iface_of AmNormal (Some ["a"]))).
  split; [exact I|]. split; [reflexivity|]. apply callback_shows. left. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* Who may manage policy.                                              *)

(* The task that asks, by its credentials and its label. The answer of the kernel on
   the privilege of a task is the one that the system holds, ls_admin, and the label is
   that of the task in that state. mg_locked: the lock of policy is set. mg_object: the
   opener's credentials are given and the subject has no more privilege than
   they have; true when none are given. The other parts are those that the view of
   policy depends on: the task is root, its user namespace is the first one, the setting
   for the others, and the level of the user namespace. *)
Record ManageIn : Type := {
  mg_state : LoaderState;
  mg_task : nat;
  mg_locked : bool;
  mg_object : bool;
  mg_root : bool;
  mg_init_user_ns : bool;
  mg_setting : bool;
  mg_user_level : nat }.

(* The namespace of the label of the task that asks. *)
Definition task_space (m : ManageIn) : NsPath :=
  match st_heap (ls_store (mg_state m)) (ls_task (mg_state m) (mg_task m)) with
  | Some c => pid_ns (pc_id c)
  | None => ns_root
  end.

(* The namespace that a call is relative to: the one that is given, or that of the
   label when none is. *)
Definition call_base (m : ManageIn) (n : option NsPath) : NsPath :=
  match n with
  | Some b => b
  | None => task_space m
  end.

(* The test of an administrator, for the namespace n. *)
Definition manage_admin (x : ManageIn) (n : option NsPath) : AdminIn :=
  {| ad_view := {| vw_root := mg_root x;
                   vw_label_ns := task_space x;
                   vw_ns := n;
                   vw_init_user_ns := mg_init_user_ns x;
                   vw_setting := mg_setting x;
                   vw_user_level := mg_user_level x |};
     ad_cap := ls_admin (mg_state x) (mg_task x);
     ad_locked := mg_locked x |}.

Definition may_manage (x : ManageIn) (n : option NsPath) : Z :=
  if mg_locked x || negb (mg_object x) then e_acces
  else if admin_capable (manage_admin x n) then 0%Z else e_acces.

(* The same state without any privileged task. *)
Definition no_admin : LoaderState :=
  {| ls_admin := fun _ => false;
     ls_store := setup_store;
     ls_spaces := [ns_root];
     ls_pending := None;
     ls_checked := [];
     ls_task := fun _ => 0;
     ls_used := None;
     ls_grants := [];
     ls_readers := ls_readers setup_state;
     ls_outcome := None |}.

Definition manage_as (s : LoaderState) : ManageIn :=
  {| mg_state := s; mg_task := 0; mg_locked := false; mg_object := true;
     mg_root := true; mg_init_user_ns := true; mg_setting := false;
     mg_user_level := 0 |}.

(* The task, and the namespace whose policy it wants to manage: None for that of its
   label. *)
Definition contract_aa_may_manage_policy : Contract :=
  functional 3 "aa_may_manage_policy" (ManageIn * option NsPath) Z
    (fun x => may_manage (fst x) (snd x))
    (varies_on _ (manage_as setup_state, None) (manage_as no_admin, None) (Z.eqb 0)
       eq_refl eq_refl).

(* A call that manages policy fails with the refusal, or goes on. The calls that load
   and remove policy are after those that they end in, at the end of this file. *)
Definition managed_post (x : ManageIn) (n : option NsPath) (r : Z) : Prop :=
  may_manage x n <> 0%Z -> r = may_manage x n.

Lemma unprivileged_refused (x : ManageIn) (n : option NsPath) :
  ls_admin (mg_state x) (mg_task x) = false -> may_manage x n = e_acces.
Proof.
  intros H. unfold may_manage, admin_capable. simpl. rewrite H, andb_false_r. simpl.
  destruct (mg_locked x || negb (mg_object x)); reflexivity.
Qed.

(* What a call without the privilege gives, whichever the namespace is. *)
Lemma refused_result {A : Type} (n : option NsPath) (r : Z * A) (s : A) :
  (may_manage (manage_as no_admin) n <> 0%Z ->
   r = (may_manage (manage_as no_admin) n, s)) -> r = (e_acces, s).
Proof.
  rewrite (unprivileged_refused (manage_as no_admin) n eq_refl). intros H. apply H.
  discriminate.
Qed.

(* P21: no success for a task that lacks the privilege. *)
Definition p21_holds (x : ManageIn) (r : Z) : Prop :=
  (0 <= r)%Z -> ls_admin (mg_state x) (mg_task x) = true.

Lemma managed_p21 (x : ManageIn) (n : option NsPath) (r : Z) :
  managed_post x n r -> p21_holds x r.
Proof.
  unfold managed_post, p21_holds. intros H Hr.
  destruct (ls_admin (mg_state x) (mg_task x)) eqn:E; [reflexivity|].
  rewrite (unprivileged_refused x n E) in H.
  assert (K : r = e_acces) by (apply H; discriminate). subst r.
  unfold e_acces in Hr. lia.
Qed.

Lemma p21_refuses : ~ p21_holds (manage_as no_admin) 0%Z.
Proof. intros H. specialize (H (Z.le_refl 0)). discriminate. Qed.

Theorem may_manage_implies_p21 :
  Implies contract_aa_may_manage_policy
    (fun (x : ManageIn * option NsPath) (r : Z) => p21_holds (fst x) r).
Proof.
  split; [intros [x n] r _ ->; apply (managed_p21 x n); intros _; reflexivity|].
  exists (manage_as no_admin, None), 0%Z. split; [exact I|exact p21_refuses].
Qed.

(* P29: leave is given only for the namespace of the label or for one below it. *)
Lemma managed_is_below (x : ManageIn) (n : option NsPath) :
  may_manage x n = 0%Z -> ns_below (task_space x) (call_base x n) = true.
Proof.
  unfold may_manage. destruct (mg_locked x || negb (mg_object x)); [discriminate|].
  destruct (admin_capable (manage_admin x n)) eqn:E; [|discriminate]. intros _.
  apply admin_capable_below in E. destruct n; exact E.
Qed.

(* The two checks of a capability, the first error. *)
Definition contract_policy_ns_capable : Contract :=
  functional 3 "policy_ns_capable" (Z * Z) Z (fun x => first_error [fst x; snd x])
    (varies_on _ (0%Z, 0%Z) (0%Z, e_perm) (Z.eqb 0) eq_refl eq_refl).

(* Two credentials: the same, or a label, a user namespace, and capability
   sets of which each must be a part of the other's. *)
Record CredPair : Type := {
  cr_same : bool;
  cr_label_subset : bool;
  cr_same_ns : bool;
  cr_caps : list (N * N) }.

Definition cred_subset (x : CredPair) : bool :=
  cr_same x ||
  (cr_label_subset x && cr_same_ns x &&
   forallb (fun c => N.eqb (N.ldiff (fst c) (snd c)) 0) (cr_caps x)).

Definition cred_pair (caps : list (N * N)) : CredPair :=
  {| cr_same := false; cr_label_subset := true; cr_same_ns := true; cr_caps := caps |}.

Definition contract_is_subset_of_obj_privilege : Contract :=
  functional 3 "is_subset_of_obj_privilege" CredPair bool cred_subset
    (varies_on _ (cred_pair [(1%N, 3%N)]) (cred_pair [(3%N, 1%N)]) (fun b => b)
       eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Replacement.                                                        *)

(* The profile that is there: its name, and its immutable flag, which only the
   unconfined profile of a namespace is given. *)
Record OldProfile : Type := {
  op_id : ProfileId;
  op_immutable : bool }.

Definition flag_right (o : option OldProfile) : Prop :=
  forall p, o = Some p -> op_immutable p = name_is_unconfined (op_id p).

Definition allowed_code (x : option OldProfile * bool) : Z :=
  match fst x with
  | Some p => if op_immutable p then e_perm else if snd x then e_exist else 0%Z
  | None => 0%Z
  end.

Definition replace_pre (x : option OldProfile * bool) : Prop := flag_right (fst x).

Definition replace_post (x : option OldProfile * bool) (r : Z) : Prop :=
  r = allowed_code x.

Definition old (p : ProfileId) : OldProfile :=
  {| op_id := p; op_immutable := name_is_unconfined p |}.

Lemma old_right (p : ProfileId) : flag_right (Some (old p)).
Proof. intros q H. injection H as <-. reflexivity. Qed.

Lemma replace_binds : RelatesBinds replace_pre replace_post.
Proof.
  exists (Some (old (default_of ns_root)), false), 0%Z,
    (Some (old (unconfined_of ns_root)), false), e_perm.
  split; [exact (old_right _)|]. split; [vm_compute; reflexivity|].
  split; [exact (old_right _)|]. split; [vm_compute; reflexivity|].
  intros H. vm_compute in H. discriminate.
Qed.

Definition contract_replacement_allowed : Contract :=
  relates 3 "replacement_allowed" (option OldProfile * bool) Z replace_pre
    replace_post replace_binds.

(* The lookup gives the profile in any case, the error with it. *)
Definition lookup_replace_post (x : option OldProfile * bool)
    (r : Z * option OldProfile) : Prop :=
  r = (allowed_code x, fst x).

Lemma lookup_replace_binds : RelatesBinds replace_pre lookup_replace_post.
Proof.
  exists (None, false), (0%Z, None), (Some (old (unconfined_of ns_root)), false),
    (e_perm, Some (old (unconfined_of ns_root))).
  split; [intros p H; discriminate|]. split; [reflexivity|].
  split; [exact (old_right _)|]. split; [vm_compute; reflexivity|].
  intros H. discriminate.
Qed.

Definition contract___lookup_replace : Contract :=
  relates 3 "__lookup_replace" (option OldProfile * bool) (Z * option OldProfile)
    replace_pre lookup_replace_post lookup_replace_binds.

(* P23: no replacement of the unconfined profile of a namespace. *)
Definition p23_holds (x : option OldProfile * bool) (r : Z) : Prop :=
  r = 0%Z -> forall p, fst x = Some p -> name_is_unconfined (op_id p) = false.

Lemma allowed_p23 (x : option OldProfile * bool) :
  replace_pre x -> p23_holds x (allowed_code x).
Proof.
  intros Hp Hr p E. specialize (Hp p E). unfold allowed_code in Hr. rewrite E in Hr.
  rewrite <- Hp. destruct (op_immutable p); [discriminate|reflexivity].
Qed.

Lemma p23_refuses : ~ p23_holds (Some (old (unconfined_of ns_root)), false) 0%Z.
Proof. intros H. specialize (H eq_refl _ eq_refl). discriminate. Qed.

Theorem replacement_allowed_implies_p23 :
  Implies contract_replacement_allowed p23_holds.
Proof.
  split; [intros x r Hp ->; exact (allowed_p23 x Hp)|].
  exists (Some (old (unconfined_of ns_root)), false), 0%Z.
  split; [exact (old_right _)|exact p23_refuses].
Qed.

Theorem lookup_replace_implies_p23 :
  Implies contract___lookup_replace
    (fun (x : option OldProfile * bool) (r : Z * option OldProfile) =>
       p23_holds x (fst r)).
Proof.
  split; [intros x r Hp ->; exact (allowed_p23 x Hp)|].
  exists (Some (old (unconfined_of ns_root)), false), (0%Z, None).
  split; [exact (old_right _)|exact p23_refuses].
Qed.

(* The load of a set, on the store of the system, relative to a namespace: the
   one that is given, or that of the label. The result is the size, or an
   error. *)
Definition ReplaceIn : Type := (Store * list Image * NsPath)%type.

(* The target is that namespace, or a child of it, found or made. *)
Definition is_target (base n : NsPath) : Prop :=
  n = base \/ exists child, n = base ++ [child].

Definition live_as (st : Store) (p : ProfileId) : Prop :=
  exists a c, st_live st p = Some a /\ st_heap st a = Some c /\ pc_id c = p /\
    pc_stage c = StLive.

(* The load has one target namespace, which it finds or makes and then locks. All that
   the entry lists of changes is done there: the profiles that are replaced, renamed or
   added, the ancestors that are made, and the unconfined profile of the namespace when it
   is made. Success: every profile of the set is live in it, and no unconfined profile was
   in the way. Failure: the profile list is what it was, but for that unconfined profile.
   The parents that are missing are made, so nothing is said of them. The old profile that
   shares the name of a new one is replaced by it: a profile that is live afterwards is the
   one on the list under its name, or was live before and its place on the list is as it
   was. *)
Definition kept_or_listed (st st' : Store) : Prop :=
  forall b c, st_heap st' b = Some c -> pc_stage c = StLive ->
    st_live st' (pc_id c) = Some b \/
    (st_heap st b = Some c /\ st_live st' (pc_id c) = st_live st (pc_id c)).

Lemma install_listed (st : Store) (im : Image) : kept_or_listed st (install_one st im).
Proof.
  intros b c Hc Hl. simpl in *. destruct (Nat.eqb_spec b (st_next st)) as [->|_].
  - injection Hc as <-. left. simpl. rewrite pid_eqb_refl. reflexivity.
  - right. destruct (st_heap st b) as [d|]; [|discriminate].
    destruct (is_live d && mem_pid (pc_id d) (displaced im)) eqn:E;
      injection Hc as <-; [discriminate|].
    unfold is_live in E. rewrite Hl in E. simpl in E. split; [reflexivity|].
    rewrite E. destruct (pid_eqb (pc_id d) (im_id im)) eqn:F; [|reflexivity].
    apply pid_eqb_eq in F. assert (K : mem_pid (pc_id d) (displaced im) = true);
      [|congruence].
    apply mem_pid_in. rewrite F. left. reflexivity.
Qed.

Definition replace_set_post (x : ReplaceIn) (r : Z * Store) : Prop :=
  let '(st, ims, base) := x in
  let '(e, st') := r in
  (exists n, is_target base n /\
     (forall p, st_live st' p <> st_live st p -> pid_ns p = n) /\
     ((0 <= e)%Z -> forall im, In im ims -> pid_ns (im_id im) = n)) /\
  ((0 <= e)%Z ->
     (forall im, In im ims -> live_as st' (im_id im)) /\
     (forall im p, In im ims -> In p (displaced im) -> st_live st p <> None ->
        name_is_unconfined p = false)) /\
  ((e < 0)%Z -> forall p, st_live st' p = st_live st p \/
     (st_live st p = None /\ name_is_unconfined p = true)) /\
  kept_or_listed st st'.

(* A child whose parent is nowhere. *)
Definition orphan : Image :=
  {| im_id := {| pid_ns := ns_root; pid_name := ["app"; "child"] |};
     im_parent := Some {| pid_ns := ns_root; pid_name := ["app"] |};
     im_renames := None;
     im_mode := MEnforce;
     im_machine := sample_dfa |}.

(* One image that renames nothing changes its own name only. *)
Lemma install_in_target (st : Store) (im : Image) (e : Z) :
  im_renames im = None ->
  exists n, is_target (pid_ns (im_id im)) n /\
    (forall p, st_live (install_one st im) p <> st_live st p -> pid_ns p = n) /\
    ((0 <= e)%Z -> forall i, In i [im] -> pid_ns (im_id i) = n).
Proof.
  intros N. exists (pid_ns (im_id im)). split; [left; reflexivity|]. split.
  - intros p H. simpl in H. destruct (pid_eqb p (im_id im)) eqn:E.
    + apply pid_eqb_eq in E. rewrite E. reflexivity.
    + assert (K : mem_pid p (displaced im) = false).
      { unfold displaced. rewrite N. unfold mem_pid. cbn [existsb]. rewrite E.
        reflexivity. }
      rewrite K in H. contradiction H. reflexivity.
  - intros _ i [<-|[]]. reflexivity.
Qed.

Lemma orphan_loaded :
  replace_set_post (setup_store, [orphan], ns_root)
    (1%Z, install_one setup_store orphan).
Proof.
  split; [exact (install_in_target setup_store orphan 1 eq_refl)|].
  split; [|split; [intros H; lia|apply install_listed]]. intros _. split.
  - intros im [<-|[]].
    exists 2, {| pc_id := im_id orphan;
      pc_origin := Compiled orphan; pc_stage := StLive |}. repeat split.
  - intros im p [<-|[]] [<-|[]] _. reflexivity.
Qed.

(* The unconfined profile of the root as the image of a load. *)
Definition bad_image : Image :=
  {| im_id := unconfined_of ns_root;
     im_parent := None;
     im_renames := None;
     im_mode := MEnforce;
     im_machine := sample_dfa |}.

Lemma replace_set_binds : RelatesBinds any_input replace_set_post.
Proof.
  exists (setup_store, [orphan], ns_root), (1%Z, install_one setup_store orphan),
    (setup_store, [bad_image], ns_root), (e_perm, setup_store).
  split; [exact I|]. split; [exact orphan_loaded|]. split; [exact I|]. split.
  - split.
    { exists ns_root. split; [left; reflexivity|].
      split; [intros p H; contradiction H; reflexivity|].
      intros H. unfold e_perm in H. lia. }
    split; [intros H; unfold e_perm in H; lia|].
    split; [intros _ p; left; reflexivity|]. intros b c Hc _. right.
    split; [exact Hc|reflexivity].
  - intros [_ [H _]]. destruct (H ltac:(lia)) as [_ K].
    specialize (K bad_image (unconfined_of ns_root) (or_introl eq_refl)
      (or_introl eq_refl)).
    assert (E : name_is_unconfined (unconfined_of ns_root) = false)
      by (apply K; discriminate).
    vm_compute in E. discriminate.
Qed.

Definition contract_aa_replace_profiles : Contract :=
  relates 3 "aa_replace_profiles" ReplaceIn (Z * Store) any_input replace_set_post
    replace_set_binds.

(* P20: all or none. *)
Definition p20_holds (x : ReplaceIn) (r : Z * Store) : Prop :=
  ((0 <= fst r)%Z -> forall im, In im (snd (fst x)) -> live_as (snd r) (im_id im)) /\
  ((fst r < 0)%Z -> forall im, In im (snd (fst x)) ->
     name_is_unconfined (im_id im) = false ->
     st_live (snd r) (im_id im) = st_live (fst (fst x)) (im_id im)).

Theorem replace_implies_p20 : Implies contract_aa_replace_profiles p20_holds.
Proof.
  split.
  - intros [[st ims] base] [e st'] _ [_ [H1 [H2 _]]]. split; simpl.
    + intros He im Him. exact (proj1 (H1 He) im Him).
    + intros He im _ Hu. destruct (H2 He (im_id im)) as [E|[_ E]]; [exact E|].
      congruence.
  - exists (setup_store, [orphan], ns_root), (0%Z, setup_store). split; [exact I|].
    intros [H _]. destruct (H (Z.le_refl 0) orphan (or_introl eq_refl))
      as [a [c [E _]]]. vm_compute in E. discriminate.
Qed.

(* P29: a load changes the policy of the namespace it is relative to, or of
   those below it. *)
Definition p29_set (x : ReplaceIn) (r : Z * Store) : Prop :=
  forall p, st_live (snd r) p <> st_live (fst (fst x)) p ->
    ns_below (snd x) (pid_ns p) = true.

Theorem replace_implies_p29 : Implies contract_aa_replace_profiles p29_set.
Proof.
  split.
  - intros [[st ims] base] [e st'] _ [[n [T [H _]]] _] p Hp. simpl in *.
    rewrite (H p Hp). destruct T as [->|[child ->]]; [apply ns_below_refl|].
    apply ns_below_app. eauto.
  - exists (setup_store, [], ["a"]), (0%Z, empty_store). split; [exact I|]. intros H.
    specialize (H (default_of ns_root)).
    assert (E : ns_below ["a"] (pid_ns (default_of ns_root)) = true)
      by (apply H; vm_compute; discriminate).
    discriminate.
Qed.

(* P30, read of a change of policy: when a profile of one namespace changes, none of
   another does. The set names one namespace, and the load works in that one. *)
Definition p30_set (x : ReplaceIn) (r : Z * Store) : Prop :=
  forall q, st_live (snd r) q <> st_live (fst (fst x)) q ->
    forall m, pid_ns m <> pid_ns q -> st_live (snd r) m = st_live (fst (fst x)) m.

(* Every name of every namespace is live. *)
Definition crowded_store : Store :=
  {| st_heap := fun _ => None;
     st_next := 8;
     st_live := fun _ => Some 7 |}.

Theorem replace_implies_p30 : Implies contract_aa_replace_profiles p30_set.
Proof.
  assert (D : forall a b : option nat, a = b \/ a <> b).
  { intros [a|] [b|]; try (right; discriminate); [|left; reflexivity].
    destruct (Nat.eq_dec a b) as [->|N]; [left; reflexivity|right; congruence]. }
  split.
  - intros [[st ims] base] [e st'] _ [[n [_ [H _]]] _] q Hq m Hm. simpl in *.
    destruct (D (st_live st' m) (st_live st m)) as [E|E]; [exact E|].
    contradiction Hm. rewrite (H m E), (H q Hq). reflexivity.
  - exists (setup_store, [], ns_root), (0%Z, crowded_store). split; [exact I|].
    intros H. specialize (H (default_of ns_root) ltac:(vm_compute; discriminate)
      (default_of ["a"]) ltac:(discriminate)).
    vm_compute in H. discriminate.
Qed.

(* P27: no two live profiles have one name in one namespace after a load, the list of
   the store being right before it, as it is in every state of the loader. *)
Definition one_of_each_name (st : Store) : Prop :=
  forall a b c d, st_heap st a = Some c -> st_heap st b = Some d ->
    pc_stage c = StLive -> pc_stage d = StLive -> pc_id c = pc_id d -> a = b.

Definition p27_set (x : ReplaceIn) (r : Z * Store) : Prop :=
  store_inv (fst (fst x)) -> one_of_each_name (snd r).

(* Every address holds the same live profile. *)
Definition repeated_store : Store :=
  {| st_heap := fun _ => Some {| pc_id := default_of ns_root;
                                 pc_origin := Builtin;
                                 pc_stage := StLive |};
     st_next := 2;
     st_live := fun _ => Some 0 |}.

Theorem replace_implies_p27 : Implies contract_aa_replace_profiles p27_set.
Proof.
  split.
  - intros [[st ims] base] [e st'] _ [_ [_ [_ K]]] [_ [HL _]] a b c d Hc Hd Lc Ld E.
    simpl in *.
    assert (P : forall k u, st_heap st' k = Some u -> pc_stage u = StLive ->
              st_live st' (pc_id u) = Some k).
    { intros k u Hu Lu. destruct (K k u Hu Lu) as [H|[H1 H2]]; [exact H|].
      rewrite H2. apply HL. exists u. auto. }
    pose proof (P a c Hc Lc) as Pa. pose proof (P b d Hd Ld) as Pb. congruence.
  - exists (setup_store, [], ns_root), (0%Z, repeated_store). split; [exact I|].
    intros H. specialize (H setup_store_inv 0 1 _ _ eq_refl eq_refl eq_refl eq_refl
      eq_refl). discriminate.
Qed.

(* P22 with the check of the system: the parent that an image names is
   installed, or in the set. *)
Definition p22_holds (x : ReplaceIn) (r : Z * Store) : Prop :=
  (0 <= fst r)%Z -> forall im, In im (snd (fst x)) ->
    parent_exists (fst (fst x)) (snd (fst x)) im = true.

Theorem replace_differs_p22 : Differs contract_aa_replace_profiles p22_holds.
Proof.
  exists (setup_store, [orphan], ns_root), (1%Z, install_one setup_store orphan).
  split; [exact I|]. split; [exact orphan_loaded|]. intros H.
  assert (E : parent_exists setup_store [orphan] orphan = true)
    by (apply H; [simpl; lia|left; reflexivity]).
  vm_compute in E. discriminate.
Qed.

(* P19 with the verification of the system: a compiled profile that a load makes
   live is one of the set that was unpacked, and its machine passed. The set comes
   from the unpacking, which can give a machine that was not verified: its states
   are looked at only when a setting asks for it. *)
Definition p19_set (x : ReplaceIn) (r : Z * Store) : Prop :=
  forall p a c im, st_live (snd r) p = Some a -> st_live (fst (fst x)) p <> Some a ->
    st_heap (snd r) a = Some c -> pc_origin c = Compiled im ->
    In im (snd (fst x)) /\ MatchEngine.verify_dfa (im_machine im) = true.

Definition wild_image : Image :=
  {| im_id := {| pid_ns := ns_root; pid_name := ["app"] |};
     im_parent := None;
     im_renames := None;
     im_mode := MEnforce;
     im_machine := wild_dfa |}.

Lemma wild_loaded :
  replace_set_post (setup_store, [wild_image], ns_root)
    (1%Z, install_one setup_store wild_image).
Proof.
  split; [exact (install_in_target setup_store wild_image 1 eq_refl)|].
  split; [|split; [intros H; lia|apply install_listed]]. intros _. split.
  - intros im [<-|[]].
    exists 2, {| pc_id := im_id wild_image;
      pc_origin := Compiled wild_image; pc_stage := StLive |}. repeat split.
  - intros im p [<-|[]] [<-|[]] _. reflexivity.
Qed.

Theorem replace_differs_p19 : Differs contract_aa_replace_profiles p19_set.
Proof.
  exists (setup_store, [wild_image], ns_root), (1%Z, install_one setup_store wild_image).
  split; [exact I|]. split; [exact wild_loaded|]. intros H.
  destruct (H (im_id wild_image) 2 {| pc_id := im_id wild_image;
    pc_origin := Compiled wild_image; pc_stage := StLive |} wild_image) as [_ E].
  - vm_compute. reflexivity.
  - vm_compute. discriminate.
  - reflexivity.
  - reflexivity.
  - vm_compute in E. discriminate.
Qed.

(* P23 for a whole load. *)
Definition p23_set (x : ReplaceIn) (r : Z * Store) : Prop :=
  (0 <= fst r)%Z -> forall im p, In im (snd (fst x)) -> In p (displaced im) ->
    st_live (fst (fst x)) p <> None -> name_is_unconfined p = false.

Theorem replace_implies_p23 : Implies contract_aa_replace_profiles p23_set.
Proof.
  split.
  - intros [[st ims] base] [e st'] _ [_ [H1 _]] He. exact (proj2 (H1 He)).
  - exists (setup_store, [bad_image], ns_root), (0%Z, setup_store). split; [exact I|].
    intros H. specialize (H (Z.le_refl 0) bad_image (unconfined_of ns_root)
      (or_introl eq_refl) (or_introl eq_refl)).
    assert (E : name_is_unconfined (unconfined_of ns_root) = false)
      by (apply H; discriminate).
    vm_compute in E. discriminate.
Qed.

(* The replacement of one profile by another. The children of the old one that
   the new one has no child for are given to the new one; the new one takes the
   parent of the old one when it has none. *)
Record ReplaceOne : Type := {
  ro_old_children : list string;
  ro_new_children : list string;
  ro_old_parent : option nat;
  ro_new_parent : option nat }.

Definition replaced_tree (x : ReplaceOne) : list string * option nat :=
  (ro_new_children x ++
     filter (fun c => negb (existsb (String.eqb c) (ro_new_children x)))
       (ro_old_children x),
   match ro_new_parent x with
   | Some p => Some p
   | None => ro_old_parent x
   end).

Definition contract___replace_profile : Contract :=
  functional 3 "__replace_profile" ReplaceOne (list string * option nat)
    replaced_tree
    (varies_on _
       {| ro_old_children := []; ro_new_children := []; ro_old_parent := None;
          ro_new_parent := None |}
       {| ro_old_children := ["a"]; ro_new_children := []; ro_old_parent := None;
          ro_new_parent := None |}
       (fun r => is_nil (fst r)) eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Addition and removal.                                               *)

(* The list of profiles, each with its count: the profile put first, with the
   reference of the list. *)
Definition contract___add_profile : Contract :=
  functional 3 "__add_profile" (list Ref * Ref) (list Ref)
    (fun x => (fst (snd x), S (snd (snd x))) :: fst x)
    (varies_on _ ([], (1, 1)) ([(2, 1)], (1, 1)) (fun l => Nat.eqb (length l) 1)
       eq_refl eq_refl).

(* The list without the profile, and the count left. *)
Definition contract___list_remove_profile : Contract :=
  functional 3 "__list_remove_profile" (list nat * Ref) (list nat * nat)
    (fun x => (remove Nat.eq_dec (fst (snd x)) (fst x), pred (snd (snd x))))
    (varies_on _ ([1], (1, 1)) ([2], (1, 1)) (fun r => is_nil (fst r))
       eq_refl eq_refl).

Definition is_under (p n : list string) : bool := ns_below p n.

(* The names that stay: neither the profile nor a descendant of it. *)
Definition without (x : list (list string) * list string) : list (list string) :=
  filter (fun n => negb (is_under (snd x) n)) (fst x).

Definition contract___remove_profile : Contract :=
  functional 3 "__remove_profile" (list (list string) * list string)
    (list (list string)) without
    (varies_on _ ([["a"; "b"]], ["a"]) ([["b"]], ["a"]) is_nil eq_refl eq_refl).

(* The names of a namespace, and the list of top-level profiles to release. *)
Definition contract___aa_profile_list_release : Contract :=
  functional 3 "__aa_profile_list_release" (list (list string) * list (list string))
    (list (list string))
    (fun x => filter (fun n => negb (existsb (fun p => is_under p n) (snd x))) (fst x))
    (varies_on _ ([["a"; "b"]], [["a"]]) ([["b"]], [["a"]]) is_nil eq_refl eq_refl).

(* A removal: nothing named, a profile, or a namespace, both relative to the
   base namespace of the call. rv_live: the profiles that the lists of the
   namespaces hold; rv_spaces: the namespaces that a name leads to. The result: the size of the text or an error, and what is
   live. *)
Inductive RemoveTarget : Type :=
  | RtNothing
  | RtProfile (n : NsPath) (nm : PName)
  | RtNamespace (n : NsPath).

Record RemoveIn : Type := {
  rv_live : ProfileId -> option nat;
  rv_spaces : NsPath -> bool;
  rv_base : NsPath;
  rv_target : RemoveTarget;
  rv_size : nat }.

Definition remove_result (x : RemoveIn) : Z * (ProfileId -> option nat) :=
  let same := rv_live x in
  match rv_target x with
  | RtNothing => (e_noent, same)
  | RtProfile n nm =>
      let ns := rv_base x ++ n in
      let p := {| pid_ns := ns; pid_name := nm |} in
      if rv_spaces x ns && is_some (rv_live x p)
      then (Z.of_nat (rv_size x),
            fun q => if ns_eqb (pid_ns q) ns && is_under nm (pid_name q)
                     then None else rv_live x q)
      else (e_noent, same)
  | RtNamespace n =>
      let ns := rv_base x ++ n in
      if rv_spaces x ns
      then (Z.of_nat (rv_size x),
            fun q => if ns_below ns (pid_ns q) then None else rv_live x q)
      else (e_noent, same)
  end.

Definition remove_in (t : RemoveTarget) : RemoveIn :=
  {| rv_live := fun _ => Some 1;
     rv_spaces := fun _ => true;
     rv_base := ["base"];
     rv_target := t;
     rv_size := 4 |}.

Definition contract_aa_remove_profiles : Contract :=
  functional 3 "aa_remove_profiles" RemoveIn (Z * (ProfileId -> option nat))
    remove_result
    (varies_on _ (remove_in RtNothing) (remove_in (RtNamespace ["n"]))
       (fun r => Z.ltb (fst r) 0) eq_refl eq_refl).

(* P29: what changes is in the base namespace or below it. *)
Definition p29_holds (x : RemoveIn) (r : Z * (ProfileId -> option nat)) : Prop :=
  forall q, snd r q <> rv_live x q -> ns_below (rv_base x) (pid_ns q) = true.

Theorem remove_implies_p29 : Implies contract_aa_remove_profiles p29_holds.
Proof.
  split.
  - intros x r _ Hr q Hq. simpl in Hr. subst r. unfold remove_result in Hq.
    destruct (rv_target x) as [|n nm|n]; simpl in Hq.
    + contradiction.
    + destruct (rv_spaces x (rv_base x ++ n) &&
        is_some (rv_live x {| pid_ns := rv_base x ++ n; pid_name := nm |}));
        simpl in Hq; [|contradiction].
      destruct (ns_eqb (pid_ns q) (rv_base x ++ n)) eqn:E; simpl in Hq;
        [|contradiction].
      apply ns_eqb_eq in E. rewrite E. apply ns_below_app. eauto.
    + destruct (rv_spaces x (rv_base x ++ n)); simpl in Hq; [|contradiction].
      destruct (ns_below (rv_base x ++ n) (pid_ns q)) eqn:E; [|contradiction].
      eapply ns_below_trans; [|exact E]. apply ns_below_app. eauto.
  - exists (remove_in RtNothing), (0%Z, fun _ => None). split; [exact I|].
    intros H. specialize (H (default_of ns_root)). simpl in H.
    assert (E : false = true) by (apply H; discriminate). discriminate.
Qed.

(* P30, read of a change of policy: when a profile of one namespace changes, none
   of another does. The removal of a namespace takes those below it along. *)
Theorem remove_differs_p30 :
  Differs contract_aa_remove_profiles
    (fun (x : RemoveIn) (r : Z * (ProfileId -> option nat)) =>
       forall q, snd r q <> rv_live x q ->
         forall m, pid_ns m <> pid_ns q -> snd r m = rv_live x m).
Proof.
  exists (remove_in (RtNamespace ["n"])), (remove_result (remove_in (RtNamespace ["n"]))).
  split; [exact I|]. split; [reflexivity|]. intros H.
  specialize (H (default_of ["base"; "n"]) ltac:(vm_compute; discriminate)
    (default_of ["base"; "n"; "k"]) ltac:(discriminate)).
  vm_compute in H. discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* The files by which policy is loaded and removed.                    *)

(* up_ns: the namespace that the call is given; for the files it is read from the
   inode, and nothing relates it to that of the task. up_images: the set that the data
   of the user unpacks to. *)
Record UpdateIn : Type := {
  up_manage : ManageIn;
  up_ns : option NsPath;
  up_images : list Image }.

Definition update_pre (x : UpdateIn) : Prop :=
  Reachable PolicyLoaderSystem (mg_state (up_manage x)).

(* The leave to manage policy is asked for the namespace n; the entry does not say
   which one it hands to that check. The refusal is returned and changes nothing. After
   it the data can fail to be read, which changes nothing either; else the result is
   that of the load of the set. *)
Definition update_post (x : UpdateIn) (r : Z * Store) : Prop :=
  let m := up_manage x in
  let st := ls_store (mg_state m) in
  exists n,
    (may_manage m n <> 0%Z -> r = (may_manage m n, st)) /\
    (may_manage m n = 0%Z ->
     ((fst r < 0)%Z /\ snd r = st) \/
     replace_set_post (st, up_images x, call_base m (up_ns x)) r).

Definition update_as (s : LoaderState) (n : option NsPath) (l : list Image) : UpdateIn :=
  {| up_manage := manage_as s; up_ns := n; up_images := l |}.

Lemma no_admin_reachable : Reachable PolicyLoaderSystem no_admin.
Proof. apply R_init. repeat split. Qed.

Lemma update_binds : RelatesBinds update_pre update_post.
Proof.
  exists (update_as setup_state (Some ns_root) [orphan]),
    (1%Z, install_one setup_store orphan),
    (update_as no_admin (Some ns_root) [orphan]), (e_acces, setup_store).
  split; [exact setup_reachable|].
  split; [exists None; split; [intros H; contradiction H; reflexivity|
                               intros _; right; exact orphan_loaded]|].
  split; [exact no_admin_reachable|].
  split; [exists None; split; [reflexivity|discriminate]|]. intros [n [H _]].
  assert (E : (1%Z, install_one setup_store orphan) = (e_acces, setup_store))
    by exact (refused_result n _ _ H).
  discriminate.
Qed.

Definition contract_policy_update : Contract :=
  relates 3 "policy_update" UpdateIn (Z * Store) update_pre update_post update_binds.
Definition contract_profile_load : Contract :=
  relates 3 "profile_load" UpdateIn (Z * Store) update_pre update_post update_binds.
Definition contract_profile_replace : Contract :=
  relates 3 "profile_replace" UpdateIn (Z * Store) update_pre update_post update_binds.

(* A removal: dp_name is what the text of the user names. *)
Record DropIn : Type := {
  dp_manage : ManageIn;
  dp_ns : option NsPath;
  dp_name : RemoveTarget;
  dp_size : nat }.

Definition drop_live (x : DropIn) : ProfileId -> option nat :=
  st_live (ls_store (mg_state (dp_manage x))).

Definition drop_call (x : DropIn) : RemoveIn :=
  {| rv_live := drop_live x;
     rv_spaces := fun n => existsb (ns_eqb n) (ls_spaces (mg_state (dp_manage x)));
     rv_base := call_base (dp_manage x) (dp_ns x);
     rv_target := dp_name x;
     rv_size := dp_size x |}.

Definition drop_pre (x : DropIn) : Prop :=
  Reachable PolicyLoaderSystem (mg_state (dp_manage x)).

(* The refusal, a failed copy of the text, or the result of the removal. As for a load,
   n is the namespace that the check is asked about, which the entry does not say. *)
Definition drop_post (x : DropIn) (r : Z * (ProfileId -> option nat)) : Prop :=
  let m := dp_manage x in
  exists n,
    (may_manage m n <> 0%Z -> r = (may_manage m n, drop_live x)) /\
    (may_manage m n = 0%Z ->
     ((fst r < 0)%Z /\ snd r = drop_live x) \/ r = remove_result (drop_call x)).

(* The removal of the default profile of the root namespace. *)
Definition drop_default (s : LoaderState) : DropIn :=
  {| dp_manage := manage_as s;
     dp_ns := Some ns_root;
     dp_name := RtProfile [] default_name;
     dp_size := 7 |}.

Lemma drop_binds : RelatesBinds drop_pre drop_post.
Proof.
  exists (drop_default setup_state), (remove_result (drop_call (drop_default setup_state))),
    (drop_default no_admin), (e_acces, st_live setup_store).
  split; [exact setup_reachable|].
  split; [exists None; split; [intros H; contradiction H; reflexivity|
                               intros _; right; reflexivity]|].
  split; [exact no_admin_reachable|].
  split; [exists None; split; [reflexivity|discriminate]|]. intros [n [H _]].
  assert (E : fst (remove_result (drop_call (drop_default setup_state))) = e_acces)
    by exact (f_equal fst (refused_result n _ _ H)).
  vm_compute in E. discriminate.
Qed.

Definition contract_profile_remove : Contract :=
  relates 3 "profile_remove" DropIn (Z * (ProfileId -> option nat)) drop_pre drop_post
    drop_binds.

(* P21 for these calls. *)
Definition update_p21 (x : UpdateIn) (r : Z * Store) : Prop :=
  p21_holds (up_manage x) (fst r).

Theorem policy_update_implies_p21 : Implies contract_policy_update update_p21.
Proof.
  split.
  - intros x r _ [n [H _]]. apply (managed_p21 _ n). intros N. rewrite (H N).
    reflexivity.
  - exists (update_as no_admin None []), (0%Z, setup_store).
    split; [exact no_admin_reachable|exact p21_refuses].
Qed.

Theorem profile_load_implies_p21 : Implies contract_profile_load update_p21.
Proof. exact policy_update_implies_p21. Qed.

Theorem profile_replace_implies_p21 : Implies contract_profile_replace update_p21.
Proof. exact policy_update_implies_p21. Qed.

Theorem profile_remove_implies_p21 :
  Implies contract_profile_remove
    (fun (x : DropIn) (r : Z * (ProfileId -> option nat)) =>
       p21_holds (dp_manage x) (fst r)).
Proof.
  split.
  - intros x r _ [n [H _]]. apply (managed_p21 _ n). intros N. rewrite (H N).
    reflexivity.
  - exists (drop_default no_admin), (0%Z, fun _ => None).
    split; [exact no_admin_reachable|exact p21_refuses].
Qed.

(* P29, as the system has it: what a task changes is in its current namespace or below
   it. A task that may manage the policy of its own namespace changes the one that the
   call is given, wherever that one is: the entry does not say that the leave is asked
   for the namespace that is changed. *)
Definition changes_below (m : ManageIn) (after : ProfileId -> option nat) : Prop :=
  forall p, after p <> st_live (ls_store (mg_state m)) p ->
    ns_below (task_space m) (pid_ns p) = true.

(* A task that is confined inside the namespace a. *)
Definition with_space : LoaderState := add_space setup_state ["a"].

Definition task_in_space : LoaderState :=
  set_task with_space (upd (ls_task with_space) 0 3) (ls_used with_space).

Lemma task_in_space_reachable : Reachable PolicyLoaderSystem task_in_space.
Proof.
  apply (R_step PolicyLoaderSystem with_space (LConfine 0 3)).
  - apply (R_step PolicyLoaderSystem setup_state (LNamespace 0 ["a"]));
      [exact setup_reachable|].
    apply (LS_namespace setup_state 0 ["a"]); [reflexivity|].
    intros [H|[]]. discriminate.
  - apply (LS_confine with_space 0 3 {| pc_id := default_of ["a"];
      pc_origin := Builtin; pc_stage := StLive |}); reflexivity.
Qed.

(* A profile for the root namespace, which that task loads. *)
Definition root_app : Image :=
  {| im_id := {| pid_ns := ns_root; pid_name := ["app"] |};
     im_parent := None;
     im_renames := None;
     im_mode := MEnforce;
     im_machine := sample_dfa |}.

Lemma root_app_loaded :
  update_post (update_as task_in_space (Some ns_root) [root_app])
    (1%Z, install_one (ls_store task_in_space) root_app).
Proof.
  exists None. split; [intros H; contradiction H; reflexivity|]. intros _. right.
  split; [exact (install_in_target (ls_store task_in_space) root_app 1 eq_refl)|].
  split; [|split; [intros H; lia|apply install_listed]]. intros _. split.
  - intros im [<-|[]].
    exists 4, {| pc_id := im_id root_app;
      pc_origin := Compiled root_app; pc_stage := StLive |}. repeat split.
  - intros im p [<-|[]] [<-|[]] _. reflexivity.
Qed.

Theorem policy_update_differs_p29 :
  Differs contract_policy_update
    (fun (x : UpdateIn) (r : Z * Store) => changes_below (up_manage x) (st_live (snd r))).
Proof.
  eexists _, _. split; [|split; [exact root_app_loaded|]].
  - exact task_in_space_reachable.
  - intros H. specialize (H (im_id root_app)).
    assert (E : ns_below ["a"] ns_root = true); [|discriminate].
    apply H. vm_compute. discriminate.
Qed.

Theorem profile_load_differs_p29 :
  Differs contract_profile_load
    (fun (x : UpdateIn) (r : Z * Store) => changes_below (up_manage x) (st_live (snd r))).
Proof. exact policy_update_differs_p29. Qed.

Theorem profile_replace_differs_p29 :
  Differs contract_profile_replace
    (fun (x : UpdateIn) (r : Z * Store) => changes_below (up_manage x) (st_live (snd r))).
Proof. exact policy_update_differs_p29. Qed.

Theorem profile_remove_differs_p29 :
  Differs contract_profile_remove
    (fun (x : DropIn) (r : Z * (ProfileId -> option nat)) =>
       changes_below (dp_manage x) (snd r)).
Proof.
  exists (drop_default task_in_space),
    (remove_result (drop_call (drop_default task_in_space))).
  split; [exact task_in_space_reachable|]. split.
  - exists None.
    split; [intros H; contradiction H; reflexivity|intros _; right; reflexivity].
  - intros H. specialize (H (default_of ns_root)).
    assert (E : ns_below ["a"] ns_root = true); [|discriminate].
    apply H. vm_compute. discriminate.
Qed.

(* P29 for the check itself: a task inside a gets no leave for the root namespace. *)
Theorem may_manage_implies_p29 :
  Implies contract_aa_may_manage_policy
    (fun (x : ManageIn * option NsPath) (r : Z) =>
       r = 0%Z -> ns_below (task_space (fst x)) (call_base (fst x) (snd x)) = true).
Proof.
  split.
  - intros [m n] r _ Hr E. simpl in Hr. subst r. exact (managed_is_below m n E).
  - exists (manage_as task_in_space, Some ns_root), 0%Z. split; [exact I|].
    intros H. discriminate (H eq_refl).
Qed.
