import Cleanroom

/-! The frame codec (C2): section 2 of the architecture. -/
namespace Toy

/-- The length of a frame: its payload behind a four-byte header. -/
def frameLen (payload : List Nat) : Nat := payload.length + 4

/-- P2: a frame is never shorter than its header. -/
theorem frame_len_ge : ∀ (p : List Nat), 4 ≤ frameLen p := by
  intro p
  simp [frameLen]

end Toy
