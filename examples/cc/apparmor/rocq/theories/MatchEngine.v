(* C2, the policy matching engine: the compressed state machine, its
   verification at unpack, and a match as a state machine. *)
From Stdlib Require Import List Arith Bool Lia Strings.Byte.
From AppArmor Require Import Cleanroom DataModel.
Import ListNotations.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* The alphabet.                                                       *)

(* A transition is taken on a code: a byte of input, or the out-of-band
   separator, which lies outside the range of a byte. *)
Definition oob_code : nat := 256.

Definition code_count : nat := 257.

Definition byte_code (b : byte) : nat := Byte.to_nat b.

Lemma byte_code_small (b : byte) : byte_code b < oob_code.
Proof.
  unfold byte_code, oob_code. pose proof (to_nat_bounded b). lia.
Qed.

(* ------------------------------------------------------------------ *)
(* The compressed tables.                                              *)

(* The transition of state s on code c is in slot base(s) + c of the next
   table when the check table names s there. Otherwise it is the default of
   s, or, when s is differentially encoded, the transition of its default
   state on the same code. *)
Record Dfa : Type := {
  d_count : nat;
  d_base : list nat;
  d_default : list nat;
  d_diff : list bool;
  d_accept : list nat;
  d_next : list nat;
  d_check : list nat;
  d_perms : list PermEntry }.

Definition trap_state : nat := 0.

Definition first_state : nat := 1.

(* The next state, and the number of states walked to find it. None is a
   bad reference: a table read out of its bounds, or a chain that does not
   end. *)
Fixpoint dfa_lookup (fuel : nat) (d : Dfa) (s c : nat) : option (nat * nat) :=
  match fuel with
  | O => None
  | S f =>
      match nth_error (d_base d) s, nth_error (d_default d) s,
            nth_error (d_diff d) s with
      | Some b, Some df, Some dd =>
          match nth_error (d_check d) (b + c), nth_error (d_next d) (b + c) with
          | Some ck, Some n =>
              if Nat.eqb ck s then Some (n, 1)
              else if dd then
                match dfa_lookup f d df c with
                | Some (t, w) => Some (t, S w)
                | None => None
                end
              else Some (df, 1)
          | _, _ => None
          end
      | _, _, _ => None
      end
  end.

Definition dfa_next (d : Dfa) (s c : nat) : option (nat * nat) :=
  dfa_lookup (d_count d) d s c.

Fixpoint dfa_run (d : Dfa) (s : nat) (codes : list nat) : option (nat * nat) :=
  match codes with
  | [] => Some (s, 0)
  | c :: r =>
      match dfa_next d s c with
      | Some (t, w) =>
          match dfa_run d t r with
          | Some (u, v) => Some (u, w + v)
          | None => None
          end
      | None => None
      end
  end.

(* The permission entry of a state. *)
Definition state_entry (d : Dfa) (s : nat) : PermEntry :=
  match nth_error (d_accept d) s with
  | Some i => nth i (d_perms d) empty_entry
  | None => empty_entry
  end.

(* ------------------------------------------------------------------ *)
(* Verification at unpack.                                             *)

(* The chain of differentially encoded states that starts at s ends. *)
Fixpoint chain_ends (fuel : nat) (d : Dfa) (s : nat) : bool :=
  match fuel with
  | O => false
  | S f =>
      match nth_error (d_diff d) s, nth_error (d_default d) s with
      | Some true, Some t => chain_ends f d t
      | Some false, Some _ => true
      | _, _ => false
      end
  end.

(* The row of the trap state leads to the trap state only, and its entry
   allows nothing: it is the non-accepting state. *)
Definition trap_row_ok (d : Dfa) : bool :=
  match nth_error (d_base d) trap_state, nth_error (d_default d) trap_state,
        nth_error (d_diff d) trap_state with
  | Some b, Some 0, Some false =>
      forallb (fun c =>
        match nth_error (d_check d) (b + c), nth_error (d_next d) (b + c) with
        | Some 0, Some n => Nat.eqb n 0
        | _, _ => true
        end) (seq 0 code_count)
  | _, _, _ => false
  end &&
  match pe_allow (state_entry d trap_state) with
  | [] => true
  | _ :: _ => false
  end.

Definition verify_dfa (d : Dfa) : bool :=
  Nat.ltb first_state (d_count d) &&
  Nat.eqb (length (d_base d)) (d_count d) &&
  Nat.eqb (length (d_default d)) (d_count d) &&
  Nat.eqb (length (d_diff d)) (d_count d) &&
  Nat.eqb (length (d_accept d)) (d_count d) &&
  Nat.eqb (length (d_check d)) (length (d_next d)) &&
  forallb (fun b => Nat.leb (b + code_count) (length (d_next d))) (d_base d) &&
  forallb (fun n => Nat.ltb n (d_count d)) (d_next d) &&
  forallb (fun n => Nat.ltb n (d_count d)) (d_default d) &&
  forallb (fun i => Nat.ltb i (length (d_perms d))) (d_accept d) &&
  forallb (chain_ends (d_count d) d) (seq 0 (d_count d)) &&
  trap_row_ok d.

Record Verified (d : Dfa) : Prop := {
  vf_first : first_state < d_count d;
  vf_base_len : length (d_base d) = d_count d;
  vf_default_len : length (d_default d) = d_count d;
  vf_diff_len : length (d_diff d) = d_count d;
  vf_check_len : length (d_check d) = length (d_next d);
  vf_base : forall b, In b (d_base d) -> b + code_count <= length (d_next d);
  vf_next : forall n, In n (d_next d) -> n < d_count d;
  vf_default : forall n, In n (d_default d) -> n < d_count d;
  vf_chain : forall s, s < d_count d -> chain_ends (d_count d) d s = true;
  vf_trap : trap_row_ok d = true }.

