import AppArmor.Contracts.Models

/-!
# Contracts, part 1 — crypto.c, path.c, resource.c, task.c, lib.c,
include/file.h, apparmorfs.c, include/policy.h, include/perms.h,
include/policy_unpack.h (refcounts), policy_compat.c (first helpers)

Outline order is kept.
-/

namespace AppArmor.C

open Errno Assume

def part1 : List Contract := [
  -- crypto.c
  mk "aa_hash_size" Bool Nat (fun _ => True)
    (fun configured r => r = if configured then 32 else 0),
  ptr "aa_calc_hash" [valid, sleep] [ENOMEM] (nullOk := true),
  mk "aa_calc_profile_hash" (Bool × Bool) Int (fun _ => True)
    (fun (hashOn, allocOk) r =>
      (hashOn = false → r = 0) ∧ (hashOn = true → allocOk = false → r = -ENOMEM) ∧
      (r = 0 ∨ r = -ENOMEM)),
  zero "init_profile_hash" [boot],
  -- path.c
  mk "prepend" (Nat × String) (Except Int Nat) (fun _ => True)
    (fun (free, s) r => r = prependModel free s),
  errno "disconnect" [valid, bounds] [EACCES, ENAMETOOLONG],
  errno "d_namespace_path" [valid, bounds] [ENAMETOOLONG, EACCES, ENOENT],
  errno "aa_path_name" [valid, bounds] [ENAMETOOLONG, EACCES, ENOENT],
  -- resource.c
  errno "audit_resource" [valid] [EACCES],
  mk "aa_map_resource" ((Nat → Nat) × Nat) Nat (fun (_, i) => i < 16)
    (fun (tbl, i) r => r = tbl i),
  mk "profile_setrlimit" SetRlimitIn Int (fun _ => True) (fun x r => SetRlimitPost x r),
  mk "aa_task_setrlimit" (List Int) Int (fun _ => True)
    (fun perProfile r => (r = 0 ↔ ∀ e ∈ perProfile, e = 0) ∧ (r = 0 ∨ r < 0)),
  mk "__aa_transition_rlimits" (Nat × Label × Nat) Nat (fun _ => True)
    (fun (old, l, res) r => r = stackHard old l res ∧ r ≤ old),
  -- task.c
  ptr "aa_get_task_label" [valid, ref] [],
  errno "aa_replace_current_label" [valid, current] [EBUSY, ENOMEM],
  void "aa_replace_stale_label_tw_func" [current],
  void "aa_schedule_stale_label_replacement" [current],
  void "aa_set_current_onexec" [current],
  mk "aa_set_current_hat" HatIn Int (fun _ => True) (fun x r => SetHatPost x r),
  mk "aa_restore_previous_label" HatIn Int (fun _ => True) (fun x r => RestorePost x r),
  mk "audit_ptrace_mask" PtraceBit String (fun _ => True) (fun b r => r = ptraceMaskStr b),
  void "audit_ptrace_cb" [init],
  mk "profile_ptrace_perm" (Perms × Mask) Int (fun _ => True)
    (fun (p, req) r => CheckPost p req r),
  mk "profile_tracee_perm" (Bool × Bool × Bool × Int) Int (fun _ => True)
    (fun (traceeConf, tracerConf, mediates, sub) r =>
      if traceeConf && tracerConf && mediates then r = sub else r = 0),
  mk "profile_tracer_perm" (Bool × Bool × Int) Int (fun _ => True)
    (fun (tracerConf, _, sub) r => if tracerConf then r = sub ∨ r = 0 ∨ r < 0 else r = 0),
  mk "aa_may_ptrace" (List Int × List Int) Int (fun _ => True)
    (fun (tracer, tracee) r => XcheckPost tracer tracee r),
  ptr "get_current_exe_path" [bounds] [ENOENT, ENOMEM],
  void "audit_ns_cb" [init],
  mk "aa_profile_ns_perm" (Bool × Bool × Perms × Mask) Int (fun _ => True)
    (fun (confined, mediates, p, req) r =>
      if confined && mediates then CheckPost p req r else r = 0),
  -- lib.c
  mk "val_table_find_ent" (List (String × Nat) × String) (Option (String × Nat))
    (fun _ => True) (fun (tbl, n) r => r = tbl.find? (fun e => e.1 == n)),
  count "aa_parse_debug_params" [valid] [],
  count "val_mask_to_str" [bounds] [],
  count "aa_print_debug_params" [bounds] [],
  mk "aa_resize_str_table" (Nat × Nat × Bool) (Bool × Nat) (fun _ => True)
    (fun (oldSize, newSize, allocOk) (ok, size) =>
      if oldSize = newSize then ok = true ∧ size = oldSize
      else if allocOk then ok = true ∧ size = newSize else ok = false ∧ size = oldSize),
  mk "aa_destroy_str_table" (Option Nat) Nat (fun _ => True) (fun _ size => size = 0),
  mk "skipn_spaces" (List Char × Nat) (Option Nat) (fun (s, n) => n ≤ s.length)
    (fun (s, n) r => r = ((s.take n).findIdx? (fun c => !c.isWhitespace))),
  ptr "aa_splitn_fqname" [valid, bounds] [] (nullOk := true),
  void "aa_info_message" [valid],
  ptr "aa_str_alloc" [] [] (nullOk := true),
  release "aa_str_kref",
  mk "aa_perm_mask_to_str" (List Char × (Nat → Bool)) (List Char) (fun _ => True)
    (fun (tbl, m) r => r.length ≤ tbl.length ∧ r.Sublist (maskToChars tbl m)),
  void "aa_audit_perm_names" [bounds],
  void "aa_audit_perm_mask" [bounds],
  mk "aa_apply_modes_to_perms" (Mode × AuditMode × Perms) Perms (fun _ => True)
    (fun (m, am, p) q => q = applyModes m am p),
  void "aa_profile_match_label" [valid, init],
  mk "aa_check_perms" (Perms × Mask) Int (fun _ => True) (fun (p, req) r => CheckPost p req r),
  pred "aa_policy_init" [valid],
  void "aa_policy_destroy" [ref],
  -- include/file.h
  ptr "file_ctx" [valid] [],
  mk "aa_map_file_to_perms" OpenMode (FBit → Bool) (fun _ => True)
    (fun o r => r = mapFileToPerms o),
  -- apparmorfs.c
  void "rawdata_f_data_free" [ref],
  ptr "rawdata_f_data_alloc" [sleep] [EINVAL, ENOMEM],
  mk "mangle_name" String String (fun _ => True) (fun s r => r = mangle s),
  zero "aafs_show_path" [hook],
  getRef "get_ns_common_ref",
  getRef "get_proxy_common_ref",
  getRef "get_loaddata_common_ref",
  putRef "aa_put_common_ref",
  getRef "aa_get_common_ref",
  void "aafs_evict" [hook],
  void "aafs_free_inode" [hook],
  errno "apparmorfs_fill_super" [hook] [ENOMEM],
  errno "apparmorfs_get_tree" [hook] [ENOMEM],
  zero "apparmorfs_init_fs_context" [hook],
  errno "__aafs_setup_d_inode" [locked, valid] [ENOMEM],
  ptr "aafs_create" [valid] [ENOMEM, EEXIST],
  ptr "aafs_create_file" [valid] [ENOMEM, EEXIST],
  ptr "aafs_create_dir" [valid] [ENOMEM, EEXIST],
  void "aafs_remove" [valid],
  ptr "aa_simple_write_to_buffer" [bounds] [ESPIPE, ENOMEM, EFAULT],
  errno "decompress_zstd" [bounds] [ENOMEM, EINVAL],
  ptr "aa_get_data_from_compressed" [valid] [EINVAL, ESPIPE, EFAULT, ENOMEM],
  mk "policy_update" (Bool × Int) Int (fun _ => True)
    (fun (mayManage, res) r => (mayManage = false → r < 0) ∧ (mayManage = true → r = res ∨ r < 0)),
  count "profile_load" [hook] [EACCES, EPERM, ESPIPE, EFAULT, ENOMEM, EINVAL],
  count "profile_replace" [hook] [EACCES, EPERM, ESPIPE, EFAULT, ENOMEM, EINVAL],
  count "profile_remove" [hook] [EACCES, EPERM, ESPIPE, EFAULT, ENOMEM, EINVAL, ENOENT],
  zero "ns_revision_release" [hook],
  count "ns_revision_read" [hook] [EAGAIN, ERESTARTSYS, EFAULT],
  errno "ns_revision_open" [hook] [ENOMEM],
  count "ns_revision_poll" [hook] [],
  void "__aa_bump_ns_revision" [locked],
  mk "profile_query_cb" (Bool × Perms × Perms) Perms (fun _ => True)
    (fun (confined, acc, add) r => if confined then r = accumRaw acc add else r = acc),
  count "query_data" [bounds] [EINVAL, ENOMEM],
  count "query_label" [bounds] [EINVAL],
  release "multi_transaction_kref",
  getRef "get_multi_transaction",
  putRef "put_multi_transaction",
  void "multi_transaction_set" [bounds],
  ptr "multi_transaction_new" [sleep] [EFBIG, ENOMEM, EFAULT],
  count "multi_transaction_read" [hook] [EFAULT],
  zero "multi_transaction_release" [hook],
  count "aa_write_access" [hook] [ESPIPE, EFBIG, ENOMEM, EFAULT, EINVAL],
  zero "aa_sfs_seq_show" [hook],
  errno "aa_sfs_seq_open" [hook] [ENOMEM],
  errno "seq_profile_open" [hook] [ENOMEM],
  zero "seq_profile_release" [hook],
  zero "seq_profile_name_show" [hook],
  zero "seq_profile_mode_show" [hook],
  zero "seq_profile_attach_show" [hook],
  zero "seq_profile_hash_show" [hook],
  zero "seq_ns_stacked_show" [hook],
  zero "seq_ns_nsstacked_show" [hook],
  zero "seq_ns_level_show" [hook],
  zero "seq_ns_name_show" [hook],
  zero "seq_ns_compress_min_show" [hook],
  zero "seq_ns_compress_max_show" [hook],
  errno "seq_rawdata_open" [hook] [ENOENT, ENOMEM],
  zero "seq_rawdata_release" [hook],
  zero "seq_rawdata_abi_show" [hook],
  zero "seq_rawdata_revision_show" [hook],
  zero "seq_rawdata_hash_show" [hook],
  zero "seq_rawdata_compressed_size_show" [hook],
  count "rawdata_read" [hook] [EFAULT],
  zero "rawdata_release" [hook],
  mk "rawdata_open" (Bool × Int) Int (fun _ => True)
    (fun (mayView, r') r => (mayView = false → r = -EACCES) ∧ (mayView = true → r = r') ∧
      (r = 0 ∨ IsErr [EACCES, ENOENT, ENOMEM, EINVAL] r)),
  void "remove_rawdata_dents" [locked],
  void "__aa_fs_remove_rawdata" [locked],
  errno "__aa_fs_create_rawdata" [locked] [ENOMEM, EEXIST],
  void "__aafs_profile_rmdir" [locked],
  void "__aafs_profile_migrate_dents" [locked],
  ptr "create_profile_file" [locked] [ENOMEM, EEXIST],
  mk "profile_depth" (List String) Nat (fun _ => True) (fun ancestors d => d = ancestors.length + 1),
  ptr "gen_symlink_name" [valid] [ENOMEM, ENAMETOOLONG],
  ptr "rawdata_get_link_base" [hook] [ECHILD, ENOENT, ENOMEM, ENAMETOOLONG],
  ptr "rawdata_get_link_sha256" [hook] [ECHILD, ENOENT, ENOMEM, ENAMETOOLONG],
  ptr "rawdata_get_link_abi" [hook] [ECHILD, ENOENT, ENOMEM, ENAMETOOLONG],
  ptr "rawdata_get_link_data" [hook] [ECHILD, ENOENT, ENOMEM, ENAMETOOLONG],
  void "__aa_remove_rawdata_symlink_dents" [locked],
  errno "create_symlink_dent" [locked] [ENOMEM, EEXIST],
  errno "__aa_create_rawdata_symlink_dents" [locked] [ENOMEM, EEXIST],
  errno "__aafs_profile_mkdir" [locked] [ENOENT, ENOMEM, EEXIST],
  mk "ns_mkdir_op" (Bool × Int) PtrRes (fun _ => True)
    (fun (mayManage, _) r => (mayManage = false → r ≠ PtrRes.null) ∧
      (r = PtrRes.null ∨ ∃ e, r = PtrRes.err e ∧ e < 0)),
  mk "ns_rmdir_op" (Bool × Bool) Int (fun _ => True)
    (fun (mayManage, exists_) r => (mayManage = false → r < 0) ∧
      (mayManage = true → exists_ = false → r = -ENOENT) ∧ (r = 0 ∨ r < 0)),
  void "__aa_fs_list_remove_rawdata" [locked],
  void "__aafs_ns_rmdir" [locked],
  errno "__aafs_ns_mkdir_entries" [locked] [ENOMEM, EEXIST],
  errno "__aafs_ns_mkdir" [locked] [ENOMEM, EEXIST],
  ptr "__next_ns" [locked] [] (nullOk := true),
  ptr "__first_profile" [locked] [] (nullOk := true),
  ptr "__next_profile" [locked] [] (nullOk := true),
  ptr "next_profile" [locked] [] (nullOk := true),
  ptr "p_start" [hook] [] (nullOk := true),
  ptr "p_next" [hook] [] (nullOk := true),
  void "p_stop" [hook],
  zero "seq_show_profile" [hook],
  mk "profiles_open" (Bool × Int) Int (fun _ => True)
    (fun (mayView, r') r => (mayView = false → r = -EACCES) ∧ (mayView = true → r = r')),
  zero "profiles_release" [hook],
  errno "entry_create_file" [boot] [ENOMEM, EEXIST],
  errno "entry_create_dir" [boot] [ENOMEM, EEXIST],
  void "entry_remove_file" [boot],
  void "entry_remove_dir" [boot],
  void "aa_destroy_aafs" [boot],
  errno "aa_mk_null_file" [boot] [ENOMEM, EEXIST],
  ptr "policy_get_link" [hook] [ECHILD] (nullOk := true),
  count "policy_readlink" [hook] [ENOENT, EFAULT],
  mk "aa_create_aafs" (Bool × Bool) Int (fun _ => True)
    (fun (initialized, already) r => (initialized = false → r = 0) ∧
      (initialized = true → already = true → r = -EEXIST) ∧ (r = 0 ∨ r < 0)),
  -- include/policy.h
  mk "AUDIT_MODE" (AuditMode × AuditMode) AuditMode (fun _ => True)
    (fun (g, p) r => r = auditModeOf g p),
  mk "RULE_MEDIATES" MediatesIn Nat (fun _ => True) (fun x r => r = ruleMediates x),
  mk "RULE_MEDIATES_v9NET" MediatesIn Nat (fun _ => True) (fun x r => r = ruleMediates x),
  mk "RULE_MEDIATES_NET" (Nat × Nat) Nat (fun _ => True) (fun (v9, old) r => r = netMediates v9 old),
  mk "RULE_MEDIATES_UNIX" MediatesIn Nat (fun _ => True) (fun x r => r = ruleMediates x),
  ptr "aa_get_newest_profile" [valid, ref] [],
  getRef "aa_get_profile",
  mk "aa_get_profile_not0" (Option Nat) (Option Nat) (fun _ => True) (fun x r => r = getNot0 x),
  ptr "aa_get_profile_rcu" [valid] [] (nullOk := true),
  putRef "aa_put_profile",
  putRef "aa_put_unpublished_profile",
  mk "profile_mediates" ((Nat → Bool) × Nat) Bool (fun (_, c) => c < 64)
    (fun (m, c) r => r = m c),
  mk "profile_mediates_safe" ((Nat → Bool) × Nat × Nat) Bool (fun _ => True)
    (fun (m, c, last) r => r = (decide (c ≤ last) && m c)),
  getRef "aa_get_pdb",
  putRef "aa_put_pdb",
  mk "aa_lookup_perms" (Bool × (Nat → Nat) × Nat) (Option Nat)
    (fun _ => True) (fun (hasTable, accept, st) r => r = if hasTable then some (accept st) else none),
  -- include/perms.h
  mk "aa_perms_accum_raw" (Perms × Perms) Perms (fun _ => True)
    (fun (a, b) r => r = accumRaw a b),
  mk "aa_perms_accum" (Perms × Perms) Perms (fun _ => True)
    (fun (a, b) r => r = accum a b),
  -- include/policy_unpack.h
  getRef "aa_get_i_loaddata",
  getRef "aa_get_profile_loaddata",
  mk "aa_get_profile_loaddata_not0" (Option Nat) (Option Nat) (fun _ => True)
    (fun x r => r = getNot0 x),
  putRef "aa_put_i_loaddata",
  putRef "aa_put_profile_loaddata",
  -- policy_compat.c
  mk "dfa_map_xindex" (XFlags × Nat) Nat (fun _ => True) (fun (f, m) r => r = dfaMapXindex f m),
  mk "map_old_perms" Nat Nat (fun _ => True) (fun m r => r &&& 0xf = m &&& 0xf),
  mk "compute_fperms_allow" Perms Perms (fun _ => True)
    (fun p q => Mask.Sub p.allow q.allow ∧ q.deny = p.deny),
  mk "compute_fperms_user" (Perms × Perms) Perms (fun _ => True)
    (fun (mapped, _) q => Mask.Sub mapped.allow q.allow ∧ q.audit = mapped.audit)
]

set_option maxRecDepth 100000 in
theorem part1_count : part1.length = 183 := by decide

end AppArmor.C
