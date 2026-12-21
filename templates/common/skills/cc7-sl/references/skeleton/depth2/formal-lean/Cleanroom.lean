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

/-- A relation that reads its input: a result admitted for one input is
refused for another input that has a result. -/
def RelatesBinds {α β : Type} (pre : α → Prop) (post : α → β → Prop) : Prop :=
  ∃ a b a' b', pre a ∧ post a b ∧ pre a' ∧ post a' b' ∧ ¬ post a' b

/-- A call relation that says more than its action set: it refuses a run the
action set allows, or a result admitted for one call is refused for another. -/
def PerformsBinds (S : System) {α β : Type} (acts : S.Action → Prop)
    (pre : α → S.State → Prop) (rel : α → S.State → S.State → β → Prop) : Prop :=
  (∃ i s s', Reachable S s ∧ pre i s ∧ Steps S acts s s' ∧ ∀ r, ¬ rel i s s' r) ∨
  (∃ i s s' r i' t t' r', Reachable S s ∧ pre i s ∧ rel i s s' r ∧
     Reachable S t ∧ pre i' t ∧ rel i' t t' r' ∧ ¬ rel i' t t' r)


inductive Form
  | establishes | refines | writes | functional | codes | opaque | relates | performs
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
  | relates     (component : Nat) (name : String) {α β : Type}
                (pre : α → Prop) (post : α → β → Prop)
                (binds : RelatesBinds pre post)
  | performs    (component : Nat) (name : String) (S : System) {α β : Type}
                (acts : S.Action → Prop)
                (pre : α → S.State → Prop)
                (rel : α → S.State → S.State → β → Prop)
                (sound : ∀ i s s' r, Reachable S s → pre i s → rel i s s' r → Steps S acts s s')
                (narrows : ∃ a, ¬ acts a)
                (sat : ∃ i s s' r, Reachable S s ∧ pre i s ∧ rel i s s' r)
                (binds : PerformsBinds S acts pre rel)

def Contract.form : Contract → Form
  | .establishes .. => .establishes
  | .refines .. => .refines
  | .writes .. => .writes
  | .functional .. => .functional
  | .codes .. => .codes
  | .opaque .. => .opaque
  | .relates .. => .relates
  | .performs .. => .performs

def Contract.component : Contract → Nat
  | .establishes c .. => c
  | .refines c .. => c
  | .writes c .. => c
  | .functional c .. => c
  | .codes c .. => c
  | .opaque c .. => c
  | .relates c .. => c
  | .performs c .. => c

def Contract.name : Contract → String
  | .establishes _ n .. => n
  | .refines _ n .. => n
  | .writes _ n .. => n
  | .functional _ n .. => n
  | .codes _ n .. => n
  | .opaque _ n => n
  | .relates _ n .. => n
  | .performs _ n .. => n

/-- The system a contract is a member of, if any. -/
def Contract.system : Contract → Option System
  | .establishes _ _ S .. => some S
  | .refines _ _ S .. => some S
  | .writes _ _ S .. => some S
  | .performs _ _ S .. => some S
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

/-- The meaning of the two forms of depth format 2: what step 3 transcribes.
A `performs` call always refines its action set; its relation holds under `pre`. -/
def RelatesCall {α β : Type} (pre : α → Prop) (post : α → β → Prop)
    (input : α) (output : β) : Prop :=
  pre input → post input output

def PerformsCall (S : System) {α β : Type} (acts : S.Action → Prop)
    (pre : α → S.State → Prop) (rel : α → S.State → S.State → β → Prop)
    (input : α) (s s' : S.State) (ret : β) : Prop :=
  Steps S acts s s' ∧ (pre input s → rel input s s' ret)

theorem performs_preserves {S : System} {α β : Type} {P : S.State → Prop}
    {acts : S.Action → Prop} {pre : α → S.State → Prop}
    {rel : α → S.State → S.State → β → Prop} {i : α} {s s' : S.State} {r : β} :
    Invariant S P → Reachable S s → PerformsCall S acts pre rel i s s' r → P s' :=
  fun hinv hr hc => hinv s' (steps_reachable hr hc.1)

/-- What a contract takes and gives, for the three forms that relate a result
to an input. For the other forms `Pre` is `False`: nothing follows from them
and nothing differs from them. -/
def Contract.In : Contract → Type
  | .functional _ _ (α := α) .. => α
  | .relates _ _ (α := α) .. => α
  | .performs _ _ S (α := α) .. => α × S.State
  | _ => Unit

def Contract.Out : Contract → Type
  | .functional _ _ (β := β) .. => β
  | .relates _ _ (β := β) .. => β
  | .performs _ _ S (β := β) .. => S.State × β
  | _ => Unit

def Contract.Pre : (c : Contract) → c.In → Prop
  | .functional .., _ => True
  | .relates _ _ pre _ _, a => pre a
  | .performs _ _ S _ pre _ _ _ _ _, x => Reachable S x.2 ∧ pre x.1 x.2
  | .establishes .., _ => False
  | .refines .., _ => False
  | .writes .., _ => False
  | .codes .., _ => False
  | .opaque .., _ => False

def Contract.Post : (c : Contract) → c.In → c.Out → Prop
  | .functional _ _ spec _, a, b => b = spec a
  | .relates _ _ _ post _, a, b => post a b
  | .performs _ _ S acts _ rel _ _ _ _, x, y => Steps S acts x.2 y.1 ∧ rel x.1 x.2 y.1 y.2
  | .establishes .., _, _ => True
  | .refines .., _, _ => True
  | .writes .., _, _ => True
  | .codes .., _, _ => True
  | .opaque .., _, _ => True

/-- Every outcome the contract admits satisfies `Q`, and `Q` refuses some
outcome of an admitted input. -/
def Implies (c : Contract) (Q : c.In → c.Out → Prop) : Prop :=
  (∀ x y, c.Pre x → c.Post x y → Q x y) ∧ ∃ x y, c.Pre x ∧ ¬ Q x y

/-- The contract admits an outcome that `Q` refuses. -/
def Differs (c : Contract) (Q : c.In → c.Out → Prop) : Prop :=
  ∃ x y, c.Pre x ∧ c.Post x y ∧ ¬ Q x y

/-- An assumption on an input of a system: some value satisfies it, and some
value does not. -/
def Assumes {E : Type} (A : E → Prop) : Prop := (∃ e, A e) ∧ ∃ e, ¬ A e

end Cleanroom
