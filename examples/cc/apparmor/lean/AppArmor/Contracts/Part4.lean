import AppArmor.Contracts.Models

/-!
# Contracts, part 4 — label.c (parsing, label set update), include/lib.h,
include/match.h, include/net.h, include/resource.h, audit.c, af_unix.c,
policy_unpack_test.c, policy_unpack.c (first helpers)

Outline order is kept.
-/

namespace AppArmor.C

open Errno Assume

/-- Audit record types chosen by `aa_select_audit_type`. -/
inductive AType where
  | audit | kill | allowed | denied
  deriving DecidableEq, Repr

/-- Selection of the audit type from the denied bits. -/
def SelectPost (d : Mask) (p : Perms) (t : AType) : Prop :=
  ((∀ i, d i = false) → t = AType.audit) ∧
  ((∃ i, d i = true ∧ p.kill i = true) → t = AType.kill) ∧
  ((∃ i, d i = true) → (∀ i, d i = true → p.kill i = false) →
     (∀ i, d i = true → p.complain i = true) → t = AType.allowed) ∧
  ((∃ i, d i = true) → (∀ i, d i = true → p.kill i = false) →
     (∃ i, d i = true ∧ p.complain i = false) → t = AType.denied)

/-- A denial outside complain and kill is recorded as DENIED: an
enforce-mode denial is never silently classified as allowed. -/
theorem select_enforce_denied (d : Mask) (p : Perms) (t : AType) (i : Nat)
    (hd : d i = true) (hc : p.complain i = false) (hk : ∀ j, d j = true → p.kill j = false)
    (h : SelectPost d p t) : t = AType.denied :=
  h.2.2.2 ⟨i, hd⟩ hk ⟨i, hd, hc⟩

/-- `aa_audit`'s returned error by profile mode. -/
def AuditPost (m : Mode) (err r : Int) : Prop :=
  (err = 0 → r = 0) ∧ (m ≠ Mode.complain → r = err) ∧ (m = Mode.complain → r = 0 ∨ r = err)

/-- `table_size`: header plus elements, rounded up to 8, or 0 on overflow. -/
def tableSize (len elSize hdr maxSize : Nat) : Nat :=
  let s := len * elSize + hdr
  if s + 7 > maxSize then 0 else (s + 7) / 8 * 8

theorem tableSize_aligned (len el hdr mx : Nat) : tableSize len el hdr mx % 8 = 0 := by
  unfold tableSize
  dsimp only
  split
  · rfl
  · exact Nat.mul_mod_left _ _

/-- `aa_strneq`: the first `len` characters agree and `str` ends there. -/
def strneq (str sub : List Char) (len : Nat) : Bool :=
  str.take len == sub.take len && str.length == len

/-- `basename`: the text after the last `//`. -/
def baseName (h : String) : String := ((h.trimAscii.toString).splitOn "//").getLast!

/-- `valid_addr` of af_unix.c. -/
def validAddr (len pathOff maxLen : Nat) : Int :=
  if len < pathOff ∨ len > maxLen then -EINVAL else 0

/-- `aa_unpack_X`: one byte in bounds and equal to the code. -/
def unpackX (data : List Nat) (pos code : Nat) : Bool × Nat :=
  if data[pos]? = some code then (true, pos + 1) else (false, pos)

theorem unpackX_in_bounds (data : List Nat) (pos code : Nat) :
    (unpackX data pos code).1 = true → (unpackX data pos code).2 ≤ data.length := by
  unfold unpackX
  split
  · rename_i h; intro _
    have := (List.getElem?_eq_some_iff.mp h).1
    simp; omega
  · intro h; cases h

