import Cleanroom
/-! The gate (C3): a decision and an assumption guard behind two helpers. -/

namespace Toy
open Cleanroom

/-- The decision, a named function: who may pass what. -/
def allowed (who what : Nat) : Prop := who ≤ what
/-- I1 (source A1): the transport delivers no frame longer than 1500 bytes. -/
def I1 (len : Nat) : Prop := len ≤ 1500
def check1 (who what len : Nat) : Prop := allowed who what ∧ I1 len
def check2 (who what len : Nat) : Prop := check1 who what len
inductive GateAct
  | pass (who what len : Nat) (intact : Bool)   -- `intact` stands for the checksum comparison
def gateStep (s : Option (Nat × Nat)) (a : GateAct) (s' : Option (Nat × Nat)) : Prop :=
  match a with
  | .pass who what len intact => check2 who what len ∧ s' = if intact then some (who, what) else s
def Gate : System where
  State := Option (Nat × Nat)
  Action := GateAct
  init s := s = none
  step := gateStep
/-- P4: what was last granted was allowed. -/
def Granted (s : Option (Nat × Nat)) : Prop := ∀ w x, s = some (w, x) → allowed w x
theorem gate_granted : Invariant Gate Granted := by
  apply invariant_of_inductive
  refine ⟨?_, ?_⟩
  · intro s h w x e
    cases h
    cases e
  · intro s a s' hp hs
    cases a with
    | pass who what len intact =>
      obtain ⟨h1, rfl⟩ := hs
      cases intact
      · exact hp
      · intro w x e
        cases e
        exact h1.1
theorem gate_granted_excludes : Excludes Granted :=
  ⟨some (1, 0), fun h => absurd (h 1 0 rfl) (by simp [allowed])⟩
theorem I1_assumes : Assumes I1 := ⟨⟨0, by simp [I1]⟩, ⟨1501, by simp [I1]⟩⟩
theorem I1_moves : Moves Gate (fun a => ∃ w x l i, a = GateAct.pass w x l i) :=
  ⟨none, GateAct.pass 0 0 0 true, some (0, 0), Reachable.init (S := Gate) rfl,
   ⟨0, 0, 0, true, rfl⟩, ⟨⟨Nat.le_refl 0, by simp [I1]⟩, rfl⟩⟩


end Toy
