/-!
# Section 2 — Data model

Typed models of the data the architecture names: permission masks,
permission sets, rule kinds and qualifiers, file permissions with their
exec transition qualifiers, profiles, labels (stacks), namespaces, the
compiled matching structure (abstracted to a lookup function) and audit
records.

Permission masks are modelled as predicates on bit indices
(`Mask := Nat → Bool`), so set operations are pointwise and the
intersection / subset properties of section 6 are provable without any
library.
-/

namespace AppArmor

/-! ## Masks -/

/-- A permission mask: the set of permission bits it holds. -/
abbrev Mask := Nat → Bool

namespace Mask

def empty : Mask := fun _ => false
def all : Mask := fun _ => true
def inter (a b : Mask) : Mask := fun i => a i && b i
def union (a b : Mask) : Mask := fun i => a i || b i
def diff (a b : Mask) : Mask := fun i => a i && !b i
def single (k : Nat) : Mask := fun i => i == k

/-- `a ⊆ b`. -/
def Sub (a b : Mask) : Prop := ∀ i, a i = true → b i = true

/-- No bit set. -/
def IsEmpty (a : Mask) : Prop := ∀ i, a i = false

theorem sub_refl (a : Mask) : Sub a a := fun _ h => h

theorem sub_trans {a b c : Mask} (h₁ : Sub a b) (h₂ : Sub b c) : Sub a c :=
  fun i h => h₂ i (h₁ i h)

theorem inter_sub_left (a b : Mask) : Sub (inter a b) a := by
  intro i h; simp [inter] at h; exact h.1

theorem inter_sub_right (a b : Mask) : Sub (inter a b) b := by
  intro i h; simp [inter] at h; exact h.2

theorem diff_sub (a b : Mask) : Sub (diff a b) a := by
  intro i h; simp [diff] at h; exact h.1

theorem sub_union_left (a b : Mask) : Sub a (union a b) := by
  intro i h; simp [union, h]

theorem empty_isEmpty : IsEmpty empty := fun _ => rfl

end Mask

/-! ## Errors (kernel errno values, returned negated) -/

namespace Errno
def EPERM : Int := 1
def ENOENT : Int := 2
def ESRCH : Int := 3
def EINTR : Int := 4
def E2BIG : Int := 7
def ECHILD : Int := 10
def EAGAIN : Int := 11
def ENOMEM : Int := 12
def EACCES : Int := 13
def EFAULT : Int := 14
def EBUSY : Int := 16
def EEXIST : Int := 17
def ENOTDIR : Int := 20
def EINVAL : Int := 22
def EFBIG : Int := 27
def ENOSPC : Int := 28
def ESPIPE : Int := 29
def ERANGE : Int := 34
def ENAMETOOLONG : Int := 36
def ENOTEMPTY : Int := 39
def EPROTO : Int := 71
def EOPNOTSUPP : Int := 95
def ECONNREFUSED : Int := 111
def ERESTARTSYS : Int := 512
def ENOTSUPP : Int := 524
def EPROTONOSUPPORT : Int := 93
def ENOPROTOOPT : Int := 92
def ENOTCONN : Int := 107
def EAFNOSUPPORT : Int := 97
def EOVERFLOW : Int := 75
def EBADMSG : Int := 74
def ESTALE : Int := 116
def ENOSYS : Int := 38
def ETIMEDOUT : Int := 110
def ENOEXEC : Int := 8
def ENODEV : Int := 19
end Errno

/-! ## File permissions and exec transitions -/

/-- The short-form file permissions of the policy language. -/
inductive FilePerm where
  | read | write | append | link | lock | mmapExec | exec
  deriving DecidableEq, Repr

/-- The base kind of an exec transition. -/
inductive XMode where
  | inherit | discrete | child | unconfined | stack
  deriving DecidableEq, Repr

/-- An exec transition qualifier: a mode, an optional fallback, and whether
the environment is scrubbed. -/
structure XQual where
  mode : XMode
  fallback : Option XMode := none
  scrub : Bool
  deriving DecidableEq, Repr

/-! ## Rules -/

/-- The rule kinds of the policy language. -/
inductive RuleKind where
  | capability | file | link | exec | mount | remount | umount | pivotRoot
  | network | dbus | ptrace | signal | unixSocket | mqueue | userns | ioUring
  | rlimit | changeProfile | ipcDelegation
  deriving DecidableEq, Repr