def part4 : List Contract := [
  -- label.c
  ptr "fqlookupn_profile" [valid, bounds] [] (nullOk := true),
  ptr "aa_label_strn_parse" [valid] [EINVAL, ENOENT, ENOMEM],
  ptr "aa_label_parse" [valid] [EINVAL, ENOENT, ENOMEM],
  void "aa_labelset_destroy" [valid],
  void "aa_labelset_init" [valid],
  ptr "labelset_next_stale" [valid] [] (nullOk := true),
  ptr "__label_update" [locked] [] (nullOk := true),
  void "__labelset_update" [locked],
  void "__aa_labelset_update_subtree" [locked],
  -- include/lib.h
  mk "aa_strneq" (List Char × List Char × Nat) Bool (fun _ => True)
    (fun (s, sub, n) r => r = strneq s sub n),
  mk "aa_dfa_null_transition" ((Nat → Nat → Nat) × Nat) Nat (fun _ => True)
    (fun (next, st) r => r = next st 0),
  pureBool "path_mediated_fs" (fun (noUser : Bool) => !noUser),
  getRef "aa_get_str",
  putRef "aa_put_str",
  mk "basename" String String (fun _ => True) (fun h r => r = baseName h),
  mk "__policy_find" (List String × String) (Option Nat) (fun _ => True)
    (fun (l, n) r => r = l.findIdx? (· == n)),
  mk "__policy_strn_find" (List String × String × Nat) (Option Nat) (fun _ => True)
    (fun (l, s, n) r => r = l.findIdx? (fun x => x == String.ofList (s.toList.take n))),
  mk "table_size" (Nat × Nat × Nat × Nat) Nat (fun _ => True)
    (fun (len, el, hdr, mx) r => r = tableSize len el hdr mx),
  getRef "aa_get_dfa",
  putRef "aa_put_dfa",
  ptr "aa_sock" [valid] [],
  wraps "aa_profile_af_sk_perm",
  mk "aa_free_rlimit_rules" Unit Unit (fun _ => True) (fun _ _ => True),
  -- audit.c
  void "audit_pre" [valid, init],
  mk "aa_select_audit_type" (Mask × Perms) AType (fun _ => True)
    (fun (d, p) t => SelectPost d p t),
  void "aa_audit_msg" [valid],
  mk "aa_audit_perm_error" Int Int (fun _ => True) (fun e r => r = e),
  mk "aa_audit" (Mode × Int) Int (fun _ => True) (fun (m, e) r => AuditPost m e r),
  void "aa_audit_rule_free" [valid],
  mk "aa_audit_rule_init" (Bool × Int) Int (fun _ => True)
    (fun (fieldOk, _) r => (fieldOk = false → r = -EINVAL) ∧ (r = 0 ∨ r < 0)),
  mk "aa_audit_rule_known" (List Bool) Int (fun _ => True)
    (fun isRole r => r = if isRole.any id then 1 else 0),
  mk "aa_audit_rule_match" (Bool × Bool × Bool × Bool) Int (fun _ => True)
    (fun (hasLabel, roleField, eqOp, found) r =>
      if !hasLabel then r = -ENOENT
      else if roleField then r = (if (if eqOp then found else !found) then 1 else 0)
      else r = 0),
  -- af_unix.c
  ptr "aa_unix_sk" [valid] [],
  mk "unix_fs_perm" (Bool × Bool × Int) Int (fun _ => True)
    (fun (mediates, hasDentry, inner) r => if mediates && hasDentry then r = inner else r = 0),
  mk "match_addr" ((Nat → List Char → Nat) × Nat × Option (List Char)) Nat (fun _ => True)
    (fun (run, st, addr) r => r = run st (addr.getD ['\x00'])),
  count "match_to_local" [valid] [],
  ptr "aa_sunaddr" [valid] [] (nullOk := true),
  count "match_to_sk" [valid] [],
  count "match_to_cmd" [valid] [],
  count "match_to_peer" [valid] [],
  errno "match_label" [valid] [EACCES, ENOENT],
  allOf "profile_peer_perm",
  allOf "aa_unix_create_perm",
  allOf "aa_unix_label_sk_perm",
  wraps "aa_unix_sock_perm",
  mk "valid_addr" (Nat × Nat × Nat) Int (fun _ => True)
    (fun (len, off, mx) r => r = validAddr len off mx),
  mk "aa_unix_bind_perm" (Int × List Int) Int (fun _ => True)
    (fun (addrOk, rs) r => if addrOk ≠ 0 then r = -EINVAL else (r = 0 ↔ ∀ e ∈ rs, e = 0)),
  allOf "aa_unix_listen_perm",
  allOf "aa_unix_accept_perm",
  allOf "aa_unix_opt_perm",
  allOf "unix_peer_perm",
  wraps "aa_unix_peer_perm",
  void "update_sk_ctx" [valid],
  void "update_peer_ctx" [valid],
  allOf "aa_unix_file_perm",
  -- policy_unpack_test.c
  ptr "build_aa_ext_struct" [bounds] [],
  zero "policy_unpack_test_init" [init],
  kunit "policy_unpack_test_inbounds_when_inbounds",
  kunit "policy_unpack_test_inbounds_when_out_of_bounds",
  kunit "policy_unpack_test_unpack_array_with_null_name",
  kunit "policy_unpack_test_unpack_array_with_name",
  kunit "policy_unpack_test_unpack_array_out_of_bounds",
  kunit "policy_unpack_test_unpack_blob_with_null_name",
  kunit "policy_unpack_test_unpack_blob_with_name",
  kunit "policy_unpack_test_unpack_blob_out_of_bounds",
  kunit "policy_unpack_test_unpack_str_with_null_name",
  kunit "policy_unpack_test_unpack_str_with_name",
  kunit "policy_unpack_test_unpack_str_out_of_bounds",
  kunit "policy_unpack_test_unpack_strdup_with_null_name",
  kunit "policy_unpack_test_unpack_strdup_with_name",
  kunit "policy_unpack_test_unpack_strdup_out_of_bounds",
  kunit "policy_unpack_test_unpack_nameX_with_null_name",
  kunit "policy_unpack_test_unpack_nameX_with_wrong_code",
  kunit "policy_unpack_test_unpack_nameX_with_name",
  kunit "policy_unpack_test_unpack_nameX_with_wrong_name",
  kunit "policy_unpack_test_unpack_u16_chunk_basic",
  kunit "policy_unpack_test_unpack_u16_chunk_out_of_bounds_1",
  kunit "policy_unpack_test_unpack_u16_chunk_out_of_bounds_2",
  kunit "policy_unpack_test_unpack_u32_with_null_name",
  kunit "policy_unpack_test_unpack_u32_with_name",
  kunit "policy_unpack_test_unpack_u32_out_of_bounds",
  kunit "policy_unpack_test_unpack_u64_with_null_name",
  kunit "policy_unpack_test_unpack_u64_with_name",
  kunit "policy_unpack_test_unpack_u64_out_of_bounds",
  kunit "policy_unpack_test_unpack_X_code_match",
  kunit "policy_unpack_test_unpack_X_code_mismatch",
  kunit "policy_unpack_test_unpack_X_out_of_bounds",
  -- shared audit callbacks and policy_unpack.c
  void "audit_cb" [hook, bounds],
  mk "audit_iface" Int Int (fun _ => True) (fun e r => r = e ∨ r = 0),
  void "__aa_loaddata_update" [locked],
  mk "aa_rawdata_eq" ((Nat × Nat × List Nat) × (Nat × Nat × List Nat)) Bool (fun _ => True)
    (fun ((s₁, c₁, d₁), (s₂, c₂, d₂)) r => r = true → s₁ = s₂ ∧ c₁ = c₂ ∧
      d₁.take (if c₂ = 0 then s₂ else c₂) = d₂.take (if c₂ = 0 then s₂ else c₂)),
  void "do_loaddata_free" [Assume.zero],
  release "aa_loaddata_kref",
  void "do_ploaddata_rmfs" [sleep],
  release "aa_ploaddata_kref",
  ptr "aa_loaddata_alloc" [sleep] [ENOMEM],
  mk "aa_inbounds" (Nat × Nat × Nat) Bool (fun (pos, e, _) => pos ≤ e)
    (fun (pos, e, size) r => r = decide (size ≤ e - pos)),
  mk "aa_unpack_u16_chunk" (List Nat × Nat) (Nat × Nat) (fun (d, pos) => pos ≤ d.length)
    (fun (d, pos) (len, pos') => pos' ≤ d.length ∧
      (len > 0 → pos' = pos + 2 + len) ∧ (len = 0 → pos' = pos ∨ pos' = pos + 2)),
  mk "aa_unpack_X" (List Nat × Nat × Nat) (Bool × Nat) (fun _ => True)
    (fun (d, pos, code) r => r = unpackX d pos code),
  unpack "aa_unpack_nameX"
]

set_option maxRecDepth 100000 in
theorem part4_count : part4.length = 100 := by decide

end AppArmor.C