Lemma verify_verified (d : Dfa) : verify_dfa d = true -> Verified d.
Proof.
  unfold verify_dfa. intros H.
  repeat (apply andb_true_iff in H; let H' := fresh "K" in destruct H as [H H']).
  rewrite forallb_forall in *.
  constructor; try (apply Nat.eqb_eq; assumption); try assumption.
  - apply Nat.ltb_lt. exact H.
  - intros b Hb. apply Nat.leb_le. auto.
  - intros n Hn. apply Nat.ltb_lt. auto.
  - intros n Hn. apply Nat.ltb_lt. auto.
  - intros s Hs. apply K0. apply in_seq. lia.
Qed.

Lemma nth_error_some (A : Type) (l : list A) (n : nat) :
  n < length l -> exists x, nth_error l n = Some x.
Proof.
  intros H. destruct (nth_error l n) eqn:E; [eauto|].
  apply nth_error_None in E. lia.
Qed.

(* No table read of a verified machine is out of bounds. *)
Lemma lookup_total (d : Dfa) (c : nat) :
  Verified d -> c < code_count ->
  forall f s, s < d_count d -> chain_ends f d s = true ->
  exists t w, dfa_lookup f d s c = Some (t, w) /\ t < d_count d.
Proof.
  intros V Hc f. induction f as [|f IH]; intros s Hs Hch; [discriminate|].
  simpl in *.
  destruct (nth_error_some _ (d_base d) s) as [b Eb];
    [rewrite (vf_base_len d V); exact Hs|].
  destruct (nth_error_some _ (d_default d) s) as [df Ed];
    [rewrite (vf_default_len d V); exact Hs|].
  destruct (nth_error_some _ (d_diff d) s) as [dd Ef];
    [rewrite (vf_diff_len d V); exact Hs|].
  rewrite Eb, Ed, Ef in *.
  pose proof (vf_base d V b (nth_error_In _ _ Eb)) as Hb.
  destruct (nth_error_some _ (d_next d) (b + c)) as [n En]; [lia|].
  destruct (nth_error_some _ (d_check d) (b + c)) as [k Ek];
    [rewrite (vf_check_len d V); lia|].
  rewrite En, Ek.
  destruct (Nat.eqb k s).
  - exists n, 1. split; [reflexivity|].
    exact (vf_next d V n (nth_error_In _ _ En)).
  - pose proof (vf_default d V df (nth_error_In _ _ Ed)) as Hdf.
    destruct dd.
    + destruct (IH df Hdf Hch) as [t [w [E Ht]]]. rewrite E.
      exists t, (S w). split; [reflexivity|exact Ht].
    + exists df, 1. split; [reflexivity|exact Hdf].
Qed.

Lemma next_total (d : Dfa) (s c : nat) :
  Verified d -> c < code_count -> s < d_count d ->
  exists t w, dfa_next d s c = Some (t, w) /\ t < d_count d.
Proof.
  intros V Hc Hs. apply lookup_total; auto. apply (vf_chain d V). exact Hs.
Qed.

Lemma trap_next (d : Dfa) (c : nat) :
  Verified d -> c < code_count -> exists w, dfa_next d trap_state c = Some (0, w).
Proof.
  intros V Hc. pose proof (vf_first d V) as Hf. unfold first_state in Hf.
  destruct (next_total d trap_state c V Hc) as [t [w [E _]]];
    [unfold trap_state; lia|].
  exists w. rewrite E. f_equal. f_equal.
  pose proof (vf_trap d V) as T. unfold trap_row_ok in T.
  apply andb_true_iff in T. destruct T as [T _].
  unfold dfa_next in E. destruct (d_count d) as [|f]; [discriminate|].
  cbn [dfa_lookup] in E.
  destruct (nth_error (d_base d) trap_state) as [b|]; [|discriminate].
  destruct (nth_error (d_default d) trap_state) as [[|df]|]; try discriminate.
  destruct (nth_error (d_diff d) trap_state) as [[|]|]; try discriminate.
  rewrite forallb_forall in T.
  assert (Hin : In c (seq 0 code_count)) by (apply in_seq; lia).
  specialize (T c Hin). cbv beta in T.
  destruct (nth_error (d_check d) (b + c)) as [k|]; [|discriminate].
  destruct (nth_error (d_next d) (b + c)) as [n|]; [|discriminate].
  destruct k as [|k]; simpl in E.
  - apply Nat.eqb_eq in T. congruence.
  - congruence.
Qed.

Definition codes_ok (codes : list nat) : Prop :=
  forall c, In c codes -> c < code_count.

Lemma trap_run (d : Dfa) (codes : list nat) :
  Verified d -> codes_ok codes ->
  exists w, dfa_run d trap_state codes = Some (trap_state, w).
Proof.
  intros V. induction codes as [|c r IH]; intros Hc; simpl.
  - exists 0. reflexivity.
  - destruct (trap_next d c V) as [w E]; [apply Hc; left; reflexivity|].
    rewrite E. destruct IH as [v F].
    + intros x Hx. apply Hc. right. exact Hx.
    + unfold trap_state in F. rewrite F. exists (w + v). reflexivity.
Qed.

Lemma run_app (d : Dfa) (xs ys : list nat) (s t w : nat) :
  dfa_run d s xs = Some (t, w) ->
  dfa_run d s (xs ++ ys) =
  match dfa_run d t ys with
  | Some (u, v) => Some (u, w + v)
  | None => None
  end.
