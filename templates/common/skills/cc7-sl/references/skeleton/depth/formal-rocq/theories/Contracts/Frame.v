From Stdlib Require Import String List.
From Toy Require Import Cleanroom System.Frame.
Open Scope string_scope.

Definition c_toy_len : Contract :=
  functional 2 "toy_len" (list nat) nat frameLen
    (ex_intro _ nil (ex_intro _ (cons 0 nil) (fun h : frameLen nil = frameLen (cons 0 nil) => ltac:(discriminate h)))).
