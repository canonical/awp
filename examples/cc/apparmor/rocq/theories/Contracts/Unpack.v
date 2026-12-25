(* The unpacking of compiled policy, and its verification (C3). *)
From Stdlib Require Import String List Arith Bool ZArith NArith Lia Strings.Byte.
From AppArmor Require Import Cleanroom DataModel MatchEngine.
From AppArmor Require Import Contracts.Base Contracts.Perms Contracts.Match.
Import ListNotations.
Open Scope string_scope.
Open Scope list_scope.

(* ------------------------------------------------------------------ *)
(* The elements of the serialized data.                                *)

(* An extent is given by the bytes that remain from the read head on. A
   successful read gives the bytes that remain after it; None is a failure,
   with the read head back where it was. The codes of the types are numbered
   by the model. *)
Definition code_name : byte := x04.
Definition code_string : byte := x05.
Definition code_blob : byte := x06.
Definition code_array : byte := x0b.
Definition code_u8 : byte := x00.
Definition code_u32 : byte := x02.
Definition code_u64 : byte := x03.

Definition bytes_dec (a b : list byte) : {a = b} + {a <> b} :=
  list_eq_dec Byte.byte_eq_dec a b.

Definition read_code (l : list byte) (c : byte) : option (list byte) :=
  match l with
  | b :: r => if Byte.eqb b c then Some r else None
  | [] => None
  end.

(* A little-endian number. *)
Fixpoint le_value (l : list byte) : N :=
  match l with
  | [] => 0%N
  | b :: r => (N.of_nat (Byte.to_nat b) + 256 * le_value r)%N
  end.

Definition read_le (n : nat) (l : list byte) : option (N * list byte) :=
  if Nat.ltb (length l) n then None else Some (le_value (firstn n l), skipn n l).

(* Bytes preceded by their number, which takes k bytes. *)
Definition read_counted (k : nat) (l : list byte) : option (list byte * list byte) :=
  match read_le k l with
  | Some (n, r) =>
      if N.ltb (N.of_nat (length r)) n then None
      else Some (firstn (N.to_nat n) r, skipn (N.to_nat n) r)
  | None => None
  end.

(* An element: an optional name, which must be the one asked for, then the
   code of its type. *)
