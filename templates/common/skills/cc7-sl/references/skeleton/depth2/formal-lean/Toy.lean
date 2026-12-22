import Toy.System.Session
import Toy.System.Frame
import Toy.Contracts.Session
import Toy.Contracts.Frame
import Toy.Contracts.Gate
import Toy.Oddities

namespace Toy
open Cleanroom

/-- Every contract, one per outline key. -/
def allContracts : List Contract :=
  [c_toy_new, p_toy_open, c_toy_poke, c_toy_len, c_toy_flush, c_toy_log,
   r_toy_gate, r_toy_check_lax, r_toy_reopen]

theorem total_count : allContracts.length = 9 := rfl

end Toy
