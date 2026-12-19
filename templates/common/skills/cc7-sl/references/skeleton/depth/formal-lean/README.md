# Toy session service — the model

| Module | Holds |
|---|---|
| `Cleanroom.lean` | the pinned prelude |
| `Toy/System/Session.lean` | the session system of C1, its invariant (P1) |
| `Toy/System/Frame.lean` | the frame length of C2 (P2) |
| `Toy/Contracts/` | one contract per outline key |

## Properties

- `[thm]` `Toy.opened_counted` — P1, an invariant of the session system.
- `[thm]` `Toy.opened_counted_excludes` — the predicate of P1 excludes a state.
- `[thm]` `Toy.frame_len_ge` — P2.

## Contracts

- `[def]` `Toy.c_toy_new` `Toy.c_toy_open` `Toy.c_toy_poke` `Toy.c_toy_len` `Toy.c_toy_flush` `Toy.c_toy_log`
