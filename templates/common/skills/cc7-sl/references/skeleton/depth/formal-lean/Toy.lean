import Toy.System.Session
import Toy.System.Frame
import Toy.Contracts.Session
import Toy.Contracts.Frame
import Toy.Oddities

namespace Toy
open Cleanroom

/-- Every contract, one per outline key. -/
def allContracts : List Contract :=
  [c_toy_new, c_toy_open, c_toy_poke, c_toy_len, c_toy_flush, c_toy_log]

theorem total_count : allContracts.length = 6 := rfl

end Toy
