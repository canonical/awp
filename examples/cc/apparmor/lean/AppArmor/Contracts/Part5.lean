import AppArmor.Contracts.Part4

/-!
# Contracts, part 5 — policy_unpack.c (unpacking and verification),
match.c (DFA), file.c (file mediation and links), af_inet.c,
policy_ns.c (first helpers)

Outline order is kept.
-/

namespace AppArmor.C

open Errno Assume

/-! ## DFA -/

/-- The DFA observed as its transition function; state 0 is DFA_NOMATCH. -/
def dfaRun (next : Nat → Nat → Nat) (st : Nat) (s : List Nat) : Nat :=
  if st = 0 then 0 else s.foldl next st

theorem dfaRun_nomatch (next : Nat → Nat → Nat) (s : List Nat) : dfaRun next 0 s = 0 := rfl

/-! ## Permission-table verification -/

/-- `verify_perm`: internal consistency of one permission entry. -/
def PermConsistent (p : Perms) (subtree cond : Mask) : Prop :=
  ∀ i,
    ¬ (p.allow i = true ∧ p.deny i = true) ∧
    (subtree i = true → p.allow i = true) ∧
    ¬ (cond i = true ∧ (p.allow i = true ∨ p.deny i = true)) ∧
    ¬ (p.kill i = true ∧ p.allow i = true) ∧
    ¬ (p.complain i = true ∧ (p.allow i = true ∨ p.deny i = true)) ∧
    ¬ (p.prompt i = true ∧ (p.allow i = true ∨ p.deny i = true)) ∧
    ¬ (p.complain i = true ∧ p.prompt i = true) ∧
    ¬ (p.hide i = true ∧ p.allow i = true)

/-- In a verified entry an allowed bit is never also denied, so deny
precedence and allow never conflict inside one entry. -/
theorem consistent_denied_iff (p : Perms) (st cd : Mask) (h : PermConsistent p st cd)
    (req : Mask) (i : Nat) : p.denied req i = (req i && !p.allow i) := by
  have h1 := (h i).1
  unfold Perms.denied
  cases hr : req i <;> cases ha : p.allow i <;> cases hd : p.deny i <;> simp_all

/-- `verify_header`: version present (when required) with ABI v5..v9. -/
def HeaderPost (version : Option Nat) (required : Bool) (r : Int) : Prop :=
  (version = none → required = true → r = -EPROTONOSUPPORT) ∧
  (∀ v, version = some v → (v < 5 ∨ v > 9) → r = -EPROTONOSUPPORT) ∧
  (r = 0 ∨ r = -EPROTONOSUPPORT ∨ r = -ENOMEM)

/-! ## File permissions -/

/-- `aa_lookup_condperms`: owner-conditional entries come in pairs; the
second applies to non-owners. -/
def condPermIndex (hasTable ownerFlag : Bool) (subjUid objUid idx : Nat) : Option Nat :=
  if !hasTable then none
  else if ownerFlag then some (if subjUid = objUid then idx else idx + 1)
  else some idx

/-- `xindex_is_subset`: equal except for the unsafe bit, and the link may
not be unsafe when the target is safe. -/
def xindexIsSubset (unsafeBit link target : Nat) : Bool :=
  (((link ^^^ target) ||| unsafeBit) == unsafeBit) &&
  !((link &&& unsafeBit) != 0 && (target &&& unsafeBit) == 0)

theorem xindexIsSubset_refl (u x : Nat) (hu : u = 1) : xindexIsSubset u x x = true := by
  subst hu
  simp [xindexIsSubset]
  omega

/-- `__aa_path_perm`: a refused bit gives -EACCES outside complain mode. -/
def PathPermPost (applies : Bool) (m : Mode) (allow req : Mask) (r : Int) : Prop :=
  if !applies then r = 0
  else ((∀ i, req i = true → allow i = true) → r = 0) ∧
    ((∃ i, req i = true ∧ allow i = false) → m ≠ Mode.complain → r = -EACCES) ∧
    (r = 0 ∨ r = -EACCES)

