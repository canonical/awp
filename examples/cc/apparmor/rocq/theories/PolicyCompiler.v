(* C10, the policy compiler: from parsed rules to merged rules, expression
   trees, a state machine, a minimized one and its compressed tables. *)
From Stdlib Require Import String List Arith Bool Strings.Byte.
From AppArmor Require Import Cleanroom DataModel MatchEngine.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Expression trees.                                                   *)

(* RSet false l matches one byte of l, RSet true l one byte not in l. *)
Inductive Regex : Type :=
  | RNone
  | REmpty
  | RSet (neg : bool) (l : list byte)
  | RCat (r s : Regex)
  | RAlt (r s : Regex)
  | RStar (r : Regex).

Definition in_set (neg : bool) (l : list byte) (b : byte) : bool :=
  xorb neg (existsb (Byte.eqb b) l).

Inductive Matches : Regex -> list byte -> Prop :=
  | M_empty : Matches REmpty []
  | M_set (neg : bool) (l : list byte) (b : byte) :
      in_set neg l b = true -> Matches (RSet neg l) [b]
  | M_cat (r s : Regex) (u v : list byte) :
      Matches r u -> Matches s v -> Matches (RCat r s) (u ++ v)
  | M_alt_l (r s : Regex) (u : list byte) : Matches r u -> Matches (RAlt r s) u
  | M_alt_r (r s : Regex) (u : list byte) : Matches s u -> Matches (RAlt r s) u
  | M_star_nil (r : Regex) : Matches (RStar r) []
  | M_star_app (r : Regex) (u v : list byte) :
      Matches r u -> Matches (RStar r) v -> Matches (RStar r) (u ++ v).

Definition regex_dec (r s : Regex) : {r = s} + {r <> s}.
Proof.
  decide equality; try apply Bool.bool_dec.
  apply (list_eq_dec Byte.byte_eq_dec).
Defined.

Fixpoint nullable (r : Regex) : bool :=
  match r with
  | RNone => false
  | REmpty => true
  | RSet _ _ => false
  | RCat a b => nullable a && nullable b
  | RAlt a b => nullable a || nullable b
  | RStar _ => true
  end.

(* What is left to match after one byte. *)
Fixpoint residual (b : byte) (r : Regex) : Regex :=
  match r with
  | RNone => RNone
  | REmpty => RNone
  | RSet neg l => if in_set neg l b then REmpty else RNone
  | RCat x y =>
      if nullable x then RAlt (RCat (residual b x) y) (residual b y)
      else RCat (residual b x) y
  | RAlt x y => RAlt (residual b x) (residual b y)
  | RStar x => RCat (residual b x) (RStar x)
  end.

(* The simplification of a tree. *)
Definition mk_cat (a b : Regex) : Regex :=
  match a, b with
  | RNone, _ => RNone
  | _, RNone => RNone
  | REmpty, y => y
  | x, REmpty => x
  | x, y => RCat x y
  end.

Definition mk_alt (a b : Regex) : Regex :=
  match a, b with
  | RNone, y => y
  | x, RNone => x
  | x, y => if regex_dec x y then x else RAlt x y
  end.

Definition mk_star (a : Regex) : Regex :=
  match a with
  | RNone => REmpty
  | REmpty => REmpty
  | x => RStar x
  end.

Fixpoint simplify (r : Regex) : Regex :=
  match r with
  | RCat a b => mk_cat (simplify a) (simplify b)
  | RAlt a b => mk_alt (simplify a) (simplify b)
  | RStar a => mk_star (simplify a)
  | x => x
  end.

Lemma match_none (w : list byte) : ~ Matches RNone w.
Proof. intros H. inversion H. Qed.

Lemma match_empty (w : list byte) : Matches REmpty w <-> w = [].
Proof.
  split; intros H; [inversion H; reflexivity|subst; constructor].
Qed.

Lemma match_set (neg : bool) (l : list byte) (w : list byte) :
  Matches (RSet neg l) w <-> exists b, w = [b] /\ in_set neg l b = true.
Proof.
  split; intros H.
  - inversion H; subst. eauto.
  - destruct H as [b [-> H]]. constructor. exact H.
Qed.

Lemma match_cat (r s : Regex) (w : list byte) :
  Matches (RCat r s) w <-> exists u v, w = u ++ v /\ Matches r u /\ Matches s v.
Proof.
  split; intros H.
  - inversion H; subst. eauto.
  - destruct H as [u [v [-> [H1 H2]]]]. constructor; assumption.
Qed.

Lemma match_alt (r s : Regex) (w : list byte) :
  Matches (RAlt r s) w <-> Matches r w \/ Matches s w.
Proof.
  split; intros H.
  - inversion H; subst; auto.
  - destruct H; [apply M_alt_l|apply M_alt_r]; assumption.
Qed.

Lemma match_star_cons (r : Regex) (b : byte) (w : list byte) :
  Matches (RStar r) (b :: w) ->
  exists u v, w = u ++ v /\ Matches r (b :: u) /\ Matches (RStar r) v.
Proof.
  intros H. remember (RStar r) as s eqn:Es. remember (b :: w) as x eqn:Ex.
  revert w Ex. induction H as [| | | | |r0|r0 u v Hu _ Hv IH]; intros w Ex;
    try discriminate.
  injection Es as ->. destruct u as [|c u]; simpl in Ex.
  - exact (IH eq_refl w Ex).
  - injection Ex as -> <-. exists u, v. auto.
Qed.

Lemma nullable_spec (r : Regex) : nullable r = true <-> Matches r [].
Proof.
  induction r as [| |neg l|a IHa b IHb|a IHa b IHb|a _]; simpl.
  - split; [discriminate|]. intros H. destruct (match_none _ H).
  - split; [constructor|reflexivity].
  - split; [discriminate|]. rewrite match_set. intros [b [H _]]. discriminate.
  - rewrite andb_true_iff, IHa, IHb, match_cat. split.
    + intros [H1 H2]. exists [], []. auto.
    + intros [u [v [E [H1 H2]]]]. symmetry in E. apply app_eq_nil in E.
      destruct E as [-> ->]. auto.
  - rewrite orb_true_iff, IHa, IHb, match_alt. reflexivity.
  - split; [constructor|reflexivity].
Qed.

Lemma residual_spec (r : Regex) (b : byte) (w : list byte) :
  Matches (residual b r) w <-> Matches r (b :: w).
