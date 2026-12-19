From Stdlib Require Import String ZArith List.
From Toy Require Import Cleanroom System.Session.
Open Scope string_scope.

Definition c_toy_new : Contract :=
  establishes 1 "toy_new" Session r_void
    (ex_intro _ {| isOpen := false; opened := 0 |} (conj eq_refl eq_refl)).

Definition c_toy_open : Contract :=
  refines 1 "toy_open" Session (fun a => a = OpenS) (r_among 0%Z (cons (-1)%Z nil))
    (ex_intro _ {| isOpen := false; opened := 0 |}
      (ex_intro _ OpenS (ex_intro _ {| isOpen := true; opened := 1 |}
        (conj (R_init Session {| isOpen := false; opened := 0 |} (conj eq_refl eq_refl)) (conj eq_refl (conj eq_refl eq_refl))))))
    (ex_intro _ CloseS (fun h : CloseS = OpenS => ltac:(discriminate h))).

Definition c_toy_poke : Contract :=
  writes 1 "toy_poke" Session r_unbounded
    (ex_intro _ {| isOpen := false; opened := 0 |} (conj eq_refl eq_refl)).

Definition c_toy_flush : Contract :=
  codes 1 "toy_flush" 0%Z (cons (-1)%Z nil).

Definition c_toy_log : Contract :=
  opaque 1 "toy_log".