/-- `profile_path_link` accepts only links that do not widen. -/
def LinkPost (target link execBits : Mask) (r : Int) : Prop :=
  r = 0 → LinkOk target link execBits

def part5 : List Contract := [
  -- policy_unpack.c
  unpack "unpack_u8",
  unpack "aa_unpack_u32",
  unpack "aa_unpack_u64",
  mk "aa_unpack_cap_low" (Nat × Option Nat) Nat (fun _ => True)
    (fun (cur, v) r => r = v.getD cur),
  mk "aa_unpack_cap_high" (Nat × Option Nat) Nat (fun _ => True)
    (fun (cur, v) r => r = match v with
      | none => cur
      | some h => cur % 2 ^ 32 + h * 2 ^ 32),
  unpack "aa_unpack_array",
  unpack "aa_unpack_blob",
  unpack "aa_unpack_str",
  unpack "aa_unpack_strdup",
  ptr "unpack_dfa" [valid] [ENOMEM, EPROTO] (nullOk := true),
  mk "process_strs_entry" (List Nat × Bool) Int (fun (b, _) => b.getLast? = some 0)
    (fun (b, multi) r => (b.length = 0 → r = -1) ∧
      (b.length ≠ 0 → multi = true → b.length < 2 → r = -2) ∧
      (r ≥ 1 ∨ (-6 ≤ r ∧ r ≤ -1))),
  errno "unpack_strs_table" [valid] [EPROTO, ENOMEM],
  unpack "unpack_xattrs",
  unpack "unpack_secmark",
  mk "unpack_rlimits" (Nat × Nat × Nat) (Bool × Nat) (fun (pos, e, _) => pos ≤ e)
    (fun (pos, e, count) (ok, pos') => (count > 16 → ok = false) ∧
      (ok = false → pos' = pos) ∧ (ok = true → pos ≤ pos' ∧ pos' ≤ e)),
  pred "verify_tags" [valid],
  errno "unpack_tagsets" [valid] [EPROTO, ENOMEM],
  pred "unpack_tag_header_ent" [valid],
  mk "unpack_tag_headers" Ctx Int (needs [valid]) (fun _ r => r = 1 ∨ IsErr [EPROTO, ENOMEM] r),
  mk "unpack_tags" Ctx Int (needs [valid])
    (fun _ r => r = 0 ∨ r = 1 ∨ IsErr [EPROTO, ENOMEM] r),
  mk "unpack_perm" (Nat × Nat × Nat) (Bool × Nat) (fun (pos, e, _) => pos ≤ e)
    (fun (pos, e, version) (ok, pos') => (version ≠ 1 → ok = false) ∧ pos' ≤ e ∧ pos ≤ pos'),
  count "unpack_perms_table" [valid] [EPROTO, ENOMEM],
  errno "unpack_pdb" [valid, sleep] [ENOMEM, EPROTO],
  mk "strhash" (String × Nat) Nat (fun _ => True) (fun _ r => r < 2 ^ 32),
  mk "datacmp" (String × String) Int (fun _ => True) (fun (a, b) r => r = 0 ↔ a = b),
  ptr "unpack_profile" [valid, sleep] [EPROTO, ENOMEM, EINVAL],
  mk "verify_header" (Option Nat × Bool) Int (fun _ => True)
    (fun (v, req) r => HeaderPost v req r),
  mk "verify_dfa_accept_index" (List (Nat × Bool) × Nat) Bool (fun _ => True)
    (fun (acc, size) r => r = acc.all (fun (i, owner) => decide (i < size) && (!owner || decide (i + 1 < size)))),
  mk "verify_perm" (Perms × Mask × Mask) Bool (fun _ => True)
    (fun (p, st, cd) r => r = true ↔ PermConsistent p st cd),
  pred "verify_perms" [valid],
  errno "verify_profile" [valid] [EPROTO],
  void "aa_load_ent_free" [valid],
  ptr "aa_load_ent_alloc" [sleep] [] (nullOk := true),
  errno "compress_zstd" [valid] [ENOMEM, EINVAL],
  errno "compress_loaddata" [valid] [ENOMEM, EINVAL],
  errno "aa_unpack" [valid, sleep] [EPROTO, ENOMEM, EPROTONOSUPPORT, EINVAL],
  -- match.c
  ptr "unpack_table" [bounds] [EPROTO, ENOMEM],
  errno "verify_table_headers" [valid] [EPROTO],
  errno "verify_dfa" [valid] [EPROTO],
  void "dfa_free" [Assume.zero],
  release "aa_dfa_free_kref",
  ptr "remap_data16_to_data32" [valid] [] (nullOk := true),
  ptr "aa_dfa_unpack" [bounds] [ENOMEM, EPROTO],
  mk "aa_dfa_match_len" ((Nat → Nat → Nat) × Nat × List Nat) Nat (fun _ => True)
    (fun (next, st, s) r => r = dfaRun next st s),
  mk "aa_dfa_match" ((Nat → Nat → Nat) × Nat × List Nat) Nat (fun (_, _, s) => 0 ∉ s)
    (fun (next, st, s) r => r = dfaRun next st s),
  mk "aa_dfa_next" ((Nat → Nat → Nat) × Nat × Nat) Nat (fun _ => True)
    (fun (next, st, c) r => r = next st c),
  mk "aa_dfa_outofband_transition" (Bool × Nat) Nat (fun _ => True)
    (fun (oob, inner) r => if oob then r = inner else r = 0),
  mk "aa_dfa_match_until" ((Nat → Nat → Nat) × Nat × List Nat) (Nat × Nat) (fun _ => True)
    (fun (_, _, s) (_, consumed) => consumed ≤ s.length),
  mk "aa_dfa_matchn_until" ((Nat → Nat → Nat) × Nat × List Nat) (Nat × Option Nat)
    (fun _ => True)
    (fun (_, st, s) (r, pos) => (st = 0 → r = 0 ∧ pos = none) ∧
      (∀ k, pos = some k → k ≤ s.length)),
  pred "is_loop" [bounds],
  mk "leftmatch_fb" (List Nat) (Nat × Nat) (fun _ => True)
    (fun s (st, cnt) => (st = 0 → cnt = 0) ∧ cnt ≤ s.length),
  mk "aa_dfa_leftmatch" (List Nat) (Nat × Nat) (fun _ => True)
    (fun s (st, cnt) => (st = 0 → cnt = 0) ∧ cnt ≤ s.length),
  -- file.c
  mk "map_mask_to_chr_mask" (Nat × Nat) Nat (fun _ => True)
    (fun (m, chrs) r => (m &&& chrs) ||| r = r),
  void "file_audit_cb" [valid, init],
  mk "aa_audit_file" (Mode × Int) Int (fun _ => True) (fun (m, e) r => AuditPost m e r),
  mk "path_name" (Bool × Int) Int (fun _ => True)
    (fun (isNull, inner) r => if isNull then r = -EACCES else r = inner),
  mk "aa_lookup_condperms" (Bool × Bool × Nat × Nat × Nat) (Option Nat) (fun _ => True)
    (fun (t, o, su, ou, i) r => r = condPermIndex t o su ou i),
  mk "aa_str_perms" ((Nat → Nat → Nat) × Nat × List Nat) Nat (fun _ => True)
    (fun (next, st, s) r => r = dfaRun next st s),
  mk "__aa_path_perm" (Bool × Mode × Mask × Mask) Int (fun _ => True)
    (fun (applies, m, allow, req) r => PathPermPost applies m allow req r),
  gated "profile_path_perm",
  mk "aa_path_perm" (Bool × List Int) Int (fun _ => True)
    (fun (bufOk, rs) r => if bufOk then (r = 0 ↔ ∀ e ∈ rs, e = 0) else r = -ENOMEM),
  mk "xindex_is_subset" (Nat × Nat × Nat) Bool (fun _ => True)
    (fun (u, l, t) r => r = xindexIsSubset u l t),
  mk "profile_path_link" (Mask × Mask × Mask) Int (fun _ => True)
    (fun (t, l, x) r => LinkPost t l x r),
  mk "aa_path_link" (Bool × List Int) Int (fun _ => True)
    (fun (bufOk, rs) r => if bufOk then (r = 0 ↔ ∀ e ∈ rs, e = 0) else r = -ENOMEM),
  mk "update_file_ctx" (Mask × Mask) Mask (fun _ => True)
    (fun (allowed, req) r => r = Mask.union allowed req),
  mk "__file_path_perm" (Bool × Int) Int (fun _ => True)
    (fun (cachedOk, inner) r => if cachedOk then r = 0 else r = inner),
  mk "__file_sock_perm" (Bool × Int) Int (fun _ => True)
    (fun (cachedOk, inner) r => if cachedOk then r = 0 else r = inner),
  pureBool "__file_is_delegated" (fun (unconfined : Bool) => unconfined),
  pred "__is_unix_file" [rcu],
  pureBool "__unix_needs_revalidation" (fun ((peerChanged, cached) : Bool × Bool) =>
    peerChanged || !cached),
  mk "aa_file_perm" (Bool × Bool × Int) Int (fun _ => True)
    (fun (isNull, skip, inner) r =>
      if isNull then r = -EACCES else if skip then r = 0 else r = inner),
  void "revalidate_tty" [current],
  pureNat "get_next_file" (· + 1),
  void "aa_inherit_files" [sleep],
  -- af_inet.c
  mk "RULE_MEDIATES_SK" (Nat × Nat) Nat (fun _ => True)
    (fun (v9, old) r => r = netMediates v9 old),
  void "set_ad_create" [valid],
  zero "set_ad_addr" [valid],
  errno "map_addr" [valid] [EINVAL, EAFNOSUPPORT],
  errno "map_sock_addr" [valid] [EINVAL, EAFNOSUPPORT, ENOTCONN],
  errno "bind_map_addr" [valid] [EINVAL, EAFNOSUPPORT],
  wraps "profile_sk_perm",
  wraps "profile_create_perm",
  wraps "profile_remote_perm",
  wraps "profile_bind_perm",
  wraps "profile_listen_perm",
  wraps "profile_accept_perm",
  wraps "profile_opt_perm",
  allOf "aa_inet_create_perm",
  gated "aa_inet_bind_perm",
  mk "aa_inet_connect_perm" (Bool × Bool × Int) Int (fun _ => True)
    (fun (tooShort, mediated, inner) r =>
      if tooShort then r = -EINVAL else if mediated then r = inner else r = 0),
  gated "aa_inet_listen_perm",
  gated "aa_inet_accept_perm",
  gated "aa_inet_msg_perm",
  gated "aa_inet_opt_perm",
  gated "inet_label_sock_perm",
  gated "aa_inet_sock_perm",
  allOf "aa_inet_file_perm",
  -- policy_ns.c
  mk "aa_ns_visible" (NsTree × String × String × Bool) Bool (fun _ => True)
    (fun (t, cur, view, subns) r => (cur = view → r = true) ∧
      (r = true → cur = view ∨ (subns = true ∧ t.Sees cur view))),
  mk "aa_ns_name" (Bool × Bool) String (fun _ => True)
    (fun (same, visible) r => (same = true → r = "") ∧ (same = false → visible = false → r = "---")),
  ptr "alloc_unconfined" [sleep] [] (nullOk := true)
]

set_option maxRecDepth 100000 in
theorem part5_count : part5.length = 100 := by decide

end AppArmor.C
