import Cleanroom
import MLDSA.Params
import MLDSA.System.Key

namespace MLDSA

/-! Specification functions used by the contracts (contract layer). -/

/-- A polynomial: 256 coefficients of 32 bits. -/
abbrev Poly := Fin 256 → UInt32
/-- A vector of polynomials; its count is its length. -/
abbrev Vec := List Poly

def Q : UInt32 := 8380417
def zeroPoly : Poly := fun _ => 0
def onePoly : Poly := fun _ => 1

/-! ### Constant-time helpers and modular arithmetic -/

/-- All ones when the top bit is set, zero otherwise. -/
def topMask (x : UInt32) : UInt32 := (0 : UInt32) - (x >>> 31)

/-- Bitwise selection: `a` where the mask is set, `b` elsewhere. -/
def ctSelect (m a b : UInt32) : UInt32 := (m &&& a) ||| ((~~~m) &&& b)

def reduceOnce (x : UInt32) : UInt32 :=
  let d := x - Q
  ctSelect (topMask d) x d

def modSub (a b : UInt32) : UInt32 := reduceOnce (Q + a - b)

def absSigned (x : UInt32) : UInt32 :=
  ctSelect (topMask x) (0 - x) x

def absModPrime (x : UInt32) : UInt32 :=
  ctSelect (topMask (x - 4190208)) x (Q - x)

def maximum (x y : UInt32) : UInt32 :=
  ctSelect (topMask (x - y)) y x

def reduceMontgomery (a : UInt64) : UInt32 :=
  let t : UInt64 := (a.toUInt32 * 4236238847).toUInt64
  let s : UInt64 := a + t * Q.toUInt64
  reduceOnce (s >>> 32).toUInt32

/-- The unsigned 32-bit reading of a signed value. -/
def toU32 (z : Int) : UInt32 := UInt32.ofNat (z % 4294967296).toNat

/-! ### Polynomials and vectors -/

def polyAdd (x : Poly × Poly) : Poly := fun i => reduceOnce (x.1 i + x.2 i)
def polySub (x : Poly × Poly) : Poly := fun i => modSub (x.1 i) (x.2 i)
def polyMult (x : Poly × Poly) : Poly :=
  fun i => reduceMontgomery ((x.1 i).toUInt64 * (x.2 i).toUInt64)

def polyEqual (x : Poly × Poly) : Int :=
  if decide (∀ i, x.1 i = x.2 i) then 1 else 0

def getP (v : Vec) (i : Nat) : Poly := v.getD i zeroPoly

def vecAdd (x : Vec × Vec) : Vec :=
  (List.range x.1.length).map fun i => polyAdd (getP x.1 i, getP x.2 i)
def vecSub (x : Vec × Vec) : Vec :=
  (List.range x.1.length).map fun i => polySub (getP x.1 i, getP x.2 i)

def vecEqual (x : Vec × Vec) : Int :=
  if decide (x.1.map List.ofFn = x.2.map List.ofFn) then 1 else 0

def vecZero (v : Vec) : Vec := v.map fun _ => zeroPoly

def vecMultScalar (x : Vec × Poly) : Vec := x.1.map fun p => polyMult (p, x.2)

/-- Matrix times vector: `(k, l, entries in row-major order, vector)`. -/
def matMulVec (x : Nat × Nat × Vec × Vec) : Vec :=
  (List.range x.1).map fun i =>
    (List.range x.2.1).foldl
      (fun acc j => polyAdd (acc, polyMult (getP x.2.2.1 (i * x.2.1 + j), getP x.2.2.2 j)))
      zeroPoly

def polyScale (p : Poly) : Poly := fun i => p i <<< 13

/-! ### Rounding and hints (key compression) -/

def power2Round (r : UInt32) : UInt32 × UInt32 :=
  let r1 := r >>> 13
  let r0 := r - (r1 <<< 13)
  let a0 := modSub r0 8192
  let a1 := r1 + 1
  if r0 > 4096 then (a1, a0) else (r1, r0)

def highBits (r g : UInt32) : UInt32 :=
  let t := (r + 127) >>> 7
  if g = 261888 then ((t * 1025 + 2097152) >>> 22) &&& 15
  else
    let v := (t * 11275 + 8388608) >>> 24
    if v > 43 then 0 else v