Proof.
  revert s t w. induction xs as [|x xs IH]; intros s t w H; simpl in *.
  - injection H as <- <-. destruct (dfa_run d s ys) as [[u v]|]; reflexivity.
  - destruct (dfa_next d s x) as [[t1 w1]|]; [|discriminate].
    destruct (dfa_run d t1 xs) as [[u v]|] eqn:E; [|discriminate].
    injection H as <- <-. rewrite (IH _ _ _ E).
    destruct (dfa_run d u ys) as [[a b]|]; [|reflexivity].
    rewrite Nat.add_assoc. reflexivity.
Qed.

(* P14. *)
Theorem trap_is_final (d : Dfa) :
  verify_dfa d = true ->
  (forall s xs ys w, codes_ok ys -> dfa_run d s xs = Some (trap_state, w) ->
     exists v, dfa_run d s (xs ++ ys) = Some (trap_state, v)) /\
  (forall perm, ~ In perm (pe_allow (state_entry d trap_state))).
Proof.
  intros H. apply verify_verified in H. split.
  - intros s xs ys w Hy Hr. rewrite (run_app _ _ _ _ _ _ Hr).
    destruct (trap_run d ys H Hy) as [v E]. rewrite E. eauto.
  - intros perm Hp. pose proof (vf_trap d H) as T. unfold trap_row_ok in T.
    apply andb_true_iff in T. destruct T as [_ T].
    destruct (pe_allow (state_entry d trap_state)); [exact Hp|discriminate].
Qed.

(* ------------------------------------------------------------------ *)
(* The bound on the states walked.                                     *)

(* A rank of the states, in halves of a walked state: a transition that
   consumes a code raises it by at most rise, and a step from a state to the
   state it is encoded against pays for itself. *)
Definition budgeted (d : Dfa) (rise : nat) (rank : nat -> nat) : Prop :=
  (forall s b c n, nth_error (d_base d) s = Some b ->
     nth_error (d_check d) (b + c) = Some s ->
     nth_error (d_next d) (b + c) = Some n -> rank n <= rank s + rise) /\
  (forall s t, nth_error (d_diff d) s = Some false ->
     nth_error (d_default d) s = Some t -> rank t <= rank s + rise) /\
  (forall s t, nth_error (d_diff d) s = Some true ->
     nth_error (d_default d) s = Some t -> rank t + 2 <= rank s).

(* States encoded only against states of a smaller depth, the depth being 0
   at the start state and growing by at most one with each code. *)
Definition depth_encoded (d : Dfa) (depth : nat -> nat) : Prop :=
  depth first_state = 0 /\ budgeted d 2 (fun s => 2 * depth s).

(* Sibling states used as well: the documentation gives the bound and not
   the rule, so the rule is the budget of 5/2 states for each code. *)
Definition sibling_encoded (d : Dfa) (rank : nat -> nat) : Prop :=
  rank first_state = 0 /\ budgeted d 3 rank.

(* What the producer of a compiled machine says of its differential encoding.
   A machine without any is depth encoded, all its depths being 0. *)
Inductive DiffEncoding : Type :=
  | EncUnstated
  | EncDepth (depth : nat -> nat)
  | EncSibling (rank : nat -> nat).

Record EncodedDfa : Type := {
  en_dfa : Dfa;
  en_encoding : DiffEncoding }.

(* What is said of the encoding is true. The verification does not check it,
   and a machine of which nothing is said is not excluded. *)
Definition I12 (e : EncodedDfa) : Prop :=
  match en_encoding e with
  | EncUnstated => True
  | EncDepth depth => depth_encoded (en_dfa e) depth
  | EncSibling rank => sibling_encoded (en_dfa e) rank
  end.

(* A state encoded against state 0, both said to be of depth 0. *)
Theorem I12_assumes : Assumes I12.
Proof.
  set (d := {| d_count := 2;
               d_base := [0; 0];
               d_default := [0; 0];
               d_diff := [false; true];
               d_accept := [0; 0];
               d_next := [];
               d_check := [];
               d_perms := [] |}).
  split.
  - exists {| en_dfa := d; en_encoding := EncUnstated |}. exact I.
  - exists {| en_dfa := d; en_encoding := EncDepth (fun _ => 0) |}.
    intros [_ [_ [_ H]]]. specialize (H 1 0 eq_refl eq_refl). simpl in H. lia.
Qed.

(* Whatever the encoding, a lookup walks no more than the fuel: for one code,
   at most as many states as the machine has. *)
Lemma lookup_walk (d : Dfa) (c : nat) :
  forall f s t w, dfa_lookup f d s c = Some (t, w) -> w <= f.
Proof.
  intros f. induction f as [|f IH]; intros s t w H; [discriminate|].
  simpl in H.
  destruct (nth_error (d_base d) s) as [b|]; [|discriminate].
  destruct (nth_error (d_default d) s) as [df|]; [|discriminate].
  destruct (nth_error (d_diff d) s) as [dd|]; [|discriminate].
  destruct (nth_error (d_check d) (b + c)) as [k|]; [|discriminate].
  destruct (nth_error (d_next d) (b + c)) as [n|]; [|discriminate].
  destruct (Nat.eqb k s); [injection H as _ <-; lia|].
  destruct dd; [|injection H as _ <-; lia].
  destruct (dfa_lookup f d df c) as [[u v]|] eqn:E; [|discriminate].
  injection H as _ <-. specialize (IH _ _ _ E). lia.
