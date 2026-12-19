(* The pinned prelude of the cleanroom model. Not edited by a model author. *)
From Stdlib Require Import String ZArith List.

Record System : Type := {
  State : Type;
  Action : Type;
  init : State -> Prop;
  step : State -> Action -> State -> Prop }.

Inductive Reachable (S : System) : State S -> Prop :=
  | R_init (s : State S) : init S s -> Reachable S s
  | R_step (s : State S) (a : Action S) (s' : State S) :
      Reachable S s -> step S s a s' -> Reachable S s'.

Definition Invariant (S : System) (P : State S -> Prop) : Prop :=
  forall s, Reachable S s -> P s.

Definition InductiveInv (S : System) (P : State S -> Prop) : Prop :=
  (forall s, init S s -> P s) /\ forall s a s', P s -> step S s a s' -> P s'.

Theorem invariant_of_inductive (S : System) (P : State S -> Prop) :
  InductiveInv S P -> Invariant S P.
Proof. intros [H0 H1] s Hr. induction Hr; eauto. Qed.

Definition Excludes {sigma : Type} (P : sigma -> Prop) : Prop := exists s, ~ P s.

Definition Live (S : System) : Prop := exists s, init S s.

Inductive Steps (S : System) (acts : Action S -> Prop) : State S -> State S -> Prop :=
  | S_refl (s : State S) : Steps S acts s s
  | S_tail (s t u : State S) (a : Action S) :
      Steps S acts s t -> acts a -> step S t a u -> Steps S acts s u.

Definition Moves (S : System) (acts : Action S -> Prop) : Prop :=
  exists s a s', Reachable S s /\ acts a /\ step S s a s'.

Inductive Results : Type :=
  | r_void
  | r_among (first : Z) (rest : list Z)
  | r_unbounded.

Definition admits (r : Results) (ret : option Z) : Prop :=
  match r with
  | r_void => ret = None
  | r_among c cs => exists v, ret = Some v /\ (v = c \/ In v cs)
  | r_unbounded => True
  end.

Inductive Form : Type :=
  F_establishes | F_refines | F_writes | F_functional | F_codes | F_opaque.

Inductive Contract : Type :=
  | establishes (component : nat) (name : string) (S : System) (res : Results)
                (sat : Live S)
  | refines (component : nat) (name : string) (S : System)
            (acts : Action S -> Prop) (res : Results)
            (moves : Moves S acts) (narrows : exists a, ~ acts a)
  | writes (component : nat) (name : string) (S : System) (res : Results)
           (sat : Live S)
  | functional (component : nat) (name : string) (A B : Type) (spec : A -> B)
               (varies : exists a b, spec a <> spec b)
  | codes (component : nat) (name : string) (first : Z) (rest : list Z)
  | opaque (component : nat) (name : string).

Definition form (c : Contract) : Form :=
  match c with
  | establishes _ _ _ _ _ => F_establishes
  | refines _ _ _ _ _ _ _ => F_refines
  | writes _ _ _ _ _ => F_writes
  | functional _ _ _ _ _ _ => F_functional
  | codes _ _ _ _ => F_codes
  | opaque _ _ => F_opaque
  end.

Definition component (c : Contract) : nat :=
  match c with
  | establishes n _ _ _ _ => n
  | refines n _ _ _ _ _ _ => n
  | writes n _ _ _ _ => n
  | functional n _ _ _ _ _ => n
  | codes n _ _ _ => n
  | opaque n _ => n
  end.

Definition name (c : Contract) : string :=
  match c with
  | establishes _ k _ _ _ => k
  | refines _ k _ _ _ _ _ => k
  | writes _ k _ _ _ => k
  | functional _ k _ _ _ _ => k
  | codes _ k _ _ => k
  | opaque _ k => k
  end.

Definition system (c : Contract) : option System :=
  match c with
  | establishes _ _ sys _ _ => Some sys
  | refines _ _ sys _ _ _ _ => Some sys
  | writes _ _ sys _ _ => Some sys
  | _ => None
  end.

Definition InitCall (S : System) (res : Results) (post : State S) (ret : option Z) : Prop :=
  init S post /\ admits res ret.

Definition RefinesCall (S : System) (acts : Action S -> Prop) (res : Results)
    (pre post : State S) (ret : option Z) : Prop :=
  Steps S acts pre post /\ admits res ret.

Definition WritesCall (S : System) (res : Results) (pre post : State S) (ret : option Z) : Prop :=
  RefinesCall S (fun _ => True) res pre post ret.

Definition FunctionalCall {A B : Type} (spec : A -> B) (input : A) (output : B) : Prop :=
  output = spec input.

Definition CodesCall (first : Z) (rest : list Z) (ret : option Z) : Prop :=
  admits (r_among first rest) ret.

Theorem init_reachable (S : System) (res : Results) (post : State S) (ret : option Z) :
  InitCall S res post ret -> Reachable S post.
Proof. intros [H _]. apply R_init. exact H. Qed.

Theorem steps_reachable (S : System) (acts : Action S -> Prop) (s s' : State S) :
  Reachable S s -> Steps S acts s s' -> Reachable S s'.
Proof.
  intros Hr Hs. induction Hs as [|s t u a Hs IH Ha Hst].
  - assumption.
  - eapply R_step. apply IH; assumption. exact Hst.
Qed.

Theorem call_preserves (S : System) (P : State S -> Prop) (acts : Action S -> Prop)
    (res : Results) (pre post : State S) (ret : option Z) :
  Invariant S P -> Reachable S pre -> RefinesCall S acts res pre post ret -> P post.
Proof. intros Hinv Hr [Hs _]. apply Hinv. eapply steps_reachable; eassumption. Qed.
