import AppArmor.Contracts.All

/-!
# Idealizations

Properties the model assumes of things it does not model. Each is a
structure whose fields are the assumption; nothing in the model takes an
instance as an axiom. Each has a non-vacuity theorem (an instance exists)
and one home line in `IDEALIZATIONS.md`. They may be carried as
environment assumptions; they are never proofs about the code.
-/

namespace AppArmor.Ideal

open AppArmor AppArmor.C

/-- I1 — Compiled policy faithfulness: the compiled automaton and its
permission table compute, for every object, the permission set the model
attaches to the profile (`Profile.rules`). -/
structure CompiledPolicy where
  next : Nat → Nat → Nat
  start : Nat
  accept : Nat → Perms
  encode : Obj → List Nat
  rules : Obj → Perms
  faithful : ∀ o, accept (dfaRun next start (encode o)) = rules o

theorem I1_nonvacuous : Nonempty CompiledPolicy :=
  ⟨{ next := fun _ _ => 1, start := 1, accept := fun _ => {}, encode := fun _ => [],
     rules := fun _ => {}, faithful := fun _ => rfl }⟩

/-- I2 — Complete mediation: every access a confined task makes reaches
an LSM hook that asks the AppArmor decision. -/
structure CompleteMediation (Acc : Type) where
  hooked : Acc → Bool
  allHooked : ∀ a, hooked a = true

theorem I2_nonvacuous (Acc : Type) : Nonempty (CompleteMediation Acc) :=
  ⟨{ hooked := fun _ => true, allHooked := fun _ => rfl }⟩

/-- I3 — DAC first, then the hook: the kernel's final decision on an
access is the conjunction of DAC and the AppArmor decision (`Access`). -/
structure DacThenHook where
  kernelAllows : Bool → Label → Obj → Mask → Prop
  conj : ∀ d l o r, kernelAllows d l o r ↔ Access d l o r

theorem I3_nonvacuous : Nonempty DacThenHook :=
  ⟨{ kernelAllows := Access, conj := fun _ _ _ _ => Iff.rfl }⟩

/-- I4 — Newest-label resolution: at every decision a task's label is
resolved by name through the loaded store (replacement is seen by every
later decision; a removed name resolves to unconfined). -/
structure NewestLabel where
  store : Store
  resolveName : String → Profile
  newest : ∀ n, resolveName n = (store.lookup n).getD unconfinedProfile

theorem I4_nonvacuous : Nonempty NewestLabel :=
  ⟨{ store := [], resolveName := fun n => (Store.lookup [] n).getD unconfinedProfile,
     newest := fun _ => rfl }⟩

/-- I5 — Hat return secret: the code running in a hat cannot observe the
token held by the application. -/
structure HatSecret where
  token : Nat
  observable : Nat → Bool
  hidden : observable token = false

theorem I5_nonvacuous : Nonempty HatSecret :=
  ⟨{ token := 0, observable := fun _ => false, hidden := rfl }⟩

/-- I6 — Labelled networks: when packets are labelled, every host on the
network confines applications with the same policy. -/
structure CommonNetworkPolicy (Host : Type) where
  policyOf : Host → Store
  common : ∀ h₁ h₂, policyOf h₁ = policyOf h₂

theorem I6_nonvacuous (Host : Type) : Nonempty (CommonNetworkPolicy Host) :=
  ⟨{ policyOf := fun _ => [], common := fun _ _ => rfl }⟩

end AppArmor.Ideal
