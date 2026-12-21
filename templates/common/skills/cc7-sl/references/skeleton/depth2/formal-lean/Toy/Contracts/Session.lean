import Toy.System.Session

namespace Toy
open Cleanroom

def c_toy_new : Contract :=
  .establishes 1 "toy_new" Session .void ⟨{ isOpen := false, opened := 0 }, rfl, rfl⟩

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

def c_toy_poke : Contract :=
  .writes 1 "toy_poke" Session .unbounded ⟨{ isOpen := false, opened := 0 }, rfl, rfl⟩

def c_toy_flush : Contract :=
  .codes 1 "toy_flush" 0 [-1]

def c_toy_log : Contract :=
  .opaque 1 "toy_log"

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