Definition read_named (l : list byte) (c : byte) (nm : option (list byte))
    : option (list byte) :=
  match read_code l code_name with
  | Some r =>
      match read_counted 2 r, nm with
      | Some (tag, r'), Some want =>
          if bytes_dec tag (want ++ [x00]) then read_code r' c else None
      | Some (_, r'), None => read_code r' c
      | None, _ => None
      end
  | None =>
      match nm with
      | Some _ => None
      | None => read_code l c
      end
  end.

Definition read_number (c : byte) (k : nat) (x : list byte * option (list byte))
    : option (N * list byte) :=
  match read_named (fst x) c (snd x) with
  | Some r => read_le k r
  | None => None
  end.

Definition contract_aa_inbounds : Contract :=
  functional 3 "aa_inbounds" (list byte * nat) bool
    (fun x => Nat.leb (snd x) (length (fst x)))
    (varies_on _ ([], 0) ([], 1) (fun b => b) eq_refl eq_refl).

Definition contract_aa_unpack_X : Contract :=
  functional 3 "aa_unpack_X" (list byte * byte) (option (list byte))
    (fun x => read_code (fst x) (snd x))
    (varies_on _ ([x01], x01) ([x01], x02) is_some eq_refl eq_refl).

Definition contract_aa_unpack_nameX : Contract :=
  functional 3 "aa_unpack_nameX" (list byte * byte * option (list byte))
    (option (list byte))
    (fun x => read_named (fst (fst x)) (snd (fst x)) (snd x))
    (varies_on _ ([x01], x01, None) ([x01], x02, None) is_some eq_refl eq_refl).

(* The chunk and what remains; a chunk of length 0 leaves the head after its
   size. *)
Definition contract_aa_unpack_u16_chunk : Contract :=
  functional 3 "aa_unpack_u16_chunk" (list byte) (option (list byte * list byte))
    (read_counted 2)
    (varies_on _ [x00; x00] [] is_some eq_refl eq_refl).

Definition contract_unpack_u8 : Contract :=
  functional 3 "unpack_u8" (list byte * option (list byte)) (option (N * list byte))
    (read_number code_u8 1)
    (varies_on _ ([x00; x07], None) ([], None) is_some eq_refl eq_refl).

Definition contract_aa_unpack_u32 : Contract :=
  functional 3 "aa_unpack_u32" (list byte * option (list byte))
    (option (N * list byte)) (read_number code_u32 4)
    (varies_on _ ([x02; x07; x00; x00; x00], None) ([], None) is_some eq_refl eq_refl).

Definition contract_aa_unpack_u64 : Contract :=
  functional 3 "aa_unpack_u64" (list byte * option (list byte))
    (option (N * list byte)) (read_number code_u64 8)
    (varies_on _ ([x03; x07; x00; x00; x00; x00; x00; x00; x00], None) ([], None)
       is_some eq_refl eq_refl).

Definition contract_aa_unpack_array : Contract :=
  functional 3 "aa_unpack_array" (list byte * option (list byte))
    (option (N * list byte)) (read_number code_array 2)
    (varies_on _ ([x0b; x07; x00], None) ([], None) is_some eq_refl eq_refl).

(* The third part of each input is the capability set as it was. *)
Definition read_caps (put : N -> N -> N) (x : list byte * option (list byte) * N)
    : option (N * list byte) :=
  match read_number code_u32 4 (fst x) with
  | Some (v, r) => Some (put v (snd x), r)
  | None => None
  end.

Definition contract_aa_unpack_cap_low : Contract :=
  functional 3 "aa_unpack_cap_low" (list byte * option (list byte) * N)
    (option (N * list byte)) (read_caps (fun v _ => v))
    (varies_on _ ([x02; x07; x00; x00; x00], None, 0%N) ([], None, 0%N) is_some
       eq_refl eq_refl).

Definition contract_aa_unpack_cap_high : Contract :=
  functional 3 "aa_unpack_cap_high" (list byte * option (list byte) * N)
    (option (N * list byte))
    (read_caps (fun v old => N.lor (N.shiftl v 32) (N.land old 4294967295)))
    (varies_on _ ([x02; x07; x00; x00; x00], None, 0%N) ([], None, 0%N) is_some
       eq_refl eq_refl).

Definition contract_aa_unpack_blob : Contract :=
  functional 3 "aa_unpack_blob" (list byte * option (list byte))
    (option (list byte * list byte))
    (fun x => match read_named (fst x) code_blob (snd x) with
              | Some r => read_counted 4 r
              | None => None
              end)
    (varies_on _ ([x06; x01; x00; x00; x00; x61], None) ([], None) is_some
       eq_refl eq_refl).

(* A string is a chunk that is not empty and ends with a null byte. *)
Definition read_string (x : list byte * option (list byte))
    : option (list byte * list byte) :=
  match read_named (fst x) code_string (snd x) with
  | Some r =>
      match read_counted 2 r with
      | Some (s, r') =>
          if bytes_dec s [] then None
          else if Byte.eqb (last s x01) x00 then Some (s, r') else None
      | None => None
      end
  | None => None
  end.

Definition contract_aa_unpack_str : Contract :=
  functional 3 "aa_unpack_str" (list byte * option (list byte))
    (option (list byte * list byte)) read_string
    (varies_on _ ([x05; x02; x00; x61; x00], None) ([x05; x01; x00; x61], None)
       is_some eq_refl eq_refl).

Definition contract_aa_unpack_strdup : Contract :=
  relates 3 "aa_unpack_strdup" (list byte * option (list byte))
    (option (list byte * list byte)) any_input (may_fail [None] read_string)
    (may_fail_binds _ _ ([x05; x02; x00; x61; x00], None)
       ([x05; x01; x00; x61], None) is_some eq_refl eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Permission records and structures.                                  *)

Fixpoint read_u32s (n : nat) (l : list byte) : option (list N * list byte) :=
  match n with
  | O => Some ([], l)
  | S k =>
      match read_number code_u32 4 (l, None) with
      | Some (v, r) =>
          match read_u32s k r with
          | Some (vs, r') => Some (v :: vs, r')
          | None => None
          end
      | None => None
      end
  end.

(* The version, then fourteen numbers, of which the first is not kept. *)
Definition contract_unpack_perm : Contract :=
  functional 3 "unpack_perm" (list byte * N) (option (list N * list byte))
    (fun x => if N.eqb (snd x) 1
              then option_map (fun r => (tl (fst r), snd r)) (read_u32s 14 (fst x))
              else None)
    (varies_on _
       (concat (repeat [x02; x01; x00; x00; x00] 14), 1%N)
       (concat (repeat [x02; x01; x00; x00; x00] 14), 2%N) is_some eq_refl eq_refl).

Definition contract_unpack_tag_header_ent : Contract :=
  functional 3 "unpack_tag_header_ent" (list byte) (option (list N * list byte))
    (read_u32s 4)
    (varies_on _ (concat (repeat [x02; x01; x00; x00; x00] 4)) [] is_some
       eq_refl eq_refl).

(* An optional structure that holds an array: it is absent, or something in it
   can not be read, or it is read, with the number of its entries. *)
Inductive StructRead : Type :=
  | SrAbsent
  | SrBad
  | SrRead (n : nat).

Definition struct_code (x : StructRead) : Z :=
  match x with
  | SrBad => e_proto
  | _ => 0%Z
  end.

Definition struct_fine (x : StructRead) : bool :=
  match x with
  | SrBad => false
  | _ => true
  end.

(* The number of entries, or the error. *)
Definition contract_unpack_perms_table : Contract :=
  relates 3 "unpack_perms_table" StructRead Z any_input
    (may_fail [e_nomem] (fun x => match x with
                                  | SrAbsent => 0%Z
                                  | SrBad => e_proto
                                  | SrRead n => Z.of_nat n
                                  end))
    (may_fail_binds _ _ SrAbsent SrBad (Z.eqb 0) eq_refl eq_refl eq_refl).

Definition contract_unpack_strs_table : Contract :=
  relates 3 "unpack_strs_table" StructRead Z any_input
    (may_fail [e_nomem] struct_code)
    (may_fail_binds _ _ SrAbsent SrBad (Z.eqb 0) eq_refl eq_refl eq_refl).

Definition contract_unpack_tagsets : Contract :=
  relates 3 "unpack_tagsets" StructRead Z any_input
    (may_fail [e_nomem] (fun x => match x with
                                  | SrRead _ => 0%Z
                                  | _ => e_proto
                                  end))
    (may_fail_binds _ _ (SrRead 1) SrBad (Z.eqb 0) eq_refl eq_refl eq_refl).

(* Success is 1 here. *)
Definition contract_unpack_tag_headers : Contract :=
  relates 3 "unpack_tag_headers" StructRead Z any_input
    (may_fail [e_nomem] (fun x => match x with
                                  | SrRead _ => 1%Z
                                  | _ => e_proto
                                  end))
    (may_fail_binds _ _ (SrRead 1) SrBad (Z.eqb 1) eq_refl eq_refl eq_refl).

(* The number of limits of the architecture is the second part of the input. *)
Definition contract_unpack_rlimits : Contract :=
  functional 3 "unpack_rlimits" (StructRead * nat) bool
    (fun x => match fst x with
              | SrRead n => Nat.leb n (snd x)
              | s => struct_fine s
              end)
    (varies_on _ (SrRead 2, 16) (SrRead 17, 16) (fun b => b) eq_refl eq_refl).

Definition contract_unpack_secmark : Contract :=
  relates 3 "unpack_secmark" StructRead bool any_input (may_fail [false] struct_fine)
    (may_fail_binds _ _ SrAbsent SrBad (fun b => b) eq_refl eq_refl eq_refl).

Definition contract_unpack_xattrs : Contract :=
  relates 3 "unpack_xattrs" StructRead bool any_input (may_fail [false] struct_fine)
    (may_fail_binds _ _ SrAbsent SrBad (fun b => b) eq_refl eq_refl eq_refl).

(* The parts of the tags in the order they are read: any result that is not 0
   ends the call with that result, the 1 of the headers too. *)
Record TagsIn : Type := {
  tg_present : bool;
  tg_version : N;
  tg_strs : Z;
  tg_headers : Z;
  tg_sets : Z;
  tg_end : bool;
  tg_verified : bool }.

Definition tags_result (x : TagsIn) : Z :=
  if negb (tg_present x) then 0%Z
  else if negb (N.eqb (tg_version x) 1) then e_proto
  else first_error [tg_strs x; tg_headers x; tg_sets x;
                    if tg_end x then 0%Z else e_proto;
                    if tg_verified x then 0%Z else e_proto].

Definition contract_unpack_tags : Contract :=
  functional 3 "unpack_tags" TagsIn Z tags_result
    (varies_on _
       {| tg_present := false; tg_version := 0; tg_strs := 0; tg_headers := 0;
          tg_sets := 0; tg_end := true; tg_verified := true |}
       {| tg_present := true; tg_version := 1; tg_strs := 0; tg_headers := 1;
          tg_sets := 0; tg_end := true; tg_verified := true |}
       (Z.eqb 0) eq_refl eq_refl).

(* A machine in the serialized data: no blob, or one. The states are verified
   only when the global setting asks for it. *)
Definition dfa_read (x : option (option (Dfa * BaseFlags)) * bool)
    : option (Z * option Dfa) :=
  match fst x with
  | None => None
  | Some t => Some (dfa_unpacked {| db_tables := t; db_verify := snd x |})
  end.

Definition contract_unpack_dfa : Contract :=
  relates 3 "unpack_dfa" (option (option (Dfa * BaseFlags)) * bool)
    (option (Z * option Dfa)) any_input (may_fail [Some (e_nomem, None)] dfa_read)
    (may_fail_binds _ _ (None, false) (Some None, false)
       (fun r => negb (is_some r)) eq_refl eq_refl eq_refl).

(* P19 with the verification of the system: what is accepted passed it. *)
Definition read_verified (x : option (option (Dfa * BaseFlags)) * bool)
    (r : option (Z * option Dfa)) : Prop :=
  forall e d, r = Some (e, Some d) -> MatchEngine.verify_dfa d = true.

Theorem unpack_dfa_differs_p19 : Differs contract_unpack_dfa read_verified.
Proof.
  exists (Some (Some (wild_dfa, no_flags true)), false), (Some (0%Z, Some wild_dfa)).
  split; [exact I|]. split; [left; vm_compute; reflexivity|]. intros H.
  specialize (H 0%Z wild_dfa eq_refl). vm_compute in H. discriminate.
Qed.

(* A policy database: the codes of its parts, then the machine, the number of
   its states, and the two start states. *)
Record PdbIn : Type := {
  pd_tags : Z;
  pd_perms : Z;
  pd_dfa : option (Z * nat);
  pd_required : bool;
  pd_start : nat;
  pd_file_start : nat;
  pd_trans : Z;
  pd_trans_required : bool }.

Definition pdb_result (x : PdbIn) : Z :=
  if Z.ltb (pd_tags x) 0 then pd_tags x
  else if Z.ltb (pd_perms x) 0 then pd_perms x
  else match pd_dfa x with
       | None => if pd_required x then e_proto else 0%Z
       | Some (e, states) =>
           if Z.ltb e 0 then e
           else if Nat.leb states (pd_start x) || Nat.leb states (pd_file_start x)
           then e_proto
           else if Z.ltb (pd_trans x) 0 && pd_trans_required x then e_proto else 0%Z
       end.

(* The error of a failure other than those above is not said. *)
Definition pdb_post (x : PdbIn) (r : Z) : Prop :=
  (r = 0%Z \/ (r < 0)%Z) /\ (r = 0%Z -> pdb_result x = 0%Z).

Definition pdb_of (d : option (Z * nat)) : PdbIn :=
  {| pd_tags := 0;
     pd_perms := 0;
     pd_dfa := d;
     pd_required := true;
     pd_start := 1;
     pd_file_start := 1;
     pd_trans := 0;
     pd_trans_required := false |}.

Lemma pdb_binds : RelatesBinds any_input pdb_post.
Proof.
  exists (pdb_of (Some (0%Z, 4))), 0%Z, (pdb_of None), e_proto.
  split; [exact I|]. split; [split; auto|]. split; [exact I|].
  split; [split; [right; reflexivity|discriminate]|].
  intros [_ H]. discriminate (H eq_refl).
Qed.

Definition contract_unpack_pdb : Contract :=
  relates 3 "unpack_pdb" PdbIn Z any_input pdb_post pdb_binds.

(* A match on a machine that has just begun, in a state that the policy gives. *)
Definition begun_in (d : Dfa) (s : nat) : MatchState :=
  {| ms_expected := [];
     ms_dfa := Some d;
     ms_encoding := EncUnstated;
     ms_starts := [s];
     ms_run := Some (new_run (Some s));
     ms_alloc_failed := false |}.

(* P15, the predicate of the system: on a machine that passed its verification, with as
   many states as were read, a match that begins in one of the two start states has no
   bad reference. *)
Definition starts_are_states (x : PdbIn) (r : Z) : Prop :=
  r = 0%Z -> forall e n d, pd_dfa x = Some (e, n) -> d_count d = n ->
    MatchEngine.verify_dfa d = true ->
    no_bad_reference (begun_in d (pd_start x)) /\
    no_bad_reference (begun_in d (pd_file_start x)).

Lemma begun_good (d : Dfa) (s : nat) :
  MatchEngine.verify_dfa d = true -> s < d_count d -> no_bad_reference (begun_in d s).
Proof.
  intros V H r E. injection E as <-. exists d, s. repeat split; assumption.
Qed.

Theorem unpack_pdb_implies_p15 : Implies contract_unpack_pdb starts_are_states.
Proof.
  split.
  - intros x r _ [_ H] Hr e n d E Hn V. specialize (H Hr). unfold pdb_result in H.
    destruct (Z.ltb_spec (pd_tags x) 0) as [L|_]; [lia|].
    destruct (Z.ltb_spec (pd_perms x) 0) as [L|_]; [lia|]. rewrite E in H.
    destruct (Z.ltb_spec e 0) as [L|_]; [lia|].
    destruct (Nat.leb_spec n (pd_start x)) as [L|L1]; [discriminate|].
    destruct (Nat.leb_spec n (pd_file_start x)) as [L|L2]; [discriminate|].
    subst n. split; apply begun_good; assumption.
  - exists {| pd_tags := 0; pd_perms := 0; pd_dfa := Some (0%Z, 2); pd_required := true;
              pd_start := 5; pd_file_start := 1; pd_trans := 0;
              pd_trans_required := false |}, 0%Z.
    split; [exact I|]. intros H.
    destruct (H eq_refl 0%Z 2 sample_dfa eq_refl eq_refl sample_dfa_verified) as [K _].
    destruct (K _ eq_refl) as [d [s [E [_ [F L]]]]]. injection E as <-.
    injection F as <-. simpl in L. lia.
Qed.

(* ------------------------------------------------------------------ *)
(* The strings of a table.                                             *)

Definition is_blank (b : byte) : bool :=
  existsb (Byte.eqb b) [x20; x09; x0a; x0b; x0c; x0d].

(* The test at the start of a sub-string, of its first byte b and of the bytes after it:
   an empty one, a leading blank, a colon with the null byte behind it. *)
Definition start_error (b : byte) (r : list byte) : option Z :=
  if Byte.eqb b x00 then Some (-4)%Z
  else if is_blank b then Some (-5)%Z
  else if Byte.eqb b x3a && Byte.eqb (hd x01 r) x00 then Some (-6)%Z
  else None.

(* The scan of the next k bytes of the buffer. first: the first byte of the sub-string
   that the scan is in, None at the start of one. n: the count so far. The null byte that
   ends a sub-string begun with a colon becomes a colon and is not counted; any other one
   is counted. After either, a new sub-string starts, whose start is tested as well: the
   entry has the test at the start of each. The result, and the buffer from there on. *)
Fixpoint scan_strs (k : nat) (first : option byte) (n : Z) (l : list byte)
    : Z * list byte :=
  match k, l with
  | S k', b :: r =>
      match (match first with
             | None => start_error b r
             | Some _ => None
             end) with
      | Some e => (e, l)
      | None =>
          let f := match first with
                   | None => b
                   | Some c => c
                   end in
          if Byte.eqb b x00
          then if Byte.eqb f x3a
               then let (c, t) := scan_strs k' None n r in (c, x3a :: t)
               else let (c, t) := scan_strs k' None (n + 1)%Z r in (c, x00 :: t)
          else let (c, t) := scan_strs k' (Some f) n r in (c, b :: t)
      end
  | _, _ => (n, l)
  end.

(* The count, or the error, and the buffer afterwards. The scan stops before the last
   byte, or before the last two, which end the entry: they are not internal, and no
   sub-string starts at them. A buffer that holds nothing before them has nothing to
   scan, and gives the count that the entry starts with. *)
Definition strs_entry (x : list byte * bool) : Z * list byte :=
  let l := fst x in
  match l with
  | [] => ((-1)%Z, l)
  | _ :: _ =>
      if snd x
      then if Nat.ltb (length l) 2 then ((-2)%Z, l)
           else if negb (Byte.eqb (nth (length l - 2) l x01) x00) then ((-3)%Z, l)
           else scan_strs (length l - 2) None 1%Z l
      else scan_strs (length l - 1) None 1%Z l
  end.

Definition contract_process_strs_entry : Contract :=
  functional 3 "process_strs_entry" (list byte * bool) (Z * list byte) strs_entry
    (varies_on _ ([x61; x00], false) ([], false) (fun r => Z.eqb 1 (fst r))
       eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* Verification.                                                       *)

(* The bits of a mask: every permission that the model names or numbers, those of
   the 41 capabilities with them. *)
Definition perm_bits : list Perm :=
  [PermR; PermW; PermX; PermL; PermA; PermK; PermM; PermChangeProfile;
   PermChangeOnexec; PermLinkSubset; PermSend; PermReceive] ++
  map PermClass (seq 1 23) ++ map p_capability (seq 0 41).

Definition disjoint_bits (a b : PSet) : bool :=
  forallb (fun p => negb (a p && b p)) perm_bits.

Definition perm_ok (ps : AaPerms) : bool :=
  disjoint_bits (pb_allow ps) (pb_deny ps) &&
  forallb (fun p => negb (pb_subtree ps p) || pb_allow ps p) perm_bits &&
  disjoint_bits (pb_cond ps) (por (pb_allow ps) (pb_deny ps)) &&
  disjoint_bits (pb_kill ps) (pb_allow ps) &&
  disjoint_bits (pb_complain ps) (por (pb_allow ps) (pb_deny ps)) &&
  disjoint_bits (pb_prompt ps) (por (pb_allow ps) (pb_deny ps)) &&
  disjoint_bits (pb_complain ps) (pb_prompt ps) &&
  disjoint_bits (pb_hide ps) (pb_allow ps).

Definition contract_verify_perm : Contract :=
  functional 3 "verify_perm" AaPerms bool perm_ok
    (varies_on _ null_perms (perms_of every_perm every_perm no_perm no_perm)
       (fun b => b) eq_refl eq_refl).

(* pv_perms: each permission record, with its index in the transition table
   when its exec index is of that type. *)
Record PermTable : Type := {
  pv_perms : list (AaPerms * option nat);
  pv_trans : nat;
  pv_tagsets : nat }.

Definition perms_ok (x : PermTable) : bool :=
  forallb (fun e =>
    let '(ps, i) := e in
    perm_ok ps &&
    match i with
    | Some n => Nat.ltb n (pv_trans x)
    | None => true
    end &&
    (Nat.eqb (pb_tag ps) 0 || Nat.ltb (pb_tag ps) (pv_tagsets x)) &&
    (Nat.eqb (pb_label ps) 0 || Nat.ltb (pb_label ps) (pv_trans x))) (pv_perms x).

(* What is left of the transition table: up to the largest index used. *)
Definition trans_left (x : PermTable) : nat :=
  fold_right (fun e n => match snd e with
                         | Some i => Nat.max (S i) n
                         | None => n
                         end) 0 (pv_perms x).

Definition verify_perms_post (x : PermTable) (r : bool * nat) : Prop :=
  (fst r = true -> perms_ok x = true /\ snd r = trans_left x) /\
  (perms_ok x = false -> fst r = false).

Definition perm_table (ps : AaPerms) : PermTable :=
  {| pv_perms := [(ps, None)]; pv_trans := 0; pv_tagsets := 0 |}.

Lemma verify_perms_binds : RelatesBinds any_input verify_perms_post.
Proof.
  exists (perm_table null_perms), (true, 0),
    (perm_table (perms_of every_perm every_perm no_perm no_perm)), (false, 0).
  split; [exact I|].
  split; [split; [intros _; split; reflexivity|discriminate]|].
  split; [exact I|]. split; [split; [discriminate|reflexivity]|].
  intros [_ H]. discriminate (H eq_refl).
Qed.

Definition contract_verify_perms : Contract :=
  relates 3 "verify_perms" PermTable (bool * nat) any_input verify_perms_post
    verify_perms_binds.

(* The accept entries, each with its owner flag, and the size of the table. *)
Definition accept_ok (x : list (nat * bool) * nat) : bool :=
  forallb (fun e => Nat.ltb (fst e) (snd x) &&
                    (negb (snd e) || Nat.ltb (S (fst e)) (snd x))) (fst x).

Definition contract_verify_dfa_accept_index : Contract :=
  functional 3 "verify_dfa_accept_index" (list (nat * bool) * nat) bool accept_ok
    (varies_on _ ([(1, false)], 2) ([(1, true)], 2) (fun b => b) eq_refl eq_refl).

(* The three tables: present or not, and their sizes; the sets are a list of
   counts, each followed by that many header indexes. *)
Record TagTables : Type := {
  tt_headers : option (list (nat * nat * nat));
  tt_sets : option (list nat);
  tt_strs : option (list (nat * nat)) }.

Fixpoint sets_ok (fuel headers : nat) (l : list nat) : bool :=
  match fuel with
  | O => is_nil l
  | S f =>
      match l with
      | [] => true
      | n :: r => Nat.leb n (length r) &&
          forallb (fun i => Nat.ltb i headers) (firstn n r) &&
          sets_ok f headers (skipn n r)
      end
  end.

(* A header gives the index of its string entry, a count and a size, which are
   those of that entry. *)
Definition headers_match (strs : list (nat * nat)) (h : nat * nat * nat) : bool :=
  match nth_error strs (fst (fst h)) with
  | Some (count, size) => Nat.eqb count (snd (fst h)) && Nat.eqb size (snd h)
  | None => false
  end.

Definition tags_ok (x : TagTables) : bool :=
  match tt_headers x, tt_sets x, tt_strs x with
  | None, None, None => true
  | Some h, Some s, Some t =>
      sets_ok (length s) (length h) s && forallb (headers_match t) h
  | _, _, _ => false
  end.

Definition contract_verify_tags : Contract :=
  functional 3 "verify_tags" TagTables bool tags_ok
    (varies_on _ {| tt_headers := None; tt_sets := None; tt_strs := None |}
       {| tt_headers := Some []; tt_sets := None; tt_strs := None |} (fun b => b)
       eq_refl eq_refl).

(* A policy database: its machine, the owner flag of each of its states, and its
   permissions. *)
Record Database : Type := {
  dt_machine : Dfa;
  dt_owner : list bool;
  dt_perms : PermTable }.

(* The databases of a profile: those of the file rules and of the policy, None
   for a profile without a ruleset, and that of the attachment, whose machine
   can be missing. *)
Record ProfileDbs : Type := {
  vp_rules : option (Database * Database);
  vp_xmachine : option Dfa;
  vp_xmatch : PermTable }.

Definition accept_entries (x : Database) : list (nat * bool) :=
  map (fun s => (nth s (d_accept (dt_machine x)) 0, nth s (dt_owner x) false))
    (seq 0 (length (d_accept (dt_machine x)))).

Definition db_ok (x : Database) : bool :=
  accept_ok (accept_entries x, length (pv_perms (dt_perms x))).

Definition profile_ok (x : ProfileDbs) : bool :=
  match vp_rules x with
  | None => true
  | Some (file, policy) =>
      db_ok file && db_ok policy && perms_ok (dt_perms file) &&
      perms_ok (dt_perms policy) && perms_ok (vp_xmatch x)
  end.

Definition no_table : PermTable :=
  {| pv_perms := []; pv_trans := 0; pv_tagsets := 0 |}.

(* The sample machine with other accept entries. *)
Definition accepting_dfa (l : list nat) : Dfa :=
  {| d_count := d_count sample_dfa;
     d_base := d_base sample_dfa;
     d_default := d_default sample_dfa;
     d_diff := d_diff sample_dfa;
     d_accept := l;
     d_next := d_next sample_dfa;
     d_check := d_check sample_dfa;
     d_perms := d_perms sample_dfa |}.

(* P15 for the permission table: no state of the machine that was checked refers to a
   record outside the table, nor to one whose second record, for the others than the
   owner, is outside it. *)
Definition p15_accept (x : list (nat * bool) * nat) (r : bool) : Prop :=
  r = true -> forall d, d_accept d = map fst (fst x) -> length (d_perms d) = snd x ->
    forall s i, nth_error (d_accept d) s = Some i ->
      nth_error (d_perms d) i <> None /\
      (In (i, true) (fst x) -> nth_error (d_perms d) (S i) <> None).

Theorem accept_index_implies_p15 : Implies contract_verify_dfa_accept_index p15_accept.
Proof.
  split.
  - intros [l n] r _ Hr E d Ha Hp s i Hs. simpl in Hr, Ha, Hp. subst r.
    unfold accept_ok in E. simpl in E. rewrite forallb_forall in E.
    rewrite Ha in Hs. apply nth_error_In in Hs. apply in_map_iff in Hs.
    destruct Hs as [[j o] [Hj Hin]]. simpl in Hj. subst j. split.
    + specialize (E _ Hin). simpl in E. apply andb_true_iff in E. destruct E as [E _].
      apply Nat.ltb_lt in E. apply nth_error_Some. rewrite Hp. exact E.
    + intros Ho. specialize (E _ Ho). simpl in E. apply andb_true_iff in E.
      destruct E as [_ E]. apply Nat.ltb_lt in E. apply nth_error_Some.
      rewrite Hp. exact E.
  - exists ([(1, false)], 1), true. split; [exact I|]. intros H.
    destruct (H eq_refl (accepting_dfa [1]) eq_refl eq_refl 0 1 eq_refl) as [K _].
    apply K. reflexivity.
Qed.

Definition db_of (d : Dfa) (t : PermTable) : Database :=
  {| dt_machine := d; dt_owner := []; dt_perms := t |}.

Definition dbs (l : list nat) : ProfileDbs :=
  {| vp_rules := Some (db_of (accepting_dfa l) no_table, db_of (accepting_dfa []) no_table);
     vp_xmachine := None;
     vp_xmatch := no_table |}.

(* The shrinking of a table can fail too. *)
Definition contract_verify_profile : Contract :=
  relates 3 "verify_profile" ProfileDbs Z any_input
    (may_fail [e_proto] (fun x => if profile_ok x then 0%Z else e_proto))
    (may_fail_binds _ _ (dbs []) (dbs [0]) (Z.eqb 0)
       eq_refl eq_refl eq_refl).

(* P19: the machines of a profile that is accepted passed the verification of
   the system. The entry checks the accept entries and the permissions, and
   not the transitions; those are verified at the unpacking of a machine, and
   there only when a setting asks for it. *)
Definition machines (p : ProfileDbs) : list Dfa :=
  match vp_rules p with
  | Some (file, policy) => [dt_machine file; dt_machine policy]
  | None => []
  end ++
  match vp_xmachine p with
  | Some d => [d]
  | None => []
  end.

Definition machines_verified (p : ProfileDbs) : Prop :=
  forall d, In d (machines p) -> MatchEngine.verify_dfa d = true.

(* A profile whose file rules are the machine that was not verified. *)
Definition wild_profile : ProfileDbs :=
  {| vp_rules := Some (db_of wild_dfa (perm_table null_perms),
                       db_of (accepting_dfa []) no_table);
     vp_xmachine := None;
     vp_xmatch := no_table |}.

Lemma wild_unverified : ~ machines_verified wild_profile.
Proof.
  intros H. specialize (H wild_dfa (or_introl eq_refl)). vm_compute in H. discriminate.
Qed.

Theorem verify_profile_differs_p19 :
  Differs contract_verify_profile
    (fun (x : ProfileDbs) (r : Z) => r = 0%Z -> machines_verified x).
Proof.
  exists wild_profile, 0%Z. split; [exact I|].
  split; [left; vm_compute; reflexivity|]. intros H.
  exact (wild_unverified (H eq_refl)).
Qed.

(* A header: the version, whether one is required, the namespace it names and
   the one that is set already. *)
Record HeaderIn : Type := {
  hd_version : option nat;
  hd_kept : nat;
  hd_required : bool;
  hd_ns : option string;
  hd_set : option string }.

Definition header_result (x : HeaderIn) : Z * option string :=
  let bad := (e_protonosupport, hd_set x) in
  let v := match hd_version x with
           | Some n => n
           | None => hd_kept x
           end in
  if negb (is_some (hd_version x)) && hd_required x then bad
  else if Nat.ltb v 5 || Nat.ltb 9 v then bad
  else match hd_ns x with
       | None => (0%Z, hd_set x)
       | Some n =>
           if String.eqb n "" then bad
           else match hd_set x with
                | None => (0%Z, Some n)
                | Some m => if String.eqb n m then (0%Z, Some m) else bad
                end
       end.

Definition header (v : nat) : HeaderIn :=
  {| hd_version := Some v; hd_kept := 0; hd_required := true; hd_ns := None;
     hd_set := None |}.

Definition header_post (x : HeaderIn) (r : Z * option string) : Prop :=
  r = header_result x \/ (is_some (hd_ns x) = true /\ fst r = e_nomem).

Lemma header_binds : RelatesBinds any_input header_post.
Proof.
  exists (header 7), (0%Z, None), (header 4), (e_protonosupport, None).
  split; [exact I|]. split; [left; reflexivity|]. split; [exact I|].
  split; [left; reflexivity|]. intros [H|[H _]]; discriminate.
Qed.

Definition contract_verify_header : Contract :=
  relates 3 "verify_header" HeaderIn (Z * option string) any_input header_post
    header_binds.

(* ------------------------------------------------------------------ *)
(* Profiles and sets of profiles.                                      *)

(* One element of a set: the result of its header, and the profile that is
   unpacked, or the error. *)
Record SetElement : Type := {
  se_header : Z;
  se_profile : Z + ProfileDbs }.

Definition element_ok (e : SetElement) : option ProfileDbs :=
  if Z.eqb (se_header e) 0
  then match se_profile e with
       | inr p => if profile_ok p then Some p else None
       | inl _ => None
       end
  else None.

(* Either every element is unpacked and verified and the list holds them all,
   or the call fails and the list is empty. *)
Definition unpack_post (x : list SetElement) (r : Z * list ProfileDbs) : Prop :=
  (fst r = 0%Z /\ map element_ok x = map Some (snd r)) \/
  ((fst r < 0)%Z /\ snd r = []).

Lemma unpack_binds : RelatesBinds any_input unpack_post.
Proof.
  exists [{| se_header := 0; se_profile := inr (dbs []) |}], (0%Z, [dbs []]),
    [{| se_header := e_proto; se_profile := inr (dbs []) |}], (e_proto, []).
  split; [exact I|]. split; [left; split; reflexivity|]. split; [exact I|].
  split; [right; split; reflexivity|].
  intros [[_ H]|[H _]]; discriminate.
Qed.

Definition contract_aa_unpack : Contract :=
  relates 3 "aa_unpack" (list SetElement) (Z * list ProfileDbs) any_input
    unpack_post unpack_binds.

(* P19: the machines of every profile that comes out of the unpacking passed the
   verification of the system. *)
Definition all_verified (x : list SetElement) (r : Z * list ProfileDbs) : Prop :=
  forall p, In p (snd r) -> machines_verified p.

Theorem unpack_differs_p19 : Differs contract_aa_unpack all_verified.
Proof.
  exists [{| se_header := 0; se_profile := inr wild_profile |}], (0%Z, [wild_profile]).
  split; [exact I|]. split; [left; split; [reflexivity|vm_compute; reflexivity]|].
  intros H. exact (wild_unverified (H _ (or_introl eq_refl))).
Qed.

(* The mode of a profile is one of five values; complain is forced by a flag of
   the version. A signal out of its range is refused. *)
Inductive ModeValue : Type :=
  | MvKnown (m : PMode)
  | MvUnknown.

Record ProfileIn : Type := {
  pu_struct : bool;
  pu_name : string;
  pu_signal : option nat;
  pu_max_signal : nat;
  pu_mode : ModeValue;
  pu_force_complain : bool;
  pu_rest : bool }.

Definition profile_unpacked (x : ProfileIn) : option PMode :=
  if pu_struct x && negb (String.eqb (pu_name x) "") &&
     match pu_signal x with
     | Some n => Nat.leb 1 n && Nat.leb n (pu_max_signal x)
     | None => true
     end && pu_rest x
  then match pu_mode x with
       | MvKnown m => Some (if pu_force_complain x then PmComplain else m)
       | MvUnknown => if pu_force_complain x then Some PmComplain else None
       end
  else None.

Definition profile_in (name : string) : ProfileIn :=
  {| pu_struct := true;
     pu_name := name;
     pu_signal := None;
     pu_max_signal := 35;
     pu_mode := MvKnown PmEnforce;
     pu_force_complain := false;
     pu_rest := true |}.

(* None: an error, no memory among them. *)
Definition contract_unpack_profile : Contract :=
  relates 3 "unpack_profile" ProfileIn (option PMode) any_input
    (may_fail [None] profile_unpacked)
    (may_fail_binds _ _ (profile_in "a") (profile_in "") is_some
       eq_refl eq_refl eq_refl).

(* ------------------------------------------------------------------ *)
(* The unit tests of the reader.                                       *)

Definition contract_build_aa_ext_struct : Contract :=
  opaque 3 "build_aa_ext_struct".
Definition contract_policy_unpack_test_init : Contract :=
  codes 3 "policy_unpack_test_init" 0 [].
Definition contract_policy_unpack_test_inbounds_when_inbounds : Contract :=
  opaque 3 "policy_unpack_test_inbounds_when_inbounds".
Definition contract_policy_unpack_test_inbounds_when_out_of_bounds : Contract :=
  opaque 3 "policy_unpack_test_inbounds_when_out_of_bounds".
Definition contract_policy_unpack_test_unpack_X_code_match : Contract :=
  opaque 3 "policy_unpack_test_unpack_X_code_match".
Definition contract_policy_unpack_test_unpack_X_code_mismatch : Contract :=
  opaque 3 "policy_unpack_test_unpack_X_code_mismatch".
Definition contract_policy_unpack_test_unpack_X_out_of_bounds : Contract :=
  opaque 3 "policy_unpack_test_unpack_X_out_of_bounds".
Definition contract_policy_unpack_test_unpack_array_out_of_bounds : Contract :=
  opaque 3 "policy_unpack_test_unpack_array_out_of_bounds".
Definition contract_policy_unpack_test_unpack_array_with_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_array_with_name".
Definition contract_policy_unpack_test_unpack_array_with_null_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_array_with_null_name".
Definition contract_policy_unpack_test_unpack_blob_out_of_bounds : Contract :=
  opaque 3 "policy_unpack_test_unpack_blob_out_of_bounds".
Definition contract_policy_unpack_test_unpack_blob_with_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_blob_with_name".
Definition contract_policy_unpack_test_unpack_blob_with_null_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_blob_with_null_name".
Definition contract_policy_unpack_test_unpack_nameX_with_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_nameX_with_name".
Definition contract_policy_unpack_test_unpack_nameX_with_null_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_nameX_with_null_name".
Definition contract_policy_unpack_test_unpack_nameX_with_wrong_code : Contract :=
  opaque 3 "policy_unpack_test_unpack_nameX_with_wrong_code".
Definition contract_policy_unpack_test_unpack_nameX_with_wrong_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_nameX_with_wrong_name".
Definition contract_policy_unpack_test_unpack_str_out_of_bounds : Contract :=
  opaque 3 "policy_unpack_test_unpack_str_out_of_bounds".
Definition contract_policy_unpack_test_unpack_str_with_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_str_with_name".
Definition contract_policy_unpack_test_unpack_str_with_null_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_str_with_null_name".
Definition contract_policy_unpack_test_unpack_strdup_out_of_bounds : Contract :=
  opaque 3 "policy_unpack_test_unpack_strdup_out_of_bounds".
Definition contract_policy_unpack_test_unpack_strdup_with_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_strdup_with_name".
Definition contract_policy_unpack_test_unpack_strdup_with_null_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_strdup_with_null_name".
Definition contract_policy_unpack_test_unpack_u16_chunk_basic : Contract :=
  opaque 3 "policy_unpack_test_unpack_u16_chunk_basic".
Definition contract_policy_unpack_test_unpack_u16_chunk_out_of_bounds_1 : Contract :=
  opaque 3 "policy_unpack_test_unpack_u16_chunk_out_of_bounds_1".
Definition contract_policy_unpack_test_unpack_u16_chunk_out_of_bounds_2 : Contract :=
  opaque 3 "policy_unpack_test_unpack_u16_chunk_out_of_bounds_2".
Definition contract_policy_unpack_test_unpack_u32_out_of_bounds : Contract :=
  opaque 3 "policy_unpack_test_unpack_u32_out_of_bounds".
Definition contract_policy_unpack_test_unpack_u32_with_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_u32_with_name".
Definition contract_policy_unpack_test_unpack_u32_with_null_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_u32_with_null_name".
Definition contract_policy_unpack_test_unpack_u64_out_of_bounds : Contract :=
  opaque 3 "policy_unpack_test_unpack_u64_out_of_bounds".
Definition contract_policy_unpack_test_unpack_u64_with_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_u64_with_name".
Definition contract_policy_unpack_test_unpack_u64_with_null_name : Contract :=
  opaque 3 "policy_unpack_test_unpack_u64_with_null_name".
