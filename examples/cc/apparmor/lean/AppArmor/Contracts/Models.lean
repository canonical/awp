import AppArmor.Contracts.Basic

/-!
# Contracts — model functions used by the semantic contracts

Small executable models of the helpers whose behaviour the outline states
precisely (permission accumulation, mode application, mask conversions,
name mangling, start-state selection, rlimit checks…). A contract then
says that the code's result equals the model's, or satisfies a property
of it. Several properties are proved here (`[thm]` in the README).
-/

namespace AppArmor.C

open Errno

/-! ## Permission accumulation (include/perms.h) -/

open Mask in
/-- `aa_perms_accum_raw`: field-wise merge masked by the addend only. -/
def accumRaw (a b : Perms) : Perms :=
  { deny := union a.deny b.deny
    allow := inter a.allow (diff b.allow b.deny)
    audit := union a.audit (inter b.audit b.allow)
    quiet := inter a.quiet (diff b.quiet b.allow)
    hide := inter a.hide (diff b.hide b.allow)
    kill := union a.kill (diff b.kill b.allow)
    complain := union a.complain (diff (diff b.complain b.allow) b.deny)
    prompt := union a.prompt (diff (diff b.prompt b.allow) b.deny) }

open Mask in
/-- `aa_perms_accum`: merge masked by the accumulator's updated values. -/
def accum (a b : Perms) : Perms :=
  let deny := union a.deny b.deny
  let allow := inter a.allow (diff b.allow deny)
  { deny := deny
    allow := allow
    audit := union a.audit (inter b.audit allow)
    quiet := inter a.quiet (diff b.quiet allow)
    hide := inter a.hide (diff b.hide allow)
    kill := union a.kill (diff b.kill allow)
    complain := union a.complain (diff (diff b.complain allow) deny)
    prompt := union a.prompt (diff (diff b.prompt allow) deny) }

/-- Accumulation never widens the allowed set (stacking intersection at
the level of permission sets). -/
theorem accum_allow_narrows (a b : Perms) : Mask.Sub (accum a b).allow a.allow :=
  Mask.inter_sub_left _ _

theorem accum_allow_within_addend (a b : Perms) : Mask.Sub (accum a b).allow b.allow := by
  intro i h
  simp [accum, Mask.inter, Mask.diff, Mask.union] at h
  exact h.2.1

theorem accum_deny_keeps (a b : Perms) : Mask.Sub a.deny (accum a b).deny :=
  Mask.sub_union_left _ _

/-- A denied bit of either side is never allowed after accumulation. -/
theorem accum_deny_wins (a b : Perms) (i : Nat)
    (h : (accum a b).deny i = true) : (accum a b).allow i = false := by
  simp only [accum, Mask.inter, Mask.diff, Mask.union] at h ⊢
  simp [h]

theorem accumRaw_allow_narrows (a b : Perms) : Mask.Sub (accumRaw a b).allow a.allow :=
  Mask.inter_sub_left _ _

/-! ## Mode application (lib.c) -/

open Mask in
/-- `aa_apply_modes_to_perms`, first the profile mode, then the audit mode. -/
def applyModes (m : Mode) (am : AuditMode) (p : Perms) : Perms :=
  let notAllowed : Mask := fun i => !p.allow i
  let p1 : Perms :=
    match m with
    | Mode.kill => { p with kill := notAllowed }
    | Mode.complain => { p with complain := union p.complain (diff notAllowed p.deny) }
    | Mode.prompt => { p with prompt := union p.prompt (diff notAllowed p.deny) }
    | _ => p
  match am with
  | AuditMode.all => { p1 with audit := all, quiet := empty }
  | AuditMode.noquiet => { p1 with quiet := empty }
  | AuditMode.quietAll => { p1 with audit := empty, quiet := union p1.quiet notAllowed }
  | AuditMode.quietDenied => { p1 with quiet := union p1.quiet notAllowed }
  | AuditMode.normal => p1

