(* The session table (C1): sections 2 and 5 of the architecture. *)
From Stdlib Require Import String ZArith List.
From Toy Require Import Cleanroom.

Record St : Type := { isOpen : bool; opened : nat }.

Inductive Act : Type := OpenS | CloseS | Poke.

Definition sessionStep (s : St) (a : Act) (s' : St) : Prop :=
  match a with
  | OpenS => isOpen s = false /\ s' = {| isOpen := true; opened := Datatypes.S (opened s) |}
  | CloseS => isOpen s = true /\ s' = {| isOpen := false; opened := opened s |}
  | Poke => s' = s
  end.

Definition Session : System :=
  {| State := St; Action := Act;
     init := fun s => isOpen s = false /\ opened s = 0;
     step := sessionStep |}.

(* P1: an open session has been counted. *)
Definition OpenedCounted (s : St) : Prop := isOpen s = true -> 1 <= opened s.

Theorem opened_counted : Invariant Session OpenedCounted.
Proof.
  apply invariant_of_inductive. split.
  - intros s [H0 _] H. simpl in H0. rewrite H0 in H. discriminate.
  - intros s a s' Hp Hs. destruct a; simpl in Hs.
    + destruct Hs as [_ ->]. intros _. simpl. apply le_n_S, le_0_n.
    + destruct Hs as [_ ->]. intros H. discriminate.
    + subst s'. exact Hp.
Qed.

Theorem opened_counted_excludes : Excludes OpenedCounted.
Proof.
  exists {| isOpen := true; opened := 0 |}. unfold OpenedCounted. simpl.
  intros H. specialize (H eq_refl). inversion H.
Qed.