Proof.
  revert w. induction r as [| |neg l|x IHx y IHy|x IHx y IHy|x IHx]; intros w; simpl.
  - split; intros H; destruct (match_none _ H).
  - split; intros H; [destruct (match_none _ H)|].
    apply match_empty in H. discriminate.
  - rewrite match_set. destruct (in_set neg l b) eqn:E.
    + rewrite match_empty. split.
      * intros ->. eauto.
      * intros [c [H _]]. injection H as _ H. exact H.
    + split; [intros H; destruct (match_none _ H)|].
      intros [c [H Hc]]. injection H as <- _. congruence.
  - assert (HC : Matches (RCat (residual b x) y) w <->
      exists u v, w = u ++ v /\ Matches x (b :: u) /\ Matches y v).
    { rewrite match_cat. split; intros [u [v [E [H1 H2]]]]; exists u, v;
        split; auto; split; auto; apply IHx; exact H1. }
    assert (HS : Matches (RCat x y) (b :: w) <->
      (exists u v, w = u ++ v /\ Matches x (b :: u) /\ Matches y v) \/
      (Matches x [] /\ Matches y (b :: w))).
    { rewrite match_cat. split.
      - intros [[|c u] [v [E [H1 H2]]]]; simpl in E.
        + right. subst v. auto.
        + left. injection E as <- ->. eauto.
      - intros [[u [v [-> [H1 H2]]]]|[H1 H2]].
        + exists (b :: u), v. auto.
        + exists [], (b :: w). auto. }
    rewrite HS. destruct (nullable x) eqn:N.
    + rewrite match_alt, HC, IHy. apply nullable_spec in N. tauto.
    + rewrite HC. split; [auto|]. intros [H|[H _]]; [exact H|].
      apply nullable_spec in H. congruence.
  - rewrite !match_alt, IHx, IHy. reflexivity.
  - rewrite match_cat. split.
    + intros [u [v [-> [H1 H2]]]]. apply IHx in H1.
      exact (M_star_app x (b :: u) v H1 H2).
    + intros H. destruct (match_star_cons _ _ _ H) as [u [v [E [H1 H2]]]].
      exists u, v. split; [exact E|]. split; [apply IHx; exact H1|exact H2].
Qed.

Lemma mk_cat_spec (a b : Regex) (w : list byte) :
  Matches (mk_cat a b) w <-> Matches (RCat a b) w.
Proof.
  assert (N1 : Matches RNone w <-> Matches (RCat RNone b) w).
  { rewrite match_cat. split; [intros H; destruct (match_none _ H)|].
    intros [u [v [_ [H _]]]]. destruct (match_none _ H). }
  assert (N2 : Matches RNone w <-> Matches (RCat a RNone) w).
  { rewrite match_cat. split; [intros H; destruct (match_none _ H)|].
    intros [u [v [_ [_ H]]]]. destruct (match_none _ H). }
  assert (E1 : Matches b w <-> Matches (RCat REmpty b) w).
  { rewrite match_cat. split.
    - intros H. exists [], w. repeat split; [constructor|exact H].
    - intros [u [v [-> [H1 H2]]]]. apply match_empty in H1. subst. exact H2. }
  assert (E2 : Matches a w <-> Matches (RCat a REmpty) w).
  { rewrite match_cat. split.
    - intros H. exists w, []. rewrite app_nil_r. repeat split; [exact H|constructor].
    - intros [u [v [-> [H1 H2]]]]. apply match_empty in H2. subst.
      rewrite app_nil_r. exact H1. }
  destruct a, b; simpl; auto; reflexivity.
Qed.

Lemma mk_alt_spec (a b : Regex) (w : list byte) :
  Matches (mk_alt a b) w <-> Matches (RAlt a b) w.
Proof.
  assert (N : ~ Matches RNone w) by apply match_none.
  assert (H : Matches (if regex_dec a b then a else RAlt a b) w <->
              Matches (RAlt a b) w).
  { destruct (regex_dec a b) as [->|_]; [rewrite match_alt; tauto|reflexivity]. }
  assert (E1 : Matches b w <-> Matches (RAlt RNone b) w)
    by (rewrite match_alt; tauto).
  assert (E2 : Matches a w <-> Matches (RAlt a RNone) w)
    by (rewrite match_alt; tauto).
  destruct a; try exact E1; destruct b; first [exact H | exact E2].
Qed.

Lemma star_trivial (a : Regex) (w : list byte) :
  (forall u, Matches a u -> u = []) -> (Matches REmpty w <-> Matches (RStar a) w).
Proof.
  intros Ha. rewrite match_empty. split; [intros ->; constructor|].
  intros H. destruct w as [|b w]; [reflexivity|].
  destruct (match_star_cons _ _ _ H) as [u [v [_ [H1 _]]]].
  specialize (Ha _ H1). discriminate.
Qed.

Lemma mk_star_spec (a : Regex) (w : list byte) :
  Matches (mk_star a) w <-> Matches (RStar a) w.
Proof.
  destruct a; simpl; try reflexivity; apply star_trivial; intros u H.
  - destruct (match_none _ H).
  - apply match_empty. exact H.
Qed.

Lemma star_ext (a b : Regex) (w : list byte) :
  (forall u, Matches a u -> Matches b u) ->
  Matches (RStar a) w -> Matches (RStar b) w.
Proof.
  intros Hab H. remember (RStar a) as s eqn:Es.
  induction H as [| | | | |r0|r0 u v Hu _ Hv IH]; try discriminate.
  - constructor.
  - injection Es as ->. constructor; auto.
Qed.

Lemma simplify_spec (r : Regex) (w : list byte) :
  Matches (simplify r) w <-> Matches r w.
Proof.
  revert w. induction r as [| |neg l|a IHa b IHb|a IHa b IHb|a IHa]; intros w; simpl;
    try reflexivity.
  - rewrite mk_cat_spec, !match_cat.
    split; intros [u [v [E [H1 H2]]]]; exists u, v; split; auto; split;
      try (apply IHa; exact H1); apply IHb; exact H2.
  - rewrite mk_alt_spec, !match_alt, IHa, IHb. reflexivity.
  - rewrite mk_star_spec. split; apply star_ext; intros u; apply IHa.
Qed.

(* ------------------------------------------------------------------ *)
(* Rules, and their merge.                                             *)

(* A rule: the byte of its class, its pattern, the ordinary permissions it
   gives or, for a deny rule, withholds, and the transition type of its
   execute permission if it gives one. *)
Record Rule : Type := {
  ru_class : byte;
  ru_pattern : Regex;
  ru_perms : list Perm;
  ru_deny : bool;
  ru_exec : option ExecType }.

(* A parsed policy: its rules, and the classes it marks as mediated. *)
Record Source : Type := {
  src_rules : list Rule;
  src_mediated : list byte }.

(* A rule matches the byte of its class, then its pattern. *)
Definition rule_regex (r : Rule) : Regex :=
  RCat (RSet false [ru_class r]) (ru_pattern r).

Definition exec_dec (a b : option ExecType) : {a = b} + {a <> b}.
Proof. decide equality. decide equality. apply string_dec. Defined.

