(* C11, the security identifier table: each identifier maps to a label, or to
   nothing. *)
From Stdlib Require Import String List Arith Bool Lia.
From AppArmor Require Import Cleanroom DataModel.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* The table, as a state machine.                                      *)

(* sl_refs: all the references that are counted. sl_other: those of them
   that no identifier placed on an object holds. *)
Record SecLabel : Type := {
  sl_secid : nat;
  sl_text : string;
  sl_valid : bool;
  sl_refs : nat;
  sl_other : nat }.

(* An identifier in use: placed on a kernel object, it holds a reference to
   the label it mapped to. *)
Record Placed : Type := {
  pl_object : nat;
  pl_secid : nat;
  pl_label : nat }.

(* What the kernel can hand to user space. *)
Inductive UserOutput : Type :=
  | OutLabel (text : string)
  | OutNothing
  | OutSecid (id : nat).

Record SecidState : Type := {
  sd_labels : nat -> option SecLabel;
  sd_table : nat -> option nat;
  sd_placed : list Placed;
  sd_outputs : list UserOutput }.

Inductive IdStatus : Type :=
  | IdFree
  | IdAllocated
  | IdInUse.

(* An identifier is free, allocated without a reference, or in use. *)
Definition id_status (s : SecidState) (id : nat) : IdStatus :=
  if existsb (fun p => Nat.eqb (pl_secid p) id) (sd_placed s) then IdInUse
  else match sd_table s id with
       | Some _ => IdAllocated
       | None => IdFree
       end.

Inductive SecidAction : Type :=
  | ICreate (l id : nat) (text : string)
  | IGet (l : nat)
  | IPut (l : nat)
  | IPlace (o id : nat)
  | IUnplace (o id : nat)
  | IInvalidate (l : nat) (successor : option nat)
  | IDestroy (l : nat)
  | IReport (id : nat).

Definition set_counts (r : SecLabel) (refs other : nat) : SecLabel :=
  {| sl_secid := sl_secid r;
     sl_text := sl_text r;
     sl_valid := sl_valid r;
     sl_refs := refs;
     sl_other := other |}.

Definition put_label (s : SecidState) (l : nat) (r : SecLabel) (ps : list Placed)
    : SecidState :=
  {| sd_labels := upd (sd_labels s) l (Some r);
     sd_table := sd_table s;
     sd_placed := ps;
     sd_outputs := sd_outputs s |}.

(* Every identifier that mapped to label l now maps to what is given. *)
Definition redirect (t : nat -> option nat) (l : nat) (target : option nat)
    : nat -> option nat :=
  fun id =>
    match t id with
    | Some x => if Nat.eqb x l then target else Some x
    | None => None
    end.

(* What user space is shown for an identifier: the text of its label. *)
Definition show_label (s : SecidState) (id : nat) : UserOutput :=
  match sd_table s id with
  | Some l =>
      match sd_labels s l with
      | Some r => OutLabel (sl_text r)
      | None => OutNothing
      end
  | None => OutNothing
  end.