Qed.

Lemma lookup_budget (d : Dfa) (rise : nat) (rank : nat -> nat) (c : nat) :
  budgeted d rise rank ->
  forall f s t w, dfa_lookup f d s c = Some (t, w) ->
  2 * w + rank t <= rank s + 2 + rise.
Proof.
  intros [H1 [H2 H3]] f. induction f as [|f IH]; intros s t w H; [discriminate|].
  simpl in H.
  destruct (nth_error (d_base d) s) as [b|] eqn:Eb; [|discriminate].
  destruct (nth_error (d_default d) s) as [df|] eqn:Ed; [|discriminate].
  destruct (nth_error (d_diff d) s) as [dd|] eqn:Ef; [|discriminate].
  destruct (nth_error (d_check d) (b + c)) as [k|] eqn:Ek; [|discriminate].
  destruct (nth_error (d_next d) (b + c)) as [n|] eqn:En; [|discriminate].
  destruct (Nat.eqb_spec k s) as [->|_].
  - injection H as <- <-. specialize (H1 s b c n Eb Ek En). lia.
  - destruct dd.
    + destruct (dfa_lookup f d df c) as [[u v]|] eqn:E; [|discriminate].
      injection H as <- <-. specialize (IH _ _ _ E). specialize (H3 _ _ Ef Ed).
      lia.
    + injection H as <- <-. specialize (H2 _ _ Ef Ed). lia.
Qed.

(* ------------------------------------------------------------------ *)
(* Matching variable-length data.                                      *)

(* The first expression is a string, ended by the first null byte, or
   binary data, which can hold any byte. A string is separated from the next
   expression by the null byte, binary data by the out-of-band code. *)
Inductive DataKind : Type :=
  | KindString
  | KindBinary.

Fixpoint until_nul (l : list byte) : list byte :=
  match l with
  | [] => []
  | b :: r => if Byte.eqb b x00 then [] else b :: until_nul r
  end.

Definition expr_codes (k : DataKind) (raw : list byte) : list nat :=
  match k with
  | KindString => map byte_code (until_nul raw)
  | KindBinary => map byte_code raw
  end.

Definition separator (k : DataKind) : nat :=
  match k with
  | KindString => byte_code x00
  | KindBinary => oob_code
  end.

Lemma separator_fresh (k : DataKind) (raw : list byte) :
  ~ In (separator k) (expr_codes k raw).
Proof.
  destruct k; simpl; intros H; apply in_map_iff in H; destruct H as [b [E Hb]].
  - assert (Hz : b = x00).
    { apply (f_equal Byte.of_nat) in E. unfold byte_code in E.
      rewrite of_to_nat in E. injection E as ->. reflexivity. }
    subst b. clear E. induction raw as [|a r IH]; simpl in Hb; [exact Hb|].
    destruct (Byte.eqb a x00) eqn:Ea; [destruct Hb|].
    destruct Hb as [->|Hb]; [discriminate|exact (IH Hb)].
  - pose proof (byte_code_small b). lia.
Qed.

Lemma split_unique (x : nat) (l l' m m' : list nat) :
  ~ In x l -> ~ In x l' -> l ++ x :: m = l' ++ x :: m' -> l = l' /\ m = m'.
