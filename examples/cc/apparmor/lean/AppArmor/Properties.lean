import AppArmor.Lifecycle

/-!
# Section 6 — Intended security properties

Each numbered property of the architecture, stated over the model of
sections 2–5 and proved there. The documented limits (complain mode,
no revocation, targeted deployment) are stated as definitions.
-/

namespace AppArmor

/-! ## P1 Mandatory confinement -/

/-- The decision is a function of the label, the object and the request
only: the task has no input by which to override it. -/
theorem p1_mandatory {dac : Bool} {l : Label} {o : Obj} {req : Mask}
    (h : Access dac l o req) : LabelAllows l o req := h.2

/-! ## P2 Default deny, deny precedence -/

theorem p2_default_deny (p : Profile) (o : Obj) (req : Mask) (i : Nat)
    (hm : p.mode = Mode.enforce) (hr : req i = true)
    (ha : (p.rules o).allow i = false) : ¬ ProfileAllows p o req := by
  unfold ProfileAllows; rw [hm]
  intro hn; apply hn
  exact ⟨i, by simp [Perms.denied, hr, ha]⟩

theorem p2_deny_precedence (p : Profile) (o : Obj) (req : Mask) (i : Nat)
    (hm : p.mode = Mode.enforce) (hr : req i = true)
    (hd : (p.rules o).deny i = true) : ¬ ProfileAllows p o req := by
  unfold ProfileAllows; rw [hm]
  intro hn; apply hn
  exact ⟨i, by simp [Perms.denied, hr, hd]⟩

/-! ## P3 Restriction only of DAC; capability masking; rlimits lower -/

theorem p3_never_beyond_dac {l : Label} {o : Obj} {req : Mask} :
    ¬ Access false l o req := by
  intro h; exact Bool.false_ne_true h.1

/-- Capability rules mask the task's effective set. -/
def maskCaps (task : Mask) (l : Label) : Mask :=
  fun c => task c && l.all (fun p => !p.confined || p.caps c)

theorem p3_caps_never_raise (task : Mask) (l : Label) :
    Mask.Sub (maskCaps task l) task := by
  intro c h; simp [maskCaps] at h; exact h.1

/-- The new hard limit under a profile's rlimit rule. -/
def lowerHard (old : Nat) (pol : Option Nat) : Nat :=
  match pol with
  | none => old
  | some h => Nat.min old h

theorem p3_rlimit_lowers (old : Nat) (pol : Option Nat) : lowerHard old pol ≤ old := by
  cases pol <;> simp [lowerHard, Nat.min_le_left]

/-- Applying every profile of a stack: resource bounds take the lowest. -/
def stackHard (old : Nat) (l : Label) (r : Nat) : Nat :=
  l.foldl (fun acc p => lowerHard acc (p.rlimit r)) old

theorem p5_stack_hard_lowers (old : Nat) (l : Label) (r : Nat) :
    stackHard old l r ≤ old := by
  unfold stackHard
  induction l generalizing old with
  | nil => exact Nat.le_refl _
  | cons p ps ih =>
    simp only [List.foldl]
    exact Nat.le_trans (ih _) (p3_rlimit_lowers _ _)

/-! ## P4 Root is still restricted -/

/-- A capability use: DAC/capability check first, then every confining
profile of the label must grant the capability. Being root does not enter
the AppArmor part. -/
def CapAllowed (dacCap : Bool) (l : Label) (cap : Nat) : Prop :=
  dacCap = true ∧ ∀ p ∈ l, p.confined = true → p.caps cap = true

theorem p4_root_restricted (l : Label) (cap : Nat) (p : Profile) (hp : p ∈ l)
    (hc : p.confined = true) (hn : p.caps cap = false) :
    ¬ CapAllowed true l cap := by
  intro ⟨_, h⟩
  rw [h p hp hc] at hn
  exact Bool.noConfusion hn

/-! ## P5 Stacking is an intersection -/

theorem p5_stack_intersection (l₁ l₂ : Label) (o : Obj) (req : Mask) :
    LabelAllows (l₁ ++ l₂) o req ↔ LabelAllows l₁ o req ∧ LabelAllows l₂ o req := by
  unfold LabelAllows
  constructor
  · intro h
    exact ⟨fun p hp => h p (List.mem_append_left _ hp),
           fun p hp => h p (List.mem_append_right _ hp)⟩
  · intro ⟨h₁, h₂⟩ p hp
    rcases List.mem_append.mp hp with h | h
    · exact h₁ p h
    · exact h₂ p h

theorem p5_stack_never_more_permissive (p : Profile) (l : Label) (o : Obj) (req : Mask)
    (h : LabelAllows (p :: l) o req) : LabelAllows l o req :=
  fun q hq => h q (List.mem_cons_of_mem _ hq)

theorem p5_scrub_if_any (l₁ : Label) (rest : List ExecResult)
    (l : Label) (sc : Bool)
    (h : execStack (ExecResult.ok l₁ true :: rest) = ExecResult.ok l sc) :
    sc = true := by
  unfold execStack at h
  simp only [List.foldr] at h
  generalize List.foldr _ _ rest = acc at h
  cases acc with
  | fail e => cases h
  | ok l₂ s₂ => cases h; simp

/-! ## P6 Controlled domain transitions -/

theorem p6_missing_target_fails (cur : Profile) (lookup : String → Option Profile)
    (t : String) (sc : Bool) (h : lookup t = none) :
    execStep cur { mode := XMode.discrete, fallback := none, scrub := sc } lookup t
      = .fail (-Errno.EACCES) := by
  simp [execStep, h]

