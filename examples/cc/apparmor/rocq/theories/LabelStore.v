(* C5, the label store: the canonical labels of each namespace, their merge,
   and the way from an outdated label to its current version. *)
From Stdlib Require Import String List Arith Bool Sorted Lia.
From AppArmor Require Import Cleanroom DataModel.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* Labels.                                                             *)

(* The profiles that labels are made of. A replacement does not alter a
   profile: it makes a new version of it, and the old version stays what it
   was, for the labels that hold it. pt_version: the current version of each
   profile. pt_mode: the mode of each version. *)
Record ProfileTable : Type := {
  pt_version : ProfileId -> nat;
  pt_mode : ProfileId -> nat -> Mode }.

(* The mode of a profile now. *)
Definition current_mode (t : ProfileTable) (p : ProfileId) : Mode :=
  pt_mode t p (pt_version t p).

Definition replace_profile (t : ProfileTable) (p : ProfileId) (m : Mode)
    : ProfileTable :=
  {| pt_version := fun q =>
       if pid_eqb q p then S (pt_version t p) else pt_version t q;
     pt_mode := fun q k =>
       if pid_eqb q p && Nat.eqb k (S (pt_version t p)) then m
       else pt_mode t q k |}.

(* A member is a profile as the label refers to it: which profile, and which
   version of it. Its mode is not in the label: the table has it. *)
Record Member : Type := {
  mb_id : ProfileId;
  mb_version : nat }.

Definition member_mode (t : ProfileTable) (m : Member) : Mode :=
  pt_mode t (mb_id m) (mb_version m).

Record Label : Type := {
  lb_members : list Member;
  lb_unconfined : bool;
  lb_invalid : bool }.

Definition label_ids (l : Label) : list ProfileId := map mb_id (lb_members l).

(* The text name of a label. *)
Definition label_name (l : Label) : string := label_text (label_ids l).

(* The members of the label of a set of profiles: the names merged and sorted,
   each at its current version. *)
Definition current_members (t : ProfileTable) (ids : list ProfileId) : list Member :=
  map (fun p => {| mb_id := p; mb_version := pt_version t p |}) (canon ids).

(* The label of a set of profiles, flagged unconfined when every member is. *)
Definition make_label (t : ProfileTable) (ids : list ProfileId) : Label :=
  {| lb_members := current_members t ids;
     lb_unconfined :=
       forallb (fun m => mode_eqb (member_mode t m) MUnconfined)
         (current_members t ids);
     lb_invalid := false |}.

(* The merge of two labels: the set of the members of both. *)
Definition merge_ids (a b : Label) : list ProfileId := label_ids a ++ label_ids b.

(* What happened to a member profile that outdates the labels it is in. *)
Inductive MemberChange : Type :=
  | Renamed (p q : ProfileId)
  | Removed (p : ProfileId).

Definition changed_member (c : MemberChange) : ProfileId :=
  match c with
  | Renamed p _ => p
  | Removed p => p
  end.

(* The members of the new label. A label that loses its last member becomes
   the unconfined one of its namespace. *)
Definition changed_ids (n : NsPath) (c : MemberChange) (l : list ProfileId)
    : list ProfileId :=
  match c with
  | Renamed p q => map (fun x => if pid_eqb x p then q else x) l
  | Removed p =>
      match filter (fun x => negb (pid_eqb x p)) l with
      | [] => [unconfined_of n]
      | r => r
      end
  end.

(* ------------------------------------------------------------------ *)
(* The store, as a state machine.                                      *)

(* lc_current: the label that replaced this one, once it is outdated. *)
Record LCell : Type := {
  lc_ns : NsPath;
  lc_label : Label;
  lc_in_tree : bool;
  lc_refs : nat;
  lc_current : option nat }.

(* What a lockless lookup returns: nothing yet, memory that was reclaimed, no
   label because the last reference to it was dropped, or a label, with its
   cell as the lookup found it. *)
Inductive LabelLookup : Type :=
  | LookedNothing
  | LookedReclaimed
  | LookedReleased
  | LookedLabel (v : nat) (c : LCell).

(* ts_profiles: the profiles, with their versions. ts_open: the pointers that
   each lockless reader obtained in its read section. ts_found: what the last
   lockless lookup returned. *)
Record LabelState : Type := {
  ts_heap : nat -> option LCell;
  ts_next : nat;
  ts_profiles : ProfileTable;
  ts_open : nat -> option (list nat);
  ts_found : LabelLookup }.

Inductive LabelAction : Type :=
  | TInsert (n : NsPath) (ids : list ProfileId)
  | TMerge (n : NsPath) (v w : nat)
  | TChange (v : nat) (c : MemberChange)
  | TReplace (p : ProfileId) (m : Mode)
  | TRefresh (v : nat)
  | TGet (v : nat)
  | TPut (v : nat)
  | TEnter (r : nat)
  | TFind (r v : nat)
  | TTake (r v : nat)
  | TExit (r : nat)
  | TReclaim (v : nat).

Definition with_heap (s : LabelState) (h : nat -> option LCell) (next : nat)
    : LabelState :=
  {| ts_heap := h;
     ts_next := next;
     ts_profiles := ts_profiles s;
     ts_open := ts_open s;
     ts_found := ts_found s |}.

Definition with_open (s : LabelState) (o : nat -> option (list nat)) : LabelState :=
  {| ts_heap := ts_heap s;
     ts_next := ts_next s;
     ts_profiles := ts_profiles s;
     ts_open := o;
     ts_found := ts_found s |}.

Definition with_found (s : LabelState) (l : LabelLookup) : LabelState :=
  {| ts_heap := ts_heap s;
     ts_next := ts_next s;
     ts_profiles := ts_profiles s;
     ts_open := ts_open s;
     ts_found := l |}.

(* Insertion makes the label valid; its creator holds the first reference. *)
Definition create_label (s : LabelState) (n : NsPath) (ids : list ProfileId)
    : LabelState :=
  with_heap s
    (upd (ts_heap s) (ts_next s)
       (Some {| lc_ns := n;
                lc_label := make_label (ts_profiles s) ids;
                lc_in_tree := true;
                lc_refs := 1;
                lc_current := None |}))
    (S (ts_next s)).

Definition edit_cell (s : LabelState) (v : nat) (f : LCell -> LCell) : LabelState :=
  with_heap s (upd (ts_heap s) v (option_map f (ts_heap s v))) (ts_next s).