Proof.
  revert l'. induction l as [|a l IH]; intros [|b l'] H1 H2 E; simpl in *.
  - injection E as ->. auto.
  - injection E as -> _. exfalso. apply H2. left. reflexivity.
  - injection E as -> _. exfalso. apply H1. left. reflexivity.
  - injection E as -> E. destruct (IH l') as [-> ->]; auto.
Qed.

(* P18: the separator is not in the first expression, so the place where it
   ends is the same however the input is chosen. *)
Theorem separator_not_input (k : DataKind) (raw : list byte) :
  ~ In (separator k) (expr_codes k raw) /\
  forall raw' rest rest',
    expr_codes k raw ++ separator k :: rest =
    expr_codes k raw' ++ separator k :: rest' ->
    expr_codes k raw = expr_codes k raw' /\ rest = rest'.
Proof.
  split; [apply separator_fresh|]. intros raw' rest rest' H.
  apply split_unique with (x := separator k); auto using separator_fresh.
Qed.

(* ------------------------------------------------------------------ *)
(* The environment.                                                    *)

(* The parts a request is matched by, in some order. *)
Inductive MatchField : Type :=
  | FldClass
  | FldName
  | FldLabel
  | FldParameter (n : nat).

Record LayoutPair : Type := {
  ly_compiled : list MatchField;
  ly_expected : list MatchField }.

(* A11: the compiled machine is ordered as the kernel expects. *)
Definition I11 (l : LayoutPair) : Prop := ly_compiled l = ly_expected l.

Theorem I11_assumes : Assumes I11.
Proof.
  split.
  - exists {| ly_compiled := []; ly_expected := [] |}. reflexivity.
  - exists {| ly_compiled := []; ly_expected := [FldClass] |}. discriminate.
Qed.

(* An allocation made at a mediation point. *)
Record AllocCall : Type := {
  al_point_can_sleep : bool;
  al_may_sleep : bool;
  al_may_fail : bool }.

(* A6: an allocation can sleep or can fail, and it does not sleep at a point
   that can not. *)
Definition I6 (a : AllocCall) : Prop :=
  (al_may_sleep a = true \/ al_may_fail a = true) /\
  (al_point_can_sleep a = false -> al_may_sleep a = false).

Theorem I6_assumes : Assumes I6.
Proof.
  split.
  - exists {| al_point_can_sleep := false;
              al_may_sleep := false;
              al_may_fail := true |}.
    split; [right; reflexivity|reflexivity].
  - exists {| al_point_can_sleep := false;
              al_may_sleep := false;
              al_may_fail := false |}.
    intros [[H|H] _]; discriminate.
Qed.

(* ------------------------------------------------------------------ *)
(* A match, as a state machine.                                        *)

(* Who supplied a code: the input data, or the matching code itself. *)
Inductive CodeOrigin : Type :=
  | FromInput
  | FromMatcher.

Record TraceItem : Type := {
  ti_code : nat;
  ti_origin : CodeOrigin }.

(* mr_state is None after a bad reference. *)
Record MatchRun : Type := {
  mr_start : nat;
  mr_state : option nat;
  mr_consumed : nat;
  mr_walked : nat;
  mr_trace : list TraceItem }.

(* ms_starts: the states in which a match can begin besides the first one:
   those that the policy specifies, and those that earlier matches ended in,
   from which a match can go on. ms_alloc_failed: the last match could not start. ms_encoding: what
   is said of the differential encoding of the machine. *)
Record MatchState : Type := {
  ms_expected : list MatchField;
  ms_dfa : option Dfa;
  ms_encoding : DiffEncoding;
  ms_starts : list nat;
  ms_run : option MatchRun;
  ms_alloc_failed : bool }.

Inductive MatchAction : Type :=
  | MLoad (d : Dfa) (compiled : list MatchField) (enc : DiffEncoding)
          (starts : list nat)
  | MBegin (start : option nat) (al : AllocCall) (ok : bool)
  | MByte (b : byte)
  | MSeparator
  | MEnd.

Definition start_of (start : option nat) : nat :=
  match start with
  | Some s => s
  | None => first_state
  end.

Definition new_run (start : option nat) : MatchRun :=
  {| mr_start := start_of start;
     mr_state := Some (start_of start);
     mr_consumed := 0;
     mr_walked := 0;
     mr_trace := [] |}.

(* One code: exactly one next state. *)
Definition feed (d : Dfa) (r : MatchRun) (c : nat) (o : CodeOrigin) : MatchRun :=
  let next :=
    match mr_state r with
    | Some s => dfa_next d s c
    | None => None
    end in
  {| mr_start := mr_start r;
     mr_state := option_map fst next;
     mr_consumed := S (mr_consumed r);
     mr_walked := mr_walked r +
       match next with
       | Some (_, w) => w
       | None => 0
       end;
     mr_trace := {| ti_code := c; ti_origin := o |} :: mr_trace r |}.

Definition with_match (s : MatchState) (r : option MatchRun) (failed : bool)
    : MatchState :=
  {| ms_expected := ms_expected s;
     ms_dfa := ms_dfa s;
     ms_encoding := ms_encoding s;
     ms_starts := ms_starts s;
     ms_run := r;
     ms_alloc_failed := failed |}.

(* The start states that a policy specifies are states of its machine; this is
   verified at load time, with the machine. *)
Definition starts_ok (d : Dfa) (starts : list nat) : bool :=
  forallb (fun x => Nat.ltb x (d_count d)) starts.

Inductive match_step : MatchState -> MatchAction -> MatchState -> Prop :=
  | MS_load (s : MatchState) (d : Dfa) (compiled : list MatchField)
        (enc : DiffEncoding) (starts : list nat) :
      I11 {| ly_compiled := compiled; ly_expected := ms_expected s |} ->
      I12 {| en_dfa := d; en_encoding := enc |} ->
      verify_dfa d = true ->
      starts_ok d starts = true ->
      ms_run s = None ->
      match_step s (MLoad d compiled enc starts)
        {| ms_expected := ms_expected s;
           ms_dfa := Some d;
           ms_encoding := enc;
           ms_starts := starts;
           ms_run := None;
           ms_alloc_failed := false |}
  | MS_begin (s : MatchState) (d : Dfa) (start : option nat) (al : AllocCall)
        (ok : bool) :
      I6 al ->
      (ok = false -> al_may_fail al = true) ->
      ms_dfa s = Some d ->
      ms_run s = None ->
      (forall x, start = Some x -> In x (ms_starts s)) ->
      match_step s (MBegin start al ok)
        (with_match s (if ok then Some (new_run start) else None) (negb ok))
  | MS_byte (s : MatchState) (d : Dfa) (r : MatchRun) (b : byte) :
      ms_dfa s = Some d ->
      ms_run s = Some r ->
      match_step s (MByte b)
        (with_match s (Some (feed d r (byte_code b) FromInput)) false)
  | MS_separator (s : MatchState) (d : Dfa) (r : MatchRun) :
      ms_dfa s = Some d ->
      ms_run s = Some r ->
      match_step s MSeparator
        (with_match s (Some (feed d r oob_code FromMatcher)) false)
  | MS_end (s : MatchState) (r : MatchRun) (x : nat) :
      ms_run s = Some r ->
      mr_state r = Some x ->
      match_step s MEnd
        {| ms_expected := ms_expected s;
           ms_dfa := ms_dfa s;
           ms_encoding := ms_encoding s;
           ms_starts := x :: ms_starts s;
           ms_run := None;
           ms_alloc_failed := false |}.

Definition match_init (s : MatchState) : Prop :=
  ms_dfa s = None /\ ms_starts s = [] /\ ms_run s = None /\
  ms_alloc_failed s = false.

Definition MatchSystem : System :=
  {| State := MatchState;
     Action := MatchAction;
     init := match_init;
     step := match_step |}.

(* ------------------------------------------------------------------ *)
(* The invariants.                                                     *)

(* P15: a match runs on a verified machine, and is in one of its states. *)
Definition no_bad_reference (s : MatchState) : Prop :=
  forall r, ms_run s = Some r ->
    exists d x, ms_dfa s = Some d /\ verify_dfa d = true /\
      mr_state r = Some x /\ x < d_count d.

(* P16. In every machine the number of states walked is at most linear in the
   number n of codes, the factor being a constant of the machine. With the
   encodings of the documentation it is at most 2n, or 5/2 n with sibling
   states, for a match that begins in the first state; one that begins in
   another state adds the depth, or half the rank, it begins at. *)
Definition bounded_match (s : MatchState) : Prop :=
  forall d r, ms_dfa s = Some d -> ms_run s = Some r ->
    mr_walked r <= d_count d * mr_consumed r /\
    match ms_encoding s with
    | EncUnstated => True
    | EncDepth depth =>
        (mr_start r = first_state -> mr_walked r <= 2 * mr_consumed r) /\
        mr_walked r <= 2 * mr_consumed r + depth (mr_start r)
    | EncSibling rank =>
        (mr_start r = first_state -> 2 * mr_walked r <= 5 * mr_consumed r) /\
        2 * mr_walked r <= 5 * mr_consumed r + rank (mr_start r)
    end.

(* P17: an out-of-band transition is never one that input data caused. *)
Definition oob_only_from_matcher (s : MatchState) : Prop :=
  forall r it, ms_run s = Some r -> In it (mr_trace r) ->
    ti_code it >= oob_code -> ti_origin it = FromMatcher.

Definition refs_inv (s : MatchState) : Prop :=
  (forall d, ms_dfa s = Some d -> verify_dfa d = true /\
     forall x, In x (ms_starts s) -> x < d_count d) /\
  no_bad_reference s.

Lemma feed_state (d : Dfa) (r : MatchRun) (c : nat) (o : CodeOrigin) (x : nat) :
  verify_dfa d = true -> c < code_count -> mr_state r = Some x ->
  x < d_count d ->
  exists y, mr_state (feed d r c o) = Some y /\ y < d_count d.
Proof.
  intros V Hc Hs Hx. unfold feed. simpl. rewrite Hs.
  destruct (next_total d x c (verify_verified d V) Hc Hx) as [t [w [E Ht]]].
  rewrite E. simpl. eauto.
Qed.

Lemma oob_code_ok : oob_code < code_count.
Proof. unfold oob_code, code_count. lia. Qed.

Lemma byte_code_ok (b : byte) : byte_code b < code_count.
Proof.
  pose proof (byte_code_small b). unfold oob_code, code_count in *. lia.
Qed.

Lemma refs_inv_holds : Invariant MatchSystem refs_inv.
Proof.
  apply invariant_of_inductive. split.
  - intros s [H1 [H2 [H3 _]]]. split.
    + intros d H. rewrite H1 in H. discriminate.
    + intros r H. rewrite H3 in H. discriminate.
  - intros s a s' [HD HR] Hst. simpl in Hst.
    destruct Hst as
      [ s d compiled enc starts Hl He Hv Ho Hn
      | s d start al ok Hi Hf Hd Hn Hb
      | s d r b Hd Hr
      | s d r Hd Hr
      | s r x Hr Hx ].
    + split.
      * intros d' E. simpl in E. injection E as <-. split; [exact Hv|].
        intros x Hx. unfold starts_ok in Ho. rewrite forallb_forall in Ho.
        apply Nat.ltb_lt. exact (Ho x Hx).
      * intros r E. discriminate.
    + split; [exact HD|]. intros r E. simpl in E. destruct ok; [|discriminate].
      injection E as <-. destruct (HD d Hd) as [V HX].
      exists d, (start_of start). split; [exact Hd|]. split; [exact V|].
      split; [reflexivity|]. destruct start as [x|]; simpl.
      * apply HX. apply Hb. reflexivity.
      * exact (vf_first d (verify_verified d V)).
    + split; [exact HD|]. intros r' E. simpl in E. injection E as <-.
      destruct (HR r Hr) as [d' [x [Hd' [V [Hs Hx]]]]].
      rewrite Hd in Hd'. injection Hd' as <-.
      destruct (feed_state d r (byte_code b) FromInput x V (byte_code_ok b) Hs Hx)
        as [y [Hy Hyc]].
      exists d, y. auto.
    + split; [exact HD|]. intros r' E. simpl in E. injection E as <-.
      destruct (HR r Hr) as [d' [x [Hd' [V [Hs Hx]]]]].
      rewrite Hd in Hd'. injection Hd' as <-.
      destruct (feed_state d r oob_code FromMatcher x V oob_code_ok Hs Hx)
        as [y [Hy Hyc]].
      exists d, y. auto.
    + split.
      * intros d Hd. simpl in Hd. destruct (HD d Hd) as [V HX].
        split; [exact V|]. intros y [<-|Hy]; [|apply HX; exact Hy].
        destruct (HR r Hr) as [d' [z [Hd' [_ [Hs Hz]]]]].
        rewrite Hd in Hd'. injection Hd' as <-. congruence.
      * intros r' E. discriminate.
