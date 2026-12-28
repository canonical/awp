# ML-DSA model

Lake project `mldsa`, root `MLDSA`. Depth format 2.

## Module map

- `Cleanroom.lean`: the prelude (not edited).
- `MLDSA/Params.lean`, `MLDSA/Signature.lean`, `MLDSA/System/Key.lean`: the system layer (not edited).
- `MLDSA/Contracts/Defs.lean`: specification functions used by the contracts (arithmetic, rounding, bit packing, key predicates).
- `MLDSA/Contracts/Arith.lean`, `Core.lean`, `Encode.lean`: one contract per outline key.
- `MLDSA/Contracts/All.lean`: `allContracts` and `total_count` (150 keys).
- `MLDSA/Oddities.lean`: the 23 oddities, labelled, with `oddities_count`.
- `RELIES.tsv`: carriers of the properties.
- `IDEALIZATIONS.md`: none.

## Properties

- P1 public key consistency [thm] `MLDSA.public_key_consistency`
- P2 keys do not mutate [thm] `MLDSA.keys_do_not_mutate`
- P3 no digest with one-shot signing [thm] `MLDSA.no_digest_with_one_shot`

## Contracts

Forms used: `functional` for the pure arithmetic, rounding, hint, polynomial, vector, matrix, decoder and key-predicate entries; `relates` for the encoders (input: the polynomial and the room left in the packet), for `hint_bits_encode` and `ossl_ml_dsa_w1_encode`, and for the key refusal and pairwise-check entries; `opaque` for entries that only move pointers, hash, allocate, hash, run an NTT or sign and verify. No contract is a member of a system.

## Notes for step 3

- Entries that write an output object are modelled as functions of their inputs; the output object is not an input, so aliasing of output with input is not expressed.
- Vectors are lists of polynomials, their count is their length; the output count of the `vector_*_bits` and `*_hint` entries is an input.
- An encoder's failure (result 0) is modelled as a packet with too little room; a decoder's failure as too few bytes or a rejected field.
- Callers must satisfy the coefficient ranges the entries assume (0 to 8380416, hint 0 or 1, gamma2 261888 or 95232); the contracts are total and give values outside them as the stated arithmetic computes.
- The key predicates use the key state of component C1 (`KeyState`); the selection mask is a pair of bits, and "key pair bits" is read as either bit.
- Entries whose result is pointer, allocation, hash or transform dependent are `opaque`; the parameter lengths and the EVP table are not given by the outline.
- Unusual results the outline admits: `abs_mod_prime` 4190208 gives 4190209; `vector_count_ones` sums values; `reduce_once` treats values at least 2^31 as negative.
- Oddities: memory-safety (`hint_bits_encode`, `set_prekey`), cleanup (`sk_decode`, `pk_decode`), documentation (`poly_encode_6_bits`, `poly_encode_signed_2`), consistency (`key_has` against `key_equal`).
- `RELIES.tsv`: the `Q` of each row is written with the system layer's `loadDecision` or `privateDecision` (`LoadNotRefused`, `PassIsLoadable`), not with the contract's own post. P1 has one `implies` row, on `ossl_ml_dsa_key_pairwise_check`: the other key-generating entries supply no public key to compare, so no row states P1 of them. P2 has `implies` rows on `set_prekey`, `pk_decode`, `sk_decode`, `generate_key`, `public_from_private`, `keygen_internal` and `key_pub_alloc` (each refuses a key that holds a component, or a public part, and so succeeds only on a key `loadDecision` accepts). P2 has `differs` rows on `key_reset` and `key_free` (they empty a key that held a component, where `nextKey` keeps it), on `key_priv_alloc` (succeeds on a key holding only t1, which `loadDecision` refuses as `alreadySet`), and on `pk_encode` and `sk_encode` (they replace the encoding of a key that holds one). P3 has a `none` row.
- `sk_decode`, `public_from_private`, `keygen_internal` and `generate_key` are `relates` whose output is the key afterwards with the result; the refusal on a held component (public part for `sk_decode` and `public_from_private`, any component for the others), the parameter set kept and, on 1, the derived pair are stated. `KeyContent` holds no seed and no private-only state, so the seed wipe, the partial state after a failure and the entry's success when the private encoding equals the input pointer are not expressed.
- `key_free` is a `relates` (key in, key content as `key_reset` leaves it out); releasing the object is not stated.
- `set_prekey` and `pk_decode` are `relates` over the key's `KeyState` (and the other inputs the entries name); a refusal on a key holding any content is stated, the rest is open. A key holding content is read as one holding an encoding.