Definition set_refs (r : nat) (c : LCell) : LCell :=
  {| lc_ns := lc_ns c;
     lc_label := lc_label c;
     lc_in_tree := lc_in_tree c && negb (Nat.eqb r 0);
     lc_refs := r;
     lc_current := lc_current c |}.

Definition get_ref (c : LCell) : LCell := set_refs (S (lc_refs c)) c.

(* The release of the last reference takes the label out of the tree. *)
Definition put_ref (c : LCell) : LCell := set_refs (pred (lc_refs c)) c.

(* The end of a lockless lookup of the pointer v: a reference is taken only
   if the last one was not already dropped. *)
Definition lookup_label (h : nat -> option LCell) (v : nat) : LabelLookup :=
  match h v with
  | None => LookedReclaimed
  | Some c => if Nat.eqb (lc_refs c) 0 then LookedReleased else LookedLabel v c
  end.

Definition take_label (s : LabelState) (v : nat) : LabelState :=
  let l := lookup_label (ts_heap s) v in
  with_found
    match l with
    | LookedLabel _ _ => edit_cell s v get_ref
    | _ => s
    end l.

(* Only the invalid flag of the label is updated. *)
Definition invalidate (c : LCell) : LCell :=
  {| lc_ns := lc_ns c;
     lc_label := {| lb_members := lb_members (lc_label c);
                    lb_unconfined := lb_unconfined (lc_label c);
                    lb_invalid := true |};
     lc_in_tree := lc_in_tree c;
     lc_refs := lc_refs c;
     lc_current := lc_current c |}.

(* The outdated label refers to the one that replaces it. *)
Definition refer_to (w : nat) (c : LCell) : LCell :=
  {| lc_ns := lc_ns c;
     lc_label := lc_label c;
     lc_in_tree := lc_in_tree c;
     lc_refs := lc_refs c;
     lc_current := Some w |}.

(* The label w, of newer versions of the same profiles, takes the place of
   this one in the tree. This one is not marked invalid: it stays as it is for
   those that hold a reference to it, and refers to w. *)
Definition superseded_by (w : nat) (c : LCell) : LCell :=
  {| lc_ns := lc_ns c;
     lc_label := lc_label c;
     lc_in_tree := false;
     lc_refs := lc_refs c;
     lc_current := Some w |}.

(* The current version of a label: follow the outdated ones. *)
Fixpoint current_version (fuel : nat) (h : nat -> option LCell) (v : nat) : nat :=
  match fuel with
  | O => v
  | S f =>
      match h v with
      | Some c =>
          match lc_current c with
          | Some w => current_version f h w
          | None => v
          end
      | None => v
      end
  end.

(* The valid label of the tree that has the name asked for. *)
Definition valid_in_tree (n : NsPath) (ids : list ProfileId) (c : LCell) : Prop :=
  lc_ns c = n /\ lc_in_tree c = true /\ lb_invalid (lc_label c) = false /\
  label_ids (lc_label c) = canon ids.

(* Its members are the profiles of now, none of them replaced since. *)
Definition up_to_date (t : ProfileTable) (ids : list ProfileId) (c : LCell) : Prop :=
  lb_members (lc_label c) = current_members t ids.

(* An insertion gives the valid label of that name if the tree has one of the
   current versions of the profiles, and creates it otherwise. If the tree
   has one of that name whose profiles were replaced since, the new label
   takes its place. The number is the place of the label it gives. *)
Inductive inserted (s : LabelState) (n : NsPath) (ids : list ProfileId)
    : nat -> LabelState -> Prop :=
  | Ins_found (v : nat) (c : LCell) :
      ts_heap s v = Some c ->
      valid_in_tree n ids c ->
      up_to_date (ts_profiles s) ids c ->
      inserted s n ids v (edit_cell s v get_ref)
  | Ins_supersede (v : nat) (c : LCell) :
      ts_heap s v = Some c ->
      valid_in_tree n ids c ->
      ~ up_to_date (ts_profiles s) ids c ->
      inserted s n ids (ts_next s)
        (create_label (edit_cell s v (superseded_by (ts_next s))) n ids)
  | Ins_new :
      (forall v c, ts_heap s v = Some c -> ~ valid_in_tree n ids c) ->
      inserted s n ids (ts_next s) (create_label s n ids).

(* TS_change: the label is marked invalid, the label of the changed members is
   inserted like any other, so that there is never a second valid label of
   one name, and the outdated label refers to it. A label in use whose place
   in the tree was taken is marked too.
   TS_replace: plain replacement makes a new version of the profile and marks
   no label invalid.
   TS_refresh: the user of a label that refers to another, because it is
   invalid or because its place was taken, moves to the current one. *)