Definition same_key (a b : Rule) : bool :=
  Byte.eqb (ru_class a) (ru_class b) &&
  (if regex_dec (ru_pattern a) (ru_pattern b) then true else false) &&
  Bool.eqb (ru_deny a) (ru_deny b) &&
  (if exec_dec (ru_exec a) (ru_exec b) then true else false).

Definition join_rules (a b : Rule) : Rule :=
  {| ru_class := ru_class a;
     ru_pattern := ru_pattern a;
     ru_perms := ru_perms a ++ ru_perms b;
     ru_deny := ru_deny a;
     ru_exec := ru_exec a |}.

(* Rules are sorted by class; two rules that differ only in their ordinary
   permissions become one. *)
Fixpoint insert_rule (r : Rule) (l : list Rule) : list Rule :=
  match l with
  | [] => [r]
  | x :: t =>
      if same_key x r then join_rules x r :: t
      else if Nat.ltb (Byte.to_nat (ru_class r)) (Byte.to_nat (ru_class x))
           then r :: l
           else x :: insert_rule r t
  end.

Definition merge_rules (l : list Rule) : list Rule := fold_right insert_rule [] l.

(* What a set of rules says of an input: the permissions of its deny rules,
   or of the others, that match; and the execute transitions. *)
Definition rules_give (l : list Rule) (deny : bool) (w : list byte) (p : Perm)
    : Prop :=
  exists r, In r l /\ ru_deny r = deny /\ Matches (rule_regex r) w /\
    In p (ru_perms r).

Definition rules_exec (l : list Rule) (w : list byte) (x : ExecType) : Prop :=
  exists r, In r l /\ ru_deny r = false /\ Matches (rule_regex r) w /\
    ru_exec r = Some x.

Lemma same_key_spec (a b : Rule) :
  same_key a b = true ->
  rule_regex a = rule_regex b /\ ru_deny a = ru_deny b /\ ru_exec a = ru_exec b.
Proof.
  unfold same_key. intros H.
  apply andb_true_iff in H. destruct H as [H H4].
  apply andb_true_iff in H. destruct H as [H H3].
  apply andb_true_iff in H. destruct H as [H1 H2].
  apply byte_dec_bl in H1. apply eqb_prop in H3.
  destruct (regex_dec (ru_pattern a) (ru_pattern b)) as [E2|]; [|discriminate].
  destruct (exec_dec (ru_exec a) (ru_exec b)) as [E4|]; [|discriminate].
  unfold rule_regex. rewrite H1, E2. auto.
Qed.

Lemma insert_rule_give (r : Rule) (l : list Rule) (d : bool) (w : list byte)
    (p : Perm) :
  rules_give (insert_rule r l) d w p <-> rules_give (r :: l) d w p.
Proof.
  unfold rules_give. induction l as [|x t IH]; [reflexivity|]. simpl insert_rule.
  destruct (same_key x r) eqn:K.
  - destruct (same_key_spec _ _ K) as [E1 [E2 E3]]. split.
    + intros [y [[<-|Hy] [H1 [H2 H3]]]].
      * change (rule_regex (join_rules x r)) with (rule_regex x) in H2.
        simpl in H1, H3. apply in_app_or in H3. destruct H3 as [H3|H3].
        -- exists x. simpl. auto.
        -- exists r. simpl. rewrite <- E1, <- E2. auto.
      * exists y. simpl. auto.
    + intros [y [[<-|[<-|Hy]] [H1 [H2 H3]]]].
      * exists (join_rules x r). split; [left; reflexivity|].
        change (rule_regex (join_rules x r)) with (rule_regex x). simpl.
        rewrite E1, E2. split; [exact H1|]. split; [exact H2|].
        apply in_or_app. right. exact H3.
      * exists (join_rules x r). split; [left; reflexivity|].
        change (rule_regex (join_rules x r)) with (rule_regex x). simpl.
        split; [exact H1|]. split; [exact H2|].
        apply in_or_app. left. exact H3.
      * exists y. simpl. auto.
  - destruct (Nat.ltb (Byte.to_nat (ru_class r)) (Byte.to_nat (ru_class x)));
      [reflexivity|]. split.
    + intros [y [[<-|Hy] H]].
      * exists x. simpl. auto.
      * destruct (proj1 IH (ex_intro _ y (conj Hy H))) as [z [[<-|Hz] Hr]].
        -- exists r. simpl. auto.
        -- exists z. simpl. auto.
    + intros [y [[<-|[<-|Hy]] H]].
      * destruct (proj2 IH (ex_intro _ r (conj (or_introl eq_refl) H)))
          as [z [Hz Hr]].
        exists z. simpl. auto.
      * exists x. simpl. auto.
      * destruct (proj2 IH (ex_intro _ y (conj (or_intror Hy) H)))
          as [z [Hz Hr]].
        exists z. simpl. auto.
Qed.

Lemma insert_rule_exec (r : Rule) (l : list Rule) (w : list byte) (x : ExecType) :
  rules_exec (insert_rule r l) w x <-> rules_exec (r :: l) w x.
Proof.
  unfold rules_exec. induction l as [|a t IH]; [reflexivity|]. simpl insert_rule.
  destruct (same_key a r) eqn:K.
  - destruct (same_key_spec _ _ K) as [E1 [E2 E3]]. split.
    + intros [y [[<-|Hy] H]].
      * change (rule_regex (join_rules a r)) with (rule_regex a) in H.
        simpl in H. exists a. simpl. auto.
      * exists y. simpl. auto.
    + intros [y [[<-|[<-|Hy]] H]].
      * exists (join_rules a r). split; [left; reflexivity|].
        change (rule_regex (join_rules a r)) with (rule_regex a). simpl.
        rewrite E1, E2, E3. exact H.
      * exists (join_rules a r). split; [left; reflexivity|].
        change (rule_regex (join_rules a r)) with (rule_regex a). simpl. exact H.
      * exists y. simpl. auto.
  - destruct (Nat.ltb (Byte.to_nat (ru_class r)) (Byte.to_nat (ru_class a)));
      [reflexivity|]. split.
    + intros [y [[<-|Hy] H]].
      * exists a. simpl. auto.
      * destruct (proj1 IH (ex_intro _ y (conj Hy H))) as [z [[<-|Hz] Hr]].
        -- exists r. simpl. auto.
        -- exists z. simpl. auto.
    + intros [y [[<-|[<-|Hy]] H]].
      * destruct (proj2 IH (ex_intro _ r (conj (or_introl eq_refl) H)))
          as [z [Hz Hr]].
        exists z. simpl. auto.
      * exists a. simpl. auto.
      * destruct (proj2 IH (ex_intro _ y (conj (or_intror Hy) H)))
          as [z [Hz Hr]].
        exists z. simpl. auto.
