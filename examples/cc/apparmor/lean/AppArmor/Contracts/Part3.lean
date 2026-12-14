import AppArmor.Contracts.Models

/-!
# Contracts, part 3 — lsm.c (network hooks, parameters, buffers, init)
and label.c (proxies, label sets, comparison, merge, printing)

Outline order is kept. Labels are observed as vectors of profile names.
-/

namespace AppArmor.C

open Errno Assume

/-! ## Module parameters -/

/-- Inputs of a module-parameter handler. -/
structure ParamIn where
  enabled : Bool
  initialized : Bool
  capable : Bool
  inner : Int

/-- Getter / setter gated by "enabled" and, once initialised, by the
policy view (getter) or admin (setter) capability. -/
def ParamPost (x : ParamIn) (r : Int) : Prop :=
  if !x.enabled then r = -EINVAL
  else if x.initialized && !x.capable then r = -EPERM
  else r = x.inner

/-- Setters only allowed before initialisation. -/
def BootParamPost (x : ParamIn) (r : Int) : Prop :=
  if !x.enabled then r = -EINVAL
  else if x.initialized then r = -EPERM
  else r = x.inner

theorem param_denied_unprivileged (x : ParamIn) (r : Int) (he : x.enabled = true)
    (hi : x.initialized = true) (hc : x.capable = false) (h : ParamPost x r) : r = -EPERM := by
  simp [ParamPost, he, hi, hc] at h; exact h

def param (n : String) : Contract := mk n ParamIn Int (fun _ => True) ParamPost
def bootParam (n : String) : Contract := mk n ParamIn Int (fun _ => True) BootParamPost

/-! ## Label vectors -/

/-- Number of components of a stacked label name. -/
def countEntries (s : String) : Nat := (s.splitOn "//&").length

/-- Every profile of `sub` is in `set`. -/
def isSubset (set sub : List String) : Bool := sub.all (fun p => set.contains p)

/-- Every confined profile of `sub` is in `set`. -/
def isUnconfinedSubset (set : List String) (sub : List (String × Bool)) : Bool :=
  sub.all (fun (p, confined) => !confined || set.contains p)

theorem isSubset_self (l : List String) : isSubset l l = true := by
  simp [isSubset, List.all_eq_true]

/-- The merge of two labels holds exactly the profiles of both. -/
def MergeOf (a b m : List String) : Prop := ∀ x, x ∈ m ↔ x ∈ a ∨ x ∈ b

/-- Merging adds profiles, so it narrows the permissions (stacking is an
intersection): a merged label contains both sides. -/
theorem merge_contains (a b m : List String) (h : MergeOf a b m) :
    isSubset m a = true ∧ isSubset m b = true := by
  constructor <;> simp [isSubset, List.all_eq_true] <;> intro x hx <;>
    exact (h x).2 (by first | exact Or.inl hx | exact Or.inr hx)

/-- Index of the first confined profile at or after `i`, or the size. -/
def nextConfined (conf : List Bool) (i : Nat) : Nat :=
  match ((conf.drop i).findIdx? id) with
  | some k => i + k
  | none => conf.length

theorem nextConfined_le (conf : List Bool) (i : Nat) (h : i ≤ conf.length) :
    nextConfined conf i ≤ conf.length := by
  unfold nextConfined
  split
  · rename_i k hk
    have := List.findIdx?_eq_some_iff_getElem.mp hk
    obtain ⟨hlt, _⟩ := this
    simp at hlt
    omega
  · exact Nat.le_refl _

/-- Aggregate flags of a compound label: unconfined iff every component
is unconfined; mediates is the union. -/
def accumInfo (comps : List (Bool × Mask)) : Bool × Mask :=
  (comps.all (fun c => c.1), fun k => comps.any (fun c => c.2 k))

