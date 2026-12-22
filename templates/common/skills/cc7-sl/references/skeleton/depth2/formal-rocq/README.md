# Toy session service — the model, in Rocq

| Module | Holds |
|---|---|
| `theories/Cleanroom.v` | the pinned prelude |
| `theories/System/Session.v` | the session system of C1, its invariant (P1) |
| `theories/System/Frame.v` | the frame length of C2 (P2) |
| `theories/System/Gate.v` | the gate system of C3, its invariant (P4), the assumption I1 |
| `theories/Contracts/` | one contract per outline key |

## Properties

- `[thm]` `opened_counted` — P1, an invariant of the session system.
- `[thm]` `opened_counted_excludes` — the predicate of P1 excludes a state.
- `[thm]` `frame_len_ge` — P2.
- `[thm]` `gate_granted` — P4, an invariant of the gate system.
- `[thm]` `gate_granted_excludes` — the predicate of P4 excludes a state.

## Contracts

- `[def]` `c_toy_new` `p_toy_open` `c_toy_poke` `c_toy_len` `c_toy_flush` `c_toy_log` `r_toy_gate` `r_toy_check_lax` `r_toy_reopen`

## Notes for step 3

- `toy_check_lax` accepts a claimed length longer than the frame: the entry says so; row `differs` of P2.
- `toy_reopen` opens a session without counting it: the entry says so; row `differs` of P1, and the key is no member.
