# Toy session service — the model, in Rocq

| Module | Holds |
|---|---|
| `theories/Cleanroom.v` | the pinned prelude |
| `theories/System/Session.v` | the session system of C1, its invariant (P1) |
| `theories/System/Frame.v` | the frame length of C2 (P2) |
| `theories/Contracts/` | one contract per outline key |

## Properties

- `[thm]` `opened_counted` — P1, an invariant of the session system.
- `[thm]` `opened_counted_excludes` — the predicate of P1 excludes a state.
- `[thm]` `frame_len_ge` — P2.

## Contracts

- `[def]` `c_toy_new` `c_toy_open` `c_toy_poke` `c_toy_len` `c_toy_flush` `c_toy_log`