Qed.

Lemma give_cons (r : Rule) (l m : list Rule) (d : bool) (w : list byte) (p : Perm) :
  (rules_give l d w p <-> rules_give m d w p) ->
  (rules_give (r :: l) d w p <-> rules_give (r :: m) d w p).
Proof.
  unfold rules_give. intros [H1 H2]. split; intros [y [[<-|Hy] H]].
  - exists r. simpl. auto.
  - destruct (H1 (ex_intro _ y (conj Hy H))) as [z [Hz Hr]]. exists z. simpl. auto.
  - exists r. simpl. auto.
  - destruct (H2 (ex_intro _ y (conj Hy H))) as [z [Hz Hr]]. exists z. simpl. auto.
Qed.

Lemma exec_cons (r : Rule) (l m : list Rule) (w : list byte) (x : ExecType) :
  (rules_exec l w x <-> rules_exec m w x) ->
  (rules_exec (r :: l) w x <-> rules_exec (r :: m) w x).
Proof.
  unfold rules_exec. intros [H1 H2]. split; intros [y [[<-|Hy] H]].
  - exists r. simpl. auto.
  - destruct (H1 (ex_intro _ y (conj Hy H))) as [z [Hz Hr]]. exists z. simpl. auto.
  - exists r. simpl. auto.
  - destruct (H2 (ex_intro _ y (conj Hy H))) as [z [Hz Hr]]. exists z. simpl. auto.
Qed.

Lemma merge_rules_give (l : list Rule) (d : bool) (w : list byte) (p : Perm) :
  rules_give (merge_rules l) d w p <-> rules_give l d w p.
Proof.
  induction l as [|r l IH]; [reflexivity|]. simpl merge_rules.
  rewrite insert_rule_give. apply give_cons. exact IH.
Qed.

Lemma merge_rules_exec (l : list Rule) (w : list byte) (x : ExecType) :
  rules_exec (merge_rules l) w x <-> rules_exec l w x.
Proof.
  induction l as [|r l IH]; [reflexivity|]. simpl merge_rules.
  rewrite insert_rule_exec. apply exec_cons. exact IH.
Qed.

(* ------------------------------------------------------------------ *)
(* Accept information.                                                 *)

(* What a matched expression contributes to a state. nd_class: it only says
   that the class is mediated. *)
Record Node : Type := {
  nd_perms : list Perm;
  nd_deny : bool;
  nd_exec : option ExecType;
  nd_class : bool }.

Definition node_dec (a b : Node) : {a = b} + {a <> b}.
Proof.
  decide equality; try apply Bool.bool_dec.
  - apply exec_dec.
  - apply (list_eq_dec perm_dec).
Defined.

(* The accept information of a set of nodes: allowed and denied permissions,
   each accumulated; execute transitions, apart; the mark of the class. *)
Definition at_perm (N : Node -> Prop) (deny : bool) (p : Perm) : Prop :=
  exists n, N n /\ nd_deny n = deny /\ In p (nd_perms n).

Definition at_exec (N : Node -> Prop) (x : ExecType) : Prop :=
  exists n, N n /\ nd_deny n = false /\ nd_exec n = Some x.

Definition at_class (N : Node -> Prop) : Prop := exists n, N n /\ nd_class n = true.

(* A rule conflict: two execute transitions for one input. *)
Definition conflict (N : Node -> Prop) : Prop :=
  exists x y, at_exec N x /\ at_exec N y /\ x <> y.

(* Accept sets that can be combined. *)
Definition combinable (N M : Node -> Prop) : Prop :=
  (forall d p, at_perm N d p <-> at_perm M d p) /\
  (forall x, at_exec N x <-> at_exec M x) /\
  (at_class N <-> at_class M).

Lemma combinable_refl (N : Node -> Prop) : combinable N N.
Proof. repeat split; auto. Qed.

Lemma combinable_sym (N M : Node -> Prop) : combinable N M -> combinable M N.
Proof.
  intros [H1 [H2 H3]]. split; [|split]; [intros d p|intros x|];
    symmetry; auto.
Qed.

Lemma combinable_trans (N M K : Node -> Prop) :
  combinable N M -> combinable M K -> combinable N K.
Proof.
  intros [H1 [H2 H3]] [K1 [K2 K3]]. split; [|split].
  - intros d p. rewrite H1. apply K1.
  - intros x. rewrite H2. apply K2.
  - rewrite H3. exact K3.
Qed.

(* ------------------------------------------------------------------ *)
(* Trees of a policy, and the state machine.                           *)

Definition Tree : Type := (Regex * Node)%type.

Definition rule_node (r : Rule) : Node :=
  {| nd_perms := ru_perms r;
     nd_deny := ru_deny r;
     nd_exec := ru_exec r;
     nd_class := false |}.

Definition class_node : Node :=
  {| nd_perms := []; nd_deny := false; nd_exec := None; nd_class := true |}.

Definition build_trees (rs : list Rule) (mediated : list byte) : list Tree :=
  map (fun r => (rule_regex r, rule_node r)) rs ++
  map (fun c => (RSet false [c], class_node)) mediated.

Definition simplify_trees (ts : list Tree) : list Tree :=
  map (fun t => (simplify (fst t), snd t)) ts.

(* A state is what is left to match of every expression. The construction is
   direct from the trees: no nondeterministic automaton comes in between. *)
Definition St : Type := list Tree.

Definition st_dec (a b : St) : {a = b} + {a <> b}.
Proof.
  apply list_eq_dec. decide equality; [apply node_dec|apply regex_dec].
Defined.

Record Machine : Type := {
  mc_start : St;
  mc_states : list St;
  mc_next : St -> byte -> St;
  mc_accept : St -> list Node }.

Definition tree_next (q : St) (b : byte) : St :=
  map (fun t => (simplify (residual b (fst t)), snd t)) q.

Definition tree_accept (q : St) : list Node :=
  map snd (filter (fun t => nullable (fst t)) q).

Definition tree_machine (ts : list Tree) (states : list St) : Machine :=
  {| mc_start := ts;
     mc_states := states;
     mc_next := tree_next;
     mc_accept := tree_accept |}.

Definition mc_run (m : Machine) (q : St) (w : list byte) : St :=
  fold_left (mc_next m) w q.

Definition accepted (m : Machine) (q : St) : Node -> Prop :=
  fun n => In n (mc_accept m q).

(* The state list holds the start state and is closed. *)
Definition machine_wf (m : Machine) : Prop :=
  In (mc_start m) (mc_states m) /\
  forall q b, In q (mc_states m) -> In (mc_next m q b) (mc_states m).

(* ------------------------------------------------------------------ *)
(* Minimization.                                                       *)

