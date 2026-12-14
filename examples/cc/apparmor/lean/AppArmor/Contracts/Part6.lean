import AppArmor.Contracts.Part5
import AppArmor.Contracts.Part3

/-!
# Contracts, part 6 — policy_ns.c, include/cred.h-style task context,
capability.c, domain.c (exec transitions, hats, change_profile),
policy.c (profile lifecycle, lookup, learning profiles, policy
capabilities, first half)

Outline order is kept.
-/

namespace AppArmor.C

open Errno Assume

/-- `complain_error`: complain mode turns permission errors into success. -/
def complainError (e : Int) : Int := if e = -EPERM ∨ e = -EACCES then 0 else e

/-- Legacy capability decision of `profile_capable`. -/
def legacyCap (allowed denied complain : Bool) : Int :=
  if allowed && !denied then 0 else if complain then 0 else -EPERM

/-- `aa_profile_capget` without a policy DFA: complain grants the full set. -/
def capgetLegacy (complain : Bool) (allow : Mask) : Mask :=
  if complain then Mask.all else allow

/-- `x_to_label` fallbacks: a found target wins; otherwise inherit (`ix`)
or unconfined (`ux`) when the index carries that fallback; else none. -/
def xToLabel (found : Option Label) (inheritFb unconfFb : Bool) (self unconf : Label) :
    Option Label :=
  match found with
  | some l => some l
  | none => if inheritFb then some self else if unconfFb then some unconf else none

/-- Without a fallback, a missing target yields no label (the exec then
fails), never an unconfined label (property 6). -/
theorem xToLabel_missing_fails (self unconf : Label) :
    xToLabel none false false self unconf = none := rfl

/-- `priv_restricted_transition`: a restricted unconfined profile is
stacked with the target instead of being replaced by it. -/
def privRestricted (restricted : Bool) (own trans : Label) : Label :=
  if restricted then own ++ trans else trans

theorem privRestricted_narrows (own trans : Label) :
    Narrows own (privRestricted true own trans) := by
  simp only [privRestricted, ite_true]
  exact stack_narrows own trans

/-- `replacement_allowed`. -/
def replacementAllowed (exists_ immutable noreplace : Bool) : Int :=
  if !exists_ then 0
  else if immutable then -EPERM
  else if noreplace then -EEXIST
  else 0

/-- Inputs of the exec no-new-privileges check. -/
structure NnpIn where
  nnp : Bool
  confined : Bool
  nnpLabel : List String
  newLabel : List (String × Bool)
  inner : Int

/-- Under no-new-privs a confined task may only exec into a label whose
confined profiles are all in the recorded nnp label. -/
def NnpExecPost (x : NnpIn) (r : Int) : Prop :=
  (x.inner ≠ 0 → r ≠ 0) ∧
  (x.inner = 0 → x.nnp = true → x.confined = true →
     isUnconfinedSubset x.nnpLabel x.newLabel = false → r = -EPERM)

