import AppArmor.DataModel

/-!
# Section 1 — Purpose and roles

AppArmor is a MAC extension working alongside DAC. Policy attaches to
programs, not users; a task is confined by one or more profiles; in the
targeted deployment every other task runs unconfined, under DAC alone.
-/

namespace AppArmor

/-- The roles the documentation describes. -/
inductive Role where
  | administrator
  | confinedTask
  | unconfinedTask
  | selfDirectingApp
  | policyAuthor
  | delegatedManager
  | trustedHelper
  | auditConsumer
  deriving DecidableEq, Repr

/-- The deployment models the documentation describes. -/
inductive Deployment where
  | targeted | totalSystem | roleBased | mlsStyle
  deriving DecidableEq, Repr

/-- A task is confined iff some profile of its label confines. -/
def Confined (l : Label) : Prop := ∃ p ∈ l, p.confined = true

/-- An unconfined task: every profile of its label is unconfined. -/
def Unconfined (l : Label) : Prop := ∀ p ∈ l, p.confined = false

theorem unconfined_label_unconfined (ns : String) :
    Unconfined [unconfinedProfile ns] := by
  intro p hp
  simp at hp
  subst hp
  rfl

theorem not_confined_of_unconfined {l : Label} (h : Unconfined l) :
    ¬ Confined l := by
  rintro ⟨p, hp, hc⟩
  rw [h p hp] at hc
  exact Bool.false_ne_true hc

end AppArmor
