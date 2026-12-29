import Cleanroom
import MLDSA.Params

namespace MLDSA

/-- The outcome of a one-shot signing or verification call. -/
inductive CallOutcome
  | ok
  | error
  deriving DecidableEq

/-- A call through the digest-based entry points kept for backwards
compatibility: `digestName` is the optional digest name passed, `plain` the
outcome the one-shot call would have without it. A non-null digest name is an
error, since one-shot signing digests nothing first. -/
def legacyDigestCall (digestName : Option String) (plain : CallOutcome) : CallOutcome :=
  match digestName with
  | none => plain
  | some _ => .error

/-- P3: a legacy digest call with a non-null digest name never succeeds. -/
def NoDigestWithOneShot : Prop :=
  ∀ (d : String) (plain : CallOutcome), legacyDigestCall (some d) plain ≠ .ok

theorem no_digest_with_one_shot : NoDigestWithOneShot := by
  intro d plain h
  cases plain <;> simp [legacyDigestCall] at h

end MLDSA
