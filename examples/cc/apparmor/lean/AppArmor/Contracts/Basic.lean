import AppArmor.Properties

/-!
# Contracts — the shape of one function contract

A contract relates the inputs of one function of the outline to its
outputs: `pre` is the assumption the caller must meet, `post` what the
function guarantees for inputs that meet it. `In` and `Out` are the types
the contract chooses to observe.

Most plumbing functions are observed through a *call context* (`Ctx`):
the caller-side assumptions the outline names (valid pointers, locks,
references, sleepable context, …) as Boolean facts, and their result as an
errno, a pointer outcome, a count, or a reference count. Functions whose
behaviour the model of sections 2–6 covers are given contracts over that
model directly (see the `Semantic` part).
-/

namespace AppArmor.C

/-- Caller-side assumptions named by the outline. -/
inductive Assume where
  /-- pointer arguments are non-NULL / refer to live objects -/
  | valid
  /-- the lock the function requires is held -/
  | locked
  /-- inside an RCU read section or label critical section -/
  | rcu
  /-- process context that may sleep -/
  | sleep
  /-- the caller holds the references it passes / owns the one it drops -/
  | ref
  /-- operates on the current task -/
  | current
  /-- called once at boot (init) -/
  | boot
  /-- indices, sizes and buffers within their bounds -/
  | bounds
  /-- release callback: the reference count reached zero -/
  | zero
  /-- called by the VFS, LSM or network framework as a hook / callback -/
  | hook
  /-- the audit data / perms the function reads are initialised -/
  | init
  deriving DecidableEq, Repr

/-- A call context: which assumptions hold. -/
abbrev Ctx := Assume → Bool

/-- All the named assumptions hold. -/
def needs (as : List Assume) (c : Ctx) : Prop := ∀ a ∈ as, c a = true

/-- One function contract. -/
structure Contract where
  name : String
  In : Type
  Out : Type
  pre : In → Prop
  post : In → Out → Prop

/-- Outcome of a function returning a pointer. -/
inductive PtrRes where
  | ok
  | null
  | err (e : Int)
  deriving DecidableEq, Repr

open Errno

/-- Negated errno membership. -/
def IsErr (codes : List Int) (r : Int) : Prop := ∃ e ∈ codes, r = -e

/-- Returns 0 or one of the listed negative errors. -/
def errno (n : String) (as : List Assume) (codes : List Int) : Contract :=
  { name := n, In := Ctx, Out := Int, pre := needs as,
    post := fun _ r => r = 0 ∨ IsErr codes r }

/-- Always returns 0. -/
def zero (n : String) (as : List Assume) : Contract :=
  { name := n, In := Ctx, Out := Int, pre := needs as, post := fun _ r => r = 0 }

/-- Returns a non-negative count (bytes, characters, a mask) or one of the
listed negative errors. -/
def count (n : String) (as : List Assume) (codes : List Int) : Contract :=
  { name := n, In := Ctx, Out := Int, pre := needs as,
    post := fun _ r => 0 ≤ r ∨ IsErr codes r }

/-- Returns a valid pointer, NULL when `nullOk`, or an `ERR_PTR` of one
of the listed errors. -/
def ptr (n : String) (as : List Assume) (codes : List Int) (nullOk : Bool := false) :
    Contract :=
  { name := n, In := Ctx, Out := PtrRes, pre := needs as,
    post := fun _ r => r = PtrRes.ok ∨ (nullOk = true ∧ r = PtrRes.null) ∨
      ∃ e ∈ codes, r = PtrRes.err (-e) }

/-- A side-effecting procedure with no result: only the precondition is
constrained (the effect is described in the outline and not observed). -/
def void (n : String) (as : List Assume) : Contract :=
  { name := n, In := Ctx, Out := Unit, pre := needs as, post := fun _ _ => True }

/-- A Boolean query whose truth is not modelled further. -/
def pred (n : String) (as : List Assume) : Contract :=
  { name := n, In := Ctx, Out := Bool, pre := needs as, post := fun _ _ => True }

/-- A get-reference helper: increments a live count of a non-NULL object
and returns the same object; NULL passes through. -/
def getRef (n : String) : Contract :=
  { name := n, In := Option Nat, Out := Option Nat,
    pre := fun x => x ≠ some 0,
    post := fun x y => y = x.map (· + 1) }

