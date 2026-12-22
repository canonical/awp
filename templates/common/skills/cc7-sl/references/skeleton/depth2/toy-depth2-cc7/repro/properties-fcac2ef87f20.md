# The statements of toy-depth2-formal

## P1 (invariant, thm)

- P1 — C1 — safety — opened counted: an open session has always been counted by an open.

```
Toy.opened_counted : Cleanroom.Invariant Toy.Session Toy.OpenedCounted
```

```
def Toy.Session : Cleanroom.System :=
{ State := Toy.St, Action := Toy.Act, init := fun s => s.isOpen = false ∧ s.opened = 0,
  step := fun s a s' =>
    match a with
    | Toy.Act.openS => s.isOpen = false ∧ s' = { isOpen := true, opened := s.opened + 1 }
    | Toy.Act.closeS => s.isOpen = true ∧ s' = { isOpen := false, opened := s.opened }
    | Toy.Act.poke => s' = s }
structure Toy.St : Type
number of parameters: 0
fields:
  Toy.St.isOpen : Bool
  Toy.St.opened : Nat
constructor:
  Toy.St.mk (isOpen : Bool) (opened : Nat) : Toy.St
inductive Toy.Act : Type
number of parameters: 0
constructors:
Toy.Act.openS : Toy.Act
Toy.Act.closeS : Toy.Act
Toy.Act.poke : Toy.Act
def Toy.OpenedCounted : Toy.St → Prop :=
fun s => s.isOpen = true → 1 ≤ s.opened
```

Row of RELIES.tsv: toy_reopen differs Toy.toy_reopen_differs

```
Toy.toy_reopen_differs : Cleanroom.Differs Toy.r_toy_reopen fun x y => Toy.OpenedCounted y.fst
```

## P2 (law, thm)

- P2 — C2 — safety — frame length: a frame is never shorter than its four-byte header.

```
Toy.frame_len_ge : ∀ (p : List Nat), 4 ≤ Toy.frameLen p
```

```
def Toy.frameLen : List Nat → Nat :=
fun payload => payload.length + 4
```

Row of RELIES.tsv: toy_check_lax differs Toy.toy_check_lax_differs

```
Toy.toy_check_lax_differs : Cleanroom.Differs Toy.r_toy_check_lax fun x r => r = 0 → x.snd = Toy.frameLen x.fst
```

## P3 (liveness, def)

- P3 — C1 — liveness — closing: an open session is eventually closed.

## P4 (invariant, thm)

- P4 — C3 — safety — gate granted: what was last granted was allowed.

```
Toy.gate_granted : Cleanroom.Invariant Toy.Gate Toy.Granted
```

```
def Toy.Gate : Cleanroom.System :=
{ State := Option (Nat × Nat), Action := Toy.GateAct, init := fun s => s = none, step := Toy.gateStep }
inductive Toy.GateAct : Type
number of parameters: 0
constructors:
Toy.GateAct.pass : Nat → Nat → Nat → Bool → Toy.GateAct
def Toy.gateStep : Option (Nat × Nat) → Toy.GateAct → Option (Nat × Nat) → Prop :=
fun s a s' =>
  match a with
  | Toy.GateAct.pass who what len intact => Toy.check2 who what len ∧ s' = if intact = true then some (who, what) else s
def Toy.Granted : Option (Nat × Nat) → Prop :=
fun s => ∀ (w x : Nat), s = some (w, x) → Toy.allowed w x
def Toy.allowed : Nat → Nat → Prop :=
fun who what => who ≤ what
```

Rests on: I1 (ABSTRACTIONS.tsv)

Row of RELIES.tsv: toy_gate implies Toy.toy_gate_implies

```
Toy.toy_gate_implies : Cleanroom.Implies Toy.r_toy_gate fun x r => r = 0 → Toy.allowed x.fst x.snd
```

## Systems

- `Toy.Session`: establishes 1 refines 0 writes 1; action sets 0