Qed.

Theorem no_bad_reference_holds : Invariant MatchSystem no_bad_reference.
Proof. intros s Hs. exact (proj2 (refs_inv_holds s Hs)). Qed.

Definition budget_inv (s : MatchState) : Prop :=
  forall d r rise rank, ms_dfa s = Some d -> ms_run s = Some r ->
    budgeted d rise rank ->
    2 * mr_walked r + match mr_state r with
                      | Some x => rank x
                      | None => 0
                      end
    <= (2 + rise) * mr_consumed r + rank (mr_start r).

Lemma feed_budget (d : Dfa) (r : MatchRun) (c : nat) (o : CodeOrigin)
    (rise : nat) (rank : nat -> nat) :
  budgeted d rise rank ->
  2 * mr_walked r + match mr_state r with
                    | Some x => rank x
                    | None => 0
                    end
  <= (2 + rise) * mr_consumed r + rank (mr_start r) ->
  2 * mr_walked (feed d r c o) + match mr_state (feed d r c o) with
                    | Some x => rank x
                    | None => 0
                    end
  <= (2 + rise) * mr_consumed (feed d r c o) + rank (mr_start (feed d r c o)).
Proof.
  intros B H. unfold feed. cbn [mr_state mr_walked mr_consumed mr_start].
  destruct (mr_state r) as [x|]; [|simpl; lia].
  destruct (dfa_next d x c) as [[t w]|] eqn:E; simpl option_map; cbv iota.
  - pose proof (lookup_budget d rise rank c B _ _ _ _ E) as L. simpl fst. lia.
  - lia.