def decompose (r g : UInt32) : UInt32 × Int :=
  let r1 := highBits r g
  let r0 : Int := (r.toNat : Int) - (r1.toNat : Int) * 2 * (g.toNat : Int)
  (r1, if r0 > 4190208 then r0 - 8380417 else r0)

def lowBits (r g : UInt32) : Int := (decompose r g).2

def makeHint (ct0 cs2 g w : UInt32) : Int :=
  let rpz := modSub w cs2
  let r := reduceOnce (rpz + ct0)
  if highBits r g ≠ highBits rpz g then 1 else 0

def useHint (hint r g : UInt32) : UInt32 :=
  let d := decompose r g
  let r1 := d.1
  let r0 := d.2
  if hint = 0 then r1
  else if g = 261888 then
    (if r0 > 0 then (r1 + 1) &&& 15 else (r1 - 1) &&& 15)
  else if r0 > 0 then (if r1 = 43 then 0 else r1 + 1)
  else (if r1 = 0 then 43 else r1 - 1)

def polyPower2 (t : Poly) : Poly × Poly :=
  (fun i => (power2Round (t i)).1, fun i => (power2Round (t i)).2)
def vecPower2 (t : Vec) : Vec × Vec :=
  (t.map fun p => (polyPower2 p).1, t.map fun p => (polyPower2 p).2)

def polyHigh (x : Poly × UInt32) : Poly := fun i => highBits (x.1 i) x.2
def polyLow (x : Poly × UInt32) : Poly := fun i => toU32 (lowBits (x.1 i) x.2)
def polyMakeHint (x : Poly × Poly × Poly × UInt32) : Poly :=
  fun i => UInt32.ofNat (makeHint (x.1 i) (x.2.1 i) x.2.2.2 (x.2.2.1 i)).toNat
def polyUseHint (x : Poly × Poly × UInt32) : Poly :=
  fun i => useHint (x.1 i) (x.2.1 i) x.2.2

/-- Vector versions: the number of polynomials is the output's count `n`. -/
def vecHigh (x : Vec × UInt32 × Nat) : Vec :=
  (List.range x.2.2).map fun i => polyHigh (getP x.1 i, x.2.1)
def vecLow (x : Vec × UInt32 × Nat) : Vec :=
  (List.range x.2.2).map fun i => polyLow (getP x.1 i, x.2.1)
def vecMakeHint (x : Vec × Vec × Vec × UInt32 × Nat) : Vec :=
  (List.range x.2.2.2.2).map fun i =>
    polyMakeHint (getP x.1 i, getP x.2.1 i, getP x.2.2.1 i, x.2.2.2.1)
def vecUseHint (x : Vec × Vec × UInt32 × Nat) : Vec :=
  (List.range x.2.2.2).map fun i =>
    polyUseHint (getP x.1 i, getP x.2.1 i, x.2.2.1)

def polyMax (x : Poly × UInt32) : UInt32 :=
  (List.ofFn x.1).foldl (fun acc c => maximum acc (absModPrime c)) x.2
def polyMaxSigned (x : Poly × UInt32) : UInt32 :=
  (List.ofFn x.1).foldl (fun acc c => maximum acc (absSigned c)) x.2
def vecMax (v : Vec) : UInt32 := v.foldl (fun m p => polyMax (p, m)) 0
def vecMaxSigned (v : Vec) : UInt32 := v.foldl (fun m p => polyMaxSigned (p, m)) 0
def vecCountOnes (v : Vec) : UInt64 :=
  v.foldl (fun s p => (List.ofFn p).foldl (fun s c => s + c.toUInt64) s) 0

/-! ### Sampling helpers -/

def coeffThreeBytes (x : UInt8 × UInt8 × UInt8) : UInt32 × Int :=
  let v : UInt32 := x.1.toUInt32 ||| (x.2.1.toUInt32 <<< 8) |||
    ((x.2.2.toUInt32 &&& 0x7f) <<< 16)
  (v, if v < Q then 1 else 0)

def coeffNibble4 (n : UInt32) : Int × Option UInt32 :=
  if n < 9 then (1, some (modSub 4 n)) else (0, none)

def coeffNibble2 (n : UInt32) : Int × Option UInt32 :=
  if n < 15 then (1, some (modSub 2 (n - (5 : UInt32) * (((0x3335 : UInt32) * n) >>> 16)))) else (0, none)

/-! ### Four-lane signed reductions -/

