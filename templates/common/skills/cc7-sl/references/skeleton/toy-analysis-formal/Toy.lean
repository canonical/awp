namespace Toy

/-- the abstract checksum (idealization I1) -/
opaque crcOracle : List UInt8 → UInt32

def crcSpec (bs : List UInt8) : UInt32 := crcOracle bs

def accept (bs : List UInt8) (want : UInt32) : Bool :=
  bs.length ≤ 64 && crcSpec bs == want

theorem accept_sound (bs : List UInt8) (want : UInt32) :
    accept bs want = true → bs.length ≤ 64 := by
  intro h
  simp [accept] at h
  exact h.1

end Toy