(* A partition, given by the state that stands for each class: a class holds
   states with accept sets that can be combined, and goes to one class on
   each byte. *)
Definition stable_partition (m : Machine) (rep : St -> St) : Prop :=
  forall q, In q (mc_states m) ->
    In (rep q) (mc_states m) /\ rep (rep q) = rep q /\
    combinable (accepted m q) (accepted m (rep q)) /\
    forall b, rep (mc_next m (rep q) b) = rep (mc_next m q b).

Definition class_members (m : Machine) (rep : St -> St) (q : St) : list St :=
  filter (fun x => if st_dec (rep x) q then true else false) (mc_states m).

(* The minimized machine: the accept set of a class is that of all its
   members together. *)
Definition minimize (m : Machine) (rep : St -> St) (states : list St) : Machine :=
  {| mc_start := rep (mc_start m);
     mc_states := states;
     mc_next := fun q b => rep (mc_next m q b);
     mc_accept := fun q => flat_map (mc_accept m) (class_members m rep q) |}.

(* No unreachable state is left. *)
Definition all_reachable (m : Machine) : Prop :=
  forall q, In q (mc_states m) -> exists w, mc_run m (mc_start m) w = q.

Lemma class_members_in (m : Machine) (rep : St -> St) (q x : St) :
  In x (class_members m rep q) <-> In x (mc_states m) /\ rep x = q.
Proof.
  unfold class_members. rewrite filter_In.
  destruct (st_dec (rep x) q); split; intros [H1 H2]; split; auto; discriminate.
Qed.

Lemma run_in_states (m : Machine) (w : list byte) (q : St) :
  machine_wf m -> In q (mc_states m) -> In (mc_run m q w) (mc_states m).
Proof.
  intros [_ Hc]. revert q. induction w as [|b w IH]; intros q Hq; [exact Hq|].
  simpl. apply IH. apply Hc. exact Hq.
Qed.

Lemma minimize_run (m : Machine) (rep : St -> St) (sts : list St) (w : list byte)
    (q : St) :
  machine_wf m -> stable_partition m rep -> In q (mc_states m) ->
  mc_run (minimize m rep sts) (rep q) w = rep (mc_run m q w).
Proof.
  intros [H0 Hc] Hp. revert q. induction w as [|b w IH]; intros q Hq;
    [reflexivity|].
  simpl. destruct (Hp q Hq) as [_ [_ [_ Hn]]]. rewrite Hn. apply IH.
  apply Hc. exact Hq.
Qed.

Lemma minimize_accept (m : Machine) (rep : St -> St) (sts : list St) (q : St) :
  stable_partition m rep -> In q (mc_states m) ->
  combinable (accepted (minimize m rep sts) (rep q)) (accepted m q).
Proof.
  intros Hp Hq.
  assert (HA : forall n, accepted (minimize m rep sts) (rep q) n <->
            exists x, In x (mc_states m) /\ rep x = rep q /\ accepted m x n).
  { intros n. unfold accepted. simpl. rewrite in_flat_map. split.
    - intros [x [Hx Hn]]. apply class_members_in in Hx. exists x. tauto.
    - intros [x [Hx [E Hn]]]. exists x. split; [|exact Hn].
      apply class_members_in. auto. }
  assert (HC : forall x, In x (mc_states m) -> rep x = rep q ->
            combinable (accepted m x) (accepted m q)).
  { intros x Hx E. destruct (Hp x Hx) as [_ [_ [C1 _]]].
    destruct (Hp q Hq) as [_ [_ [C2 _]]]. rewrite E in C1.
    eapply combinable_trans; [exact C1|]. apply combinable_sym. exact C2. }
  split; [|split].
  - intros d p. split.
    + intros [n [Hn Hr]]. apply HA in Hn. destruct Hn as [x [Hx [E Hn]]].
      apply (proj1 (HC x Hx E)). exists n. auto.
    + intros [n [Hn Hr]]. exists n. split; [|exact Hr]. apply HA. eauto.
  - intros x0. split.
    + intros [n [Hn Hr]]. apply HA in Hn. destruct Hn as [x [Hx [E Hn]]].
      apply (proj1 (proj2 (HC x Hx E))). exists n. auto.
    + intros [n [Hn Hr]]. exists n. split; [|exact Hr]. apply HA. eauto.
  - split.
    + intros [n [Hn Hr]]. apply HA in Hn. destruct Hn as [x [Hx [E Hn]]].
      apply (proj2 (proj2 (HC x Hx E))). exists n. auto.
    + intros [n [Hn Hr]]. exists n. split; [|exact Hr]. apply HA. eauto.
Qed.

(* P62: states with accept sets that can not be combined are in different
   classes; and a conflict in a state of the minimized machine is one that a
   state of its class had before. *)
Theorem minimization_adds_no_conflict (m : Machine) (rep : St -> St)
    (sts : list St) :
  stable_partition m rep ->
  (forall q r, In q (mc_states m) -> In r (mc_states m) ->
     ~ combinable (accepted m q) (accepted m r) -> rep q <> rep r) /\
  (forall q, conflict (accepted (minimize m rep sts) q) ->
     exists r, In r (mc_states m) /\ rep r = q /\ conflict (accepted m r)).
Proof.
  intros Hp. split.
  - intros q r Hq Hr Hn E. apply Hn.
    destruct (Hp q Hq) as [_ [_ [C1 _]]]. destruct (Hp r Hr) as [_ [_ [C2 _]]].
    rewrite E in C1. eapply combinable_trans; [exact C1|].
    apply combinable_sym. exact C2.
  - intros q [x [y [Hx [Hy Hne]]]].
    assert (HM : exists r, In r (mc_states m) /\ rep r = q).
    { destruct Hx as [n [Hn _]]. unfold accepted in Hn. simpl in Hn.
      apply in_flat_map in Hn. destruct Hn as [r [Hr _]].
      apply class_members_in in Hr. eauto. }
    destruct HM as [r [Hr <-]]. exists r. split; [exact Hr|].
    split; [reflexivity|].
    destruct (minimize_accept m rep sts r Hp Hr) as [_ [C _]].
    exists x, y. split; [apply C; exact Hx|]. split; [apply C; exact Hy|exact Hne].
Qed.

(* ------------------------------------------------------------------ *)
(* Compression.                                                        *)

(* The compressed tables stand for the machine: each state has a number, the
   start state the first one, and the tables give the same transitions and
   the same accept information. *)
