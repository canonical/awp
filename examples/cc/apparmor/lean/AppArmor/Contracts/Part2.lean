import AppArmor.Contracts.Models

/-!
# Contracts, part 2 — policy_compat.c, procattr.c, ipc.c, lsm.c (hooks,
first half)

Outline order is kept.
-/

namespace AppArmor.C

open Errno Assume

/-- `map_other`: relocation of the old 'other' permission bits. -/
def mapOther (x : Nat) : Nat :=
  ((x &&& 0x3) <<< 8) ||| ((x &&& 0x1c) <<< 18) ||| ((x &&& 0x60) <<< 19)

/-- `map_xbits`: relocation of the old exec bits. -/
def mapXbits (x : Nat) : Nat := ((x &&& 0x1) <<< 7) ||| ((x &&& 0x7e) <<< 9)

/-- `remap_dfa_accept` for one state: (first accept, second accept). -/
def remapAccept (factor owner st : Nat) : Nat × Nat :=
  (st * factor, if factor > 1 then owner else 0)

/-- Inputs of `map_signal_num`. -/
structure SigIn where
  sig : Int
  rtMin : Int
  rtMax : Int
  maxMapped : Int
  table : Int → Nat
  unknown : Nat
  rtBase : Nat

def mapSignal (x : SigIn) : Nat :=
  if x.sig > x.rtMax then x.unknown
  else if x.sig ≥ x.rtMin then (x.sig - x.rtMin).toNat + x.rtBase
  else if x.sig < x.maxMapped then x.table x.sig
  else x.unknown

def signalMaskStr (hasRead hasWrite : Bool) : String :=
  if hasRead then "receive" else if hasWrite then "send" else ""

/-- Inputs of `common_mmap`. -/
structure MmapIn where
  hasFile : Bool
  protRead : Bool
  protWrite : Bool
  protExec : Bool
  isPrivate : Bool

/-- The request (read, write, exec-mmap) built by `common_mmap`, or none
when there is no file to check. -/
def mmapReq (x : MmapIn) : Option (Bool × Bool × Bool) :=
  if x.hasFile then some (x.protRead, x.protWrite && !x.isPrivate, x.protExec) else none

/-- A private mapping never asks for write permission. -/
theorem mmap_private_no_write (x : MmapIn) (h : x.isPrivate = true) (r w e : Bool)
    (hr : mmapReq x = some (r, w, e)) : w = false := by
  unfold mmapReq at hr
  split at hr
  · cases hr; simp [h]
  · cases hr

