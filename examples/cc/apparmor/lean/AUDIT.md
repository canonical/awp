# Model audit

outline-sha256: 8fdda7d1aaac4b55bda2e4002613c44634c8deeef73af1316c027d13e4f3aea7
architecture-sha256: b2ac7dca2757867cfa0b525bb59cf2cd02055dc44aab0b9b64a0b1d0e49fcc22
model-sha256: db1f7c9963acefc79bb590dc99ac0634303237a554759308e5154e8cc6ed2e22
actors: model-author-1 model-auditor-1
barrier: HELD
prompts: TEMPLATE
sandbox: yes
records: clean
changed-modules: -

Auditor: PASS
Check 1 (build): `lake -d model build` is green (21 jobs, "Build completed successfully") and printed no warnings. A search of every model `.lean` file finds no `sorry`, `admit`, `axiom`, `native_decide`, `implemented_by`, `extern` or `opaque`. The words "unsafe" and "axiom" occur only in comments. The lakefile declares no dependency, and lake-manifest.json lists no packages.
Check 2 (axioms): I ran `#print axioms` on all 94 theorems graded `[thm]` in README.md: the §1–§6 theorems, P1–P12 and the limits, the contract-model facts, `total_count` and `part1_count`…`part7_count`, the oddity theorems and `I1_nonvacuous`…`I6_nonvacuous`. Each depends on at most `propext`, `Classical.choice` and `Quot.sound`. IDEALIZATIONS.md names no axiom, so nothing else is allowed, and none was found.
Check 3a (contract coverage): `fun` in outline.json has 745 keys, found by parsing the JSON in a scratch Lean file. `AppArmor.C.total_count : allContracts.length = 745` checks. The 745 contract names are pairwise distinct, and they match the outline keys exactly: 0 missing, 0 extra.
Check 3b (module coverage): architecture.md has 6 sections, and each has its own module, all imported by `AppArmor.lean`: §1 Purpose, §2 DataModel, §3 Structure, §4 Identity, §5 Lifecycle, §6 Properties.
Check 3c (oddities): the outline has 136 oddities. `AppArmor.Odd.oddities_count : oddities.length = 136` checks, and evaluating `oddities.length` gives 136.
Check 4 (idealizations): IDEALIZATIONS.md has exactly one home line, in the form `- I<n> — <name>: <statement>`, for each of I1–I6. Each has a matching non-vacuity theorem `AppArmor.Ideal.I<n>_nonvacuous : Nonempty …`, and all 6 are proved with no axioms. No idealization is declared as an `axiom` or used as a hypothesis of a `[thm]`.
Grades: every name graded `[thm]` in README.md exists and is proved, and every theorem in the model appears in README.md. I found no property whose grade differs from what Lean proved. All 745 contracts are correctly graded `[def]`. The caller-context facts (`Ctx`/`Assume`) are correctly graded `[assumed]`.
Observation (not a defect): several `[thm]` properties hold by unfolding a definition or projecting a hypothesis, so they say only what the definitions say. `p1_mandatory` is `h.2`, `p7_cross_needs_both` is `h`, `p8_link_no_widen` is `h.1` and `limit_no_revocation` is `rfl`; README.md already says so for the last one. Step 3 should read P1, P7 and P8 as facts about the model's definitions, not as independent guarantees.
Observation (not a defect): README.md says the `void`, `pred` and `kunit` contract shapes constrain only the precondition. Contracts of these shapes give signature-level obligations only.
Observation (not a defect): the module docstring of Properties.lean says the documented limits are "stated as definitions", but `limit_complain_allows_all` and `limit_no_revocation` are theorems. README.md grades them `[thm]`, which matches Lean.
Observation (not a defect): README.md "Notes for step 3" records that the nnp exec contract (`NnpExecPost`, which follows the outline) differs from the architecture's `NnpAllows`/`Narrows` (P6) when stacking at exec.
Defects: none.
