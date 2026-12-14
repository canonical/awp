import AppArmor.Contracts.Part6

/-!
# Contracts, part 7 — policy.c (policy management, replacement, removal),
mount.c, net.c, secid.c, include/capability.h, include/cred.h,
include/label.h

Outline order is kept.
-/

namespace AppArmor.C

open Errno Assume

/-- `aa_may_manage_policy`: the global lock, the object-privilege subset
test and the admin capability must all pass. -/
def mayManagePolicy (lockPolicy subsetOk adminCapable : Bool) : Int :=
  if lockPolicy then -EACCES
  else if !subsetOk then -EACCES
  else if !adminCapable then -EACCES
  else 0

/-- Property 10 at the function level: a success implies the admin
capability (and the policy not locked). -/
theorem mayManagePolicy_needs_admin (l s a : Bool) (h : mayManagePolicy l s a = 0) :
    a = true ∧ l = false := by
  cases l <;> cases s <;> cases a <;> simp_all [mayManagePolicy, EACCES]

/-- `match_mnt_flags`: one DFA step per set flag bit 0..31 on (bit + 1). -/
def matchMntFlags (next : Nat → Nat → Nat) (st flags : Nat) : Nat :=
  (List.range 32).foldl (fun s i => if flags.testBit i then next s (i + 1) else s) st

