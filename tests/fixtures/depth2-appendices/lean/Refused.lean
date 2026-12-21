-- Appendix E of design/better-formal-model-for-cc-6.md, as compiled: over the
-- format-1 fixture skeleton/depth/formal-lean and the format-2 prelude
-- (tests/test_depth.py TestAppendices).
import Toy.Examples

namespace Toy
open Cleanroom

def CheckRel (x : List Nat × Nat) (r : Int) : Prop :=
  (x.2 = frameLen x.1 → r = 0) ∧ (x.2 ≠ frameLen x.1 → r < 0)
def r_toy_check : Contract :=
  .relates 2 "toy_check" (fun _ => True) CheckRel
    ⟨([], 4), 0, ([], 5), -1, trivial, ⟨fun _ => rfl, fun h => absurd rfl h⟩, trivial,
      ⟨fun h => absurd h (by decide), fun _ => by decide⟩,
      fun h => absurd (h.2 (by decide)) (by decide)⟩

-- 1. the degenerate terms are refused
/-- a `performs` whose relation is only its `Steps` and one excluded result -/
theorem vac1_refused :
    ¬ PerformsBinds Session (fun a => a = Act.openS) (fun (_ : Unit) _ => True)
        (fun _ s s' (r : Option Int) => Steps Session (fun a => a = Act.openS) s s' ∧ r ≠ some 424242) := by
  intro h
  rcases h with ⟨i, s, s', _, _, hs, hn⟩ | ⟨i, s, s', r, i', t, t', r', _, _, h1, _, _, h2, hn⟩
  · exact hn none ⟨hs, by simp⟩
  · exact hn ⟨h2.1, h1.2⟩
/-- a relation that is only its `Steps`, from one state, with one result -/
theorem vac2_refused :
    ¬ PerformsBinds Session (fun a => a = Act.openS) (fun (_ : Unit) s => s = s0)
        (fun _ s s' (r : Option Int) => Steps Session (fun a => a = Act.openS) s s' ∧ r = some 0) := by
  intro h
  rcases h with ⟨i, s, s', _, _, hs, hn⟩ | ⟨i, s, s', r, i', t, t', r', _, _, h1, _, _, h2, hn⟩
  · exact hn (some 0) ⟨hs, rfl⟩
  · exact hn ⟨h2.1, h1.2⟩
/-- a `relates` that constrains one input point; a result set that does not read the input -/
theorem vac3_refused : ¬ RelatesBinds (fun b : Bool => b = true) (fun (_ : Bool) (_ : Unit) => True) := by
  intro ⟨_, _, _, _, _, _, _, _, hn⟩; exact hn trivial
theorem g_codes_not_relates :
    ¬ RelatesBinds (fun _ : Nat => True) (fun (_ : Nat) (b : Int) => b = 0 ∨ b = -1) := by
  intro ⟨_, _, _, _, _, h1, _, _, hn⟩; exact hn h1
/-- an `Implies` whose `Q` refuses nothing; an assumption every value satisfies -/
theorem vac4_refused : ¬ Implies r_toy_check (fun _ _ => True) := by
  intro ⟨_, _, _, _, hn⟩; exact hn trivial
theorem vac5_refused : ¬ Assumes (fun _ : Unit => True) := by
  intro ⟨_, _, hn⟩; exact hn trivial
/-- `Implies` and `Differs` have no proof for the five other forms -/
theorem g_no_implies_opaque (Q) : ¬ Implies c_toy_log Q := fun h => h.2.elim fun _ h => h.elim fun _ h => h.1
theorem g_no_differs_codes (Q) : ¬ Differs c_toy_flush Q := fun ⟨_, _, h, _⟩ => h
theorem g_no_differs_refines (Q) : ¬ Differs c_toy_open Q := fun ⟨_, _, h, _⟩ => h
/-- no `performs` holds the relation of `toy_reopen` (Appendix C): `sound` has no proof -/
theorem reopen_not_sound :
    ¬ ∀ (s s' : St) (r : Int), Reachable Session s →
        (s' = { isOpen := true, opened := s.opened } ∧ r = 0) → Steps Session (fun a => a = Act.openS) s s' := by
  intro h
  have hs := h s0 { isOpen := true, opened := 0 } 0 s0_reach ⟨rfl, rfl⟩
  exact absurd (opened_counted _ (steps_reachable s0_reach hs) rfl) (by decide)

-- 2. a member whose `pre` holds of one state cannot break an invariant from another
def NarrowPre (_ : Bool) (s : St) : Prop := s = s0
def NarrowRel (i : Bool) (s s' : St) (r : Option Int) : Prop :=
  s = s0 ∧ s' = s1 ∧ (i = true → r = some 0) ∧ (i = false → r = some 1)
def g_narrow : Contract :=
  .performs 1 "toy_open" Session (fun a => a = Act.openS) NarrowPre NarrowRel
    (by intro i s s' r _ _ h; obtain ⟨rfl, rfl, _⟩ := h
        exact .tail (.refl _) rfl ⟨rfl, rfl⟩)
    ⟨.closeS, fun h => nomatch h⟩
    ⟨true, s0, s1, some 0, s0_reach, rfl, rfl, rfl, fun _ => rfl, fun h => nomatch h⟩
    (.inr ⟨true, s0, s1, some 0, false, s0, s1, some 1, s0_reach, rfl,
      ⟨rfl, rfl, fun _ => rfl, fun h => nomatch h⟩, s0_reach, rfl,
      ⟨rfl, rfl, fun h => by simp at h, fun _ => rfl⟩,
      fun h => by have := h.2.2.2 rfl; simp at this⟩)
theorem g_narrow_cannot_break (i : Bool) (s' : St) (r : Option Int) :
    PerformsCall Session (fun a => a = Act.openS) NarrowPre NarrowRel i s1 s' r → OpenedCounted s' :=
  performs_preserves opened_counted s1_reach

-- 3. what the witnesses do not refuse: one state, one call, one result, when the relation says
-- more than its `Steps` (the run that does nothing is refused)
theorem one_binds : PerformsBinds Session (fun a => a = Act.openS) (fun (_ : Unit) s => s = s0)
    (fun _ _ s' (r : Option Int) => s' = s1 ∧ r = some 0) :=
  .inl ⟨(), s0, s0, s0_reach, rfl, .refl _, fun r h => by have := congrArg St.isOpen h.1; simp [s0, s1] at this⟩
/-- a member's `Implies` of its own invariant is free -/
theorem g_member_implies : Implies p_toy_open
    (fun (_ : Unit × St) (y : St × Option Int) => OpenedCounted y.1) :=
  ⟨fun x y hp hq => opened_counted y.1 (steps_reachable hp.1 hq.1),
   ((), s0), (({ isOpen := true, opened := 0 } : St), (none : Option Int)), ⟨s0_reach, trivial⟩,
   fun h => absurd (h rfl) (by decide)⟩

end Toy
