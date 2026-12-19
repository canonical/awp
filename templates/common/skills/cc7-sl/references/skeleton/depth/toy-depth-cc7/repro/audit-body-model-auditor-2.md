Auditor: PASS
- `bin/cc-model-check.sh` passes; `Print Assumptions` on the three theorems shows no axiom.
statement P1 faithful — `OpenedCounted` says that an open session has been counted, as P1 does.
statement P2 faithful — `frame_len_ge` (Rocq) bounds the length of every frame below by the header, as P2 does.
system Toy.System.Session.Session C1 faithful — two states (idle, open) and the counter, moved by open and close, as the state line of C1.