def part2 : List Contract := [
  -- policy_compat.c
  mk "compute_fperms_other" (Perms × Perms) Perms (fun _ => True)
    (fun (mapped, _) q => Mask.Sub mapped.allow q.allow ∧ q.audit = mapped.audit),
  mk "compute_fperms" (Nat × Bool) (Option Nat) (fun (states, _) => states ≥ 2)
    (fun (states, allocOk) r => r = if allocOk then some (2 * states) else none),
  mk "compute_xmatch_perms" (Nat × Bool) (Option Nat) (fun _ => True)
    (fun (states, allocOk) r => r = if allocOk then some states else none),
  pureNat "map_other" mapOther,
  pureNat "map_xbits" mapXbits,
  mk "compute_perms_entry" (Perms × Perms) Perms (fun _ => True)
    (fun (user, _) q => Mask.Sub user.allow q.allow),
  mk "compute_perms" (Nat × Bool) (Option Nat) (fun _ => True)
    (fun (states, allocOk) r => r = if allocOk then some states else none),
  mk "remap_dfa_accept" (Nat × Nat × Nat) (Nat × Nat) (fun _ => True)
    (fun (factor, owner, st) r => r = remapAccept factor owner st),
  errno "aa_compat_map_xmatch" [valid] [ENOMEM],
  errno "aa_compat_map_policy" [valid] [ENOMEM],
  errno "aa_compat_map_file" [valid] [ENOMEM],
  -- procattr.c
  mk "aa_getprocattr" (Bool × Bool) Int (fun _ => True)
    (fun (visible, allocOk) r => (visible = false → r = -EACCES) ∧
      (visible = true → allocOk = false → r = -ENOMEM) ∧ (0 ≤ r ∨ r < 0)),
  ptr "split_token_from_name" [valid] [EINVAL] (nullOk := true),
  mk "aa_setprocattr_changehat" (Option String × Nat × Int) Int (fun _ => True)
    (fun (hat, token, inner) r => (hat = none → token = 0 → r = -EINVAL) ∧
      (hat.isSome ∨ token ≠ 0 → r = inner ∨ r = -EINVAL)),
  -- ipc.c
  mk "map_signal_num" SigIn Nat (fun x => 0 ≤ x.sig) (fun x r => r = mapSignal x),
  mk "audit_signal_mask" (Bool × Bool) String (fun _ => True)
    (fun (rd, wr) r => r = signalMaskStr rd wr),
  void "audit_signal_cb" [valid, init],
  mk "profile_signal_perm" (Bool × Bool × Perms × Mask) Int (fun _ => True)
    (fun (confined, mediates, p, req) r =>
      if confined && mediates then CheckPost p req r else r = 0),
  mk "aa_may_signal" (List Int × List Int) Int (fun _ => True)
    (fun (sender, target) r => XcheckPost sender target r),
  -- lsm.c
  putRef "apparmor_cred_free",
  zero "apparmor_cred_alloc_blank" [valid],
  zero "apparmor_cred_prepare" [valid],
  getRef "apparmor_cred_transfer",
  void "apparmor_task_free" [valid],
  zero "apparmor_task_alloc" [valid],
  wraps "apparmor_ptrace_access_check",
  wraps "apparmor_ptrace_traceme",
  mk "apparmor_capget" (Mask × Mask × Label) (Mask × Mask) (fun _ => True)
    (fun (eff, perm, l) (eff', perm') => eff' = maskCaps eff l ∧ perm' = maskCaps perm l),
  gated "apparmor_capable",
  gated "common_perm",
  mk "common_perm_cond" (Bool × Int) Int (fun _ => True)
    (fun (mediatedFs, inner) r => if mediatedFs then r = inner else r = 0),
  wraps "common_perm_dir_dentry",
  mk "common_perm_rm" (Bool × Bool × Int) Int (fun _ => True)
    (fun (hasInode, mediatedFs, inner) r => if hasInode && mediatedFs then r = inner else r = 0),
  mk "common_perm_create" (Bool × Int) Int (fun _ => True)
    (fun (mediatedFs, inner) r => if mediatedFs then r = inner else r = 0),
  wraps "apparmor_path_unlink",
  wraps "apparmor_path_mkdir",
  wraps "apparmor_path_rmdir",
  wraps "apparmor_path_mknod",
  wraps "apparmor_path_truncate",
  wraps "apparmor_file_truncate",
  wraps "apparmor_path_symlink",
  mk "apparmor_path_link" (Bool × Bool × Int) Int (fun _ => True)
    (fun (mediatedFs, confined, inner) r => if mediatedFs && confined then r = inner else r = 0),
  mk "apparmor_path_rename" (Bool × List Int) Int (fun _ => True)
    (fun (applies, checks) r => if applies then (r = 0 ↔ ∀ e ∈ checks, e = 0) else r = 0),
  wraps "apparmor_path_chmod",
  wraps "apparmor_path_chown",
  wraps "apparmor_inode_getattr",
  mk "apparmor_file_open" (Bool × Bool × Bool × Int) Int (fun _ => True)
    (fun (mediatedFs, forExec, confined, inner) r =>
      if mediatedFs && !forExec && confined then r = inner else r = 0),
  zero "apparmor_file_alloc_security" [valid],
  putRef "apparmor_file_free_security",
  wraps "common_file_perm",
  wraps "apparmor_file_receive",
  wraps "apparmor_file_permission",
  mk "apparmor_file_lock" (Bool × Int) ((Bool × Bool) × Int) (fun _ => True)
    (fun (writeLock, inner) (req, r) => req = (true, writeLock) ∧ r = inner),
  mk "common_mmap" (MmapIn × Int) (Option (Bool × Bool × Bool) × Int) (fun _ => True)
    (fun (x, inner) (req, r) => req = mmapReq x ∧ (req = none → r = 0) ∧ (req ≠ none → r = inner)),
  wraps "apparmor_mmap_file",
  wraps "apparmor_file_mprotect",
  mk "audit_uring_mask" (Bool × Bool) String (fun _ => True)
    (fun (sq, ov) r => r = if sq then "sqpoll" else if ov then "override_creds" else ""),
  void "audit_uring_cb" [valid, init],
  mk "profile_uring" (Bool × Perms × Mask) Int (fun _ => True)
    (fun (mediates, p, req) r => if mediates then CheckPost p req r else r = 0),
  allOf "apparmor_uring_override_creds",
  allOf "apparmor_uring_sqpoll",
  gated "apparmor_sb_mount",
  gated "apparmor_move_mount",
  gated "apparmor_sb_umount",
  gated "apparmor_sb_pivotroot",
  mk "apparmor_getselfattr" Ctx Int (needs [current, valid])
    (fun _ r => r = 1 ∨ IsErr [ENOENT, EOPNOTSUPP, EACCES, ENOMEM, E2BIG, EFAULT] r),
  count "apparmor_getprocattr" [valid] [EINVAL, ENOENT, EACCES, ENOMEM],
  mk "do_setattr" (Nat × Int) Int (fun _ => True)
    (fun (size, _) r => (size = 0 → r = -EINVAL) ∧ (r = size ∨ r < 0)),
  mk "apparmor_setselfattr" (Bool × Int) Int (fun _ => True)
    (fun (attrOk, inner) r => if attrOk then r = (if inner > 0 then 0 else inner)
      else r = -EOPNOTSUPP),
  mk "apparmor_setprocattr" (Bool × Int) Int (fun _ => True)
    (fun (known, inner) r => if known then r = inner else r = -EINVAL),
  void "apparmor_bprm_committing_creds" [valid],
  void "apparmor_bprm_committed_creds" [current],
  void "apparmor_current_getlsmprop_subj" [valid],
  void "apparmor_task_getlsmprop_obj" [valid],
  gated "apparmor_task_setrlimit",
  wraps "apparmor_task_kill",
  allOf "apparmor_userns_create",
  zero "apparmor_sk_alloc_security" [valid],
  void "apparmor_sk_free_security" [valid],
  void "apparmor_sk_clone_security" [valid],
  allOf "unix_connect_perm",
  void "unix_connect_peers" [locked],
  wraps "apparmor_unix_stream_connect",
  allOf "apparmor_unix_may_send",
  mk "apparmor_socket_create" (Bool × Bool × Int) Int (fun _ => True)
    (fun (kern, confined, inner) r => if !kern && confined then r = inner else r = 0),
  zero "apparmor_socket_post_create" [valid],
  zero "apparmor_socket_socketpair" [valid],
  wraps "apparmor_socket_bind",
  mk "apparmor_socket_connect" (Bool × Int) Int (fun _ => True)
    (fun (isUnix, inner) r => if isUnix then r = 0 else r = inner),
  errno "apparmor_sctp_bind_connect" [valid] [EACCES, ENOENT],
  wraps "apparmor_socket_listen",
  wraps "apparmor_socket_accept",
  mk "aa_sock_msg_perm" (Bool × Int) Int (fun _ => True)
    (fun (isUnix, inner) r => if isUnix then r = 0 else r = inner),
  allOf "apparmor_socket_sendmsg",
  wraps "apparmor_socket_recvmsg",
  wraps "aa_sock_perm",
  wraps "apparmor_socket_getsockname",
  wraps "apparmor_socket_getpeername",
  wraps "aa_sock_opt_perm",
  wraps "apparmor_socket_getsockopt"
]

set_option maxRecDepth 100000 in
theorem part2_count : part2.length = 100 := by decide

end AppArmor.C
