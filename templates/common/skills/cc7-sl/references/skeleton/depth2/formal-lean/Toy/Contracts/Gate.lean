import Toy.System.Gate

namespace Toy
open Cleanroom

/-- A function-level model of the contract layer; it calls the decision. -/
def passes (x : Nat × Nat) : Prop := allowed x.1 x.2
def GateRel (x : Nat × Nat) (r : Int) : Prop := (passes x → r = 0) ∧ (¬ passes x → r < 0)
def r_toy_gate : Contract :=
  .relates 3 "toy_gate" (fun _ => True) GateRel
    ⟨(0, 0), 0, (1, 0), -1, trivial, ⟨fun _ => rfl, fun h => absurd (Nat.le_refl 0) h⟩, trivial,
      ⟨fun h => absurd h (by simp [passes, allowed]), fun _ => by decide⟩,
      fun h => absurd (h.2 (by simp [passes, allowed])) (by decide)⟩
/-- `implies`: `Q` is written with the decision function of the system layer. -/
theorem toy_gate_implies :
    Implies r_toy_gate (fun (x : Nat × Nat) (r : Int) => r = 0 → allowed x.1 x.2) :=
  ⟨fun x r _ h hr => Classical.byContradiction fun hne => by
      have := h.2 hne; omega,
   (1, 0), (0 : Int), trivial, fun h => absurd (h rfl) (by simp [allowed])⟩


end Toy
