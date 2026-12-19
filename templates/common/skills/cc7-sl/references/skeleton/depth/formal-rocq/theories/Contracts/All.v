From Stdlib Require Import List.
From Toy Require Import Cleanroom Contracts.Session Contracts.Frame.
Import ListNotations.

(* Every contract, one per outline key. *)
Definition allContracts : list Contract :=
  [c_toy_new; c_toy_open; c_toy_poke; c_toy_len; c_toy_flush; c_toy_log].

Theorem total_count : length allContracts = 6.
Proof. reflexivity. Qed.
