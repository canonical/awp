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

(* A relation that reads its input: a result admitted for one input is
   refused for another input that has a result. *)
Definition RelatesBinds {A B : Type} (pre : A -> Prop) (post : A -> B -> Prop) : Prop :=
  exists a b a' b', pre a /\ post a b /\ pre a' /\ post a' b' /\ ~ post a' b.

(* A call relation that says more than its action set: it refuses a run the
   action set allows, or a result admitted for one call is refused for another. *)
Definition PerformsBinds (S : System) {A B : Type} (acts : Action S -> Prop)
    (pre : A -> State S -> Prop) (rel : A -> State S -> State S -> B -> Prop) : Prop :=
  (exists i s s', Reachable S s /\ pre i s /\ Steps S acts s s' /\ forall r, ~ rel i s s' r) \/
  (exists i s s' r i' t t' r', Reachable S s /\ pre i s /\ rel i s s' r /\
     Reachable S t /\ pre i' t /\ rel i' t t' r' /\ ~ rel i' t t' r).


Inductive Form : Type :=
  F_establishes | F_refines | F_writes | F_functional | F_codes | F_opaque | F_relates | F_performs.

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
  | opaque (component : nat) (name : string)
  | relates (component : nat) (name : string) (A B : Type)
            (pre : A -> Prop) (post : A -> B -> Prop)
            (binds : RelatesBinds pre post)
  | performs (component : nat) (name : string) (S : System) (A B : Type)
             (acts : Action S -> Prop)
             (pre : A -> State S -> Prop)
             (rel : A -> State S -> State S -> B -> Prop)
             (sound : forall i s s' r, Reachable S s -> pre i s -> rel i s s' r -> Steps S acts s s')
             (narrows : exists a, ~ acts a)
             (sat : exists i s s' r, Reachable S s /\ pre i s /\ rel i s s' r)
             (binds : PerformsBinds S acts pre rel).

Definition form (c : Contract) : Form :=
  match c with
  | establishes _ _ _ _ _ => F_establishes
  | refines _ _ _ _ _ _ _ => F_refines
  | writes _ _ _ _ _ => F_writes
  | functional _ _ _ _ _ _ => F_functional
  | codes _ _ _ _ => F_codes
  | opaque _ _ => F_opaque
  | relates _ _ _ _ _ _ _ => F_relates
  | performs _ _ _ _ _ _ _ _ _ _ _ _ => F_performs
  end.

Definition component (c : Contract) : nat :=
  match c with
  | establishes n _ _ _ _ => n
  | refines n _ _ _ _ _ _ => n
  | writes n _ _ _ _ => n
  | functional n _ _ _ _ _ => n
  | codes n _ _ _ => n
  | opaque n _ => n
  | relates n _ _ _ _ _ _ => n
  | performs n _ _ _ _ _ _ _ _ _ _ _ => n
  end.

Definition name (c : Contract) : string :=
  match c with
  | establishes _ k _ _ _ => k
  | refines _ k _ _ _ _ _ => k
  | writes _ k _ _ _ => k
  | functional _ k _ _ _ _ => k
  | codes _ k _ _ => k
  | opaque _ k => k
  | relates _ k _ _ _ _ _ => k
  | performs _ k _ _ _ _ _ _ _ _ _ _ => k
  end.

Definition system (c : Contract) : option System :=
  match c with
  | establishes _ _ sys _ _ => Some sys
  | refines _ _ sys _ _ _ _ => Some sys
  | writes _ _ sys _ _ => Some sys
  | performs _ _ sys _ _ _ _ _ _ _ _ _ => Some sys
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

(* The meaning of the two forms of depth format 2: what step 3 transcribes.
   A performs call always refines its action set; its relation holds under pre. *)
Definition RelatesCall {A B : Type} (pre : A -> Prop) (post : A -> B -> Prop)
    (input : A) (output : B) : Prop :=
  pre input -> post input output.

Definition PerformsCall (S : System) {A B : Type} (acts : Action S -> Prop)
    (pre : A -> State S -> Prop) (rel : A -> State S -> State S -> B -> Prop)
    (input : A) (s s' : State S) (ret : B) : Prop :=
  Steps S acts s s' /\ (pre input s -> rel input s s' ret).

Theorem performs_preserves (S : System) (A B : Type) (P : State S -> Prop)
    (acts : Action S -> Prop) (pre : A -> State S -> Prop)
    (rel : A -> State S -> State S -> B -> Prop)
    (i : A) (s s' : State S) (r : B) :
  Invariant S P -> Reachable S s -> PerformsCall S acts pre rel i s s' r -> P s'.
Proof.
  intros Hinv Hr [Hs _]. apply Hinv. eapply steps_reachable; [exact Hr|exact Hs].
Qed.

(* What a contract takes and gives, for the three forms that relate a result
   to an input. For the other forms contract_pre is False: nothing follows from them
   and nothing differs from them. *)
Definition contract_in (c : Contract) : Type :=
  match c with
  | functional _ _ A _ _ _ => A
  | relates _ _ A _ _ _ _ => A
  | performs _ _ sys A _ _ _ _ _ _ _ _ => (A * State sys)%type
  | _ => unit
  end.

Definition contract_out (c : Contract) : Type :=
  match c with
  | functional _ _ _ B _ _ => B
  | relates _ _ _ B _ _ _ => B
  | performs _ _ sys _ B _ _ _ _ _ _ _ => (State sys * B)%type
  | _ => unit
  end.

Definition contract_pre (c : Contract) : contract_in c -> Prop :=
  match c as c0 return contract_in c0 -> Prop with
  | functional _ _ _ _ _ _ => fun _ => True
  | relates _ _ _ _ pre _ _ => fun a => pre a
  | performs _ _ sys _ _ _ pre _ _ _ _ _ => fun x => Reachable sys (snd x) /\ pre (fst x) (snd x)
  | _ => fun _ => False
  end.

Definition contract_post (c : Contract) : contract_in c -> contract_out c -> Prop :=
  match c as c0 return contract_in c0 -> contract_out c0 -> Prop with
  | functional _ _ _ _ spec _ => fun a b => b = spec a
  | relates _ _ _ _ _ post _ => fun a b => post a b
  | performs _ _ sys _ _ acts _ rel _ _ _ _ =>
      fun x y => Steps sys acts (snd x) (fst y) /\ rel (fst x) (snd x) (fst y) (snd y)
  | _ => fun _ _ => True
  end.

(* Every outcome the contract admits satisfies Q, and Q refuses some outcome
   of an admitted input. *)
Definition Implies (c : Contract) (Q : contract_in c -> contract_out c -> Prop) : Prop :=
  (forall x y, contract_pre c x -> contract_post c x y -> Q x y) /\ exists x y, contract_pre c x /\ ~ Q x y.

(* The contract admits an outcome that Q refuses. *)
Definition Differs (c : Contract) (Q : contract_in c -> contract_out c -> Prop) : Prop :=
  exists x y, contract_pre c x /\ contract_post c x y /\ ~ Q x y.

(* An assumption on an input of a system: some value satisfies it, and some
   value does not. *)
Definition Assumes {E : Type} (A : E -> Prop) : Prop := (exists e, A e) /\ exists e, ~ A e.
