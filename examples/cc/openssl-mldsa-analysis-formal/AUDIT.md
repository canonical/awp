# Audit

outline-sha256: e316ac79659562273373f314173b6f6b2953200c70598cab5098bf4bde4b2b93
architecture-sha256: 75104ee77dd409982a66d0e535f415f18d6a502c61c03ce814edcdf28a32aeaa
model-sha256: af3c982fc766e20f63e1982b8449004229c79c01b188b1dc80fcc7443a7410bd
actors: model-author-16 model-auditor-15
barrier: HELD
prompts: TEMPLATE
sandbox: yes
records: clean
changed-modules: -

Auditor: PASS
Build: `lake -d model build` is green, with no `sorry`. The only output is two unused-simp-argument linter warnings in MLDSA/System/Key.lean (103 and 104), which are not defects.
Axioms: `#print axioms` on P1, P2, P3 and on all 11 theorems of RELIES.tsv shows only `propext`, `Classical.choice` and `Quot.sound`. `total_count` shows `propext` and `Quot.sound`. IDEALIZATIONS.md names no axiom.
Coverage: `outline-counts.txt` gives 150 `fun` keys and `total_count` is `allContracts.length = 150`. It matches and holds by `rfl`. I did not check the 150 keys one by one against `allContracts`. `Oddities.lean` has 23 oddities, which matches the outline.
Sections: the architecture has 6 numbered sections. The system layer (Params, Signature, System/Key) stands for them, so no section module is asked.
Idealizations: IDEALIZATIONS.md says "None", and ABSTRACTIONS.tsv has only its header. There are no home lines and no non-vacuity theorems to ask for.
Grades: P1, P2 and P3 are graded [thm] in README.md and PROPERTIES.tsv, and Lean proves all three. The grades match. P1 and P2 are laws about `keySystem.step`. P3 is about `legacyDigestCall`. I did not judge their statements, which the system auditor did.
System layer: the system layer is unchanged by the contracts. No contract file defines a System. The contracts only use `loadDecision`, `privateDecision`, `nextKey` and `derivePub` from the system layer.
Contract forms: there are no `performs` contracts and no member contracts. Every contract is `functional`, `relates` or `opaque`.
Sample (functional and relates): `reduce_once`, `mod_sub`, `abs_signed`, `abs_mod_prime` (4190208 gives 4190209), `maximum`, `poly_add`, `poly_equal`, `vector_equal`, `vector_count_ones`, `key_compress_power2_round`, `poly_make_hint` and `coeff_from_nibble_2` were read against their outline entries. Each specification follows from its entry, and the entry's stated oddities are kept.

carrier P1 ossl_ml_dsa_key_pairwise_check follows — contract and Q: the contract says r=1 gives PairConsistent, which the entry supports (1 only when the recomputed public part equals the stored one). Q is `PassIsLoadable`, written with the system's `privateDecision`, so it is not the contract's own relation. The `Implies` witness is non-trivial.
carrier P2 ossl_ml_dsa_set_prekey follows — contract and Q: the entry refuses (0) when the key holds a public encoding, a private encoding or a seed. The contract is `refusesIf AnySet` and `pre` is True. Q is `SuccessLoadNotRefused`, which uses `loadDecision`.
carrier P2 ossl_ml_dsa_pk_decode follows — contract and Q: the entry refuses (0) when the key already has a private or public encoding. The contract is `refusesIf AnySet` and `pre` is True. Q is `SuccessLoadNotRefused`.
carrier P2 ossl_ml_dsa_sk_decode follows — contract and Q: the entry assumes the key has no public encoding. The contract refuses on `HasPub` and states the derived pair on success. Q is `SuccessLoadNotRefused`, which follows from refusal on `HasPub`. The entry gives the result and the state change. The relates form states both, and the README notes the seed state it leaves out.
carrier P2 ossl_ml_dsa_key_reset follows — row: the entry empties the key's material and keeps the parameter set, which is the contract. `ContentAsSystem` is the system's `nextKey` content. The `differs` theorem compares the contract with that, from a `pubOnly` state that is reachable, and `pre` is True.
carrier P2 ossl_ml_dsa_key_free follows — row: the entry runs `key_reset`, so the contract's emptied content is supported. The `differs` theorem has the same shape as for `key_reset`.
carrier P2 ossl_ml_dsa_generate_key follows — contract and Q: the entry runs `keygen_internal`, which refuses on a key holding a component. The contract is `KeygenRefuse AnySet` over the key in the input tuple. Q is `SuccessLoadNotRefused`.
carrier P2 ossl_ml_dsa_key_public_from_private follows — contract and Q: the entry returns 0 when t1 already has storage, which is `HasPub`. On 1 the contract states the derived pair. Q is `SuccessLoadNotRefused`.
carrier P2 keygen_internal follows — contract and Q: the entry returns 0 when the vectors are already allocated, which is `AnySet`. Q is `SuccessLoadNotRefused`.
carrier P2 ossl_ml_dsa_key_pub_alloc follows — contract and Q: the entry returns 0 when t1 already has storage, which is `HasPub`. Q is `SuccessLoadNotRefused`. A success implies t1 had no storage, hence no component.
carrier P2 ossl_ml_dsa_key_priv_alloc follows — row: the entry succeeds when s1 has no storage, so it succeeds on a key holding only t1. The contract is `refusesIf HasPriv`. `differs` against `SuccessLoadNotRefused` is a fair comparison with the property predicate, and the witness is a reachable `pubOnly` key.
carrier P2 ossl_ml_dsa_pk_encode follows — row: on success the entry replaces the key's previous public encoding. The contract states the parameter set kept and `HasPub` on 1. `pre` is True. The `differs` theorem compares it with `SuccessLoadNotRefused` from a `pubOnly` key.
carrier P2 ossl_ml_dsa_sk_encode follows — row: on success the entry wipes and replaces the old private encoding, and the contract states `HasPriv` on 1. The `differs` witness is a `pair` key and `pre` is True.

Carrier coverage: no `carrier-missing`. For P1, `sk_decode`, `public_from_private` and `keygen_internal` derive the public part but take no supplied public key. For P2, `key_new`, `key_dup`, `key_fetch_digests` and `key_equal` write no component of an existing key. For P3, no outline entry names a digest name or a legacy digest call, so the `none` row is consistent.
Observations: `pairwise_check_implies_p1` and the `*_implies_p2` theorems each need a real case split, not just an unfolding. The `key_reset`, `key_free`, `pk_encode` and `sk_encode` `differs` theorems are one-witness facts. The three system theorems (`public_key_consistency`, `keys_do_not_mutate`, `no_digest_with_one_shot`) hold by unfolding and case analysis of the system definitions, so they may rest on definitions that say it by construction.
