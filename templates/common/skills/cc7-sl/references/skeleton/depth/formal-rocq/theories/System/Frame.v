(* The frame codec (C2): section 2 of the architecture. *)
From Stdlib Require Import List.
From Toy Require Import Cleanroom.

(* The length of a frame: its payload behind a four-byte header. *)
Definition frameLen (payload : list nat) : nat := length payload + 4.

(* P2: a frame is never shorter than its header. *)
Theorem frame_len_ge : forall p : list nat, 4 <= frameLen p.
Proof.
  intros p. unfold frameLen. rewrite PeanoNat.Nat.add_comm. apply PeanoNat.Nat.le_add_r.
Qed.