abbrev Lanes := Fin 4 → Int

def reduceOnceSigned (l : Lanes) : Lanes := fun i => if l i < 0 then l i + 8380417 else l i
def reduceTwiceSigned (l : Lanes) : Lanes :=
  reduceOnceSigned (fun i => if l i < 0 then l i + 8380417 else l i)

/-! ### Bit packing -/

def packBits (w : Nat) (vals : List Nat) : Nat :=
  vals.foldr (fun v acc => v % 2 ^ w + acc * 2 ^ w) 0

def toBytes (n total : Nat) : List UInt8 :=
  List.ofFn (fun j : Fin total => UInt8.ofNat (n / 256 ^ j.val % 256))

def fromBytes (bs : List UInt8) : Nat := bs.foldr (fun b acc => b.toNat + acc * 256) 0

def encodeBytes (w size : Nat) (m : UInt32 → Nat) (p : Poly) : List UInt8 :=
  toBytes (packBits w (List.ofFn fun i => m (p i))) size

/-- Input: the polynomial and the room left in the packet. -/
def encodeSpec (w size : Nat) (m : UInt32 → Nat) (x : Poly × Nat) : Option (List UInt8) :=
  if x.2 < size then none else some (encodeBytes w size m x.1)

def EncodePre (w : Nat) (m : UInt32 → Nat) (x : Poly × Nat) : Prop :=
  ∀ i, m (x.1 i) < 2 ^ w

/-- Decoding: input the remaining bytes of the packet. -/
def decodeSpec (w size : Nat) (f : Nat → Option UInt32) (bs : List UInt8) :
    Option (Poly × List UInt8) :=
  if bs.length < size then none else
  let n := fromBytes (bs.take size)
  let fs : Fin 256 → Option UInt32 := fun i => f (n / 2 ^ (w * i.val) % 2 ^ w)
  if decide (∀ i, (fs i).isSome = true) then
    some ((fun i => (fs i).getD 0), bs.drop size)
  else none

def w1Bits (g : UInt32) : Nat := if g = 261888 then 4 else 6
def w1Size (g : UInt32) : Nat := if g = 261888 then 128 else 192

/-- `(vector, gamma2, length of the output buffer)`. -/
def w1Spec (x : Vec × UInt32 × Nat) : Option (List UInt8) :=
  if x.2.2 < x.1.length * w1Size x.2.1 then none
  else some (x.1.flatMap fun p => encodeBytes (w1Bits x.2.1) (w1Size x.2.1) (fun c => c.toNat) p)

def W1Pre (x : Vec × UInt32 × Nat) : Prop :=
  ∀ p ∈ x.1, ∀ i, (p i).toNat < 2 ^ w1Bits x.2.1

def nzIdx (p : Poly) : List UInt8 :=
  ((List.finRange 256).filter fun i => p i ≠ 0).map fun i => UInt8.ofNat i.val

/-- `(hint vector, omega, room left in the packet)`. -/
def hintEncSpec (x : Vec × Nat × Nat) : Option (List UInt8) :=
  if x.2.2 < x.2.1 + x.1.length then none
  else
    let idx := x.1.flatMap nzIdx
    let counts := (x.1.foldl (fun (acc : Nat × List UInt8) p =>
      (acc.1 + (nzIdx p).length, acc.2 ++ [UInt8.ofNat (acc.1 + (nzIdx p).length)])) (0, [])).2
    some (idx ++ List.replicate (x.2.1 - idx.length) 0 ++ counts)

def HintEncPre (x : Vec × Nat × Nat) : Prop :=
  (x.1.flatMap nzIdx).length ≤ x.2.1

/-- `(k, omega, remaining bytes)`. -/
def hintDecSpec (x : Nat × Nat × List UInt8) : Option (Vec × List UInt8) :=
  let k := x.1
  let ω := x.2.1
  let bs := x.2.2
  if bs.length < ω + k then none else
  let idx := bs.take ω
  let lim := (bs.drop ω).take k
  let step : Option (Nat × Vec) → Nat → Option (Nat × Vec) := fun st j =>
    match st with
    | none => none
    | some (prev, acc) =>
      let l := (lim.getD j 0).toNat
      if l < prev ∨ l > ω then none else
      let seg := (idx.drop prev).take (l - prev)
      if decide (seg.Pairwise (fun a b => a < b)) then
        some (l, acc ++ [(fun i => if seg.any (fun b => b.toNat == i.val) then (1 : UInt32) else 0 : Poly)])
      else none
  match (List.range k).foldl step (some (0, [])) with
  | none => none
  | some (last, polys) =>
    if (idx.drop last).any (· ≠ 0) then none else some (polys, bs.drop (ω + k))