/-- The rule qualifiers. -/
inductive Qual where
  | audit | quiet | deny | kill | nokill | owner
  deriving DecidableEq, Repr

/-! ## Permission sets -/

/-- The internal permission set attached to an accepting state of the
compiled automaton. -/
structure Perms where
  allow : Mask := Mask.empty
  deny : Mask := Mask.empty
  audit : Mask := Mask.empty
  quiet : Mask := Mask.empty
  kill : Mask := Mask.empty
  complain : Mask := Mask.empty
  prompt : Mask := Mask.empty
  hide : Mask := Mask.empty

/-- Bits of a request that a permission set refuses: not allowed, or
explicitly denied (deny wins over allow). -/
def Perms.denied (p : Perms) (req : Mask) : Mask :=
  fun i => req i && (!p.allow i || p.deny i)

/-! ## Profiles and labels -/

/-- The profile modes. -/
inductive Mode where
  | enforce | kill | complain | defaultAllow | unconfined | prompt
  deriving DecidableEq, Repr

/-- The audit modes. -/
inductive AuditMode where
  | normal | quietDenied | quietAll | noquiet | all
  deriving DecidableEq, Repr

/-- An object of mediation: a path, a peer label name, a capability, a
network tuple…, abstracted as a string key in the policy database. -/
abbrev Obj := String

/-- A profile: name, namespace, mode, attachment, and its policy database
(abstracted as a lookup from objects to permission sets, with `hasRule`
saying whether any rule matched the object). -/
structure Profile where
  name : String
  ns : String := ""
  mode : Mode := Mode.enforce
  auditMode : AuditMode := AuditMode.normal
  attach : Option String := none
  rules : Obj → Perms := fun _ => {}
  hasRule : Obj → Bool := fun _ => false
  /-- capability mask granted by capability rules -/
  caps : Mask := Mask.empty
  /-- policy hard limits for the resources the profile controls -/
  rlimit : Nat → Option Nat := fun _ => none
  /-- the profiles this profile may change to (profile-change rules) -/
  changeTo : String → Bool := fun _ => false

/-- The special unconfined profile. -/
def unconfinedProfile (ns : String := "") : Profile :=
  { name := "unconfined", ns := ns, mode := Mode.unconfined }

/-- Is the profile confining? -/
def Profile.confined (p : Profile) : Bool := p.mode != Mode.unconfined

/-- A label: a stack of profiles (a single profile is a stack of one). -/
abbrev Label := List Profile

/-- Hierarchical child naming `parent//child`. -/
def childName (parent child : String) : String := parent ++ "//" ++ child

/-- Stack naming `A//&B`. -/
def stackName (names : List String) : String := "//&".intercalate names

/-- Namespace-qualified naming `:ns:profile`. -/
def nsQualified (ns name : String) : String := ":" ++ ns ++ ":" ++ name

/-- Reserved prefix for learning profiles. -/
def nullPrefix : String := "null-"

/-! ## Namespaces -/

/-- Namespace lifetime settings. -/
inductive NsLifetime where
  | persistent | profiles | tasks | inUse
  deriving DecidableEq, Repr

/-- A policy namespace. `parent = none` for the root (system) namespace. -/
structure Namespace where
  name : String
  parent : Option String
  profiles : List Profile := []
  lifetime : NsLifetime := NsLifetime.persistent
  /-- whether descendants see their parent -/
  viewParent : Bool := false

/-! ## Audit records -/

inductive AuditTag where
  | allowed | denied
  deriving DecidableEq, Repr

structure AuditRecord where
  op : String
  profile : String
  obj : Obj
  requested : Mask
  denied : Mask
  pid : Nat
  tag : AuditTag

/-! ## Sensitive data -/

/-- Dynamic-loader variables removed by scrubbing transitions. -/
def dangerousVar (v : String) : Bool := v.startsWith "LD_"

/-- The environment after an exec: scrubbed or kept. -/
def execEnv (scrub : Bool) (env : List String) : List String :=
  if scrub then env.filter (fun v => !dangerousVar v) else env

theorem execEnv_scrub_clean (env : List String) :
    ∀ v ∈ execEnv true env, dangerousVar v = false := by
  intro v hv
  simp [execEnv, List.mem_filter] at hv
  exact hv.2

end AppArmor