Definition tables_follow (m : Machine) (d : Dfa) (number : St -> nat) : Prop :=
  number (mc_start m) = first_state /\
  forall q, In q (mc_states m) ->
    (forall b, exists w, dfa_next d (number q) (byte_code b) =
       Some (number (mc_next m q b), w)) /\
    (forall p, In p (pe_allow (state_entry d (number q))) <->
       at_perm (accepted m q) false p) /\
    (forall p, In p (pe_deny (state_entry d (number q))) <->
       at_perm (accepted m q) true p) /\
    match pe_exec (state_entry d (number q)) with
    | Some x => at_exec (accepted m q) x
    | None => forall x, ~ at_exec (accepted m q) x
    end.

Lemma tables_run (m : Machine) (d : Dfa) (number : St -> nat) (w : list byte)
    (q : St) :
  machine_wf m -> tables_follow m d number -> In q (mc_states m) ->
  exists n, dfa_run d (number q) (map byte_code w) =
    Some (number (mc_run m q w), n).
Proof.
  intros [H0 Hc] [_ Ht]. revert q. induction w as [|b w IH]; intros q Hq; simpl.
  - eauto.
  - destruct (Ht q Hq) as [Hn _]. destruct (Hn b) as [k E]. rewrite E.
    destruct (IH (mc_next m q b) (Hc q b Hq)) as [n F]. rewrite F. eauto.
Qed.

(* ------------------------------------------------------------------ *)
(* The compiler, as a state machine.                                   *)

Inductive CompileStage : Type :=
  | CgParsed (rs : list Rule)
  | CgMerged (rs : list Rule)
  | CgTrees (ts : list Tree)
  | CgSimplified (ts : list Tree)
  | CgMachine (m : Machine)
  | CgMinimized (m : Machine)
  | CgCompressed (m : Machine) (d : Dfa).

Record CompileState : Type := {
  cg_source : Source;
  cg_stage : CompileStage }.

Inductive CompileAction : Type :=
  | CMerge
  | CBuild
  | CSimplify
  | CConstruct (states : list St)
  | CMinimize (rep : St -> St) (states : list St)
  | CCompress (d : Dfa) (number : St -> nat).

Definition at_stage (s : CompileState) (g : CompileStage) : CompileState :=
  {| cg_source := cg_source s; cg_stage := g |}.

Inductive compile_step : CompileState -> CompileAction -> CompileState -> Prop :=
  | GS_merge (s : CompileState) (rs : list Rule) :
      cg_stage s = CgParsed rs ->
      compile_step s CMerge (at_stage s (CgMerged (merge_rules rs)))
  | GS_build (s : CompileState) (rs : list Rule) :
      cg_stage s = CgMerged rs ->
      compile_step s CBuild
        (at_stage s (CgTrees (build_trees rs (src_mediated (cg_source s)))))
  | GS_simplify (s : CompileState) (ts : list Tree) :
      cg_stage s = CgTrees ts ->
      compile_step s CSimplify (at_stage s (CgSimplified (simplify_trees ts)))
  | GS_construct (s : CompileState) (ts : list Tree) (states : list St) :
      cg_stage s = CgSimplified ts ->
      machine_wf (tree_machine ts states) ->
      compile_step s (CConstruct states)
        (at_stage s (CgMachine (tree_machine ts states)))
  | GS_minimize (s : CompileState) (m : Machine) (rep : St -> St)
        (states : list St) :
      cg_stage s = CgMachine m ->
      stable_partition m rep ->
      machine_wf (minimize m rep states) ->
      all_reachable (minimize m rep states) ->
      compile_step s (CMinimize rep states)
        (at_stage s (CgMinimized (minimize m rep states)))
  | GS_compress (s : CompileState) (m : Machine) (d : Dfa) (number : St -> nat) :
      cg_stage s = CgMinimized m ->
      tables_follow m d number ->
      compile_step s (CCompress d number) (at_stage s (CgCompressed m d)).

Definition compile_init (s : CompileState) : Prop :=
  cg_stage s = CgParsed (src_rules (cg_source s)).

Definition CompilerSystem : System :=
  {| State := CompileState;
     Action := CompileAction;
     init := compile_init;
     step := compile_step |}.

(* ------------------------------------------------------------------ *)
(* The properties.                                                     *)

(* The machine of a stage, before or after minimization or compression. *)
Definition stage_machine (g : CompileStage) : option Machine :=
  match g with
  | CgMachine m => Some m
  | CgMinimized m => Some m
  | CgCompressed m _ => Some m
  | _ => None
  end.

(* The accept information that machine m gives an input. *)
Definition result_of (m : Machine) (w : list byte) : Node -> Prop :=
  accepted m (mc_run m (mc_start m) w).

(* P61: for any input, the allowed permissions are those of all the rules of
   the source that match it, deny rules left out; the denied ones are those
   of the matching deny rules; the execute transitions are kept apart. The
   compressed tables give the same permissions. *)
Definition permissions_accumulate (s : CompileState) : Prop :=
  forall m, stage_machine (cg_stage s) = Some m ->
    forall w,
      (forall p, at_perm (result_of m w) false p <->
         rules_give (src_rules (cg_source s)) false w p) /\
      (forall p, at_perm (result_of m w) true p <->
         rules_give (src_rules (cg_source s)) true w p) /\
      (forall x, at_exec (result_of m w) x <->
         rules_exec (src_rules (cg_source s)) w x) /\
      (forall d, cg_stage s = CgCompressed m d ->
         exists q n, dfa_run d first_state (map byte_code w) = Some (q, n) /\
           forall p, In p (pe_allow (state_entry d q)) <->
             rules_give (src_rules (cg_source s)) false w p).

(* P63: after the byte of a class, a machine of any stage says that the class
   is mediated exactly when the source does, whatever rules it has for it. *)
Definition mediated_class_kept (s : CompileState) : Prop :=
  forall m c, stage_machine (cg_stage s) = Some m ->
    (at_class (result_of m [c]) <-> In c (src_mediated (cg_source s))).

(* The nodes N are what the source says of the input w. *)
Definition means (src : Source) (w : list byte) (N : Node -> Prop) : Prop :=
  (forall d p, at_perm N d p <-> rules_give (src_rules src) d w p) /\
  (forall x, at_exec N x <-> rules_exec (src_rules src) w x) /\
  (at_class N <-> exists c, In c (src_mediated src) /\ w = [c]).

Definition node_at (ts : list Tree) (w : list byte) : Node -> Prop :=
  fun n => exists t, In (t, n) ts /\ Matches t w.

Definition stage_ok (s : CompileState) : Prop :=
  match cg_stage s with
  | CgParsed rs => rs = src_rules (cg_source s)
  | CgMerged rs => rs = merge_rules (src_rules (cg_source s))
  | CgTrees ts => forall w, means (cg_source s) w (node_at ts w)
  | CgSimplified ts => forall w, means (cg_source s) w (node_at ts w)
  | CgMachine m => machine_wf m /\ forall w, means (cg_source s) w (result_of m w)
  | CgMinimized m =>
      machine_wf m /\ forall w, means (cg_source s) w (result_of m w)
  | CgCompressed m d =>
      machine_wf m /\ (forall w, means (cg_source s) w (result_of m w)) /\
      exists number, tables_follow m d number
  end.

