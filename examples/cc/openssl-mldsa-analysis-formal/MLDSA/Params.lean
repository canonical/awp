import Cleanroom

namespace MLDSA

/-- The three algorithm variants (C3 holds their constants). -/
inductive Variant
  | mldsa44
  | mldsa65
  | mldsa87
  deriving DecidableEq

/-- The shape constants of a parameter set: vectors of size `k` or `l`,
a matrix of `k` times `l`. -/
structure Params where
  k : Nat
  l : Nat

/-- The parameter table (C3): `(k, l)` is (4,4), (6,5) or (8,7). -/
def params : Variant → Params
  | .mldsa44 => ⟨4, 4⟩
  | .mldsa65 => ⟨6, 5⟩
  | .mldsa87 => ⟨8, 7⟩

/-- Each polynomial has 256 values. -/
def polyLen : Nat := 256

end MLDSA
