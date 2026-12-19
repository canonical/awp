import Toy.System.Session

namespace Toy
open Cleanroom

def c_toy_new : Contract :=
  .establishes 1 "toy_new" Session .void ⟨{ isOpen := false, opened := 0 }, rfl, rfl⟩

def c_toy_open : Contract :=
  .refines 1 "toy_open" Session (fun a => a = Act.openS) (.among 0 [-1])
    ⟨{ isOpen := false, opened := 0 }, .openS, { isOpen := true, opened := 1 },
     .init ⟨rfl, rfl⟩, rfl, rfl, rfl⟩
    ⟨.closeS, fun h => nomatch h⟩

def c_toy_poke : Contract :=
  .writes 1 "toy_poke" Session .unbounded ⟨{ isOpen := false, opened := 0 }, rfl, rfl⟩

def c_toy_flush : Contract :=
  .codes 1 "toy_flush" 0 [-1]

def c_toy_log : Contract :=
  .opaque 1 "toy_log"

end Toy