/-- Mode application never changes what is allowed or denied. -/
theorem applyModes_allow (m : Mode) (am : AuditMode) (p : Perms) :
    (applyModes m am p).allow = p.allow ∧ (applyModes m am p).deny = p.deny := by
  cases m <;> cases am <;> exact ⟨rfl, rfl⟩

/-! ## Permission check (lib.c `aa_check_perms`) -/

/-- Some requested bit is refused. -/
def AnyDenied (p : Perms) (req : Mask) : Prop := ∃ i, p.denied req i = true

/-- Every refused bit is hidden. -/
def AllHidden (p : Perms) (req : Mask) : Prop := ∀ i, p.denied req i = true → p.hide i = true

/-- Contract of the check: no refused bit gives 0; a refused bit gives
-EACCES, -ENOENT only when all refused bits are hidden, or 0 when the
audit type selected is an allowed one (complain). -/
def CheckPost (p : Perms) (req : Mask) (r : Int) : Prop :=
  (¬ AnyDenied p req → r = 0) ∧
  (AnyDenied p req → r = -EACCES ∨ (r = -ENOENT ∧ AllHidden p req) ∨
     (r = 0 ∧ ∀ i, p.denied req i = true → p.complain i = true ∨ p.kill i = false))

/-! ## Path buffer building (path.c `prepend`) -/

/-- Result of `prepend`: the new free length, or `-ENAMETOOLONG`. -/
def prependModel (free : Nat) (s : String) : Except Int Nat :=
  if s.length > free then .error (-ENAMETOOLONG) else .ok (free - s.length)

theorem prepend_never_underflows (free : Nat) (s : String) (n : Nat)
    (h : prependModel free s = .ok n) : n + s.length = free := by
  unfold prependModel at h
  split at h
  · cases h
  · cases h; omega

/-! ## File-open permission mapping (include/file.h) -/

/-- The bits produced by `aa_map_file_to_perms`. -/
inductive FBit where
  | read | write | append | create
  deriving DecidableEq, Repr

structure OpenMode where
  fmodeRead : Bool
  fmodeWrite : Bool
  oAppend : Bool
  oTrunc : Bool
  oCreat : Bool

def mapFileToPerms (o : OpenMode) : FBit → Bool
  | FBit.read => o.fmodeRead
  | FBit.write => (o.fmodeWrite && !o.oAppend) || o.oTrunc
  | FBit.append => o.fmodeWrite && o.oAppend
  | FBit.create => o.oCreat

/-! ## Ptrace mask names (task.c) -/

inductive PtraceBit where
  | read | trace | readby | tracedby | other
  deriving DecidableEq, Repr

def ptraceMaskStr : PtraceBit → String
  | PtraceBit.read => "read"
  | PtraceBit.trace => "trace"
  | PtraceBit.readby => "readby"
  | PtraceBit.tracedby => "tracedby"
  | PtraceBit.other => ""

/-! ## Cross-check combination (xcheck) -/

/-- A cross-check succeeds iff every per-profile check of both sides
returned 0. -/
def XcheckPost (side₁ side₂ : List Int) (r : Int) : Prop :=
  (r = 0 ↔ ∀ e ∈ side₁ ++ side₂, e = 0) ∧ (r = 0 ∨ r < 0)

/-! ## Name mangling (apparmorfs.c `mangle_name`) -/

def mangleChar (c : Char) : Option Char :=
  if c = '/' then some '.'
  else if c = ' ' ∨ c = '\t' ∨ c = '\n' then some '_'
  else if c.isAlphanum ∨ c = '.' ∨ c = '_' ∨ c = '-' then some c
  else none

def mangle (s : String) : String :=
  let cs := s.toList.dropWhile (fun c => c = '/' ∨ c = '.')
  String.ofList (cs.filterMap mangleChar)