Inductive secid_step : SecidState -> SecidAction -> SecidState -> Prop :=
  | IS_create (s : SecidState) (l id : nat) (text : string) :
      sd_labels s l = None ->
      sd_table s id = None ->
      (forall x r, sd_labels s x = Some r -> sl_secid r <> id) ->
      secid_step s (ICreate l id text)
        {| sd_labels := upd (sd_labels s) l
             (Some {| sl_secid := id;
                      sl_text := text;
                      sl_valid := true;
                      sl_refs := 1;
                      sl_other := 1 |});
           sd_table := upd (sd_table s) id (Some l);
           sd_placed := sd_placed s;
           sd_outputs := sd_outputs s |}
  | IS_get (s : SecidState) (l : nat) (r : SecLabel) :
      sd_labels s l = Some r ->
      sl_refs r > 0 ->
      secid_step s (IGet l)
        (put_label s l (set_counts r (S (sl_refs r)) (S (sl_other r)))
           (sd_placed s))
  | IS_put (s : SecidState) (l : nat) (r : SecLabel) (n : nat) :
      sd_labels s l = Some r ->
      sl_other r = S n ->
      secid_step s (IPut l)
        (put_label s l (set_counts r (pred (sl_refs r)) n) (sd_placed s))
  | IS_place (s : SecidState) (o id l : nat) (r : SecLabel) :
      sd_table s id = Some l ->
      sd_labels s l = Some r ->
      sl_refs r > 0 ->
      secid_step s (IPlace o id)
        (put_label s l (set_counts r (S (sl_refs r)) (sl_other r))
           ({| pl_object := o; pl_secid := id; pl_label := l |} :: sd_placed s))
  | IS_unplace (s : SecidState) (before after : list Placed) (p : Placed)
        (r : SecLabel) :
      sd_placed s = before ++ p :: after ->
      sd_labels s (pl_label p) = Some r ->
      secid_step s (IUnplace (pl_object p) (pl_secid p))
        (put_label s (pl_label p)
           (set_counts r (pred (sl_refs r)) (sl_other r)) (before ++ after))
  | IS_invalidate (s : SecidState) (l : nat) (r : SecLabel)
        (successor : option nat) :
      sd_labels s l = Some r ->
      (forall x, successor = Some x ->
         x <> l /\ exists q, sd_labels s x = Some q /\ sl_valid q = true) ->
      secid_step s (IInvalidate l successor)
        {| sd_labels := upd (sd_labels s) l
             (Some {| sl_secid := sl_secid r;
                      sl_text := sl_text r;
                      sl_valid := false;
                      sl_refs := sl_refs r;
                      sl_other := sl_other r |});
           sd_table := redirect (sd_table s) l successor;
           sd_placed := sd_placed s;
           sd_outputs := sd_outputs s |}
  | IS_destroy (s : SecidState) (l : nat) (r : SecLabel) :
      sd_labels s l = Some r ->
      sl_refs r = 0 ->
      secid_step s (IDestroy l)
        {| sd_labels := upd (sd_labels s) l None;
           sd_table := redirect (sd_table s) l None;
           sd_placed := sd_placed s;
           sd_outputs := sd_outputs s |}
  | IS_report (s : SecidState) (id : nat) :
      secid_step s (IReport id)
        {| sd_labels := sd_labels s;
           sd_table := sd_table s;
           sd_placed := sd_placed s;
           sd_outputs := show_label s id :: sd_outputs s |}.

Definition secid_init (s : SecidState) : Prop :=
  (forall l, sd_labels s l = None) /\ (forall id, sd_table s id = None) /\
  sd_placed s = [] /\ sd_outputs s = [].

Definition SecidSystem : System :=
  {| State := SecidState;
     Action := SecidAction;
     init := secid_init;
     step := secid_step |}.

(* ------------------------------------------------------------------ *)
(* The properties.                                                     *)

(* P64. *)
Definition not_exposed (s : SecidState) : Prop :=
  forall x id, In x (sd_outputs s) -> x <> OutSecid id.

(* P65. *)
Definition mapping_valid (s : SecidState) : Prop :=
  forall id, sd_table s id = None \/
    exists l r, sd_table s id = Some l /\ sd_labels s l = Some r /\
      sl_valid r = true.

(* P66. *)
Definition identifiers_unique (s : SecidState) : Prop :=
  forall l m r q, sd_labels s l = Some r -> sd_labels s m = Some q ->
    sl_secid r = sl_secid q -> l = m.

(* P67. *)
Definition placed_pins_label (s : SecidState) : Prop :=
  forall p, In p (sd_placed s) ->
    exists r, sd_labels s (pl_label p) = Some r /\ sl_refs r > 0.

Theorem not_exposed_holds : Invariant SecidSystem not_exposed.
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [_ [_ H]]] x id Hx. rewrite H in Hx. destruct Hx.
  - intros s a s' H Hst. simpl in Hst. destruct Hst; try exact H.
    intros x n Hx. simpl in Hx. destruct Hx as [<-|Hx]; [|exact (H x n Hx)].
    unfold show_label. destruct (sd_table s id) as [l|]; [|discriminate].
    destruct (sd_labels s l); discriminate.
Qed.

(* An update of the counts of a label keeps the rest of it. *)
Lemma upd_label (s : SecidState) (l x : nat) (r new q : SecLabel) :
  sd_labels s l = Some r -> sl_secid new = sl_secid r ->
  upd (sd_labels s) l (Some new) x = Some q ->
  exists q0, sd_labels s x = Some q0 /\ sl_secid q = sl_secid q0.
Proof.
  intros Hl Hs. unfold upd. destruct (Nat.eqb_spec x l) as [->|_]; intros H.
  - injection H as <-. eauto.
  - eauto.
Qed.

