# Toy session service — the model

| Module | Holds |
|---|---|
| `Cleanroom.lean` | the pinned prelude |
| `Toy/System/Session.lean` | the session system of C1, its invariant (P1) |
| `Toy/System/Frame.lean` | the frame length of C2 (P2) |
| `Toy/System/Gate.lean` | the gate system of C3, its invariant (P4), the assumption I1 |
| `Toy/Contracts/` | one contract per outline key |

## Properties

- `[thm]` `Toy.opened_counted` — P1, an invariant of the session system.
- `[thm]` `Toy.opened_counted_excludes` — the predicate of P1 excludes a state.
- `[thm]` `Toy.frame_len_ge` — P2.
- `[thm]` `Toy.gate_granted` — P4, an invariant of the gate system.
- `[thm]` `Toy.gate_granted_excludes` — the predicate of P4 excludes a state.

## Contracts

- `[def]` `Toy.c_toy_new` `Toy.p_toy_open` `Toy.c_toy_poke` `Toy.c_toy_len` `Toy.c_toy_flush` `Toy.c_toy_log` `Toy.r_toy_gate` `Toy.r_toy_check_lax` `Toy.r_toy_reopen`

## Notes for step 3

- `toy_check_lax` accepts a claimed length longer than the frame: the entry says so; row `differs` of P2.
- `toy_reopen` opens a session without counting it: the entry says so; row `differs` of P1, and the key is no member.
