import Cleanroom
import MLDSA.Params

namespace MLDSA

/-- Encoded public key (abstract). -/
abbrev PubKey := Nat
/-- Encoded private key (abstract). -/
abbrev PrivKey := Nat
/-- Key-generation seed (abstract). -/
abbrev Seed := Nat

/-- The public key generated from a private key (FIPS 204). The encoding is
abstract; this is a concrete injective stand-in, and no statement relies on
its value. -/
def derivePub (_ : Variant) (sk : PrivKey) : PubKey := 2 * sk + 1

/-- The private key created from a seed (FIPS 204). The expansion is
abstract; this is a concrete stand-in, and no statement relies on its value. -/
def expandSeed (_ : Variant) (sd : Seed) : PrivKey := sd

/-- What a loaded key holds: nothing yet, a public key only, or a public/private pair. -/
inductive KeyContent
  | empty
  | pubOnly (pk : PubKey)
  | pair (pk : PubKey) (sk : PrivKey)

/-- Why a load is refused. -/
inductive LoadError
  | mismatch
  | alreadySet

/-- A request to load a key. -/
inductive LoadReq
  | loadPublic (pk : PubKey)
  /-- A private key, with an optional supplied public key to check. -/
  | loadPrivate (sk : PrivKey) (supplied : Option PubKey)
  | loadSeed (sd : Seed)

/-- The outcome of a load request. -/
inductive LoadResult
  | ok (c : KeyContent)
  | err (e : LoadError)

/-- Loading a private key generates the public key; a supplied public key
must equal the generated one. -/
def privateDecision (v : Variant) (sk : PrivKey) : Option PubKey → LoadResult
  | none => .ok (.pair (derivePub v sk) sk)
  | some pk =>
    if pk = derivePub v sk then .ok (.pair pk sk) else .err .mismatch

/-- The decision of a load: components, once set, are not changed. -/
def loadDecision (v : Variant) (c : KeyContent) (r : LoadReq) : LoadResult :=
  match c with
  | .empty =>
    match r with
    | .loadPublic pk => .ok (.pubOnly pk)
    | .loadPrivate sk supplied => privateDecision v sk supplied
    | .loadSeed sd => privateDecision v (expandSeed v sd) none
  | _ => .err .alreadySet

/-- State of a key (C1). -/
structure KeyState where
  variant : Variant
  content : KeyContent
  last : Option LoadError

def nextKey (s : KeyState) (r : LoadReq) : KeyState :=
  match loadDecision s.variant s.content r with
  | .ok c => { s with content := c, last := none }
  | .err e => { s with last := some e }

def keySystem : Cleanroom.System where
  State := KeyState
  Action := LoadReq
  init s := s.content = .empty ∧ s.last = none
  step s a s' := s' = nextKey s a

/-- P1: a private key loaded with a supplied public key that differs from the
generated one is an error and loads nothing. -/
def PublicKeyConsistency : Prop :=
  ∀ (s s' : KeyState) (sk : PrivKey) (pk : PubKey),
    keySystem.step s (.loadPrivate sk (some pk)) s' →
    s.content = .empty → pk ≠ derivePub s.variant sk →
    s'.last = some .mismatch ∧ s'.content = s.content

/-- P2: once set, the components of a key are never changed. -/
def KeysDoNotMutate : Prop :=
  ∀ (s s' : KeyState) (a : LoadReq),
    keySystem.step s a s' → s.content ≠ .empty → s'.content = s.content

theorem public_key_consistency : PublicKeyConsistency := by
  intro s s' sk pk hs he hne
  subst hs
  simp [nextKey, loadDecision, he, privateDecision, hne]

theorem keys_do_not_mutate : KeysDoNotMutate := by
  intro s s' a hs hne
  subst hs
  unfold nextKey loadDecision
  cases hc : s.content with
  | empty => exact absurd hc hne
  | pubOnly _ => simp [hc]
  | pair _ _ => simp [hc]

end MLDSA
