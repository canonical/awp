import Cleanroom

/-! The node (C3): one bit. -/
namespace Toy
open Cleanroom

def Node : System where
  State := Bool
  Action := Bool
  init s := s = true
  step _ a s' := a = true ∧ s' = true

/-- P1. -/
def P1Holds (s : Bool) : Prop := s = true

theorem p1_holds : Invariant Node P1Holds :=
  invariant_of_inductive ⟨fun _ h => h, fun _ _ _ _ h => h.2⟩

theorem p1_holds_excludes : Excludes P1Holds :=
  ⟨false, fun h => Bool.noConfusion h⟩

/-- P2. -/
theorem p2_holds : ∀ s, P1Holds s → Reachable Node s :=
  fun _ h => .init h

/-- P3. -/
theorem p3_holds : ∀ s, P1Holds s → Reachable Node s :=
  fun _ h => .init h

end Toy
