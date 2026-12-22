-- Appendix C of design/better-formal-model-for-cc-6.md, as compiled: over the
-- format-1 fixture skeleton/depth/formal-lean and the format-2 prelude
-- (tests/test_depth.py TestAppendices).
import Toy

namespace Toy
open Cleanroom

-- Toy/System/Gate.lean (system layer): a decision and an assumption guard behind two helpers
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

-- Toy/Contracts/Gate.lean (contract layer): a `relates` contract and its `implies` theorem
/-- A function-level model of the contract layer; it calls the decision. -/
def passes (x : Nat × Nat) : Prop := allowed x.1 x.2
def GateRel (x : Nat × Nat) (r : Int) : Prop := (passes x → r = 0) ∧ (¬ passes x → r < 0)
def r_toy_gate : Contract :=
  .relates 3 "toy_gate" (fun _ => True) GateRel
    ⟨(0, 0), 0, (1, 0), -1, trivial, ⟨fun _ => rfl, fun h => absurd (Nat.le_refl 0) h⟩, trivial,
      ⟨fun h => absurd h (by simp [passes, allowed]), fun _ => by decide⟩,
      fun h => absurd (h.2 (by simp [passes, allowed])) (by decide)⟩
/-- `implies`: `Q` is written with the decision function of the system layer. -/
theorem toy_gate_implies :
    Implies r_toy_gate (fun (x : Nat × Nat) (r : Int) => r = 0 → allowed x.1 x.2) :=
  ⟨fun x r _ h hr => Classical.byContradiction fun hne => by
      have := h.2 hne; omega,
   (1, 0), (0 : Int), trivial, fun h => absurd (h rfl) (by simp [allowed])⟩

-- contract layer, on the session system of `skeleton/depth/`
-- a `performs` member: when the result is 0, when it is -1, and what the state does
def OpenRel (_ : Unit) (s s' : St) (r : Option Int) : Prop :=
  (s.isOpen = false ∧ s' = { isOpen := true, opened := s.opened + 1 } ∧ r = some 0) ∨
  (s.isOpen = true ∧ s' = s ∧ r = some (-1))
def s0 : St := { isOpen := false, opened := 0 }
def s1 : St := { isOpen := true, opened := 1 }
theorem s0_reach : Reachable Session s0 := .init ⟨rfl, rfl⟩
theorem s1_reach : Reachable Session s1 :=
  Reachable.step (S := Session) (s := s0) (a := Act.openS) (s' := s1) s0_reach ⟨rfl, rfl⟩
def p_toy_open : Contract :=
  .performs 1 "toy_open" Session (fun a => a = Act.openS) (fun _ _ => True) OpenRel
    (by
      intro i s s' r _ _ h
      rcases h with ⟨h1, h2, _⟩ | ⟨_, h2, _⟩
      · exact .tail (.refl s) rfl ⟨h1, h2⟩
      · subst h2; exact .refl _)
    ⟨.closeS, fun h => nomatch h⟩
    ⟨(), s0, s1, some 0, s0_reach, trivial, .inl ⟨rfl, rfl, rfl⟩⟩
    (.inr ⟨(), s0, s1, some 0, (), s1, s1, some (-1), s0_reach, trivial, .inl ⟨rfl, rfl, rfl⟩,
      s1_reach, trivial, .inr ⟨rfl, rfl, rfl⟩,
      fun h => by rcases h with ⟨h, _, _⟩ | ⟨_, _, h⟩ <;> simp_all [s1]⟩)

-- `differs`, against a decision: "returns 0 when the claimed length is at least the frame length"
def LaxRel (x : List Nat × Nat) (r : Int) : Prop :=
  (frameLen x.1 ≤ x.2 → r = 0) ∧ (x.2 < frameLen x.1 → r < 0)
def r_toy_check_lax : Contract :=
  .relates 2 "toy_check_lax" (fun _ => True) LaxRel
    ⟨([], 4), 0, ([], 3), -1, trivial, ⟨fun _ => rfl, fun h => absurd h (by decide)⟩, trivial,
      ⟨fun h => absurd h (by decide), fun _ => by decide⟩,
      fun h => absurd (h.2 (by decide)) (by decide)⟩
theorem toy_check_lax_differs :
    Differs r_toy_check_lax (fun (x : List Nat × Nat) (r : Int) => r = 0 → x.2 = frameLen x.1) :=
  ⟨([], 5), (0 : Int), trivial, ⟨fun _ => rfl, fun h => absurd h (by decide)⟩,
   fun h => absurd (h rfl) (by decide)⟩

-- `differs`, against an invariant: the entry says "marks the session open and returns 0", with no
-- word of the count. No `performs` holds that relation (`reopen_not_sound`, Appendix E): it is a
-- `relates` over the state, and the key is no member.
def ReopenRel (x : Unit × St) (y : St × Int) : Prop :=
  y.1 = { isOpen := true, opened := x.2.opened } ∧ y.2 = 0
def r_toy_reopen : Contract :=
  .relates 1 "toy_reopen" (fun (x : Unit × St) => Reachable Session x.2) ReopenRel
    ⟨((), s0), ({ isOpen := true, opened := 0 }, 0), ((), s1), ({ isOpen := true, opened := 1 }, 0),
      s0_reach, ⟨rfl, rfl⟩, s1_reach, ⟨rfl, rfl⟩, fun h => by have := h.1; simp [s1] at this⟩
theorem toy_reopen_differs :
    Differs r_toy_reopen (fun (_ : Unit × St) (y : St × Int) => OpenedCounted y.1) :=
  ⟨((), s0), ({ isOpen := true, opened := 0 }, 0), s0_reach, ⟨rfl, rfl⟩,
   fun h => absurd (h rfl) (by decide)⟩

end Toy