def part6 : List Contract := [
  -- policy_ns.c
  ptr "alloc_ns" [sleep] [] (nullOk := true),
  void "aa_free_ns" [Assume.zero],
  ptr "__aa_lookupn_ns" [rcu] [] (nullOk := true),
  mk "aa_lookupn_ns" (Option Nat) (Option Nat) (fun _ => True) (fun x r => r = getNot0 x),
  mk "__aa_create_ns" (Nat × Nat × Int) Int (fun _ => True)
    (fun (level, maxDepth, _) r => (level > maxDepth → r = -ENOSPC) ∧
      (r = 0 ∨ IsErr [ENOSPC, ENOMEM, EEXIST] r)),
  mk "__aa_find_or_create_ns" (Bool × Int) Int (fun _ => True)
    (fun (exists_, inner) r => if exists_ then r = -EEXIST else r = inner),
  ptr "aa_prepare_ns" [valid] [ENOSPC, ENOMEM, EEXIST],
  void "destroy_ns" [ref],
  void "__aa_remove_ns" [locked],
  void "__ns_list_release" [locked],
  errno "aa_alloc_root_ns" [boot] [ENOMEM],
  void "aa_free_root_ns" [boot],
  ptr "aa_deref_parent" [locked] [] (nullOk := true),
  getRef "aa_get_ns",
  mk "aa_get_ns_not0" (Option Nat) (Option Nat) (fun _ => True) (fun x r => r = getNot0 x),
  putRef "aa_put_ns",
  mk "__aa_findn_ns" (List String × String × Nat) (Option Nat) (fun _ => True)
    (fun (l, s, n) r => r = l.findIdx? (fun x => x == String.ofList (s.toList.take n))),
  mk "__aa_find_ns" (List String × String) (Option Nat) (fun _ => True)
    (fun (l, s) r => r = l.findIdx? (· == s)),
  ptr "task_ctx" [valid] [],
  void "aa_free_task_ctx" [ref],
  mk "aa_dup_task_ctx" HatState HatState (fun _ => True) (fun old new => new = old),
  mk "aa_clear_task_ctx_trans" HatState HatState (fun _ => True)
    (fun old new => new.previous = none ∧ new.token = 0 ∧ new.current = old.current),
  -- capability.c
  mk "complain_error" Int Int (fun _ => True) (fun e r => r = complainError e),
  mk "audit_caps" (Mode × Int) Int (fun _ => True)
    (fun (m, e) r => (e = 0 → r = 0) ∧ (r = e ∨ r = complainError e ∨ r = 0) ∧
      (m ≠ Mode.complain → e ≠ 0 → r = e)),
  mk "profile_capable" (Bool × Bool × Bool) Int (fun _ => True)
    (fun (allowed, denied, complain) r => r = legacyCap allowed denied complain),
  allOf "aa_capable",
  mk "aa_profile_capget" (Bool × Mask) Mask (fun _ => True)
    (fun (complain, allow) r => r = capgetLegacy complain allow),
  -- domain.c
  mk "may_change_ptraced_domain" (Bool × Bool × Int) Int (fun _ => True)
    (fun (traced, tracerUnconfined, inner) r =>
      if traced && !tracerUnconfined then r = inner else r = 0),
  mk "match_component" ((Nat → Nat → Nat) × Nat × List Nat) Nat (fun _ => True)
    (fun (next, st, s) r => r = dfaRun next st s),
  mk "label_compound_match" (Perms × Mask) Int (fun _ => True)
    (fun (p, req) r => (r = 0 ∨ r = -EACCES) ∧ (r = 0 → Mask.Sub req p.allow)),
  mk "label_components_match" (List Perms × Mask) Int (fun _ => True)
    (fun (ps, req) r => r = 0 → ∀ p ∈ ps, Mask.Sub req p.allow),
  mk "label_match" (Int × Int) Int (fun _ => True)
    (fun (compound, components) r => (r = 0 ↔ (compound = 0 ∨ components = 0)) ∧
      (r = 0 ∨ r = -EACCES)),
  mk "change_profile_perms" (Bool × Int) Int (fun _ => True)
    (fun (unconfined, inner) r => if unconfined then r = 0 else r = inner),
  mk "aa_xattrs_match" (Nat × Int) Int (fun _ => True)
    (fun (configured, _) r => (configured = 0 → r = 0) ∧
      ((0 ≤ r ∧ r ≤ configured) ∨ r = -EINVAL)),
  mk "find_attach" (List String × Bool) (Option String) (fun _ => True)
    (fun (cands, conflict) r => (conflict = true → r = none) ∧
      (∀ n, r = some n → n ∈ cands)),
  mk "next_name" Unit (Option String) (fun _ => True) (fun _ r => r = none),
  ptr "x_table_lookup" [valid, bounds] [] (nullOk := true),
  mk "x_to_label" (Option Label × Bool × Bool × Label × Label) (Option Label) (fun _ => True)
    (fun (found, ix, ux, self, unconf) r => r = xToLabel found ix ux self unconf),
  mk "profile_transition" (Bool × Bool × Bool × Option Label) (Except Int Label)
    (fun _ => True)
    (fun (confined, mayExec, complain, target) r =>
      (confined = true → mayExec = false → complain = false → r = .error (-EACCES)) ∧
      (confined = true → mayExec = true → target = none → complain = false →
         r = .error (-EACCES))),
  mk "profile_onexec" (Bool × Bool × Int) Int (fun _ => True)
    (fun (unconfined, onexecPerm, inner) r =>
      if unconfined then r = 0 else if !onexecPerm then r = -EACCES ∨ r = 0 else r = inner),
  mk "label_merge_wrap" (Option Label) (Except Int Label) (fun _ => True)
    (fun m r => r = match m with
      | none => .error (-ENOMEM)
      | some l => .ok l),
  pureBool "is_profile_priv_restricted_to_stack"
    (fun ((unconf, isNsUnconf, setting, hasCap) : Bool × Bool × Bool × Bool) =>
      unconf && isNsUnconf && setting && !hasCap),
  mk "priv_restricted_transition" (Bool × Label × Label) Label (fun _ => True)
    (fun (restricted, own, trans) r => r = privRestricted restricted own trans),
  mk "handle_onexec" (List Int) (Except Int Unit) (fun _ => True)
    (fun checks r => (∃ e ∈ checks, e ≠ 0) → ∃ e, r = .error e ∧ e ≠ 0),
  mk "apparmor_bprm_creds_for_exec" NnpIn Int (fun _ => True) NnpExecPost,
  ptr "build_change_hat" [locked] [EPERM, ENOENT, ENOMEM],
  ptr "change_hat" [valid] [EPERM, ENOENT, ECHILD, ENOMEM],
  mk "aa_change_hat" (Bool × Int) Int (fun _ => True)
    (fun (unconfinedNoHats, inner) r => if unconfinedNoHats then r = -EPERM
      else r = inner ∧ (r = 0 ∨ r < 0)),
  mk "change_profile_perms_wrapper" Int Int (fun _ => True)
    (fun inner r => (inner = 0 → r = 0) ∧ (inner ≠ 0 → r = inner ∨ r = 0)),
  mk "aa_change_profile" (Bool × List Int × Bool) Int (fun _ => True)
    (fun (emptyName, perProfile, complainAny) r => (emptyName = true → r = -EINVAL) ∧
      (emptyName = false → complainAny = false → r = 0 → ∀ e ∈ perProfile, e = 0)),
  -- policy.c
  void "aa_destroy_tags" [valid],
  void "aa_free_pdb" [Assume.zero],
  release "aa_pdb_free_kref",
  ptr "aa_alloc_pdb" [] [] (nullOk := true),
  void "__add_profile" [locked],
  void "__list_remove_profile" [locked],
  void "__remove_profile" [locked],
  void "__aa_profile_list_release" [locked],
  void "aa_free_data" [Assume.zero],
  void "free_attachment" [Assume.zero],
  void "free_ruleset" [Assume.zero],
  ptr "aa_alloc_ruleset" [] [] (nullOk := true),
  void "aa_free_profile" [Assume.zero],
  ptr "aa_alloc_profile" [] [] (nullOk := true),
  pureBool "ANY_RULE_MEDIATES" (fun (starts : List Nat) => starts.any (· != 0)),
  mk "aa_compute_profile_mediates" (Bool × Mask × Mask) Mask (fun _ => True)
    (fun (unconfined, old, anyMediates) r => Mask.Sub old r ∧
      (unconfined = false → Mask.Sub anyMediates r)),
  mk "__strn_find_child" (List String × String × Nat) (Option Nat) (fun _ => True)
    (fun (l, s, n) r => r = l.findIdx? (fun x => x == String.ofList (s.toList.take n))),
  mk "__find_child" (List String × String) (Option Nat) (fun _ => True)
    (fun (l, s) r => r = l.findIdx? (· == s)),
  ptr "aa_find_child" [valid] [] (nullOk := true),
  ptr "__lookup_parent" [locked] [] (nullOk := true),
  ptr "__create_missing_ancestors" [locked] [] (nullOk := true),
  ptr "__lookupn_profile" [rcu] [] (nullOk := true),
  ptr "__lookup_profile" [rcu] [] (nullOk := true),
  mk "aa_lookupn_profile" (Option String × String) (Option String) (fun _ => True)
    (fun (found, name) r => (found.isSome → r = found) ∧
      (found = none → name = "unconfined" → r = some "unconfined")),
  ptr "aa_fqlookupn_profile" [valid] [] (nullOk := true),
  ptr "aa_alloc_null" [valid] [] (nullOk := true),
  mk "__aa_new_learning_profile" (String × Option String) (Option String) (fun _ => True)
    (fun (parent, _) r => ∀ n, r = some n → (parent ++ "//" ++ nullPrefix).isPrefixOf n),
  mk "aa_new_learning_profile" (String × Option String) (Option String) (fun _ => True)
    (fun (parent, _) r => ∀ n, r = some n → (parent ++ "//" ++ nullPrefix).isPrefixOf n),
  mk "replacement_allowed" (Bool × Bool × Bool) Int (fun _ => True)
    (fun (e, imm, nr) r => r = replacementAllowed e imm nr),
  mk "audit_policy" Int Int (fun _ => True) (fun e r => r = e),
  mk "policy_ns_capable" (Int × Int) Int (fun _ => True)
    (fun (capRes, aaRes) r => if capRes = 0 then r = aaRes else r = capRes),
  pureBool "aa_policy_view_capable"
    (fun ((root, visible, userns) : Bool × Bool × Bool) => root && visible && userns),
  pureBool "aa_policy_admin_capable"
    (fun ((view, macAdmin, lockPolicy) : Bool × Bool × Bool) => view && macAdmin && !lockPolicy)
]

set_option maxRecDepth 100000 in
theorem part6_count : part6.length = 83 := by decide

end AppArmor.C
