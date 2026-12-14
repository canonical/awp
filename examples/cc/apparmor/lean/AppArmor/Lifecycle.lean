import AppArmor.Identity

/-!
# Section 5 — Lifecycle and state

Module enable state, profile loading / replacement / removal on a policy
store, task confinement at exec (including fallback and stacking), the
application-directed transitions (profile change, stacking, hats), the
no-new-privileges restriction, open-object revalidation and namespace
lifetimes.
-/

namespace AppArmor

/-! ## Module -/

structure ModuleState where
  enabled : Bool
  loaded : List Profile

/-- With the module disabled or no policy loaded, only DAC decides. -/
def ModuleAccess (m : ModuleState) (dac : Bool) (l : Label) (o : Obj) (req : Mask) : Prop :=
  if m.enabled && !m.loaded.isEmpty then Access dac l o req else dac = true

/-! ## Policy store -/

abbrev Store := List Profile

def Store.lookup (s : Store) (n : String) : Option Profile :=
  List.find? (fun (p : Profile) => p.name == n) s

def Store.has (s : Store) (n : String) : Bool := (s.lookup n).isSome

/-- Loading by add fails when a profile of the same name exists. -/
def Store.add (s : Store) (p : Profile) : Except Int Store :=
  if s.has p.name then .error (-Errno.EEXIST) else .ok (p :: s)

/-- Loading by replace: the new profile takes the place of the old. -/
def Store.replace (s : Store) (p : Profile) : Store :=
  p :: s.filter (fun q => q.name != p.name)

/-- Removal. -/
def Store.remove (s : Store) (n : String) : Store :=
  s.filter (fun q => q.name != n)

theorem Store.add_dup_fails (s : Store) (p : Profile) (h : s.has p.name = true) :
    s.add p = .error (-Errno.EEXIST) := by
  simp [Store.add, h]

theorem Store.remove_not_has (s : Store) (n : String) :
    (s.remove n).has n = false := by
  unfold Store.has Store.lookup Store.remove
  rw [Option.isSome_eq_false_iff, Option.isNone_iff_eq_none, List.find?_eq_none]
  intro x hx
  simp [List.mem_filter] at hx
  simp [hx.2]

/-! ## Tasks -/

/-- A task: its label by profile names (tasks follow replacement by
name), and whether it has been detached to unconfined by removal. -/
structure Task where
  names : List String
  open_ : List (String × Label) := []

/-- The label a task uses at decision time: replacement is seen by name;
a removed profile name resolves to the unconfined profile. -/
def Task.resolve (s : Store) (t : Task) : Label :=
  t.names.map (fun n => (s.lookup n).getD (unconfinedProfile))

/-- Removal detaches: tasks under removed names become unconfined, and a
later reload does not re-attach (their names are rewritten). -/
def detach (n : String) (t : Task) : Task :=
  { t with names := t.names.map (fun m => if m == n then "unconfined" else m) }

theorem detach_no_reattach (n : String) (t : Task) (hn : n ≠ "unconfined") :
    n ∉ (detach n t).names := by
  simp only [detach, List.mem_map, not_exists, not_and]
  intro m _ h
  by_cases hm : m = n
  · subst hm; simp at h; exact hn h.symm
  · simp [hm] at h

/-! ## Exec transitions -/

/-- Result of an exec transition decision. -/
inductive ExecResult where
  | ok (l : Label) (scrub : Bool)
  | fail (err : Int)

/-- One exec decision for a single profile, given the target lookup.
A required target that is missing fails unless a fallback exists. -/
def execStep (cur : Profile) (q : XQual) (lookup : String → Option Profile)
    (target : String) : ExecResult :=
  let resolve : XMode → Option Label := fun m =>
    match m with
    | XMode.inherit => some [cur]
    | XMode.unconfined => some [unconfinedProfile cur.ns]
    | XMode.discrete => (lookup target).map (fun p => [p])
    | XMode.child => (lookup (childName cur.name target)).map (fun p => [p])
    | XMode.stack => (lookup target).map (fun p => [cur, p])
  match resolve q.mode with
  | some l => .ok l q.scrub
  | none =>
    match q.fallback with
    | none => .fail (-Errno.EACCES)
    | some fb =>
      match resolve fb with
      | some l => .ok l q.scrub
      | none => .fail (-Errno.EACCES)