Theorem mapping_valid_holds : Invariant SecidSystem mapping_valid.
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [H _]] id. left. apply H.
  - intros s a s' HV Hst. simpl in Hst.
    assert (HP : forall l r a0 b ps, sd_labels s l = Some r ->
              mapping_valid (put_label s l (set_counts r a0 b) ps)).
    { intros l r a0 b ps Hl id. destruct (HV id) as [E|[x [q [E [Hx Hq]]]]];
        [left; exact E|right].
      simpl. unfold upd. exists x. destruct (Nat.eqb_spec x l) as [->|Hne].
      - rewrite Hl in Hx. injection Hx as <-. eexists.
        split; [exact E|]. split; [reflexivity|exact Hq].
      - exists q. auto. }
    destruct Hst as
      [ s l id text Hl Ht Hu
      | s l r Hl Hr
      | s l r n Hl Hr
      | s o id l r Ht Hl Hr
      | s before after p r Hp Hl
      | s l r successor Hl Hs
      | s l r Hl Hr
      | s id ]; auto.
    + intros x. simpl. unfold upd at 1 2.
      destruct (Nat.eqb_spec x id) as [->|_].
      * right. exists l. eexists. rewrite upd_same.
        split; [reflexivity|]. split; reflexivity.
      * destruct (HV x) as [E|[y [q [E [Hy Hq]]]]]; [auto|right].
        exists y, q. split; [exact E|]. rewrite upd_other; [auto|]. congruence.
    + intros x. simpl. unfold redirect.
      destruct (HV x) as [E|[y [q [E [Hy Hq]]]]]; rewrite E; [auto|].
      destruct (Nat.eqb_spec y l) as [->|Hne].
      * destruct successor as [z|]; [right|auto].
        destruct (Hs z eq_refl) as [Hz [w [Hw Hv]]]. exists z, w.
        rewrite upd_other by exact Hz. auto.
      * right. exists y, q. rewrite upd_other by exact Hne. auto.
    + intros x. simpl. unfold redirect.
      destruct (HV x) as [E|[y [q [E [Hy Hq]]]]]; rewrite E; [auto|].
      destruct (Nat.eqb_spec y l) as [->|Hne]; [auto|].
      right. exists y, q. rewrite upd_other by exact Hne. auto.
Qed.

Theorem identifiers_unique_holds : Invariant SecidSystem identifiers_unique.
Proof.
  apply invariant_of_inductive. split.
  - intros s [H _] l m r q Hl. rewrite H in Hl. discriminate.
  - intros s a s' HU Hst. simpl in Hst.
    assert (HP : forall l r new, sd_labels s l = Some r ->
              sl_secid new = sl_secid r ->
              forall x y a0 b, upd (sd_labels s) l (Some new) x = Some a0 ->
                upd (sd_labels s) l (Some new) y = Some b ->
                sl_secid a0 = sl_secid b -> x = y).
    { intros l r new Hl Hn x y a0 b Hx Hy E.
      destruct (upd_label s l x r new a0 Hl Hn Hx) as [a1 [Ha Ea]].
      destruct (upd_label s l y r new b Hl Hn Hy) as [b1 [Hb Eb]].
      apply (HU x y a1 b1 Ha Hb). congruence. }
    destruct Hst as
      [ s l id text Hl Ht Hu
      | s l r Hl Hr
      | s l r n Hl Hr
      | s o id l r Ht Hl Hr
      | s before after p r Hp Hl
      | s l r successor Hl Hs
      | s l r Hl Hr
      | s id ]; try exact HU;
      try (intros x y a0 b Hx Hy; eapply HP; [exact Hl| |exact Hx|exact Hy];
           reflexivity).
    + intros x y a0 b. simpl. unfold upd.
      destruct (Nat.eqb_spec x l) as [->|_], (Nat.eqb_spec y l) as [->|_];
        intros Hx Hy E.
      * reflexivity.
      * injection Hx as <-. simpl in E. exfalso. exact (Hu y b Hy (eq_sym E)).
      * injection Hy as <-. simpl in E. exfalso. exact (Hu x a0 Hx E).
      * exact (HU x y a0 b Hx Hy E).
    + intros x y a0 b. simpl. unfold upd.
      destruct (Nat.eqb x l); [discriminate|].
      destruct (Nat.eqb y l); [discriminate|]. apply HU.
Qed.

(* The number of identifiers in use that hold label l. *)
Definition holders (l : nat) (ps : list Placed) : nat :=
  length (filter (fun p => Nat.eqb (pl_label p) l) ps).

Definition counts_ok (s : SecidState) : Prop :=
  forall l, match sd_labels s l with
            | Some r => sl_refs r = holders l (sd_placed s) + sl_other r
            | None => holders l (sd_placed s) = 0
            end.

