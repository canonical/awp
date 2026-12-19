# The statements of toy-depth-formal

## P1 (invariant, thm)

- P1 — C1 — safety — opened counted: an open session has always been counted by an open.

```
Session.opened_counted
     : Cleanroom.Invariant Session.Session Session.OpenedCounted
```

```
Session.Session = {| Cleanroom.State := Session.St; Cleanroom.Action := Session.Act; Cleanroom.init := fun s : Session.St => Session.isOpen s = false /\ Session.opened s = 0; Cleanroom.step := Session.sessionStep |}
     : Cleanroom.System
Session.OpenedCounted = fun s : Session.St => Session.isOpen s = true -> 1 <= Session.opened s
     : Session.St -> Prop

Arguments Session.OpenedCounted s
Record St : Set := Build_St { isOpen : bool;  opened : nat }.

Arguments Session.Build_St isOpen%_bool_scope opened%_nat_scope
Arguments Session.isOpen s
Arguments Session.opened s
Session.isOpen = fun s : Session.St => let (isOpen, _) := s in isOpen
     : Session.St -> bool

Session.isOpen is a projection of Session.St
Arguments Session.isOpen s
Session.opened = fun s : Session.St => let (_, opened) := s in opened
     : Session.St -> nat

Session.opened is a projection of Session.St
Arguments Session.opened s
Inductive Act : Set :=  OpenS : Session.Act | CloseS : Session.Act | Poke : Session.Act.
Session.sessionStep = fun (s : Session.St) (a : Session.Act) (s' : Session.St) => match a with
                                                                                  | Session.OpenS => Session.isOpen s = false /\ s' = {| Session.isOpen := true; Session.opened := S (Session.opened s) |}
                                                                                  | Session.CloseS => Session.isOpen s = true /\ s' = {| Session.isOpen := false; Session.opened := Session.opened s |}
                                                                                  | Session.Poke => s' = s
                                                                                  end
     : Session.St -> Session.Act -> Session.St -> Prop

Arguments Session.sessionStep s a s'
```

## P2 (law, thm)

- P2 — C2 — safety — frame length: a frame is never shorter than its four-byte header.

```
Frame.frame_len_ge
     : forall p : list nat, 4 <= Frame.frameLen p
```

```
Frame.frameLen = fun payload : list nat => Datatypes.length payload + 4
     : list nat -> nat

Arguments Frame.frameLen payload%_list_scope
```

## P3 (liveness, def)

- P3 — C1 — liveness — closing: an open session is eventually closed.

## Systems

- `Toy.System.Session.Session`: establishes 1 refines 1 writes 1; action sets 1