/-- Attachment: no unique best match denies the exec. -/
def bestMatch (cands : List Profile) : Except Int (Option Profile) :=
  match cands with
  | [] => .ok none
  | [p] => .ok (some p)
  | _ => .error (-Errno.EACCES)

/-- An unconfined task attaches as a discrete transition with inherit
fallback. -/
def unconfinedExecQual : XQual :=
  { mode := XMode.discrete, fallback := some XMode.inherit, scrub := false }

/-- For a stacked task, each profile computes its step; any failure fails
the exec, and scrubbing is done if any profile asks for it. -/
def execStack (steps : List ExecResult) : ExecResult :=
  steps.foldr (fun s acc =>
    match s, acc with
    | .fail e, _ => .fail e
    | _, .fail e => .fail e
    | .ok l₁ s₁, .ok l₂ s₂ => .ok (l₁ ++ l₂) (s₁ || s₂)) (.ok [] false)

/-! ## No new privileges -/

/-- A transition provably narrows: every profile of the current
confinement is still in the new one (judged by profile set only). -/
def Narrows (cur new : Label) : Prop :=
  ∀ p ∈ cur, p.name ∈ new.map Profile.name

/-- Under no-new-privileges, only narrowing transitions are allowed. -/
def NnpAllows (nnp : Bool) (cur new : Label) : Prop :=
  nnp = false ∨ Narrows cur new

theorem stack_narrows (cur extra : Label) : Narrows cur (cur ++ extra) := by
  intro p hp
  simp only [List.map_append, List.mem_append, List.mem_map]
  exact Or.inl ⟨p, hp, rfl⟩

/-! ## Hats -/

/-- Hat state: previous (parent) label and the return secret. -/
structure HatState where
  current : Label
  previous : Option Label
  token : Nat

/-- Return to the parent only with the correct secret. -/
def hatReturn (s : HatState) (tok : Nat) : Except Int HatState :=
  if tok != s.token then .error (-Errno.EACCES) else
  match s.previous with
  | none => .ok s
  | some prev => .ok { current := prev, previous := none, token := 0 }

theorem hatReturn_wrong_token (s : HatState) (tok : Nat) (h : tok ≠ s.token) :
    hatReturn s tok = .error (-Errno.EACCES) := by
  simp [hatReturn, h]

/-! ## Open objects -/

/-- An open object keeps its opening label; later access revalidates
against the current label and the current name. -/
def Revalidate (cur : Label) (name : Obj) (req : Mask) : Prop :=
  LabelAllows cur name req

/-! ## Namespace lifetime -/

/-- When a namespace is removed, by lifetime setting. -/
def nsRemovable (lt : NsLifetime) (explicit noProfiles noTasks unused : Bool) : Bool :=
  match lt with
  | NsLifetime.persistent => explicit
  | NsLifetime.profiles => explicit || noProfiles
  | NsLifetime.tasks => explicit || noTasks
  | NsLifetime.inUse => explicit || unused

theorem persistent_only_explicit (a b c : Bool) :
    nsRemovable NsLifetime.persistent false a b c = false := rfl

/-! ## Stack modes -/

inductive ReportedMode where
  | single (m : Mode) | mixed
  deriving DecidableEq, Repr

def stackMode : Label → Option ReportedMode
  | [] => none
  | p :: ps =>
    if ps.all (fun q => q.mode == p.mode) then some (ReportedMode.single p.mode)
    else some ReportedMode.mixed

end AppArmor
