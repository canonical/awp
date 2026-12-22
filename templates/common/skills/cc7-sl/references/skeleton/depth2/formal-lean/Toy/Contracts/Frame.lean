import Toy.System.Frame

namespace Toy
open Cleanroom

def c_toy_len : Contract :=
  .functional 2 "toy_len" frameLen ⟨[], [0], by decide⟩

-- `differs`, against a decision: "returns 0 when the claimed length is at least the frame length"
def LaxRel (x : List Nat × Nat) (r : Int) : Prop :=
  (frameLen x.1 ≤ x.2 → r = 0) ∧ (x.2 < frameLen x.1 → r < 0)
def r_toy_check_lax : Contract :=
  .relates 2 "toy_check_lax" (fun _ => True) LaxRel
    ⟨([], 4), 0, ([], 3), -1, trivial, ⟨fun _ => rfl, fun h => absurd h (by decide)⟩, trivial,
      ⟨fun h => absurd h (by decide), fun _ => by decide⟩,
      fun h => absurd (h.2 (by decide)) (by decide)⟩
theorem toy_check_lax_differs :
    Differs r_toy_check_lax (fun (x : List Nat × Nat) (r : Int) => r = 0 → x.2 = frameLen x.1) :=
  ⟨([], 5), (0 : Int), trivial, ⟨fun _ => rfl, fun h => absurd h (by decide)⟩,
   fun h => absurd (h rfl) (by decide)⟩

end Toy
