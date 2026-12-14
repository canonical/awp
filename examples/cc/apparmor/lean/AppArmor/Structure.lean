import AppArmor.Purpose

/-!
# Section 3 — Structure

The kernel enforcement module (an LSM) maps each hook to a permission
request and decides it against the confining label. DAC runs before the
hook. File mediation is path based with DAC ownership as a secondary
condition. Network rules split into socket mediation, packet labelling and
packet mediation. Stacking combines profiles as an intersection.
-/

namespace AppArmor

/-- The components of the system. -/
inductive Component where
  | kernelModule | compiler | initScripts | logLibrary | transitionLibrary
  | userTools | securityFs | procAttr | trustedHelper
  deriving DecidableEq, Repr

/-- The three parts of network mediation. -/
inductive NetPart where
  | socketMediation | packetLabelling | packetMediation
  deriving DecidableEq, Repr

/-- The profile's permission set for an object denies some requested bit. -/
def Denies (p : Profile) (o : Obj) (req : Mask) : Prop :=
  ∃ i, (p.rules o).denied req i = true

/-- The decision of one profile, by mode. `prompt` is modelled with no
answer from user space, so it denies like `enforce`. -/
def ProfileAllows (p : Profile) (o : Obj) (req : Mask) : Prop :=
  match p.mode with
  | Mode.enforce => ¬ Denies p o req
  | Mode.kill => ¬ Denies p o req
  | Mode.prompt => ¬ Denies p o req
  | Mode.complain => True
  | Mode.unconfined => True
  | Mode.defaultAllow => p.hasRule o = false ∨ ¬ Denies p o req

/-- A label allows a request iff every profile of the stack allows it:
each profile is evaluated independently. -/
def LabelAllows (l : Label) (o : Obj) (req : Mask) : Prop :=
  ∀ p ∈ l, ProfileAllows p o req

/-- The LSM hook composition: DAC first, then the AppArmor decision. -/
def Access (dac : Bool) (l : Label) (o : Obj) (req : Mask) : Prop :=
  dac = true ∧ LabelAllows l o req

/-- A file request: the path generated at access time is the object; the
owner conditional is a secondary condition that only restricts. -/
structure FileReq where
  path : String
  isOwner : Bool
  req : Mask

/-- Owner-conditional rules: an owner rule applies only when the task is
the owner; its bits are removed otherwise. -/
def ownerFilter (ownerOnly : Mask) (isOwner : Bool) (allow : Mask) : Mask :=
  if isOwner then allow else Mask.diff allow ownerOnly

theorem ownerFilter_sub (o : Mask) (b : Bool) (a : Mask) :
    Mask.Sub (ownerFilter o b a) a := by
  unfold ownerFilter
  cases b
  · exact Mask.diff_sub a o
  · exact Mask.sub_refl a

/-- Hooks never grant what DAC refused. -/
theorem access_needs_dac {dac : Bool} {l : Label} {o : Obj} {req : Mask}
    (h : Access dac l o req) : dac = true := h.1

end AppArmor
