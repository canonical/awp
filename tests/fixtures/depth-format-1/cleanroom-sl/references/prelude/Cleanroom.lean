/-! The pinned prelude of the cleanroom model. Not edited by a model author. -/
namespace Cleanroom

structure System where
  State : Type
  Action : Type
  init : State → Prop
  step : State → Action → State → Prop

inductive Reachable (S : System) : S.State → Prop
  | init {s : S.State} : S.init s → Reachable S s
  | step {s : S.State} {a : S.Action} {s' : S.State} :
      Reachable S s → S.step s a s' → Reachable S s'

def Invariant (S : System) (P : S.State → Prop) : Prop :=
  ∀ s, Reachable S s → P s

def InductiveInv (S : System) (P : S.State → Prop) : Prop :=
  (∀ s, S.init s → P s) ∧ ∀ s a s', P s → S.step s a s' → P s'

theorem invariant_of_inductive {S : System} {P : S.State → Prop} :
    InductiveInv S P → Invariant S P := by
  intro h s hr
  induction hr with
  | init hi => exact h.1 _ hi
  | step _ hs ih => exact h.2 _ _ _ ih hs

def Excludes {σ : Type} (P : σ → Prop) : Prop := ∃ s, ¬ P s

/-- Some state satisfies `init`. -/
def Live (S : System) : Prop := ∃ s, S.init s

inductive Steps (S : System) (acts : S.Action → Prop) : S.State → S.State → Prop
  | refl (s : S.State) : Steps S acts s s
  | tail {s t u : S.State} {a : S.Action} :
      Steps S acts s t → acts a → S.step t a u → Steps S acts s u

def Moves (S : System) (acts : S.Action → Prop) : Prop :=
  ∃ s a s', Reachable S s ∧ acts a ∧ S.step s a s'

/-- What a contract says of the integer result of a call. `among` is not
empty by construction. -/
inductive Results
  | void
  | among (first : Int) (rest : List Int)
  | unbounded

def Results.admits : Results → Option Int → Prop
  | .void, r => r = none
  | .among c cs, r => ∃ v, r = some v ∧ (v = c ∨ v ∈ cs)
  | .unbounded, _ => True

inductive Form
  | establishes | refines | writes | functional | codes | opaque
  deriving DecidableEq, Repr

/-- One contract per function. Every form that says something carries the
witness that it does. -/
inductive Contract
  | establishes (component : Nat) (name : String) (S : System) (res : Results)
                (sat : Live S)
  | refines     (component : Nat) (name : String) (S : System)
                (acts : S.Action → Prop) (res : Results)
                (moves : Moves S acts) (narrows : ∃ a, ¬ acts a)
  | writes      (component : Nat) (name : String) (S : System) (res : Results)
                (sat : Live S)
  | functional  (component : Nat) (name : String) {α β : Type} (spec : α → β)
                (varies : ∃ a b, spec a ≠ spec b)
  | codes       (component : Nat) (name : String) (first : Int) (rest : List Int)
  | opaque      (component : Nat) (name : String)

def Contract.form : Contract → Form
  | .establishes .. => .establishes
  | .refines .. => .refines
  | .writes .. => .writes
  | .functional .. => .functional
  | .codes .. => .codes
  | .opaque .. => .opaque

def Contract.component : Contract → Nat
  | .establishes c .. => c
  | .refines c .. => c
  | .writes c .. => c
  | .functional c .. => c
  | .codes c .. => c
  | .opaque c .. => c

def Contract.name : Contract → String
  | .establishes _ n .. => n
  | .refines _ n .. => n
  | .writes _ n .. => n
  | .functional _ n .. => n
  | .codes _ n .. => n
  | .opaque _ n => n

/-- The system a contract is a member of, if any. -/
def Contract.system : Contract → Option System
  | .establishes _ _ S .. => some S
  | .refines _ _ S .. => some S
  | .writes _ _ S .. => some S
  | _ => none

/-- The meaning of the five forms that have one: what step 3 transcribes. -/
def InitCall (S : System) (res : Results) (post : S.State) (ret : Option Int) : Prop :=
  S.init post ∧ res.admits ret

def RefinesCall (S : System) (acts : S.Action → Prop) (res : Results)
    (pre post : S.State) (ret : Option Int) : Prop :=
  Steps S acts pre post ∧ res.admits ret

def WritesCall (S : System) (res : Results) (pre post : S.State) (ret : Option Int) : Prop :=
  RefinesCall S (fun _ => True) res pre post ret

def FunctionalCall {α β : Type} (spec : α → β) (input : α) (output : β) : Prop :=
  output = spec input

def CodesCall (first : Int) (rest : List Int) (ret : Option Int) : Prop :=
  (Results.among first rest).admits ret

theorem init_reachable {S : System} {res : Results} {post : S.State} {ret : Option Int} :
    InitCall S res post ret → Reachable S post :=
  fun h => Reachable.init h.1

theorem steps_reachable {S : System} {acts : S.Action → Prop} {s s' : S.State} :
    Reachable S s → Steps S acts s s' → Reachable S s' := by
  intro hr hs
  induction hs with
  | refl => exact hr
  | tail _ _ hstep ih => exact Reachable.step ih hstep

theorem call_preserves {S : System} {P : S.State → Prop} {acts : S.Action → Prop}
    {res : Results} {pre post : S.State} {ret : Option Int} :
    Invariant S P → Reachable S pre → RefinesCall S acts res pre post ret → P post :=
  fun hinv hr hc => hinv post (steps_reachable hr hc.1)

end Cleanroom
