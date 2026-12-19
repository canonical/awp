# The statements of toy-depth-formal

## P1 (invariant, thm)

- P1 — C1 — safety — opened counted: an open session has always been counted by an open.

```
Toy.opened_counted : Invariant Toy.Session Toy.OpenedCounted
```

```
def Toy.Session : System :=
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

## P2 (law, thm)

- P2 — C2 — safety — frame length: a frame is never shorter than its four-byte header.

```
Toy.frame_len_ge : ∀ (p : List Nat), 4 ≤ Toy.frameLen p
```

```
def Toy.frameLen : List Nat → Nat :=
fun payload => payload.length + 4
```

## P3 (liveness, def)

- P3 — C1 — liveness — closing: an open session is eventually closed.

## Systems

- `Toy.Session`: establishes 1 refines 1 writes 1; action sets 1
