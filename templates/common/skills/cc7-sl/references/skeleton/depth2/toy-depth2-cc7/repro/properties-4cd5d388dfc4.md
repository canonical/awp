# The statements of toy-depth2-formal

## P1 (invariant, thm)

- P1 — C1 — safety — opened counted: an open session has always been counted by an open.

```
Session.opened_counted
     : Cleanroom.Invariant Session.Session Session.OpenedCounted
```

```
Session.Session = {| Cleanroom.State := Session.St; Cleanroom.Action := Session.Act; Cleanroom.init := fun s : Session.St => Session.isOpen s = false /\ Session.opened s = 0; Cleanroom.step := Session.sessionStep |}
     : Cleanroom.System
Inductive Act : Set :=  OpenS : Session.Act | CloseS : Session.Act | Poke : Session.Act.
Session.OpenedCounted = fun s : Session.St => Session.isOpen s = true -> 1 <= Session.opened s
     : Session.St -> Prop

Arguments Session.OpenedCounted s
Record St : Set := Build_St { isOpen : bool;  opened : nat }.

Arguments Session.Build_St isOpen%_bool_scope opened%_nat_scope
Arguments Session.isOpen s
Arguments Session.opened s
Session.sessionStep = fun (s : Session.St) (a : Session.Act) (s' : Session.St) => match a with
                                                                                  | Session.OpenS => Session.isOpen s = false /\ s' = {| Session.isOpen := true; Session.opened := S (Session.opened s) |}
                                                                                  | Session.CloseS => Session.isOpen s = true /\ s' = {| Session.isOpen := false; Session.opened := Session.opened s |}
                                                                                  | Session.Poke => s' = s
                                                                                  end
     : Session.St -> Session.Act -> Session.St -> Prop

Arguments Session.sessionStep s a s'
```

Row of RELIES.tsv: toy_reopen differs Toy.Contracts.Session.toy_reopen_differs

```
Session.toy_reopen_differs
     : Cleanroom.Differs Session.r_toy_reopen (fun (_ : unit * Session.St) (y : Session.St * BinNums.Z) => Session.OpenedCounted (fst y))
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

Row of RELIES.tsv: toy_check_lax differs Toy.Contracts.Frame.toy_check_lax_differs

```
Frame.toy_check_lax_differs
     : Cleanroom.Differs Frame.r_toy_check_lax (fun (x : list nat * nat) (r : BinNums.Z) => r = BinNums.Z0 -> snd x = Frame.frameLen (fst x))
```

## P3 (liveness, def)

- P3 — C1 — liveness — closing: an open session is eventually closed.

## P4 (invariant, thm)

- P4 — C3 — safety — gate granted: what was last granted was allowed.

```
Gate.gate_granted
     : Cleanroom.Invariant Gate.Gate Gate.Granted
```

```
Gate.Gate = {| Cleanroom.State := option (nat * nat); Cleanroom.Action := Gate.GateAct; Cleanroom.init := fun s : option (nat * nat) => s = None; Cleanroom.step := Gate.gateStep |}
     : Cleanroom.System
Inductive GateAct : Set :=  Pass : nat -> nat -> nat -> bool -> Gate.GateAct.

Arguments Gate.Pass (who what len)%_nat_scope intact%_bool_scope
Gate.Granted = fun s : option (nat * nat) => forall w x : nat, s = Some (w, x) -> Gate.allowed w x
     : option (nat * nat) -> Prop

Arguments Gate.Granted s
Gate.allowed = fun who what : nat => who <= what
     : nat -> nat -> Prop

Arguments Gate.allowed (who what)%_nat_scope
Gate.gateStep = fun (s : option (nat * nat)) (a : Gate.GateAct) (s' : option (nat * nat)) => match a with
                                                                                             | Gate.Pass who what len intact => Gate.check2 who what len /\ s' = (if intact then Some (who, what) else s)
                                                                                             end
     : option (nat * nat) -> Gate.GateAct -> option (nat * nat) -> Prop

Arguments Gate.gateStep s a s'
```

Rests on: I1 (ABSTRACTIONS.tsv)

Row of RELIES.tsv: toy_gate implies Toy.Contracts.Gate.toy_gate_implies

```
Gate.toy_gate_implies
     : Cleanroom.Implies Gate.r_toy_gate (fun (x : nat * nat) (r : BinNums.Z) => r = BinNums.Z0 -> Gate.allowed (fst x) (snd x))
```

## Systems

- `Toy.System.Session.Session`: establishes 1 refines 0 writes 1; action sets 0
