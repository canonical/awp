import AppArmor.Structure

/-!
# Section 4 — Identity and trust model

Subjects are identified by their label; objects by path (files), by the
label they were opened under (open descriptors) or by peer label (ptrace,
signal, D-Bus, Unix). Policy change needs the MAC administration
capability in the affected namespace; namespaces form a tree with
visibility from parent to descendants. Ptrace and signal mediation are
mutual-consent cross-checks.
-/

namespace AppArmor

/-- The name of a label, as used in peer rules. -/
def labelName (l : Label) : String := stackName (l.map Profile.name)

/-- Peer object key for a cross-task rule. -/
def peerObj (l : Label) : Obj := labelName l

/-! ## Namespace tree -/

/-- A namespace tree as a parent map, root has no parent. -/
structure NsTree where
  parent : String → Option String

/-- `a` is an ancestor of or equal to `d`, within `fuel` steps. -/
def NsTree.Above (t : NsTree) : Nat → String → String → Prop
  | 0, a, d => a = d
  | n + 1, a, d => a = d ∨ ∃ p, t.parent d = some p ∧ t.Above n a p

/-- A parent can see its descendants. -/
def NsTree.Sees (t : NsTree) (viewer target : String) : Prop :=
  ∃ n, t.Above n viewer target

theorem NsTree.sees_self (t : NsTree) (a : String) : t.Sees a a :=
  ⟨0, rfl⟩

theorem NsTree.sees_child (t : NsTree) {a c : String}
    (h : t.parent c = some a) : t.Sees a c :=
  ⟨1, Or.inr ⟨a, h, rfl⟩⟩

/-- Holding the MAC administration capability, per namespace. -/
abbrev AdminCaps := String → Bool

/-- Who may change policy: loading, replacing and removing in `ns`
needs the MAC administration capability within `ns`. -/
def MayManage (caps : AdminCaps) (ns : String) : Prop := caps ns = true

/-! ## Mutual consent -/

/-- Permission bit carried by an active ptrace/signal request and the
matching passive bit on the target side. -/
structure CrossReq where
  active : Mask
  passive : Mask

/-- Cross-check: every profile of the initiator grants the operation
towards the target's label, and every profile of the target grants the
matching passive permission towards the initiator's label. -/
def CrossCheck (init target : Label) (r : CrossReq) : Prop :=
  LabelAllows init (peerObj target) r.active ∧
  LabelAllows target (peerObj init) r.passive

/-- Profile change by a task: unconfined tasks may enter any loaded
profile; a confined task needs a profile-change rule in every profile of
its stack. -/
def MayChangeProfile (cur : Label) (loaded : String → Bool) (target : String) : Prop :=
  loaded target = true ∧
  (Unconfined cur ∨ ∀ p ∈ cur, p.changeTo target = true)

theorem unconfined_may_change (cur : Label) (loaded : String → Bool) (t : String)
    (hu : Unconfined cur) (hl : loaded t = true) : MayChangeProfile cur loaded t :=
  ⟨hl, Or.inl hu⟩

/-- Known boundary weakness of the documentation: stacking may cross at
most one namespace boundary. -/
def StackCrossesAtMostOne (l : Label) : Prop :=
  (l.map Profile.ns).eraseDups.length ≤ 2

end AppArmor
