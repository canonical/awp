From Stdlib Require Import Arith Bool List NArith.

(* the abstract checksum (idealization I1) *)
Parameter crcOracle : list N -> N.

Definition crcSpec (bs : list N) : N := crcOracle bs.

Definition accept (bs : list N) (want : N) : bool :=
  (length bs <=? 64) && (crcSpec bs =? want)%N.

Theorem accept_sound (bs : list N) (want : N) :
  accept bs want = true -> length bs <= 64.
Proof.
  unfold accept. intros H.
  apply andb_true_iff in H. destruct H as [H _].
  now apply Nat.leb_le in H.
Qed.

(* the non-vacuity of I1: a total function of the bytes exists *)
Theorem crcOracle_inhabited : inhabited (list N -> N).
Proof. exact (inhabits (fun _ => 0%N)). Qed.
