From Stdlib Require Import String List ZArith Lia.
From Toy Require Import Cleanroom System.Frame.
Open Scope string_scope.

Definition c_toy_len : Contract :=
  functional 2 "toy_len" (list nat) nat frameLen
    (ex_intro _ nil (ex_intro _ (cons 0 nil) (fun h : frameLen nil = frameLen (cons 0 nil) => ltac:(discriminate h)))).

(* differs, against a decision: "returns 0 when the claimed length is at least the frame length" *)
Definition LaxRel (x : list nat * nat) (r : Z) : Prop :=
  (frameLen (fst x) <= snd x -> r = 0%Z) /\ (snd x < frameLen (fst x) -> (r < 0)%Z).
Lemma lax_binds : RelatesBinds (fun _ : list nat * nat => True) LaxRel.
Proof.
  exists (nil, 4), 0%Z, (nil, 3), (-1)%Z. unfold LaxRel, frameLen. simpl.
  split; [exact I|]. split; [split; intros; lia|]. split; [exact I|]. split; [split; intros; lia|].
  intros [_ H]. assert (h : 3 < 4) by lia. specialize (H h). lia.
Qed.
Definition r_toy_check_lax : Contract :=
  relates 2 "toy_check_lax" (list nat * nat) Z (fun _ => True) LaxRel lax_binds.
Theorem toy_check_lax_differs :
  Differs r_toy_check_lax (fun (x : list nat * nat) (r : Z) => r = 0%Z -> snd x = frameLen (fst x)).
Proof.
  exists (nil, 5), 0%Z. simpl. unfold LaxRel, frameLen. simpl. split; [exact I|].
  split; [split; intros; lia|]. intros H. specialize (H eq_refl). discriminate H.
Qed.