Inductive label_step : LabelState -> LabelAction -> LabelState -> Prop :=
  | TS_insert (s s' : LabelState) (n : NsPath) (ids : list ProfileId) (x : nat) :
      ids <> [] ->
      inserted s n ids x s' ->
      label_step s (TInsert n ids) s'
  | TS_merge (s s' : LabelState) (n : NsPath) (v w x : nat) (c d : LCell) :
      ts_heap s v = Some c ->
      ts_heap s w = Some d ->
      inserted s n (merge_ids (lc_label c) (lc_label d)) x s' ->
      label_step s (TMerge n v w) s'
  | TS_change (s s' : LabelState) (v x : nat) (c : LCell) (ch : MemberChange) :
      ts_heap s v = Some c ->
      lc_refs c > 0 ->
      lb_invalid (lc_label c) = false ->
      In (changed_member ch) (label_ids (lc_label c)) ->
      inserted (edit_cell s v invalidate) (lc_ns c)
        (changed_ids (lc_ns c) ch (label_ids (lc_label c))) x s' ->
      label_step s (TChange v ch) (edit_cell s' v (refer_to x))
  | TS_replace (s : LabelState) (p : ProfileId) (m : Mode) :
      label_step s (TReplace p m)
        {| ts_heap := ts_heap s;
           ts_next := ts_next s;
           ts_profiles := replace_profile (ts_profiles s) p m;
           ts_open := ts_open s;
           ts_found := ts_found s |}
  | TS_refresh (s : LabelState) (v w : nat) (c d : LCell) :
      ts_heap s v = Some c ->
      lc_current c <> None ->
      lc_refs c > 0 ->
      w = current_version (ts_next s) (ts_heap s) v ->
      ts_heap s w = Some d ->
      lc_refs d > 0 ->
      label_step s (TRefresh v) (edit_cell (edit_cell s w get_ref) v put_ref)
  | TS_get (s : LabelState) (v : nat) (c : LCell) :
      ts_heap s v = Some c ->
      lc_refs c > 0 ->
      label_step s (TGet v) (edit_cell s v get_ref)
  | TS_put (s : LabelState) (v : nat) (c : LCell) :
      ts_heap s v = Some c ->
      lc_refs c > 0 ->
      label_step s (TPut v) (edit_cell s v put_ref)
  | TS_enter (s : LabelState) (r : nat) :
      ts_open s r = None ->
      label_step s (TEnter r) (with_open s (upd (ts_open s) r (Some [])))
  | TS_find (s : LabelState) (r v : nat) (ptrs : list nat) (c : LCell) :
      ts_open s r = Some ptrs ->
      ts_heap s v = Some c ->
      lc_in_tree c = true ->
      label_step s (TFind r v)
        (with_open s (upd (ts_open s) r (Some (v :: ptrs))))
  | TS_take (s : LabelState) (r v : nat) (ptrs : list nat) :
      ts_open s r = Some ptrs ->
      In v ptrs ->
      label_step s (TTake r v) (take_label s v)
  | TS_exit (s : LabelState) (r : nat) :
      label_step s (TExit r) (with_open s (upd (ts_open s) r None))
  | TS_reclaim (s : LabelState) (v : nat) (c : LCell) :
      ts_heap s v = Some c ->
      lc_refs c = 0 ->
      I5 {| rc_object := v; rc_open := ts_open s |} ->
      label_step s (TReclaim v) (with_heap s (upd (ts_heap s) v None) (ts_next s)).

Definition label_init (s : LabelState) : Prop :=
  (forall v, ts_heap s v = None) /\ ts_next s = 0 /\
  (forall r, ts_open s r = None) /\ ts_found s = LookedNothing.

Definition LabelStoreSystem : System :=
  {| State := LabelState;
     Action := LabelAction;
     init := label_init;
     step := label_step |}.

(* ------------------------------------------------------------------ *)
(* How a step treats the labels that exist.                            *)

(* All but the invalid flag is kept, and that flag is never cleared. *)
Definition same_label (a b : Label) : Prop :=
  lb_members b = lb_members a /\ lb_unconfined b = lb_unconfined a /\
  (lb_invalid a = true -> lb_invalid b = true).

Definition same_cell (c d : LCell) : Prop :=
  lc_ns d = lc_ns c /\ same_label (lc_label c) (lc_label d).

(* In canonical order, of versions that exist, and flagged unconfined exactly
   when the table gives each of these versions the mode unconfined. *)
Definition label_wf (t : ProfileTable) (l : Label) : Prop :=
  Canonical_order (label_ids l) /\
  (forall m, In m (lb_members l) -> mb_version m <= pt_version t (mb_id m)) /\
  (lb_unconfined l = true <->
   forall m, In m (lb_members l) -> member_mode t m = MUnconfined).

(* Versions are only added: those that exist keep their mode. *)
Definition table_extends (t u : ProfileTable) : Prop :=
  forall p, pt_version t p <= pt_version u p /\
    forall k, k <= pt_version t p -> pt_mode u p k = pt_mode t p k.

(* Old cells keep their label or go; new ones are well made, at a fresh
   address. *)
Record store_moves (s s' : LabelState) : Prop := {
  sm_table : table_extends (ts_profiles s) (ts_profiles s');
  sm_next : ts_next s <= ts_next s';
  sm_old : forall v c, v < ts_next s -> ts_heap s v = Some c ->
    ts_heap s' v = None \/ exists d, ts_heap s' v = Some d /\ same_cell c d;
  sm_gone : forall v, v < ts_next s -> ts_heap s v = None -> ts_heap s' v = None;
  sm_new : forall v d, ts_heap s' v = Some d ->
    (exists c, ts_heap s v = Some c /\ same_cell c d) \/
    (ts_next s <= v < ts_next s' /\ label_wf (ts_profiles s') (lc_label d)) }.

Lemma extends_refl (t : ProfileTable) : table_extends t t.
Proof. intros p. split; auto. Qed.

Lemma extends_trans (t u w : ProfileTable) :
  table_extends t u -> table_extends u w -> table_extends t w.
Proof.
  intros H1 H2 p. destruct (H1 p) as [V1 M1]. destruct (H2 p) as [V2 M2].
  split; [lia|]. intros k Hk. rewrite M2 by lia. apply M1. exact Hk.
Qed.

Lemma replace_extends (t : ProfileTable) (p : ProfileId) (m : Mode) :
  table_extends t (replace_profile t p m).
Proof.
  intros q. simpl. destruct (pid_eqb q p) eqn:E; simpl.
  - apply pid_eqb_eq in E. subst q. split; [lia|]. intros k Hk.
    destruct (Nat.eqb_spec k (S (pt_version t p))); [lia|reflexivity].
  - split; [lia|reflexivity].
Qed.

Lemma extends_wf (t u : ProfileTable) (l : Label) :
  table_extends t u -> label_wf t l -> label_wf u l.
Proof.
  intros HE [H1 [H2 H3]].
  assert (HM : forall m, In m (lb_members l) -> member_mode u m = member_mode t m).
  { intros m Hm. apply (proj2 (HE (mb_id m))). apply H2. exact Hm. }
  split; [exact H1|]. split.
  - intros m Hm. pose proof (H2 m Hm). pose proof (proj1 (HE (mb_id m))). lia.
  - rewrite H3. split; intros H m Hm; specialize (H m Hm);
      rewrite (HM m Hm) in *; exact H.
Qed.

Lemma same_cell_refl (c : LCell) : same_cell c c.
Proof. repeat split; auto. Qed.

Lemma same_cell_trans (a b c : LCell) :
  same_cell a b -> same_cell b c -> same_cell a c.
Proof.
  intros [N1 [M1 [U1 I1]]] [N2 [M2 [U2 I2']]].
  split; [congruence|]. split; [congruence|]. split; [congruence|auto].
Qed.

Lemma same_cell_wf (t : ProfileTable) (c d : LCell) :
  same_cell c d -> label_wf t (lc_label c) -> label_wf t (lc_label d).
Proof.
  intros [_ [M [U _]]] H. unfold label_wf, label_ids. rewrite M, U. exact H.
Qed.

Lemma make_label_ids (t : ProfileTable) (ids : list ProfileId) :
  label_ids (make_label t ids) = canon ids.
Proof.
  unfold label_ids, make_label, current_members. simpl.
  rewrite map_map. simpl. apply map_id.
Qed.

Lemma make_label_wf (t : ProfileTable) (ids : list ProfileId) :
  label_wf t (make_label t ids).
Proof.
  split; [rewrite make_label_ids; apply canon_sorted|]. split.
  - intros m Hm. simpl in Hm. unfold current_members in Hm.
    apply in_map_iff in Hm. destruct Hm as [p [<- _]]. simpl. lia.
  - simpl. rewrite forallb_forall. split; intros H m Hm;
      apply mode_eqb_eq; auto.
Qed.

Lemma moves_refl (s s' : LabelState) :
  table_extends (ts_profiles s) (ts_profiles s') ->
  ts_heap s' = ts_heap s -> ts_next s' = ts_next s -> store_moves s s'.
Proof.
  intros H0 H1 H2. constructor; rewrite ?H1, ?H2; auto.
  - intros v c _ H. right. exists c. split; [exact H|apply same_cell_refl].
  - intros v d H. left. exists d. split; [exact H|apply same_cell_refl].
Qed.

Lemma moves_edit (s : LabelState) (v : nat) (f : LCell -> LCell) :
  (forall c, same_cell c (f c)) -> store_moves s (edit_cell s v f).
Proof.
  intros Hf. constructor; simpl; auto using extends_refl.
  - intros x c _ H. right. unfold upd. destruct (Nat.eqb_spec x v) as [->|_].
    + rewrite H. simpl. eauto.
    + exists c. split; [exact H|apply same_cell_refl].
  - intros x _ H. unfold upd. destruct (Nat.eqb_spec x v) as [->|_];
      [rewrite H; reflexivity|exact H].
  - intros x d. unfold upd. destruct (Nat.eqb_spec x v) as [->|_].
    + destruct (ts_heap s v) as [c|]; [|discriminate]. simpl.
      intros H. injection H as <-. left. eauto.
    + intros H. left. exists d. split; [exact H|apply same_cell_refl].
Qed.

Lemma moves_found (s s' : LabelState) (l : LabelLookup) :
  store_moves s s' -> store_moves s (with_found s' l).
Proof. intros [T N O G W]. constructor; assumption. Qed.

Lemma moves_create (s : LabelState) (n : NsPath) (ids : list ProfileId) :
  (forall v c, ts_heap s v = Some c -> v < ts_next s) ->
  store_moves s (create_label s n ids).
Proof.
  intros Hb. constructor; simpl; auto using extends_refl.
  - intros v c Hv H. right. exists c. rewrite upd_other by lia.
    split; [exact H|apply same_cell_refl].
  - intros v Hv H. rewrite upd_other by lia. exact H.
  - intros v d. unfold upd. destruct (Nat.eqb_spec v (ts_next s)) as [->|_].
    + intros H. injection H as <-. right. split; [lia|apply make_label_wf].
    + intros H. left. exists d. split; [exact H|apply same_cell_refl].
Qed.

Lemma moves_trans (a b c : LabelState) :
  store_moves a b -> store_moves b c -> store_moves a c.
Proof.
  intros [T1 N1 O1 G1 W1] [T2 N2 O2 G2 W2]. constructor.
  - eapply extends_trans; eauto.
  - lia.
  - intros v x Hv H. destruct (O1 v x Hv H) as [E|[y [E S1]]].
    + left. apply G2; [lia|exact E].
    + destruct (O2 v y ltac:(lia) E) as [F|[z [F S2]]]; [left; exact F|].
      right. exists z. split; [exact F|]. eapply same_cell_trans; eauto.
  - intros v Hv H. apply G2; [lia|]. apply G1; assumption.
  - intros v z H. destruct (W2 v z H) as [[y [E S2]]|[Hv Hw]].
    + destruct (W1 v y E) as [[x [F S1]]|[Hv Hw]].
      * left. exists x. split; [exact F|]. eapply same_cell_trans; eauto.
      * right. split; [lia|]. eapply same_cell_wf; [exact S2|].
        eapply extends_wf; eauto.
    + right. split; [lia|exact Hw].
Qed.

Definition store_ok (s : LabelState) : Prop :=
  forall v c, ts_heap s v = Some c ->
    v < ts_next s /\ label_wf (ts_profiles s) (lc_label c).

Lemma moves_ok (s s' : LabelState) :
  store_ok s -> store_moves s s' -> store_ok s'.
Proof.
  intros H M v d Hd. destruct (sm_new _ _ M v d Hd) as [[c [Hc Hs]]|[Hv Hw]].
  - destruct (H v c Hc) as [Hv Hw]. split.
    + pose proof (sm_next _ _ M). lia.
    + eapply same_cell_wf; [exact Hs|].
      eapply extends_wf; [exact (sm_table _ _ M)|exact Hw].
  - split; [lia|exact Hw].
Qed.

Lemma refs_same (r : nat) (c : LCell) : same_cell c (set_refs r c).
Proof. repeat split; auto. Qed.

Lemma invalidate_same (c : LCell) : same_cell c (invalidate c).
Proof. repeat split; auto. Qed.

Lemma refer_same (w : nat) (c : LCell) : same_cell c (refer_to w c).
Proof. repeat split; auto. Qed.

Lemma supersede_same (w : nat) (c : LCell) : same_cell c (superseded_by w c).
Proof. repeat split; auto. Qed.

Lemma moves_inserted(s s' : LabelState) (n : NsPath) (ids : list ProfileId)
    (x : nat) :
  store_ok s -> inserted s n ids x s' -> store_moves s s'.
Proof.
  intros HI H. destruct H.
  - apply moves_edit. intros c0. apply refs_same.
  - assert (M : store_moves s (edit_cell s v (superseded_by (ts_next s))))
      by (apply moves_edit; apply supersede_same).
    eapply moves_trans; [exact M|]. apply moves_create.
    intros x d E. apply (moves_ok _ _ HI M x d E).
  - apply moves_create. intros v c E. apply (HI v c E).
Qed.

Lemma step_moves (s s' : LabelState) (a : LabelAction) :
  store_ok s -> label_step s a s' -> store_moves s s'.
Proof.
  intros HI Hst.
  destruct Hst; eauto using moves_inserted;
    try (apply moves_refl;
         [first [apply extends_refl|apply replace_extends]|reflexivity|reflexivity]);
    try (apply moves_edit; intros c0; apply refs_same).
  - assert (M : store_moves s (edit_cell s v invalidate))
      by (apply moves_edit; exact invalidate_same).
    eapply moves_trans; [exact M|].
    eapply moves_trans; [eapply moves_inserted; [|eassumption]|].
    + eapply moves_ok; [exact HI|exact M].
    + apply moves_edit. apply refer_same.
  - eapply moves_trans; apply moves_edit; intros c0; apply refs_same.
  - unfold take_label. apply moves_found.
    destruct (lookup_label (ts_heap s) v);
      try (apply moves_refl; [apply extends_refl|reflexivity|reflexivity]).
    apply moves_edit. intros c0. apply refs_same.
  - constructor; simpl; auto using extends_refl.
    + intros x d _ E. unfold upd. destruct (Nat.eqb x v); [left; reflexivity|].
      right. exists d. split; [exact E|apply same_cell_refl].
    + intros x _ E. unfold upd. destruct (Nat.eqb x v); auto.
    + intros x d. unfold upd. destruct (Nat.eqb x v); [discriminate|].
      intros E. left. exists d. split; [exact E|apply same_cell_refl].
Qed.

Lemma store_ok_holds : Invariant LabelStoreSystem store_ok.
Proof.
  apply invariant_of_inductive. split.
  - intros s [H _] v c E. rewrite H in E. discriminate.
  - intros s a s' H Hst. eapply moves_ok; [exact H|].
    eapply step_moves; eauto.
Qed.

(* ------------------------------------------------------------------ *)
(* The properties.                                                     *)

(* P33. *)
Definition labels_are_sets (s : LabelState) : Prop :=
  forall v c, ts_heap s v = Some c -> NoDup (label_ids (lc_label c)).

(* P35. The constituent profiles of a label are versions of profiles, and the
   mode of each is the one the table of profiles has for it in this state:
   the label holds no mode of its own. *)
Definition unconfined_flag_sound (s : LabelState) : Prop :=
  forall v c, ts_heap s v = Some c -> lb_unconfined (lc_label c) = true ->
    forall m, In m (lb_members (lc_label c)) ->
      member_mode (ts_profiles s) m = MUnconfined.

(* P36. *)
Definition labels_in_order (s : LabelState) : Prop :=
  forall v c, ts_heap s v = Some c -> Canonical_order (label_ids (lc_label c)).

Theorem labels_in_order_holds : Invariant LabelStoreSystem labels_in_order.
Proof. intros s Hs v c H. exact (proj1 (proj2 (store_ok_holds s Hs v c H))). Qed.

Theorem labels_are_sets_holds : Invariant LabelStoreSystem labels_are_sets.
Proof.
  intros s Hs v c H. apply canonical_nodup. exact (labels_in_order_holds s Hs v c H).
Qed.

Theorem unconfined_flag_sound_holds :
  Invariant LabelStoreSystem unconfined_flag_sound.
Proof.
  intros s Hs v c H Hu. destruct (store_ok_holds s Hs v c H) as [_ [_ [_ W]]].
  apply W. exact Hu.
Qed.

Lemma inserted_label (s s' : LabelState) (n : NsPath) (ids : list ProfileId)
    (x : nat) :
  inserted s n ids x s' ->
  ts_profiles s' = ts_profiles s /\
  exists c, ts_heap s' x = Some c /\ valid_in_tree n ids c /\
    up_to_date (ts_profiles s') ids c.
Proof.
  assert (HC : forall t, valid_in_tree n ids
    {| lc_ns := n; lc_label := make_label t ids; lc_in_tree := true;
       lc_refs := 1; lc_current := None |}).
  { intros t. repeat split. apply make_label_ids. }
  intros H. destruct H as [v c Hc Hv Hu|v c Hc Hv Hu|Hno];
    (split; [reflexivity|]).
  - exists (get_ref c). simpl. rewrite upd_same, Hc.
    split; [reflexivity|]. split; [|exact Hu].
    destruct Hv as [H1 [H2 [H3 H4]]]. repeat split; auto.
    simpl. rewrite H2. reflexivity.
  - eexists. simpl. rewrite upd_same. split; [reflexivity|].
    split; [apply HC|reflexivity].
  - eexists. simpl. rewrite upd_same. split; [reflexivity|].
    split; [apply HC|reflexivity].
Qed.

(* P35 for the profiles of now: the label that an insertion gives is flagged
   unconfined exactly when every profile asked for is unconfined at that
   moment. A label made before a profile was replaced is never given for the
   new version of the profile. *)
Theorem inserted_flag_is_current (s s' : LabelState) (n : NsPath)
    (ids : list ProfileId) (x : nat) :
  Reachable LabelStoreSystem s ->
  inserted s n ids x s' ->
  exists c, ts_heap s' x = Some c /\ valid_in_tree n ids c /\
    (lb_unconfined (lc_label c) = true <->
     forall p, In p ids -> current_mode (ts_profiles s') p = MUnconfined).
Proof.
  intros Hr H.
  pose proof (store_ok_holds s Hr) as HO.
  pose proof (moves_ok _ _ HO (moves_inserted _ _ _ _ _ HO H)) as HO'.
  destruct (inserted_label _ _ _ _ _ H) as [_ [c [Hc [Hv Hu]]]].
  exists c. split; [exact Hc|]. split; [exact Hv|].
  destruct (HO' x c Hc) as [_ [_ [_ W]]]. rewrite W, Hu.
  unfold current_members. split.
  - intros HA p Hp.
    apply (HA {| mb_id := p; mb_version := pt_version (ts_profiles s') p |}).
    apply in_map_iff. exists p. split; [reflexivity|]. apply canon_in. exact Hp.
  - intros HA m Hm. apply in_map_iff in Hm. destruct Hm as [p [<- Hp]].
    apply (HA p). exact (proj1 (canon_in p ids) Hp).
Qed.

(* The labels of one name. A valid label of the tree is the only one of its
   namespace and members: the tree is what canonical labels are looked up in.
   This is the part of P27 that the label store keeps for the namespaces. *)
Definition active (c : LCell) : Prop :=
  lc_in_tree c = true /\ lb_invalid (lc_label c) = false.

Definition labels_unique (s : LabelState) : Prop :=
  forall v w c d, ts_heap s v = Some c -> ts_heap s w = Some d ->
    active c -> active d -> lc_ns c = lc_ns d ->
    label_ids (lc_label c) = label_ids (lc_label d) -> v = w.

(* The valid labels after a change were there before it. *)
Definition none_added (s s' : LabelState) : Prop :=
  forall v d, ts_heap s' v = Some d -> active d ->
    exists c, ts_heap s v = Some c /\ active c /\ lc_ns c = lc_ns d /\
      label_ids (lc_label c) = label_ids (lc_label d).

Lemma unique_kept (s s' : LabelState) :
  labels_unique s -> none_added s s' -> labels_unique s'.
Proof.
  intros HU HN v w c d Hc Hd Ac Ad En Ei.
  destruct (HN v c Hc Ac) as [c0 [Hc0 [Ac0 [N1 I1]]]].
  destruct (HN w d Hd Ad) as [d0 [Hd0 [Ad0 [N2 I2]]]].
  apply (HU v w c0 d0); auto; congruence.
Qed.

Lemma none_added_edit (s : LabelState) (v : nat) (f : LCell -> LCell) :
  (forall c, active (f c) -> active c) ->
  (forall c, same_cell c (f c)) -> none_added s (edit_cell s v f).
Proof.
  intros Ha Hs x d. simpl. unfold upd. destruct (Nat.eqb_spec x v) as [->|_].
  - destruct (ts_heap s v) as [c|]; [|discriminate]. simpl.
    intros H Ad. injection H as <-. exists c. destruct (Hs c) as [N [M _]].
    split; [reflexivity|]. split; [exact (Ha c Ad)|].
    unfold label_ids. rewrite N, M. split; reflexivity.
  - intros H Ad. exists d. auto.
Qed.

Lemma refs_active (r : nat) (c : LCell) : active (set_refs r c) -> active c.
Proof.
  intros [H1 H2]. simpl in *. apply andb_true_iff in H1. split; tauto.
Qed.

Lemma invalidate_active (c : LCell) : active (invalidate c) -> active c.
Proof. intros [_ H]. discriminate. Qed.

Lemma refer_active (w : nat) (c : LCell) : active (refer_to w c) -> active c.
Proof. intros H. exact H. Qed.

Lemma supersede_active (w : nat) (c : LCell) : active (superseded_by w c) -> active c.
Proof. intros [H _]. discriminate. Qed.

Lemma create_unique (s : LabelState) (n : NsPath) (ids : list ProfileId) :
  labels_unique s ->
  (forall v c, ts_heap s v = Some c -> ~ valid_in_tree n ids c) ->
  labels_unique (create_label s n ids).
Proof.
  intros HU Hno v w c d. simpl. unfold upd.
  destruct (Nat.eqb_spec v (ts_next s)) as [->|_];
    destruct (Nat.eqb_spec w (ts_next s)) as [->|_];
    intros Hc Hd [T1 V1] [T2 V2] En Ei.
  - reflexivity.
  - injection Hc as <-. simpl in En. simpl lc_label in Ei.
    rewrite make_label_ids in Ei.
    exfalso. apply (Hno w d Hd). repeat split; auto.
  - injection Hd as <-. simpl in En. simpl lc_label in Ei.
    rewrite make_label_ids in Ei.
    exfalso. apply (Hno v c Hc). repeat split; auto.
  - apply (HU v w c d); auto; split; assumption.
Qed.

Lemma inserted_unique (s s' : LabelState) (n : NsPath) (ids : list ProfileId)
    (x : nat) :
  labels_unique s -> inserted s n ids x s' -> labels_unique s'.
Proof.
  intros HU H. destruct H as [v c Hc Hv _|v c Hc Hv _|Hno].
  - apply unique_kept with s; [exact HU|].
    apply none_added_edit; intros c0; [apply refs_active|apply refs_same].
  - apply create_unique.
    + apply unique_kept with s; [exact HU|].
      apply none_added_edit; [apply supersede_active|apply supersede_same].
    + intros w d. simpl. unfold upd.
      destruct (Nat.eqb_spec w v) as [->|Hne]; intros Hd [N2 [T2 [V2 I2]]].
      * rewrite Hc in Hd. injection Hd as <-. discriminate.
      * destruct Hv as [N1 [T1 [V1 I1]]]. apply Hne.
        apply (HU w v d c Hd Hc); try (split; assumption); congruence.
  - apply create_unique; assumption.
Qed.

Theorem labels_unique_holds : Invariant LabelStoreSystem labels_unique.
Proof.
  apply invariant_of_inductive. split.
  - intros s [H _] v w c d E. rewrite H in E. discriminate.
  - intros s a s' HU Hst. simpl in Hst.
    assert (HE : forall t v r, labels_unique t ->
      labels_unique (edit_cell t v (fun c => set_refs (r c) c))).
    { intros t v r Ht. apply unique_kept with t; [exact Ht|].
      apply none_added_edit; intros c0; [apply refs_active|apply refs_same]. }
    destruct Hst; eauto using inserted_unique; try exact HU;
      try (apply HE; exact HU).
    + eapply unique_kept;
        [|apply none_added_edit; [apply refer_active|apply refer_same]].
      eapply inserted_unique; [|eassumption].
      eapply unique_kept; [exact HU|].
      apply none_added_edit; [exact invalidate_active|exact invalidate_same].
    + unfold take_label. destruct (lookup_label (ts_heap s) v); try exact HU.
      apply (HE s v (fun c => S (lc_refs c)) HU).
    + apply unique_kept with s; [exact HU|]. intros x d. simpl. unfold upd.
      destruct (Nat.eqb x v); [discriminate|]. intros E Ad. exists d. auto.
Qed.

(* A table for the witnesses: one version of each profile, in enforce mode. *)
Definition all_enforce : ProfileTable :=
  {| pt_version := fun _ => 0;
     pt_mode := fun _ _ => MEnforce |}.

Theorem labels_unique_excludes : Excludes labels_unique.
Proof.
  exists {| ts_heap := fun _ => Some
              {| lc_ns := ns_root;
                 lc_label := make_label all_enforce [default_of ns_root];
                 lc_in_tree := true;
                 lc_refs := 1;
                 lc_current := None |};
            ts_next := 2;
            ts_profiles := all_enforce;
            ts_open := fun _ => None;
            ts_found := LookedNothing |}.
  intros H. specialize (H 0 1 _ _ eq_refl eq_refl (conj eq_refl eq_refl)
    (conj eq_refl eq_refl) eq_refl eq_refl). discriminate.
Qed.

(* P34: whatever happens, as long as the label exists it has the members,
   the namespace and the unconfined flag it was created with; the invalid
   flag is the one that changes, and it is never cleared. *)
Theorem labels_are_stable (s s' : LabelState) (v : nat) (c d : LCell) :
  Reachable LabelStoreSystem s ->
  Steps LabelStoreSystem (fun _ => True) s s' ->
  ts_heap s v = Some c -> ts_heap s' v = Some d ->
  lc_ns d = lc_ns c /\
  lb_members (lc_label d) = lb_members (lc_label c) /\
  lb_unconfined (lc_label d) = lb_unconfined (lc_label c) /\
  (lb_invalid (lc_label c) = true -> lb_invalid (lc_label d) = true).
Proof.
  intros Hr Hs Hc Hd.
  assert (HM : store_moves s s').
  { clear Hc Hd. induction Hs as [s|s t u a Hs IH _ Hst].
    - apply moves_refl; [apply extends_refl|reflexivity|reflexivity].
    - eapply moves_trans; [apply IH; exact Hr|].
      eapply step_moves; [|exact Hst]. apply store_ok_holds.
      eapply steps_reachable; eauto. }
  destruct (store_ok_holds s Hr v c Hc) as [Hv _].
  destruct (sm_old _ _ HM v c Hv Hc) as [E|[x [E Hx]]]; [congruence|].
  rewrite Hd in E. injection E as <-. destruct Hx as [H1 [H2 [H3 H4]]]. auto.
Qed.

(* ------------------------------------------------------------------ *)
(* Lockless lookups.                                                   *)

(* The part of P26 that is about labels: a lookup never reaches reclaimed
   memory, and never returns a label whose last reference was dropped. *)
Definition lookup_not_released (s : LabelState) : Prop :=
  ts_found s <> LookedReclaimed /\
  forall v c, ts_found s = LookedLabel v c -> lc_refs c > 0.

(* What a reader points to in its read section is still in memory. *)
Definition pointers_present (s : LabelState) : Prop :=
  forall r ptrs v, ts_open s r = Some ptrs -> In v ptrs -> ts_heap s v <> None.

Lemma edit_present (s : LabelState) (v x : nat) (f : LCell -> LCell) :
  ts_heap s x <> None -> ts_heap (edit_cell s v f) x <> None.
Proof.
  intros H. simpl. unfold upd. destruct (Nat.eqb_spec x v) as [->|_]; [|exact H].
  destruct (ts_heap s v); [discriminate|contradiction].
Qed.

Lemma create_present (s : LabelState) (n : NsPath) (ids : list ProfileId) (x : nat) :
  ts_heap s x <> None -> ts_heap (create_label s n ids) x <> None.
Proof.
  intros H. simpl. unfold upd. destruct (Nat.eqb x (ts_next s));
    [discriminate|exact H].
Qed.

Lemma inserted_present (s s' : LabelState) (n : NsPath) (ids : list ProfileId)
    (w : nat) :
  inserted s n ids w s' ->
  ts_open s' = ts_open s /\ ts_found s' = ts_found s /\
  forall x, ts_heap s x <> None -> ts_heap s' x <> None.
Proof.
  intros H. destruct H; (split; [reflexivity|]); (split; [reflexivity|]);
    intros x Hx; [apply edit_present|apply create_present, edit_present
                 |apply create_present]; exact Hx.
Qed.

Lemma lookup_label_good (s : LabelState) (v : nat) :
  ts_heap s v <> None ->
  lookup_label (ts_heap s) v <> LookedReclaimed /\
  forall w c, lookup_label (ts_heap s) v = LookedLabel w c -> lc_refs c > 0.
Proof.
  intros H. unfold lookup_label. destruct (ts_heap s v) as [c|]; [|contradiction].
  destruct (Nat.eqb_spec (lc_refs c) 0) as [_|E]; split; try discriminate.
  intros w d K. injection K as _ <-. lia.
Qed.

Lemma take_open (s : LabelState) (v : nat) :
  ts_open (take_label s v) = ts_open s.
Proof. unfold take_label. destruct (lookup_label (ts_heap s) v); reflexivity. Qed.

Lemma take_present (s : LabelState) (v x : nat) :
  ts_heap s x <> None -> ts_heap (take_label s v) x <> None.
Proof.
  intros H. unfold take_label. destruct (lookup_label (ts_heap s) v);
    try exact H. apply (edit_present s v x get_ref H).
Qed.

Lemma lookups_ok_holds :
  Invariant LabelStoreSystem (fun s => pointers_present s /\ lookup_not_released s).
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [_ [H1 H2]]]. split.
    + intros r ptrs v E. rewrite H1 in E. discriminate.
    + unfold lookup_not_released. rewrite H2. split; discriminate.
  - intros s a s' [HP HF] Hst. simpl in Hst.
    assert (HI : forall n ids w x, inserted s n ids w x ->
      pointers_present x /\ lookup_not_released x).
    { intros n ids w x Hx. apply inserted_present in Hx. destruct Hx as [E1 [E2 E3]].
      split.
      - intros r ptrs v. rewrite E1. intros K1 K2. apply E3. exact (HP r ptrs v K1 K2).
      - unfold lookup_not_released. rewrite E2. exact HF. }
    destruct Hst; eauto; try (split; [|exact HF]).
    + match goal with
      | K : inserted _ _ _ _ _ |- _ => apply inserted_present in K;
          destruct K as [E1 [E2 E3]]
      end.
      split.
      * intros r ptrs y K1 K2. apply edit_present, E3, edit_present.
        simpl in K1. rewrite E1 in K1. exact (HP r ptrs y K1 K2).
      * unfold lookup_not_released. simpl. rewrite E2. exact HF.
    + intros r ptrs x K1 K2. apply edit_present, edit_present.
      exact (HP r ptrs x K1 K2).
    + intros r ptrs x K1 K2. apply edit_present. exact (HP r ptrs x K1 K2).
    + intros r ptrs x K1 K2. apply edit_present. exact (HP r ptrs x K1 K2).
    + intros x ptrs v. simpl. unfold upd. destruct (Nat.eqb x r); [|apply HP].
      intros K. injection K as <-. intros [].
    + intros x ptrs' w. simpl. unfold upd. destruct (Nat.eqb x r); [|apply HP].
      intros K. injection K as <-. intros [<-|K]; [congruence|eauto].
    + split.
      * intros x ptrs' w. rewrite take_open. intros K1 K2. apply take_present.
        exact (HP x ptrs' w K1 K2).
      * unfold lookup_not_released, take_label. simpl. apply lookup_label_good. eauto.
    + intros x ptrs v. simpl. unfold upd. destruct (Nat.eqb x r); [discriminate|].
      apply HP.
    + intros r ptrs x K1 K2. simpl in *. unfold upd.
      destruct (Nat.eqb_spec x v) as [->|_]; [|exact (HP r ptrs x K1 K2)].
      exfalso. exact (H1 r ptrs K1 K2).
Qed.

Theorem lookup_not_released_holds : Invariant LabelStoreSystem lookup_not_released.
Proof. intros s Hs. exact (proj2 (lookups_ok_holds s Hs)). Qed.

(* The lookup of a label returns it only while a reference to it is held, and
   then adds its own; when the last one was dropped it returns no label. *)
Theorem lookup_takes_reference (s s' : LabelState) (r v : nat) :
  Reachable LabelStoreSystem s ->
  label_step s (TTake r v) s' ->
  exists c, ts_heap s v = Some c /\
    ((lc_refs c > 0 /\ ts_found s' = LookedLabel v c /\
      ts_heap s' v = Some (get_ref c)) \/
     (lc_refs c = 0 /\ ts_found s' = LookedReleased /\ ts_heap s' = ts_heap s)).
Proof.
  intros Hr Hst.
  inversion Hst as [| | | | | | | | |s0 r0 v0 ptrs Ho Hin| |]; subst.
  pose proof (proj1 (lookups_ok_holds s Hr) r ptrs v Ho Hin) as Hp.
  unfold take_label, lookup_label.
  destruct (ts_heap s v) as [c|] eqn:E; [|contradiction].
  exists c. split; [reflexivity|].
  destruct (Nat.eqb_spec (lc_refs c) 0) as [Z|Z].
  - right. auto.
  - left. split; [lia|]. split; [reflexivity|]. simpl.
    rewrite upd_same, E. reflexivity.
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

Definition one_label (l : Label) : LabelState :=
  {| ts_heap := fun _ => Some {| lc_ns := ns_root;
                                 lc_label := l;
                                 lc_in_tree := true;
                                 lc_refs := 1;
                                 lc_current := None |};
     ts_next := 1;
     ts_profiles := all_enforce;
     ts_open := fun _ => None;
     ts_found := LookedNothing |}.

Definition doubled_label (u : bool) : Label :=
  let m := {| mb_id := default_of ns_root; mb_version := 0 |} in
  {| lb_members := [m; m]; lb_unconfined := u; lb_invalid := false |}.

Theorem labels_are_sets_excludes : Excludes labels_are_sets.
Proof.
  exists (one_label (doubled_label false)). intros H.
  specialize (H 0 _ eq_refl). inversion H as [|x l Hx _].
  apply Hx. left. reflexivity.
Qed.

Theorem labels_in_order_excludes : Excludes labels_in_order.
Proof.
  exists (one_label (doubled_label false)). intros H.
  specialize (H 0 _ eq_refl). apply canonical_nodup in H.
  inversion H as [|x l Hx _]. apply Hx. left. reflexivity.
Qed.

Theorem unconfined_flag_sound_excludes : Excludes unconfined_flag_sound.
Proof.
  exists (one_label (doubled_label true)). intros H.
  specialize (H 0 _ eq_refl eq_refl _ (or_introl eq_refl)). discriminate.
Qed.

Definition no_labels : LabelState :=
  {| ts_heap := fun _ => None;
     ts_next := 0;
     ts_profiles := all_enforce;
     ts_open := fun _ => None;
     ts_found := LookedNothing |}.

Definition one_inserted : LabelState :=
  create_label no_labels ns_root [default_of ns_root].

Lemma one_inserted_reachable : Reachable LabelStoreSystem one_inserted.
Proof.
  apply (R_step LabelStoreSystem no_labels
    (TInsert ns_root [default_of ns_root])).
  - apply R_init. repeat split.
  - apply TS_insert with (x := 0); [discriminate|].
    apply (Ins_new no_labels). intros v c H. discriminate.
Qed.

Lemma one_released_reachable :
  Reachable LabelStoreSystem (edit_cell one_inserted 0 put_ref).
Proof.
  apply (R_step LabelStoreSystem one_inserted (TPut 0));
    [exact one_inserted_reachable|].
  eapply TS_put; [reflexivity|]. simpl. lia.
Qed.

(* The label of an unconfined profile, then the replacement of the profile by
   one in enforce mode, then an insertion of the same name: the first label is
   still flagged unconfined and still valid, but out of the tree, and refers
   to the second, which is not flagged. *)
Definition unconfined_start : LabelState :=
  {| ts_heap := fun _ => None;
     ts_next := 0;
     ts_profiles := {| pt_version := fun _ => 0;
                       pt_mode := fun _ _ => MUnconfined |};
     ts_open := fun _ => None;
     ts_found := LookedNothing |}.

Definition unconfined_replaced : LabelState :=
  let s := create_label unconfined_start ns_root [default_of ns_root] in
  {| ts_heap := ts_heap s;
     ts_next := ts_next s;
     ts_profiles := replace_profile (ts_profiles s) (default_of ns_root) MEnforce;
     ts_open := ts_open s;
     ts_found := ts_found s |}.

Theorem replacement_then_insertion :
  exists s c d, Reachable LabelStoreSystem s /\
    ts_heap s 0 = Some c /\ ts_heap s 1 = Some d /\
    lb_unconfined (lc_label c) = true /\ lb_invalid (lc_label c) = false /\
    lc_in_tree c = false /\ lc_current c = Some 1 /\
    lb_unconfined (lc_label d) = false /\ active d.
Proof.
  exists (create_label (edit_cell unconfined_replaced 0 (superseded_by 1))
            ns_root [default_of ns_root]).
  eexists. eexists. split.
  - apply (R_step LabelStoreSystem unconfined_replaced
      (TInsert ns_root [default_of ns_root])).
    + apply (R_step LabelStoreSystem
        (create_label unconfined_start ns_root [default_of ns_root])
        (TReplace (default_of ns_root) MEnforce)); [|apply TS_replace].
      apply (R_step LabelStoreSystem unconfined_start
        (TInsert ns_root [default_of ns_root])).
      * apply R_init. repeat split.
      * apply TS_insert with (x := 0); [discriminate|].
        apply (Ins_new unconfined_start). intros v c H. discriminate.
    + apply TS_insert with (x := 1); [discriminate|].
      eapply (Ins_supersede unconfined_replaced _ _ 0);
        [reflexivity|repeat split|]. intros H. vm_compute in H. discriminate.
  - repeat split.
Qed.

Theorem I5_moves : Moves LabelStoreSystem (fun a => exists v, a = TReclaim v).
Proof.
  eexists (edit_cell one_inserted 0 put_ref), (TReclaim 0), _.
  split; [exact one_released_reachable|]. split; [eauto|].
  eapply TS_reclaim; [reflexivity|reflexivity|].
  intros r ptrs H. discriminate.
Qed.
