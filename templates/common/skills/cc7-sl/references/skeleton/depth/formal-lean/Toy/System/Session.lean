import Cleanroom

/-! The session table (C1): sections 2 and 5 of the architecture. -/
namespace Toy
open Cleanroom

structure St where
  isOpen : Bool
  opened : Nat

inductive Act
  | openS
  | closeS
  | poke
  deriving DecidableEq

def Session : System where
  State := St
  Action := Act
  init s := s.isOpen = false ∧ s.opened = 0
  step s a s' :=
    match a with
    | .openS => s.isOpen = false ∧ s' = { isOpen := true, opened := s.opened + 1 }
    | .closeS => s.isOpen = true ∧ s' = { s with isOpen := false }
    | .poke => s' = s

/-- P1: an open session has been counted. -/
def OpenedCounted (s : St) : Prop := s.isOpen = true → 1 ≤ s.opened

theorem opened_counted : Invariant Session OpenedCounted := by
  apply invariant_of_inductive
  refine ⟨?_, ?_⟩
  · intro s h _
    have h1 := h.1
    simp_all
  · intro s a s' hp hs
    cases a with
    | openS =>
      obtain ⟨_, rfl⟩ := hs
      intro _
      exact Nat.succ_le_succ (Nat.zero_le _)
    | closeS =>
      obtain ⟨_, rfl⟩ := hs
      intro h
      cases h
    | poke =>
      cases hs
      exact hp

theorem opened_counted_excludes : Excludes OpenedCounted :=
  ⟨{ isOpen := true, opened := 0 }, fun h => absurd (h rfl) (by decide)⟩

end Toy