theorem mangle_no_slash (s : String) : '/' ∉ (mangle s).toList := by
  simp only [mangle, String.toList_ofList, List.mem_filterMap, not_exists, not_and]
  intro c _ h
  unfold mangleChar at h
  split at h
  · cases h
  · split at h
    · cases h
    · split at h
      · cases h; rename_i h0 _ h2
        have : '/'.isAlphanum = false := by decide
        rcases h2 with h2 | h2 | h2 | h2
        · rw [this] at h2; cases h2
        · cases h2
        · cases h2
        · cases h2
      · cases h

/-! ## Mask to string (lib.c) -/

def maskToChars (table : List Char) (mask : Nat → Bool) : List Char :=
  ((List.range table.length).zip table).filterMap
    (fun (i, c) => if mask i then some c else none)

/-! ## Old exec-index mapping (policy_compat.c) -/

/-- The flag values of the new exec transition index. -/
structure XFlags where
  unsafe_ : Nat
  inherit : Nat
  unconfined : Nat
  name : Nat
  child : Nat
  table : Nat

def dfaMapXindex (f : XFlags) (mask : Nat) : Nat :=
  let old := (mask >>> 10) &&& 0xf
  let base := (if mask &&& 0x100 ≠ 0 then f.unsafe_ else 0) |||
    (if mask &&& 0x200 ≠ 0 then f.inherit else 0) |||
    (if mask &&& 0x80 ≠ 0 then f.unconfined else 0)
  if old = 1 then base ||| f.unconfined
  else if old = 2 then base ||| f.name
  else if old = 3 then base ||| f.name ||| f.child
  else if old ≠ 0 then base ||| f.table ||| (old - 4)
  else base

/-! ## Start-state selection (include/policy.h) -/

structure MediatesIn where
  cls : Nat
  lastKnown : Nat
  startTable : Nat → Nat
  /-- DFA step from the class-0 start state on one byte -/
  stepFrom0 : Nat → Nat

def ruleMediates (x : MediatesIn) : Nat :=
  if x.cls ≤ x.lastKnown then x.startTable x.cls else x.stepFrom0 x.cls

def netMediates (v9 old : Nat) : Nat := if v9 ≠ 0 then v9 else old

/-- `AUDIT_MODE`: the global audit mode overrides when not normal. -/
def auditModeOf (global prof : AuditMode) : AuditMode :=
  if global ≠ AuditMode.normal then global else prof

/-! ## Rlimit check (resource.c) -/

structure SetRlimitIn where
  controls : Bool
  policyHard : Nat
  newHard : Nat
  complain : Bool

def SetRlimitPost (x : SetRlimitIn) (r : Int) : Prop :=
  if x.controls ∧ x.newHard > x.policyHard then
    r = -EACCES ∨ (x.complain = true ∧ r = 0)
  else r = 0

/-! ## Hat state (task.c) -/

structure HatIn where
  st : HatState
  token : Nat
  allocOk : Bool

def SetHatPost (x : HatIn) (r : Int) : Prop :=
  (x.allocOk = false → r = -ENOMEM) ∧
  (x.allocOk = true → x.st.previous.isSome = true → x.token ≠ x.st.token → r = -EACCES) ∧
  (r = 0 ∨ r = -ENOMEM ∨ r = -EACCES)

def RestorePost (x : HatIn) (r : Int) : Prop :=
  (x.token ≠ x.st.token → r = -EACCES) ∧
  (x.token = x.st.token → x.st.previous = none → r = 0) ∧
  (r = 0 ∨ r = -ENOMEM ∨ r = -EACCES)

/-! ## Reference acquisition that fails on zero -/

def getNot0 : Option Nat → Option Nat
  | none => none
  | some 0 => none
  | some (k + 1) => some (k + 2)

theorem getNot0_never_revives (k : Nat) : getNot0 (some 0) = none ∧ getNot0 (some (k+1)) = some (k+2) :=
  ⟨rfl, rfl⟩

end AppArmor.C