Lemma means_combinable (src : Source) (w : list byte) (N M : Node -> Prop) :
  combinable N M -> means src w M -> means src w N.
Proof.
  intros [C1 [C2 C3]] [H1 [H2 H3]]. split; [|split].
  - intros d p. rewrite C1. apply H1.
  - intros x. rewrite C2. apply H2.
  - rewrite C3. exact H3.
Qed.

Lemma same_nodes_combinable (N M : Node -> Prop) :
  (forall n, N n <-> M n) -> combinable N M.
Proof.
  intros H. split; [|split].
  - intros d p. split; intros [n [Hn Hr]]; exists n; split; auto; apply H; exact Hn.
  - intros x. split; intros [n [Hn Hr]]; exists n; split; auto; apply H; exact Hn.
  - split; intros [n [Hn Hr]]; exists n; split; auto; apply H; exact Hn.
Qed.

Lemma class_set_match (c : byte) (w : list byte) :
  Matches (RSet false [c]) w <-> w = [c].
Proof.
  rewrite match_set. unfold in_set. simpl. split.
  - intros [b [-> H]]. rewrite orb_false_r in H.
    apply byte_dec_bl in H. subst. reflexivity.
  - intros ->. exists c. split; [reflexivity|]. rewrite orb_false_r.
    apply byte_dec_lb. reflexivity.
Qed.

Lemma build_trees_mean (src : Source) (w : list byte) :
  means src w
    (node_at (build_trees (merge_rules (src_rules src)) (src_mediated src)) w).
Proof.
  assert (HN : forall n,
    node_at (build_trees (merge_rules (src_rules src)) (src_mediated src)) w n <->
    (exists r, In r (merge_rules (src_rules src)) /\ n = rule_node r /\
       Matches (rule_regex r) w) \/
    (n = class_node /\ exists c, In c (src_mediated src) /\ w = [c])).
  { intros n. unfold node_at, build_trees. split.
    - intros [t [Hin Hm]]. apply in_app_or in Hin. destruct Hin as [Hin|Hin];
        apply in_map_iff in Hin; destruct Hin as [y [E Hy]]; injection E as <- <-.
      + left. eauto.
      + right. apply class_set_match in Hm. eauto.
    - intros [[r [Hr [-> Hm]]]|[-> [c [Hc Hw]]]].
      + exists (rule_regex r). split; [|exact Hm]. apply in_or_app. left.
        apply in_map_iff. eauto.
      + exists (RSet false [c]). split; [|apply class_set_match; exact Hw].
        apply in_or_app. right. apply in_map_iff. eauto. }
  split; [|split].
  - intros d p. rewrite <- merge_rules_give. split.
    + intros [n [Hn [Hd Hp]]]. apply HN in Hn.
      destruct Hn as [[r [Hr [-> Hm]]]|[-> _]]; [|destruct Hp].
      exists r. auto.
    + intros [r [Hr [Hd [Hm Hp]]]]. exists (rule_node r).
      split; [apply HN; left; eauto|auto].
  - intros x. rewrite <- merge_rules_exec. split.
    + intros [n [Hn [Hd Hp]]]. apply HN in Hn.
      destruct Hn as [[r [Hr [-> Hm]]]|[-> _]]; [|discriminate].
      exists r. auto.
    + intros [r [Hr [Hd [Hm Hp]]]]. exists (rule_node r).
      split; [apply HN; left; eauto|auto].
  - split.
    + intros [n [Hn Hc]]. apply HN in Hn.
      destruct Hn as [[r [Hr [-> Hm]]]|[_ H]]; [discriminate|exact H].
    + intros H. exists class_node. split; [apply HN; right; auto|reflexivity].
Qed.

Lemma simplify_trees_nodes (ts : list Tree) (w : list byte) (n : Node) :
  node_at (simplify_trees ts) w n <-> node_at ts w n.
Proof.
  unfold node_at, simplify_trees. split.
  - intros [t [Hin Hm]]. apply in_map_iff in Hin. destruct Hin as [[r k] [E Hy]].
    injection E as <- <-. exists r. split; [exact Hy|].
    apply simplify_spec. exact Hm.
  - intros [t [Hin Hm]]. exists (simplify t). split.
    + apply in_map_iff. exists (t, n). auto.
    + apply simplify_spec. exact Hm.
Qed.

Lemma tree_next_nodes (q : St) (b : byte) (w : list byte) (n : Node) :
  node_at (tree_next q b) w n <-> node_at q (b :: w) n.
Proof.
  unfold node_at, tree_next. split.
  - intros [t [Hin Hm]]. apply in_map_iff in Hin. destruct Hin as [[r k] [E Hy]].
    injection E as <- <-. exists r. split; [exact Hy|].
    apply residual_spec. apply simplify_spec. exact Hm.
  - intros [t [Hin Hm]]. exists (simplify (residual b t)). split.
    + apply in_map_iff. exists (t, n). auto.
    + apply simplify_spec. apply residual_spec. exact Hm.
Qed.

(* The machine built from the trees accepts, for each input, the nodes of the
   trees that match it. *)
Lemma tree_machine_nodes (ts : list Tree) (sts : list St) (w : list byte) (q : St)
    (n : Node) :
  accepted (tree_machine ts sts) (mc_run (tree_machine ts sts) q w) n <->
  node_at q w n.
Proof.
  revert q. induction w as [|b w IH]; intros q.
  - unfold accepted, node_at. simpl. unfold tree_accept. rewrite in_map_iff. split.
    + intros [[r k] [<- Hin]]. apply filter_In in Hin. destruct Hin as [Hin Hn].
      exists r. split; [exact Hin|]. apply nullable_spec. exact Hn.
    + intros [t [Hin Hm]]. exists (t, n). split; [reflexivity|].
      apply filter_In. split; [exact Hin|]. apply nullable_spec. exact Hm.
  - rewrite <- tree_next_nodes. apply IH.
Qed.

