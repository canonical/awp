import AppArmor.Contracts.Part1
import AppArmor.Contracts.Part2
import AppArmor.Contracts.Part3
import AppArmor.Contracts.Part4
import AppArmor.Contracts.Part5
import AppArmor.Contracts.Part6
import AppArmor.Contracts.Part7

/-!
# Contracts — the full list

One `Contract` per key of `fun` in `outline.json`, in outline order.
-/

namespace AppArmor.C

def allContracts : List Contract :=
  part1 ++ part2 ++ part3 ++ part4 ++ part5 ++ part6 ++ part7

theorem total_count : allContracts.length = 745 := by
  simp only [allContracts, List.length_append, part1_count, part2_count, part3_count,
    part4_count, part5_count, part6_count, part7_count]

/-- The contract names, in outline order. -/
def allNames : List String := allContracts.map Contract.name

end AppArmor.C
