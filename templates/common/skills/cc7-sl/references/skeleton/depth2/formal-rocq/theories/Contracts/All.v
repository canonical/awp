From Stdlib Require Import List.
From Toy Require Import Cleanroom Contracts.Session Contracts.Frame Contracts.Gate.
Import ListNotations.

(* Every contract, one per outline key. *)
Definition allContracts : list Contract :=
  [c_toy_new; p_toy_open; c_toy_poke; c_toy_len; c_toy_flush; c_toy_log;
   r_toy_gate; r_toy_check_lax; r_toy_reopen].

Theorem total_count : length allContracts = 9.
Proof. reflexivity. Qed.