Lemma holders_middle (l : nat) (before after : list Placed) (p : Placed) :
  holders l (before ++ p :: after) =
  (if Nat.eqb (pl_label p) l then 1 else 0) + holders l (before ++ after).
Proof.
  unfold holders. rewrite !filter_app, !length_app. simpl.
  destruct (Nat.eqb (pl_label p) l); simpl; lia.
Qed.

Lemma counts_ok_holds : Invariant SecidSystem counts_ok.
Proof.
  apply invariant_of_inductive. split.
  - intros s [H [_ [E _]]] l. rewrite H, E. reflexivity.
  - intros s a s' HC Hst. simpl in Hst.
    destruct Hst as
      [ s l id text Hl Ht Hu
      | s l r Hl Hr
      | s l r n Hl Hr
      | s o id l r Ht Hl Hr
      | s before after p r Hp Hl
      | s l r successor Hl Hs
      | s l r Hl Hr
      | s id ]; try exact HC; intros x; pose proof (HC x) as HX; simpl; unfold upd.
    + destruct (Nat.eqb_spec x l) as [->|_]; [|exact HX].
      rewrite Hl in HX. simpl. lia.
    + destruct (Nat.eqb_spec x l) as [->|_]; [|exact HX].
      rewrite Hl in HX. simpl. lia.
    + destruct (Nat.eqb_spec x l) as [->|_]; [|exact HX].
      rewrite Hl in HX. simpl. lia.
    + unfold holders. simpl. rewrite (Nat.eqb_sym l x).
      destruct (Nat.eqb_spec x l) as [->|_]; [|exact HX].
      rewrite Hl in HX. simpl. unfold holders in HX. lia.
    + rewrite Hp, holders_middle, (Nat.eqb_sym (pl_label p) x) in HX.
      destruct (Nat.eqb_spec x (pl_label p)) as [Ex|_]; [|exact HX].
      rewrite Ex in HX |- *. rewrite Hl in HX. simpl. lia.
    + destruct (Nat.eqb_spec x l) as [->|_]; [|exact HX].
      rewrite Hl in HX. simpl. exact HX.
    + destruct (Nat.eqb_spec x l) as [->|_]; [|exact HX].
      rewrite Hl in HX. lia.
Qed.

Theorem placed_pins_label_holds : Invariant SecidSystem placed_pins_label.
Proof.
  intros s Hs p Hp. pose proof (counts_ok_holds s Hs (pl_label p)) as HC.
  assert (HN : holders (pl_label p) (sd_placed s) > 0).
  { apply in_split in Hp. destruct Hp as [before [after ->]].
    rewrite holders_middle, Nat.eqb_refl. lia. }
  destruct (sd_labels s (pl_label p)) as [r|]; [|lia].
  exists r. split; [reflexivity|]. lia.
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

Definition sample_label (valid : bool) : SecLabel :=
  {| sl_secid := 1;
     sl_text := "unconfined"%string;
     sl_valid := valid;
     sl_refs := 1;
     sl_other := 1 |}.

Theorem not_exposed_excludes : Excludes not_exposed.
Proof.
  exists {| sd_labels := fun _ => None;
            sd_table := fun _ => None;
            sd_placed := [];
            sd_outputs := [OutSecid 1] |}.
  intros H. exact (H _ 1 (or_introl eq_refl) eq_refl).
Qed.

Theorem mapping_valid_excludes : Excludes mapping_valid.
Proof.
  exists {| sd_labels := fun _ => None;
            sd_table := fun _ => Some 0;
            sd_placed := [];
            sd_outputs := [] |}.
  intros H. destruct (H 0) as [E|[l [r [_ [E _]]]]]; discriminate.
Qed.

Theorem identifiers_unique_excludes : Excludes identifiers_unique.
Proof.
  exists {| sd_labels := fun _ => Some (sample_label true);
            sd_table := fun _ => None;
            sd_placed := [];
            sd_outputs := [] |}.
  intros H. specialize (H 0 1 _ _ eq_refl eq_refl eq_refl). discriminate.
Qed.

Theorem placed_pins_label_excludes : Excludes placed_pins_label.
Proof.
  exists {| sd_labels := fun _ => None;
            sd_table := fun _ => None;
            sd_placed := [{| pl_object := 0; pl_secid := 1; pl_label := 0 |}];
            sd_outputs := [] |}.
  intros H. destruct (H _ (or_introl eq_refl)) as [r [E _]]. discriminate.
Qed.