Qed.

Lemma budget_inv_holds : Invariant MatchSystem budget_inv.
Proof.
  apply invariant_of_inductive. split.
  - intros s [H1 _] d r rise rank H. rewrite H1 in H. discriminate.
  - intros s a s' HB Hst. simpl in Hst.
    destruct Hst as
      [ s d compiled enc starts Hl He Hv Ho Hn
      | s d start al ok Hi Hf Hd Hn Hb
      | s d r b Hd Hr
      | s d r Hd Hr
      | s r x Hr Hx ]; intros d' r' rise rank Hd' Hr' B; simpl in Hd', Hr'.
    + discriminate.
    + destruct ok; [|discriminate]. injection Hr' as <-. simpl. lia.
    + injection Hr' as <-. rewrite Hd in Hd'. injection Hd' as <-.
      apply feed_budget; [exact B|]. exact (HB d r rise rank Hd Hr B).
    + injection Hr' as <-. rewrite Hd in Hd'. injection Hd' as <-.
      apply feed_budget; [exact B|]. exact (HB d r rise rank Hd Hr B).
    + discriminate.
Qed.

(* The linear bound of any machine, and what is said of its encoding. *)
Definition walk_inv (s : MatchState) : Prop :=
  forall d, ms_dfa s = Some d ->
    I12 {| en_dfa := d; en_encoding := ms_encoding s |} /\
    forall r, ms_run s = Some r -> mr_walked r <= d_count d * mr_consumed r.

Lemma feed_walk (d : Dfa) (r : MatchRun) (c : nat) (o : CodeOrigin) :
  mr_walked r <= d_count d * mr_consumed r ->
  mr_walked (feed d r c o) <= d_count d * mr_consumed (feed d r c o).
Proof.
  intros H. unfold feed. cbn [mr_walked mr_consumed]. rewrite Nat.mul_succ_r.
  destruct (mr_state r) as [x|]; [|lia].
  destruct (dfa_next d x c) as [[t w]|] eqn:E; [|lia].
  apply lookup_walk in E. lia.
Qed.

Lemma walk_inv_holds : Invariant MatchSystem walk_inv.
Proof.
  apply invariant_of_inductive. split.
  - intros s [H1 _] d H. rewrite H1 in H. discriminate.
  - intros s a s' HW Hst. simpl in Hst.
    destruct Hst as
      [ s d compiled enc starts Hl He Hv Ho Hn
      | s d start al ok Hi Hf Hd Hn Hb
      | s d r b Hd Hr
      | s d r Hd Hr
      | s r x Hr Hx ]; intros d' Hd'; simpl in Hd'.
    + injection Hd' as <-. split; [exact He|]. intros r H. discriminate.
    + destruct (HW d' Hd') as [H1 _]. split; [exact H1|].
      intros r H. simpl in H. destruct ok; [|discriminate].
      injection H as <-. simpl. lia.
    + destruct (HW d' Hd') as [H1 H2]. split; [exact H1|].
      intros r' H. simpl in H. injection H as <-.
      rewrite Hd in Hd'. injection Hd' as <-. apply feed_walk. auto.
    + destruct (HW d' Hd') as [H1 H2]. split; [exact H1|].
      intros r' H. simpl in H. injection H as <-.
      rewrite Hd in Hd'. injection Hd' as <-. apply feed_walk. auto.
    + destruct (HW d' Hd') as [H1 _]. split; [exact H1|].
      intros r' H. discriminate.
Qed.

Theorem bounded_match_holds : Invariant MatchSystem bounded_match.
Proof.
  intros s Hs d r Hd Hr. destruct (walk_inv_holds s Hs d Hd) as [He Hw].
  split; [exact (Hw r Hr)|]. unfold I12 in He. simpl in He.
  destruct (ms_encoding s) as [|depth|rank]; [exact I| |].
  - destruct He as [H0 B].
    pose proof (budget_inv_holds s Hs d r 2 _ Hd Hr B) as H. cbv beta in H.
    split; [intros E; rewrite E, H0 in H; lia|lia].
  - destruct He as [H0 B].
    pose proof (budget_inv_holds s Hs d r 3 _ Hd Hr B) as H.
    split; [intros E; rewrite E, H0 in H; lia|lia].
Qed.