def part3 : List Contract := [
  -- lsm.c
  wraps "apparmor_socket_setsockopt",
  wraps "apparmor_socket_shutdown",
  ptr "sk_peer_get_label" [valid] [ENOPROTOOPT],
  errno "apparmor_socket_getpeersec_stream" [valid] [ENOPROTOOPT, ENOMEM, ERANGE, EFAULT],
  mk "apparmor_socket_getpeersec_dgram" Unit Int (fun _ => True) (fun _ r => r = -ENOPROTOOPT),
  void "apparmor_sock_graft" [valid],
  mk "apparmor_socket_sock_rcv_skb" (Bool × Bool × Int) Int (fun _ => True)
    (fun (secmark, hasLabel, inner) r =>
      if !secmark then r = 0 else if !hasLabel then r = -EACCES else r = inner),
  mk "apparmor_inet_conn_request" (Bool × Int) Int (fun _ => True)
    (fun (secmark, inner) r => if secmark then r = inner else r = 0),
  mk "apparmor_ip_postroute" (Bool × Bool × Int) (Bool × Int) (fun _ => True)
    (fun (secmark, fullSock, inner) (accept, err) =>
      if secmark && fullSock && inner ≠ 0 then accept = false ∧ err = -ECONNREFUSED
      else accept = true),
  param "param_set_aalockpolicy",
  param "param_get_aalockpolicy",
  param "param_set_aabool",
  param "param_get_aabool",
  bootParam "param_set_aauint",
  param "param_get_aauint",
  mk "param_set_aaintbool" ParamIn Int (fun _ => True)
    (fun x r => if x.initialized then r = -EPERM else r = x.inner),
  count "param_get_aaintbool" [bounds] [],
  bootParam "param_set_aacompressionlevel",
  param "param_get_aacompressionlevel",
  param "param_get_debug",
  param "param_set_debug",
  param "param_get_audit",
  param "param_set_audit",
  param "param_get_mode",
  param "param_set_mode",
  mk "apparmor_enabled_setup" Ctx Int (needs [boot]) (fun _ r => r = 1),
  pureNat "cache_hold_inc" (fun h => if h < 64 then h + 1 else h),
  ptr "aa_get_buffer" [] [] (nullOk := true),
  void "aa_put_buffer" [valid],
  zero "set_init_ctx" [boot],
  void "destroy_buffers" [boot],
  errno "alloc_buffers" [boot] [ENOMEM],
  mk "apparmor_dointvec" (Bool × Bool × Int) Int (fun _ => True)
    (fun (capable, enabled, inner) r =>
      if !capable then r = -EPERM else if !enabled then r = -EINVAL else r = inner),
  errno "apparmor_init_sysctl" [boot] [ENOMEM],
  errno "apparmor_nf_register" [hook] [ENOMEM, EEXIST, EINVAL],
  void "apparmor_nf_unregister" [hook],
  zero "apparmor_nf_ip_init" [boot],
  errno "aa_setup_dfa_engine" [boot] [ENOMEM, EPROTO, EINVAL],
  void "aa_teardown_dfa_engine" [boot],
  errno "apparmor_init" [boot] [ENOMEM, EINVAL, EPROTO],
  -- label.c: proxies
  putRef "free_proxy",
  release "aa_proxy_kref",
  ptr "aa_alloc_proxy" [ref] [] (nullOk := true),
  mk "__aa_proxy_redirect" (Bool × String) (Bool × String) (fun _ => True)
    (fun (_, newTarget) (stale, target) => stale = true ∧ target = newTarget),
  void "__proxy_share" [locked],
  -- comparison
  mk "ns_cmp" ((Nat × String) × (Nat × String)) Int (fun _ => True)
    (fun (a, b) r => r = 0 ↔ a = b),
  mk "profile_cmp" ((Nat × String × String) × (Nat × String × String)) Int (fun _ => True)
    (fun (a, b) r => r = 0 ↔ a = b),
  mk "vec_cmp" (List String × List String) Int (fun (a, b) => a ≠ [] ∧ b ≠ [])
    (fun (a, b) r => r = 0 ↔ a = b),
  mk "vec_is_stale" (List Bool) Bool (fun _ => True) (fun v r => r = v.any id),
  mk "accum_label_info" (List (Bool × Mask)) (Bool × Mask) (fun _ => True)
    (fun comps r => comps.length = 1 ∨ r = accumInfo comps),
  mk "sort_cmp" (String × String) Int (fun _ => True) (fun (a, b) r => r = 0 ↔ a = b),
  mk "unique" (List String) (List String × Nat) (fun v => v ≠ [])
    (fun v (u, dups) => u = v.eraseDups ∧ dups + u.length = v.length),
  mk "aa_vec_unique" (List String) (List String × Nat) (fun v => v ≠ [])
    (fun v (u, dups) => (∀ x, x ∈ u ↔ x ∈ v) ∧ u.Nodup ∧ dups + u.length = v.length),
  void "aa_label_destroy" [valid],
  void "aa_label_free" [valid],
  void "label_free_switch" [Assume.zero],
  void "label_free_rcu" [Assume.zero],
  release "aa_label_kref",
  void "label_free_or_put_new" [ref],
  pred "aa_label_init" [valid, bounds],
  ptr "aa_label_alloc" [bounds] [] (nullOk := true),
  mk "label_cmp" (List String × List String) Int (fun _ => True)
    (fun (a, b) r => r = 0 ↔ a = b),
  mk "aa_label_next_confined" (List Bool × Nat) Nat (fun _ => True)
    (fun (conf, i) r => r = nextConfined conf i),
  mk "__aa_label_next_not_in_set" (List String × List String) (Option String) (fun _ => True)
    (fun (set, sub) r => match r with
      | none => isSubset set sub = true
      | some p => p ∈ sub ∧ p ∉ set),
  mk "aa_label_is_subset" (List String × List String) Bool (fun _ => True)
    (fun (set, sub) r => r = isSubset set sub),
  mk "aa_label_is_unconfined_subset" (List String × List (String × Bool)) Bool (fun _ => True)
    (fun (set, sub) r => r = isUnconfinedSubset set sub),
  mk "__label_remove" (Bool × Bool) (Bool × Bool) (fun _ => True)
    (fun (inTree, _) (removed, stale) => removed = inTree ∧ stale = true),
  mk "__label_replace" (Bool × Bool) (Bool × Bool) (fun _ => True)
    (fun (inTree, _) (replaced, stale) => replaced = inTree ∧ stale = true),
  ptr "__label_insert" [locked, ref] [],
  ptr "__vec_find" [locked] [] (nullOk := true),
  ptr "__label_find" [locked] [] (nullOk := true),
  pred "aa_label_remove" [valid],
  void "ns_ls_double_lock" [valid],
  void "ns_ls_double_unlock" [locked],
  pred "aa_label_replace" [ref],
  ptr "vec_find" [valid] [] (nullOk := true),
  ptr "vec_create_and_insert_label" [valid] [] (nullOk := true),
  ptr "aa_vec_find_or_create_label" [valid] [] (nullOk := true),
  ptr "aa_label_insert" [ref] [],
  mk "aa_label_next_in_merge" (List String × List String) (List String) (fun _ => True)
    (fun (a, b) seq => MergeOf a b seq),
  mk "label_merge_cmp" (List String × List String × List String) Int (fun _ => True)
    (fun (a, b, z) r => r = 0 → MergeOf a b z),
  mk "label_merge_insert" (List String × List String) (List String) (fun _ => True)
    (fun (a, b) m => MergeOf a b m),
  ptr "labelset_of_merge" [valid] [],
  ptr "__label_find_merge" [locked] [] (nullOk := true),
  ptr "aa_label_find_merge" [valid] [] (nullOk := true),
  mk "aa_label_merge" (List String × List String) (Option (List String)) (fun _ => True)
    (fun (a, b) r => match r with
      | none => True
      | some m => MergeOf a b m),
  mk "aa_label_match" (Perms × Mask) Perms (fun _ => True)
    (fun (compound, req) r => Mask.Sub req compound.allow → r = compound),
  pred "aa_update_label_name" [valid],
  pred "use_label_hname" [valid],
  count "aa_profile_snxprint" [valid] [],
  mk "label_modename" (List Mode) String (fun _ => True)
    (fun modes r => (modes = [] → r = "-") ∧
      (∀ m₁ ∈ modes, ∀ m₂ ∈ modes, m₁ ≠ m₂ → r = "mixed")),
  mk "display_mode" (Bool × List Bool) Bool (fun _ => True)
    (fun (showMode, visibleConfined) r => r = (showMode && visibleConfined.any id)),
  count "aa_label_snxprint" [valid] [],
  count "aa_label_asxprint" [valid] [ENOMEM],
  count "aa_label_acntsxprint" [valid] [ENOMEM],
  void "aa_label_xaudit" [valid],
  void "aa_label_seq_xprint" [valid],
  void "aa_label_xprintk" [valid],
  void "aa_label_printk" [current],
  mk "label_count_strn_entries" String Nat (fun _ => True)
    (fun s r => r = countEntries s ∧ r ≥ 1)
]

set_option maxRecDepth 100000 in
theorem part3_count : part3.length = 100 := by decide

end AppArmor.C