/-! ### Keys -/

/-- A selection mask: the public-key bit and the private-key bit. -/
structure Selection where
  pubBit : Bool
  privBit : Bool

def Selection.keyPair (s : Selection) : Bool := s.pubBit || s.privBit

def pubOf : KeyContent → Option PubKey
  | .empty => none
  | .pubOnly pk => some pk
  | .pair pk _ => some pk

def privOf : KeyContent → Option PrivKey
  | .pair _ sk => some sk
  | _ => none

def keyHas (x : KeyState × Selection) : Int :=
  if x.2.keyPair then
    if (pubOf x.1.content).isNone then 0
    else if x.2.privBit && (privOf x.1.content).isNone then 0
    else 1
  else 0

def keyEqual (x : KeyState × KeyState × Selection) : Int :=
  let a := x.1
  let b := x.2.1
  let sel := x.2.2
  if a.variant ≠ b.variant then 0
  else if !sel.keyPair then 1
  else
    let pubCmp : Option Bool :=
      match sel.pubBit, pubOf a.content, pubOf b.content with
      | true, some p, some q => some (decide (p = q))
      | _, _, _ => none
    match pubCmp with
    | some false => 0
    | some true => 1
    | none =>
      match sel.privBit, privOf a.content, privOf b.content with
      | true, some p, some q => if p = q then 1 else 0
      | _, _, _ => 0

/-- A load or allocation refuses (result 0) when the key already holds the
component `p` speaks of. -/
def refusesIf (p : KeyContent → Prop) (k : KeyState) (r : Int) : Prop :=
  p k.content → r = 0

def AnySet (c : KeyContent) : Prop := c ≠ .empty
def HasPub (c : KeyContent) : Prop := pubOf c ≠ none
def HasPriv (c : KeyContent) : Prop := privOf c ≠ none

theorem refuses_binds {p : KeyContent → Prop} {α : Type} (key : α → KeyState)
    {a a' : α} (ha : ¬ p (key a).content) (ha' : p (key a').content) :
    Cleanroom.RelatesBinds (fun _ : α => True) (fun x r => refusesIf p (key x) r) :=
  ⟨a, 1, a', 0, trivial, fun h => absurd h ha, trivial, fun _ => rfl,
   fun h => absurd (h ha') (by decide)⟩

/-- The key's public part is the one generated from its private part. -/
def PairConsistent (v : Variant) : KeyContent → Prop
  | .pair pk sk => pk = derivePub v sk
  | _ => False

/-- P1 on a checked key: a pass means every private/public pair held is consistent. -/
def PassImpliesConsistent (k : KeyState) (r : Int) : Prop :=
  r = 1 → ∀ pk sk, k.content = .pair pk sk → pk = derivePub k.variant sk

def lambdaOf : Variant → Nat
  | .mldsa44 => 128
  | .mldsa65 => 192
  | .mldsa87 => 256

def categoryOf : Variant → Int
  | .mldsa44 => 2
  | .mldsa65 => 3
  | .mldsa87 => 5

def nameOf : Variant → String
  | .mldsa44 => "ML-DSA-44"
  | .mldsa65 => "ML-DSA-65"
  | .mldsa87 => "ML-DSA-87"

/-! ### Generic witnesses -/

theorem fun_ne {α β : Type} {f g : α → β} (a : α) (h : f a ≠ g a) : f ≠ g :=
  fun e => h (congrFun e a)

theorem ne_of_isSome {β : Type} {x y : Option β} (hx : x.isSome = false)
    (hy : y.isSome = true) : x ≠ y := by
  intro h
  subst h
  simp_all

theorem relates_binds_of {α β : Type} {pre : α → Prop} (spec : α → β) {a a' : α}
    (ha : pre a) (ha' : pre a') (hne : spec a ≠ spec a') :
    Cleanroom.RelatesBinds pre (fun x r => r = spec x) :=
  ⟨a, spec a, a', spec a', ha, rfl, ha', rfl, fun h => hne h⟩

end MLDSA
