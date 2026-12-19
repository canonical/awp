import Toy.System.Node

namespace Toy
open Cleanroom

theorem movesTrue : Moves Node (fun a => a = true) :=
  ⟨true, true, true, .init rfl, rfl, rfl, rfl⟩

theorem narrowsTrue : ∃ a : Node.Action, ¬ (a = true) :=
  ⟨false, fun h => Bool.noConfusion h⟩

end Toy