def part7 : List Contract := [
  -- policy.c
  pred "aa_current_policy_view_capable" [current],
  pred "aa_current_policy_admin_capable" [current],
  pureBool "is_subset_of_obj_privilege"
    (fun ((same, labelSub, sameNs, capsSub) : Bool × Bool × Bool × Bool) =>
      same || (labelSub && sameNs && capsSub)),
  mk "aa_may_manage_policy" (Bool × Bool × Bool) Int (fun _ => True)
    (fun (l, s, a) r => r = mayManagePolicy l s a),
  ptr "__list_lookup_parent" [valid] [] (nullOk := true),
  void "__replace_profile" [locked],
  mk "__lookup_replace" (Bool × Bool × Bool) Int (fun _ => True)
    (fun (e, imm, nr) r => r = replacementAllowed e imm nr),
  void "share_name" [ref],
  ptr "update_to_newest_parent" [locked] [],
  mk "aa_replace_profiles" (Nat × Bool × Int) Int (fun _ => True)
    (fun (size, mixedNs, _) r => (mixedNs = true → r < 0) ∧ (r = size ∨ r < 0)),
  mk "aa_remove_profiles" (Nat × Bool) Int (fun _ => True)
    (fun (size, emptyName) r => (emptyName = true → r = -ENOENT) ∧ (r = size ∨ r < 0)),
  -- mount.c
  void "audit_mnt_flags" [valid],
  mk "match_mnt_flags" ((Nat → Nat → Nat) × Nat × Nat) Nat (fun _ => True)
    (fun (next, st, fl) r => r = matchMntFlags next st fl),
  mk "do_match_mnt" Ctx Int (needs [valid]) (fun _ r => 0 ≤ r ∧ r ≤ 6),
  mk "path_flags" (Nat × Bool × Nat) Nat (fun _ => True)
    (fun (pf, isDir, dirFlag) r => r = if isDir then pf ||| dirFlag else pf),
  mk "match_mnt_path_str" (Bool × Perms × Mask) Int (fun _ => True)
    (fun (mediates, p, req) r => if mediates then CheckPost p req r ∨ r < 0 else r = 0),
  mk "match_mnt" (Bool × Int) Int (fun _ => True)
    (fun (mediates, inner) r => if mediates then r = inner else r = 0),
  mk "aa_remount" (Bool × List Int) Int (fun _ => True)
    (fun (bufOk, rs) r => if bufOk then (r = 0 ↔ ∀ e ∈ rs, e = 0) else r = -ENOMEM),
  mk "aa_bind_mount" (Bool × Int) Int (fun _ => True)
    (fun (emptySrc, inner) r => if emptySrc then r = -EINVAL else r = inner),
  mk "aa_mount_change_type" (Bool × List Int) Int (fun _ => True)
    (fun (bufOk, rs) r => if bufOk then (r = 0 ↔ ∀ e ∈ rs, e = 0) else r = -ENOMEM),
  mk "aa_move_mount" (Bool × List Int) Int (fun _ => True)
    (fun (bufOk, rs) r => if bufOk then (r = 0 ↔ ∀ e ∈ rs, e = 0) else r = -ENOMEM),
  mk "aa_move_mount_old" (Bool × Int) Int (fun _ => True)
    (fun (emptySrc, inner) r => if emptySrc then r = -EINVAL else r = inner),
  errno "aa_new_mount" [valid] [ENODEV, ENOENT, ENOMEM, EACCES, ENAMETOOLONG],
  mk "profile_umount" (Bool × Perms × Mask) Int (fun _ => True)
    (fun (mediates, p, req) r => if mediates then CheckPost p req r ∨ r < 0 else r = 0),
  mk "aa_umount" (Bool × List Int) Int (fun _ => True)
    (fun (bufOk, rs) r => if bufOk then (r = 0 ↔ ∀ e ∈ rs, e = 0) else r = -ENOMEM),
  mk "build_pivotroot" (Bool × Int) PtrRes (fun _ => True)
    (fun (applies, chk) r => (applies = false → r = PtrRes.ok) ∧
      (applies = true → chk = 0 → r = PtrRes.ok) ∧ (applies = true → chk ≠ 0 → r ≠ PtrRes.ok)),
  errno "aa_pivotroot" [current] [ENOMEM, EACCES, EBUSY, ENOENT],
  -- net.c
  void "audit_unix_addr" [bounds],
  void "audit_unix_sk_addr" [valid],
  void "audit_net_cb" [bounds],
  mk "aa_do_perms" (Perms × Mask) Int (fun _ => True) (fun (p, req) r => CheckPost p req r),
  pureBool "early_match" (fun ((fullyAllowed, contMatch) : Bool × Bool) =>
    !(!fullyAllowed && contMatch)),
  mk "aa_dfa_match_be16" ((Nat → Nat → Nat) × Nat × Nat) Nat (fun (_, _, v) => v < 65536)
    (fun (next, st, v) r => r = dfaRun next st [v / 256, v % 256]),
  count "aa_match_to_prot" [valid] [],
  mk "aa_profile_af_perm" (Bool × Perms × Mask) Int (fun _ => True)
    (fun (mediates, p, req) r => if mediates then CheckPost p req r else r = 0),
  allOf "aa_af_perm",
  gated "aa_label_sk_perm",
  wraps "aa_sk_perm",
  mk "aa_sock_file_perm" (Bool × Int) Int (fun _ => True)
    (fun (hasSock, inner) r => if hasSock then r = inner else r = 0),
  errno "apparmor_secmark_init" [valid] [EINVAL, ENOENT, ENOMEM],
  mk "aa_secmark_perm" (Bool × Perms × Mask) Int (fun _ => True)
    (fun (hasRules, p, req) r => if hasRules then CheckPost p req r ∨ r < 0 else r = 0),
  allOf "apparmor_secmark_check",
  -- secid.c
  ptr "aa_secid_to_label" [] [] (nullOk := true),
  mk "apparmor_label_to_secctx" (Bool × Int) Int (fun _ => True)
    (fun (isNull, len) r => if isNull then r = -EINVAL else (r = len ∨ r = -ENOMEM)),
  count "apparmor_secid_to_secctx" [] [EINVAL, ENOMEM],
  count "apparmor_lsmprop_to_secctx" [valid] [EINVAL, ENOMEM],
  errno "apparmor_secctx_to_secid" [valid, sleep] [EINVAL, ENOENT, ENOMEM],
  void "apparmor_release_secctx" [valid],
  errno "aa_alloc_secid" [valid] [ENOMEM, EBUSY, ENOSPC],
  void "aa_free_secid" [],
  -- include/capability.h
  mk "aa_free_cap_rules" Unit Unit (fun _ => True) (fun _ _ => True),
  -- include/cred.h
  ptr "cred_label" [valid] [] (nullOk := true),
  void "set_cred_label" [ref],
  ptr "aa_get_newest_cred_label" [valid] [],
  mk "aa_get_newest_cred_label_condref" (Bool × String × String) (String × Bool) (fun _ => True)
    (fun (stale, self, newest) (l, needput) => needput = stale ∧ l = if stale then newest else self),
  mk "aa_put_label_condref" (Bool × Option Nat) (Option Nat) (fun (_, c) => c ≠ some 0)
    (fun (needput, c) r => r = if needput then c.map (· - 1) else c),
  ptr "aa_current_raw_label" [current] [],
  ptr "aa_get_current_label" [current] [],
  mk "__end_cred_crit_section" (Bool × Option Nat) (Option Nat) (fun (_, c) => c ≠ some 0)
    (fun (needput, c) r => r = if needput then c.map (· - 1) else c),
  mk "__begin_cred_crit_section" (Bool × String × String) (String × Bool) (fun _ => True)
    (fun (stale, self, newest) (l, needput) => needput = stale ∧ l = if stale then newest else self),
  mk "__end_current_label_crit_section" (Bool × Option Nat) (Option Nat)
    (fun (_, c) => c ≠ some 0)
    (fun (needput, c) r => r = if needput then c.map (· - 1) else c),
  mk "end_current_label_crit_section" (Bool × Option Nat) (Option Nat)
    (fun (_, c) => c ≠ some 0)
    (fun (differsFromRaw, c) r => r = if differsFromRaw then c.map (· - 1) else c),
  mk "__begin_current_label_crit_section" (Bool × String × String) (String × Bool)
    (fun _ => True)
    (fun (stale, self, newest) (l, needput) => needput = stale ∧ l = if stale then newest else self),
  mk "begin_current_label_crit_section" (Bool × String × String) (String × Bool)
    (fun _ => True)
    (fun (stale, self, newest) (l, needput) => needput = stale ∧ l = if stale then newest else self),
  ptr "aa_get_current_ns" [current] [],
  -- include/label.h
  mk "labels_profile" (List String) (Option String) (fun l => l ≠ []) (fun l r => r = l.getLast?),
  mk "label_mediates" (Mask × Nat) Bool (fun (_, c) => c < 64) (fun (m, c) r => r = m c),
  mk "label_mediates_safe" (Mask × Nat × Nat) Bool (fun _ => True)
    (fun (m, c, last) r => r = (decide (c ≤ last) && m c)),
  mk "aa_label_strn_split" (List Char × Nat) (Option Nat) (fun _ => True)
    (fun (_, n) r => ∀ k, r = some k → k + 3 ≤ n),
  mk "aa_label_str_split" (List Char) (Option Nat) (fun _ => True)
    (fun s r => ∀ k, r = some k → k + 3 ≤ s.length),
  mk "__aa_get_label" (Option Nat) (Option Nat) (fun _ => True) (fun x r => r = getNot0 x),
  getRef "aa_get_label",
  ptr "aa_get_label_rcu" [valid] [] (nullOk := true),
  mk "aa_get_newest_label" (Option (Bool × String × String)) (Option String) (fun _ => True)
    (fun x r => r = x.map (fun (stale, self, newest) => if stale then newest else self)),
  mk "aa_get_newest_label_condref" (Bool × String × String) (String × Bool) (fun _ => True)
    (fun (stale, self, newest) (l, needput) => needput = stale ∧ l = if stale then newest else self),
  putRef "aa_put_label",
  mk "__aa_subj_label_is_cached" (List String × List String) Bool (fun _ => True)
    (fun (subj, obj) r => r = isSubset obj subj),
  getRef "aa_get_proxy",
  putRef "aa_put_proxy"
]

set_option maxRecDepth 100000 in
theorem part7_count : part7.length = 79 := by decide

end AppArmor.C