theorem p6_stack_any_fail (e : Int) (rest : List ExecResult) :
    execStack (ExecResult.fail e :: rest) = .fail e := by
  simp [execStack]

theorem p6_no_unique_match_denied (p q : Profile) (r : List Profile) :
    bestMatch (p :: q :: r) = .error (-Errno.EACCES) := rfl

theorem p6_nnp_only_narrowing (cur new : Label) (h : NnpAllows true cur new) :
    Narrows cur new := by
  rcases h with h | h
  · exact absurd h Bool.noConfusion
  · exact h

theorem p6_nnp_allows_stacking (cur extra : Label) : NnpAllows true cur (cur ++ extra) :=
  Or.inr (stack_narrows cur extra)

/-! ## P7 Mutual authorisation -/

theorem p7_cross_needs_both (a b : Label) (r : CrossReq) (h : CrossCheck a b r) :
    LabelAllows a (peerObj b) r.active ∧ LabelAllows b (peerObj a) r.passive := h

/-! ## P8 Link safety -/

/-- A new hard link carries a subset of the target's permissions and the
exact same execute permission. -/
def LinkOk (target link : Mask) (execBits : Mask) : Prop :=
  Mask.Sub link target ∧ ∀ i, execBits i = true → link i = target i

theorem p8_link_no_widen (t l x : Mask) (h : LinkOk t l x) : Mask.Sub l t := h.1

/-! ## P9 Environment sanitisation -/

theorem p9_scrub_removes (env : List String) (v : String) (hv : dangerousVar v = true) :
    v ∉ execEnv true env := by
  intro hm
  have := execEnv_scrub_clean env v hm
  rw [hv] at this
  exact Bool.noConfusion this

/-! ## P10 Administrative separation -/

/-- A policy operation on namespace `ns` succeeds only for a manager. -/
def PolicyOp (caps : AdminCaps) (ns : String) (s : Store) (op : Store → Store) :
    Except Int Store :=
  if caps ns then .ok (op s) else .error (-Errno.EPERM)

theorem p10_needs_admin (caps : AdminCaps) (ns : String) (s : Store)
    (op : Store → Store) (s' : Store) (h : PolicyOp caps ns s op = .ok s') :
    MayManage caps ns := by
  unfold PolicyOp at h
  unfold MayManage
  cases hc : caps ns
  · rw [hc] at h; cases h
  · rfl

/-- Per-namespace stores: an operation on one namespace leaves the others. -/
def updateNs (stores : String → Store) (ns : String) (s : Store) : String → Store :=
  fun n => if n = ns then s else stores n

theorem p10_other_ns_unchanged (stores : String → Store) (ns n : String) (s : Store)
    (h : n ≠ ns) : updateNs stores ns s n = stores n := by
  simp [updateNs, h]

/-! ## P11 Accountability -/

/-- When is a requested bit logged by a profile. -/
def Logged (p : Profile) (o : Obj) (req : Mask) (i : Nat) : Prop :=
  req i = true ∧
  (((p.rules o).audit i = true) ∨
   (((p.rules o).denied req i = true) ∧
     (p.mode = Mode.complain ∨
      ((p.mode = Mode.enforce ∨ p.mode = Mode.kill) ∧ (p.rules o).quiet i = false))))

theorem p11_enforce_denial_logged (p : Profile) (o : Obj) (req : Mask) (i : Nat)
    (hm : p.mode = Mode.enforce) (hd : (p.rules o).denied req i = true)
    (hq : (p.rules o).quiet i = false) : Logged p o req i := by
  refine ⟨?_, Or.inr ⟨hd, Or.inr ⟨Or.inl hm, hq⟩⟩⟩
  simp [Perms.denied] at hd; exact hd.1

theorem p11_complain_logs (p : Profile) (o : Obj) (req : Mask) (i : Nat)
    (hm : p.mode = Mode.complain) (hd : (p.rules o).denied req i = true) :
    Logged p o req i := by
  refine ⟨?_, Or.inr ⟨hd, Or.inl hm⟩⟩
  simp [Perms.denied] at hd; exact hd.1

/-! ## P12 Minimal impact on unconfined tasks -/

theorem p12_unconfined_allows (ns : String) (o : Obj) (req : Mask) :
    LabelAllows [unconfinedProfile ns] o req := by
  intro p hp
  simp at hp; subst hp
  simp [ProfileAllows, unconfinedProfile]

theorem p12_unconfined_only_dac (ns : String) (dac : Bool) (o : Obj) (req : Mask) :
    Access dac [unconfinedProfile ns] o req ↔ dac = true :=
  ⟨fun h => h.1, fun h => ⟨h, p12_unconfined_allows ns o req⟩⟩

/-! ## Documented limits (not guarantees) -/

theorem limit_complain_allows_all (p : Profile) (o : Obj) (req : Mask)
    (hm : p.mode = Mode.complain) : ProfileAllows p o req := by
  simp [ProfileAllows, hm]

/-- No revocation: an open object keeps the label it was opened under
until a revalidation point; replacement alone does not touch it. -/
def openLabelAfterReplace (opened : Label) (_new : Profile) : Label := opened

theorem limit_no_revocation (opened : Label) (p : Profile) :
    openLabelAfterReplace opened p = opened := rfl

end AppArmor