Lemma stage_ok_holds : Invariant CompilerSystem stage_ok.
Proof.
  apply invariant_of_inductive. split.
  - intros s H. unfold stage_ok. simpl in H. unfold compile_init in H.
    rewrite H. reflexivity.
  - intros s a s' HI Hst. simpl in Hst. unfold stage_ok in HI.
    destruct Hst as [s rs E|s rs E|s ts E|s ts sts E Hw|s m rep sts E Hp Hw Hr
      |s m d number E Ht]; rewrite E in HI; unfold stage_ok; simpl.
    + rewrite HI. reflexivity.
    + rewrite HI. intros w. apply build_trees_mean.
    + intros w. eapply means_combinable; [|apply HI].
      apply same_nodes_combinable. intros n. apply simplify_trees_nodes.
    + split; [exact Hw|]. intros w. eapply means_combinable; [|apply HI].
      apply same_nodes_combinable. intros n. apply tree_machine_nodes.
    + split; [exact Hw|]. intros w. destruct HI as [Hwf HM].
      eapply means_combinable; [|apply HM]. unfold result_of.
      change (mc_start (minimize m rep sts)) with (rep (mc_start m)).
      rewrite minimize_run by (try exact Hwf; try exact Hp; apply Hwf).
      apply minimize_accept; [exact Hp|]. apply run_in_states; [exact Hwf|].
      apply Hwf.
    + destruct HI as [Hwf HM]. eauto.
Qed.

Lemma stage_machine_means (s : CompileState) (m : Machine) :
  stage_ok s -> stage_machine (cg_stage s) = Some m ->
  machine_wf m /\ forall w, means (cg_source s) w (result_of m w).
Proof.
  unfold stage_ok. intros H E. destruct (cg_stage s); simpl in E;
    try discriminate; injection E as <-; tauto.
Qed.

Theorem permissions_accumulate_holds :
  Invariant CompilerSystem permissions_accumulate.
Proof.
  intros s Hs m Hm w. pose proof (stage_ok_holds s Hs) as HI.
  destruct (stage_machine_means s m HI Hm) as [Hwf HM].
  destruct (HM w) as [H1 [H2 _]]. split; [intros p; apply H1|].
  split; [intros p; apply H1|]. split; [exact H2|].
  intros d Hd. unfold stage_ok in HI. rewrite Hd in HI.
  destruct HI as [_ [_ [number Ht]]].
  destruct (tables_run m d number w (mc_start m) Hwf Ht (proj1 Hwf)) as [n En].
  rewrite (proj1 Ht) in En. eexists _, n. split; [exact En|]. intros p.
  rewrite <- H1.
  apply (proj2 Ht). apply run_in_states; [exact Hwf|]. apply Hwf.
Qed.

Theorem mediated_class_kept_holds : Invariant CompilerSystem mediated_class_kept.
Proof.
  intros s Hs m c Hm. pose proof (stage_ok_holds s Hs) as HI.
  destruct (stage_machine_means s m HI Hm) as [_ HM].
  destruct (HM [c]) as [_ [_ H]]. rewrite H. split.
  - intros [x [Hx E]]. injection E as <-. exact Hx.
  - eauto.
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

(* A policy that marks one class as mediated and has no rule at all. *)
Definition empty_class : Source := {| src_rules := []; src_mediated := [x02] |}.

Definition class_start : St := [(RSet false [x02], class_node)].

Definition class_seen : St := [(REmpty, class_node)].

Definition class_dead : St := [(RNone, class_node)].

Definition class_states : list St := [class_start; class_seen; class_dead].

Definition class_machine : Machine := tree_machine class_start class_states.

Definition class_minimized : Machine :=
  minimize class_machine (fun q => q) class_states.

Lemma class_machine_wf : machine_wf class_machine.
Proof.
  split; [left; reflexivity|]. intros q b [<-|[<-|[<-|[]]]].
  - destruct b; simpl; auto.
  - right. right. left. reflexivity.
  - right. right. left. reflexivity.
Qed.

(* It is compiled up to the minimized machine, where the class is neither
   merged with what is not mediated nor lost. *)
Theorem empty_class_compiles :
  Reachable CompilerSystem
    {| cg_source := empty_class; cg_stage := CgMinimized class_minimized |}.
Proof.
  assert (R0 : Reachable CompilerSystem
    {| cg_source := empty_class; cg_stage := CgParsed [] |})
    by (apply R_init; reflexivity).
  assert (R1 : Reachable CompilerSystem
    {| cg_source := empty_class; cg_stage := CgMerged [] |})
    by (eapply R_step; [exact R0|]; exact (GS_merge
          {| cg_source := empty_class; cg_stage := CgParsed [] |} [] eq_refl)).
  assert (R2 : Reachable CompilerSystem
    {| cg_source := empty_class; cg_stage := CgTrees class_start |})
    by (eapply R_step; [exact R1|]; exact (GS_build
          {| cg_source := empty_class; cg_stage := CgMerged [] |} [] eq_refl)).
  assert (R3 : Reachable CompilerSystem
    {| cg_source := empty_class; cg_stage := CgSimplified class_start |})
    by (eapply R_step; [exact R2|]; exact (GS_simplify
          {| cg_source := empty_class; cg_stage := CgTrees class_start |}
          class_start eq_refl)).
  assert (R4 : Reachable CompilerSystem
    {| cg_source := empty_class; cg_stage := CgMachine class_machine |})
    by (eapply R_step; [exact R3|]; exact (GS_construct
          {| cg_source := empty_class; cg_stage := CgSimplified class_start |}
          class_start class_states eq_refl class_machine_wf)).
  eapply R_step; [exact R4|].
  apply (GS_minimize
    {| cg_source := empty_class; cg_stage := CgMachine class_machine |}
    class_machine (fun q => q) class_states eq_refl).
  - intros q Hq. split; [exact Hq|]. split; [reflexivity|].
    split; [apply combinable_refl|reflexivity].
  - exact class_machine_wf.
  - intros q [<-|[<-|[<-|[]]]].
    + exists []. reflexivity.
    + exists [x02]. reflexivity.
    + exists [x00]. reflexivity.
Qed.

(* A stage that lost the mark of its class, and one that gives a permission
   that no rule gives. *)
Definition wrong_machine (n : list Node) : CompileState :=
  {| cg_source := empty_class;
     cg_stage := CgMachine {| mc_start := [];
                              mc_states := [[]];
                              mc_next := fun q _ => q;
                              mc_accept := fun _ => n |} |}.

Theorem mediated_class_kept_excludes : Excludes mediated_class_kept.
Proof.
  exists (wrong_machine []). intros H.
  destruct (proj2 (H _ x02 eq_refl) (or_introl eq_refl)) as [n [Hn _]].
  destruct Hn.
Qed.

Theorem permissions_accumulate_excludes : Excludes permissions_accumulate.
Proof.
  exists (wrong_machine [{| nd_perms := [PermR];
                            nd_deny := false;
                            nd_exec := None;
                            nd_class := false |}]).
  intros H. destruct (H _ eq_refl []) as [H1 _].
  destruct (proj1 (H1 PermR)) as [r [Hr _]]; [|destruct Hr].
  eexists. split; [left; reflexivity|]. split; [reflexivity|].
  left. reflexivity.
Qed.