/-- A put-reference helper: decrements a non-NULL object's count and frees
it when the count reaches zero; NULL is a no-op. The output is the new
count and whether the object was freed. -/
def putRef (n : String) : Contract :=
  { name := n, In := Option Nat, Out := Option Nat × Bool,
    pre := fun x => x ≠ some 0,
    post := fun x y => match x with
      | none => y = (none, false)
      | some k => y = (some (k - 1), k == 1) }

/-- A release (kref) callback: invoked when the count is zero; frees. -/
def release (n : String) : Contract :=
  { name := n, In := Nat, Out := Bool, pre := fun k => k = 0,
    post := fun _ freed => freed = true }

/-- A string-returning table lookup whose result is one of `vals`. -/
def strIn (n : String) (as : List Assume) (vals : List String) : Contract :=
  { name := n, In := Ctx, Out := String, pre := needs as,
    post := fun _ r => r ∈ vals }

/-- A pure function of a natural input, specified by a model function. -/
def pureNat (n : String) (f : Nat → Nat) : Contract :=
  { name := n, In := Nat, Out := Nat, pre := fun _ => True,
    post := fun x y => y = f x }

/-- A pure Boolean function, specified by a model predicate. -/
def pureBool {α : Type} (n : String) (f : α → Bool) (as : α → Prop := fun _ => True) :
    Contract :=
  { name := n, In := α, Out := Bool, pre := as, post := fun x y => y = f x }

/-- A general contract. -/
def mk (n : String) (α β : Type) (pre : α → Prop) (post : α → β → Prop) : Contract :=
  { name := n, In := α, Out := β, pre := pre, post := post }

/-- A hook gated on confinement: an unconfined (or unmediated) subject
gets 0; otherwise the result is that of the underlying check. -/
def gated (n : String) : Contract :=
  { name := n, In := Bool × Int, Out := Int, pre := fun _ => True,
    post := fun (conf, chk) r => if conf then r = chk else r = 0 }

/-- A check over every profile of a label (or both sides of a pair):
succeeds iff every per-profile check succeeded; otherwise an error. -/
def allOf (n : String) : Contract :=
  { name := n, In := List Int, Out := Int, pre := fun _ => True,
    post := fun rs r => (r = 0 ↔ ∀ e ∈ rs, e = 0) ∧ (r = 0 ∨ r < 0) }

/-- A thin wrapper returning the result of the call it wraps. -/
def wraps (n : String) : Contract :=
  { name := n, In := Int, Out := Int, pre := fun _ => True,
    post := fun inner r => r = inner }

/-- An unpack step over the serialized policy: the extent is observed as
(read head, end). On failure the read head is restored; on success it has
advanced and stays within the extent. -/
def unpack (n : String) : Contract :=
  { name := n, In := Nat × Nat, Out := Bool × Nat,
    pre := fun (pos, e) => pos ≤ e,
    post := fun (pos, e) (ok, pos') =>
      (ok = false → pos' = pos) ∧ (ok = true → pos ≤ pos' ∧ pos' ≤ e) }

/-- A KUnit test case: run on the fixture built by the suite init; its
expectations are recorded by the framework, no result is returned. -/
def kunit (n : String) : Contract :=
  { name := n, In := Ctx, Out := Unit, pre := needs [Assume.init], post := fun _ _ => True }

/-! ## Non-vacuity of the shapes -/

/-- The trivial context meeting every assumption. -/
def allOk : Ctx := fun _ => true

theorem needs_allOk (as : List Assume) : needs as allOk := fun _ _ => rfl

theorem errno_satisfiable (n : String) (as : List Assume) (cs : List Int) :
    (errno n as cs).pre allOk ∧ (errno n as cs).post allOk (0 : Int) :=
  ⟨needs_allOk as, Or.inl rfl⟩

theorem getRef_satisfiable (n : String) :
    (getRef n).pre (some 1) ∧ (getRef n).post (some 1) (some 2) :=
  ⟨by simp [getRef], rfl⟩

theorem putRef_frees_last (n : String) :
    (putRef n).post (some 1) (some 0, true) := rfl

end AppArmor.C