Theorem oob_only_from_matcher_holds : Invariant MatchSystem oob_only_from_matcher.
Proof.
  apply invariant_of_inductive. split.
  - intros s [_ [_ [H _]]] r it E. rewrite H in E. discriminate.
  - intros s a s' HO Hst. simpl in Hst.
    destruct Hst as
      [ s d compiled enc starts Hl He Hv Ho Hn
      | s d start al ok Hi Hf Hd Hn Hb
      | s d r b Hd Hr
      | s d r Hd Hr
      | s r x Hr Hx ]; intros r' it Hr' Hin Hc; simpl in Hr'; try discriminate.
    + destruct ok; [|discriminate]. injection Hr' as <-. destruct Hin.
    + injection Hr' as <-. simpl in Hin. destruct Hin as [<-|Hin].
      * simpl in Hc. pose proof (byte_code_small b). lia.
      * exact (HO r it Hr Hin Hc).
    + injection Hr' as <-. simpl in Hin. destruct Hin as [<-|Hin].
      * reflexivity.
      * exact (HO r it Hr Hin Hc).
Qed.

(* ------------------------------------------------------------------ *)
(* Witnesses.                                                          *)

(* A verified machine of two states that allows nothing. *)
Definition sample_dfa : Dfa :=
  {| d_count := 2;
     d_base := [0; 0];
     d_default := [0; 0];
     d_diff := [false; false];
     d_accept := [0; 0];
     d_next := repeat 0 code_count;
     d_check := repeat 0 code_count;
     d_perms := [empty_entry] |}.

Lemma sample_dfa_verified : verify_dfa sample_dfa = true.
Proof. vm_compute. reflexivity. Qed.

Lemma sample_dfa_depth : depth_encoded sample_dfa (fun _ => 0).
Proof.
  split; [reflexivity|]. split; [|split].
  - intros. simpl. lia.
  - intros. simpl. lia.
  - intros s t H. destruct s as [|[|s]]; simpl in H; try discriminate.
    destruct s; discriminate.
Qed.

Definition bad_match (d : option Dfa) (r : MatchRun) : MatchState :=
  {| ms_expected := [];
     ms_dfa := d;
     ms_encoding := EncUnstated;
     ms_starts := [];
     ms_run := Some r;
     ms_alloc_failed := false |}.

Theorem no_bad_reference_excludes : Excludes no_bad_reference.
Proof.
  exists (bad_match None (new_run None)). intros H.
  destruct (H _ eq_refl) as [d [x [E _]]]. discriminate.
Qed.

Theorem bounded_match_excludes : Excludes bounded_match.
Proof.
  exists (bad_match (Some sample_dfa)
    {| mr_start := 1;
       mr_state := Some 0;
       mr_consumed := 0;
       mr_walked := 1;
       mr_trace := [] |}).
  intros H. destruct (H _ _ eq_refl eq_refl) as [H1 _].
  simpl in H1. lia.
Qed.

Theorem oob_only_from_matcher_excludes : Excludes oob_only_from_matcher.
Proof.
  exists (bad_match (Some sample_dfa)
    {| mr_start := 1;
       mr_state := Some 0;
       mr_consumed := 1;
       mr_walked := 1;
       mr_trace := [{| ti_code := oob_code; ti_origin := FromInput |}] |}).
  intros H. specialize (H _ _ eq_refl (or_introl eq_refl) (le_n _)).
  discriminate.
Qed.

Definition empty_match : MatchState :=
  {| ms_expected := [FldClass; FldName];
     ms_dfa := None;
     ms_encoding := EncUnstated;
     ms_starts := [];
     ms_run := None;
     ms_alloc_failed := false |}.

Definition loaded_match : MatchState :=
  {| ms_expected := [FldClass; FldName];
     ms_dfa := Some sample_dfa;
     ms_encoding := EncDepth (fun _ => 0);
     ms_starts := [];
     ms_run := None;
     ms_alloc_failed := false |}.

Lemma empty_match_reachable : Reachable MatchSystem empty_match.
Proof. apply R_init. repeat split. Qed.

Lemma load_sample :
  match_step empty_match
    (MLoad sample_dfa [FldClass; FldName] (EncDepth (fun _ => 0)) []) loaded_match.
Proof.
  apply (MS_load empty_match sample_dfa [FldClass; FldName]
    (EncDepth (fun _ => 0)) []).
  - reflexivity.
  - exact sample_dfa_depth.
  - exact sample_dfa_verified.
  - reflexivity.
  - reflexivity.
Qed.

Theorem I11_moves :
  Moves MatchSystem
    (fun a => exists d compiled enc starts, a = MLoad d compiled enc starts).
Proof.
  exists empty_match,
    (MLoad sample_dfa [FldClass; FldName] (EncDepth (fun _ => 0)) []), loaded_match.
  split; [exact empty_match_reachable|]. split; [eauto|exact load_sample].
Qed.

Theorem I12_moves :
  Moves MatchSystem
    (fun a => exists d compiled enc starts, a = MLoad d compiled enc starts).
Proof. exact I11_moves. Qed.

Theorem I6_moves :
  Moves MatchSystem (fun a => exists start al ok, a = MBegin start al ok).
Proof.
  eexists loaded_match, (MBegin None {| al_point_can_sleep := false;
    al_may_sleep := false; al_may_fail := true |} true), _.
  split.
  - exact (R_step MatchSystem _ _ _ empty_match_reachable load_sample).
  - split; [eauto|]. apply MS_begin with (d := sample_dfa).
    + split; [right; reflexivity|reflexivity].
    + discriminate.
    + reflexivity.
    + reflexivity.
    + intros x H. discriminate.
Qed.
