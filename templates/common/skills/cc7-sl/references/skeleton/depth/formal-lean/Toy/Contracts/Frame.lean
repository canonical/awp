import Toy.System.Frame

namespace Toy
open Cleanroom

def c_toy_len : Contract :=
  .functional 2 "toy_len" frameLen ⟨[], [0], by decide⟩

end Toy
