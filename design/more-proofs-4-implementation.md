# more-proofs-4: implementation record

This records the implementation of `design/more-proofs-4.md` on branch
`more-proofs`. Nothing is committed: every change is in the working tree,
for review. The design documents and `dqlite-analysis-formal/` were not
modified. Experiments were kept out of the tree.

Short names used below: `skills/` = `templates/common/skills/`,
`c-skills/` = `templates/c/skills/`, `bin/` = `templates/common/tools/bin/`,
`skeleton/` = `skills/cc7-sl/references/skeleton/`.

## How the checks were run

- `make lint` runs shellcheck, `py_compile`, ruff and mypy.
- `make test JOBS=12` runs the parallel runner. Python and the linters
  come from a local venv on `PATH`.
- "Four modes" means the unchanged legacy skeleton, linted as
  `toy-analysis-cc7` (evaluation), `--outline`, `--barrier` and
  `--overlay`, in a temporary copy.
- Level-1 tests never need `lake`, `lean`, Rocq or Frama-C. A probed
  test reads its tool from `CC_TEST_LAKE`, `CC_TEST_ROCQ` or
  `CC_TEST_FRAMAC` (through `tests/hermetic.py`, `host_env`), or finds it
  on `PATH`. Without the tool it skips.
- Host tools used for the probed runs:
  - Lean: elan toolchains v4.29.1, v4.32.0, v4.33.0, v4.34.0, v4.34.1,
    v4.35.0, v4.36.0, v4.37.1.
  - Coq 8.20.1, in an opam switch. There is no `rocq` binary on the host.
  - Fix round 1: Rocq 9.2 (OCaml 4.14.2, rocq-stdlib 9.2.0), built for this
    work in a local, git-excluded opam root (`coq.9.2.0` and
    `rocq-stdlib.9.2.0`; the opam package `rocq-prover.9.2.0` does not
    exist). Every Rocq probed run of fix round 1 used it.
  - Frama-C 32.1 (Germanium), with Alt-Ergo 2.6.3 and Z3 4.13.3 through
    Why3.

## Stage 0: Measure

**Files**
- `bin/cc-lint.sh`:
  - the format function and its `# --- depth_format` block;
  - `--depth PREFIX [--model DIR]` in legacy mode (`depth: legacy (…)`,
    `excluded:`, `INFO C-D7 grades`, `DEBT C-D5 legacy`, `judged:`);
  - `depth_format` in `toe.json` (C-C0 profile comparison) and the
    `depth-format:` line of `--state`.
- `bin/cc-actor.sh`: `start` refuses a shallow repository of format 1
  (`shallow-repository`).
- `bin/cc-model-check.sh`: the same `depth_format` block.
- `skills/cc7-sl/references/toe-profile.md`: the `depth_format` key.

**Tests** (`tests/test_depth.py`, `TestDepthFormat`)

| "Done when" | Test |
|---|---|
| `--depth` on `dqlite-analysis-formal`, `examples/cc/apparmor/lean` and the skeleton: `depth: legacy`, `DEBT C-D5 legacy` and the grade counts (30/8/36; 88/84/4/175; 3) | `test_legacy_depth_of_three_models` |
| The format function on nine repositories: full and shallow clone, export with and without `toe.json`, pin with a prelude and no marker | `test_nine_repositories` |
| A shallow format-1 repository: `start` exits 1 `shallow-repository` | `test_shallow_clone_starts_no_session` |
| The format block is the same text in the three scripts; usage; profile | `test_depth_format_one_text`, `test_depth_usage`, `test_profile_compares_depth_format` |

**Results.** `make lint` passed. `make test JOBS=12`: 416 tests, 10
skipped, OK. The four modes passed.

## Stage 1: Intent

**Files**
- `bin/cc-lint.sh`:
  - C-B8, C-B9 and C-B10 on identified lines (`C<n>`, `X<n>`, `P<n>`, the
    `state` lines);
  - `WARN C-B8 … legacy text` for prose;
  - the format-1 candidate checks.
- `bin/cc-actor.sh`:
  - `lint-findings.txt` holds C-B8 lines only in format 1;
  - `cc-approve` prints the intent lines.
- `skills/cleanroom-sl/references/architecture-outline.md`: the
  identified lines, which are the home of the format.
- `skills/cleanroom-sl/references/barrier.md`.
- The prompts `intent-author.md` and `intent-reviewer.md`.
- `skeleton/CANARIES.md`: "The identified lines in a repository of depth
  format 1".

**Tests** (`TestIntentLines`, `TestDepthLauncher`)

| "Done when" | Test |
|---|---|
| Skeleton: `--barrier` exits 0 with one new line, `WARN C-B8 … legacy text` | `test_skeleton_barrier_one_new_line` |
| Each malformed candidate gives `FAIL C-B8` alone. The WARN cases (C-B9, C-B10) exit 0. With a `human:` text row the result is WARN only | `test_c_b8_fails_on_an_intent_authors_candidate`, `test_warn_canaries` |
| Old pin, new tools: a prose candidate passes, there is no C-B8 line in `lint-findings.txt`, and no `rejected:` row is written | `test_lint_findings_hold_c_b8_in_format_1`, `test_old_pin_gets_no_depth` |

**Results.** The first full run after stage 1 failed
`TestCcLint.test_T17_canaries_trip_one_rule_each`: it counted the FAIL
canaries of the whole `CANARIES.md` (45 instead of 42). The count now
stops at *Warnings and debt*; the depth sections are tested in
`tests/test_depth.py`. `make lint` passed. The four modes
passed. The barrier mode gives the expected new
`WARN C-B8 … legacy text`.

## Stage 2a: Lean

**Files**
- `skills/cleanroom-sl/references/prelude/Cleanroom.lean`: the Lean
  prelude, as in Appendix A.
- `bin/cc-lint.sh`:
  - the lexer `--depth` for Lean;
  - C-D0 to C-D3, C-D7, C-D8 and C-D9;
  - the `# --- depth_layers` block, also in `cc-actor.sh` and
    `cc-model-check.sh`.
- `bin/cc-model-check.sh`: the typed reader
  `--depth MODEL [--systems]`. It writes `repro/depth-typed-<12hex>.txt`
  and `repro/properties-<12hex>.md`, and prints `DEPTH-CHECK PASS`,
  `FAIL` or `MISMATCH`.
- `skeleton/depth/`:
  - `toy-depth-architecture.md`, `toy-depth-fun.json` and
    `toy-depth-barrier.tsv`;
  - `formal-lean/`, with its committed typed file and pairs file under
    `toy-depth-cc7/repro/`;
  - the system-session records and the system-audit bodies.
- `skills/cc7-sl/references/report-format.md`: "The depth report and the
  typed file", the home of the Appendix D formats.
- `c-skills/model-acsl-sl/references/obligation-kinds.md`,
  `model-lean.md` and `model-rocq.md`.

**Tests** (`TestDepthLean`, plus the probed `TestDepthLeanProbed`)

| "Done when" | Test |
|---|---|
| `--depth` prints exactly the expected lines | `test_fixture_expected_lines` |
| The FAIL C-D0 and C-D1 canaries, each alone | `test_fail_canaries` |
| The DEBT C-D2, C-D3 and C-D8 canaries | `test_debt_canaries` |
| The prelude's digest is the last of its list | `test_prelude_digest_is_last` |
| Probed: the prelude builds with no axiom under each toolchain | `TestDepthLeanProbed.test_prelude_builds_under_each_toolchain` |
| Probed: `DEPTH-CHECK PASS`, the typed file regenerates, a changed model gives `MISMATCH` | `test_typed_reader_regenerates_the_fixture` |
| Probed: the typed canaries (`axiom` behind `moves`, an `opaque` inside a specification, a wrong key string, an `invariant` about another system), each `DEPTH-CHECK FAIL` | `test_typed_canaries` |

Also tested: `test_depth_layers_one_text`, `test_old_pin_is_legacy` and
`test_usage_of_the_typed_reader`.

**Probed runs**
- The prelude compiles with `#print axioms` empty under all 8 toolchains
  (v4.29.1 to v4.37.1).
- `TestDepthLeanProbed` passed in about 142 s with `CC_TEST_LAKE` set.

## Stage 2b: Rocq

**Files**
- `skills/cleanroom-sl/references/prelude/Cleanroom.v`: the Rocq prelude,
  as in Appendix B.
- Both readers for Rocq. `ROCQ_UNREAD` still fails closed.
- `skeleton/depth/formal-rocq/`, with its committed typed file.
- `skills/cleanroom-sl/references/model-authoring-rocq.md`.

**Tests**
- `TestDepthRocq` runs the same list on `depth/formal-rocq`
  (`test_fixture_expected_lines`, and the inherited canaries through
  `debt_canaries`).
- `TestDepthRocqProbed.test_typed_reader_regenerates_the_fixture` is the
  probed test.

**Probed runs.** These ran on Coq 8.20.1 through a local stand-in for
`rocq`. It prints a 9.2 version and reads `From Stdlib` as `From Coq`, as
design §9 did by hand. The test passed. See deviation 2.

## Stage 2c: Layers, floors, judges

**Files**
- `bin/cc-actor.sh`:
  - `--systems` for `model-author` and `model-auditor`;
  - the PRELUDE map; the systems stage, which holds no outline, no
    `outline-counts.txt` and no contract-layer file;
  - `collect` lays a system product over `.next`, skipping the contract
    layer;
  - the record lines `systems: yes`, `systems-sha256:` and
    `laid-sha256:`.
- `bin/cc-lint.sh`: C-D4 and C-D5, the `component`, `shape` and `share`
  lines, and the toy.
- `bin/cc-model-check.sh`: under `--systems`, or when there is no root
  file, it builds the system-layer modules.
- New prompts in `skills/cleanroom-sl/references/prompts/`:
  - `model-systems.md` and `model-systems-rocq.md`;
  - `system-auditor.md` and `system-auditor-rocq.md`.
- Changed prompts: `model-author*.md` and `model-auditor*.md`.
- `skills/cleanroom-sl/references/model-authoring.md`: a "The two layers"
  section, home of the `PROPERTIES.tsv` format, the six forms,
  `depth-findings.txt` and the system auditor lines.
- `model-authoring-rocq.md`, `outline-format.md`, `barrier.md` (the
  actors table) and `skills/cleanroom-sl/SKILL.md`.
- `skeleton/depth/toys/onebit/` and its variants.
- `tests/test_templates.py`: the T14 prompt list and `TestCcRocqPrompts`
  now cover the four roles.

**Tests**

| "Done when" | Test |
|---|---|
| The `--systems` stage has no outline, counts or contract file; its product is laid over `.next`; the record has `systems-sha256:` | `TestDepthLauncher.test_system_session_stage_and_product` |
| A contract session that changes a system file gives `FAIL C-D0` | `TestDepthLean.test_contract_session_changing_a_system_file` |
| `no-invariant`, `no-members`, and C-D5 on a liveness-only component | `TestDepthLean.test_debt_canaries` |
| The toy exactly: `shape C3 Node members 278 action-sets 1`, `judged: auditor - statements 0/3; H8 PENDING` | `TestToy.test_toy_exactly` |
| Its variants: `DEPTH-CHECK FAIL`, `trivial`, `foreign`; all-`opaque` and all-`codes` give C-D2, C-D8 and `no-members` | `TestToy.test_variants`, `test_typed_files_regenerate` (probed) |
| Every case is in `CANARIES.md` | `TestDepthLean.test_canary_list_names_every_case` |

**Results.** `make test JOBS=12`: 444 tests, 11 skipped. Only
`TestCcSkills` T14 failed, on the prompt list; it was fixed. `make lint`
passed.

## Stage 2d: Process, and the switch

**Files**
- `bin/cc-actor.sh`:
  - the order of §3.7: no contract session before a system audit `PASS`
    (`no-system-audit`);
  - `depth-findings.txt`, which holds no `C-D2`, `C-D8` or `component`
    line;
  - the budget `CC_DEPTH_SESSIONS` (default 3) and the `depth-progress:`
    record line;
  - the refusals `no-depth-format`, `no-identified-lines`, `no-prelude`,
    `no-systems-prompt` and `depth-loop-ended`.
- `templates/c/commands/cc.md`, phase 2: the depth order, the budget, the
  stall note and the oracles.
- `.kb/cc-corpus.md`: "The depth of a model belongs to a format", and "The
  once-per-key exception to MODEL-INPUT" (added in stage 3a).
- **Last:** the marker `skills/cleanroom-sl/references/depth-format`,
  which contains `1`.
- `tests/test_templates.py`: `legacy_pin()` makes the `TestCcActor`
  projects legacy. See deviation 15.

**Tests**
- `TestDepthLauncher.test_depth_loop` covers:
  - a second system session staged with `depth-findings.txt`;
  - no continue past the budget;
  - a `progress:` pair that is not smaller ends the loop;
  - no contract session before a system audit `PASS`.
- `test_depth_findings_text`: the forbidden lines are not in
  `depth-findings.txt`.
- `test_old_pin_gets_no_depth`: an old pin gets no prelude, no
  `--systems` session and no loop.
- `TestMarker.test_marker_commit_holds_stage_2`: the commit that adds the
  marker holds every file of stages 2a to 2c. Nothing is committed yet, so
  the test checks the working tree; it checks the commit once there is
  one.

**Results**
- First run: 444 tests, 11 skipped. Four `TestCcActor` tests failed: the
  marker made their projects format 1. This was fixed with `legacy_pin`,
  and the `TestCcActor` rerun gave 43 tests, OK, 2 skipped.
- The four modes: all rc 0. The evaluation mode gives
  `WARN C-C17` (already there before). The barrier mode gives
  `WARN C-B2` and `WARN C-B8` legacy.

## Stage 3a: Enforcement, on the fixture

**Files**
- `bin/cc-lint.sh`:
  - C-V9 in `lint_overlay`, with `--model DIR`. It is WARN by default and
    FAIL with `--frame`, the new flag;
  - C-D6, the ratchet in `--depth --previous`, with the promotion
    marker's `gap:` excuse;
  - C-B11 in `barrier_gate`, on a candidate;
  - C-C14 repeats the key test.
- `bin/cc-actor.sh`: the once-per-key MODEL-INPUT exception is staged.
- `c-skills/model-acsl-monitoring/references/overlay-ledgers.md`: a
  "Members and the frame" section, the home of the footprint, `.h` and
  `.tsv` formats, and the C-V9 row.
- `c-skills/model-acsl-monitoring/references/scripts/phi-canary.py`: a new
  `frame` subcommand with the two canary classes (`member-ghost` and
  `link-write`).
- `c-skills/model-acsl-sl/SKILL.md`: Gate Φ for members.
- `skills/cleanroom-sl/references/barrier.md`: "The once-per-key
  exception" and the promotion marker's `gap:` line.
- `skills/cc7-sl/references/report-format.md`: the `**Keys:**` line.
- Fixtures:
  - `skeleton/depth/toy-depth-acsl/`: catalogue T1–T7, tcb, verdicts,
    logs, and `frame/Toy.Session.{footprint,h,tsv}`;
  - `skeleton/depth/frame-example/`, the three-file example of §3.8 plus
    `node.h`.
- `skeleton/CANARIES.md`: "The depth fixture" and "Step 3 on the depth
  fixture".

**Tests**

| "Done when" | Test |
|---|---|
| The seven FAIL C-V9 canaries, each alone | `TestEnforcement.test_frame_canaries` (with `test_fixture_overlay_passes` and `test_legacy_model_no_frame_rule`) |
| A member turned into `codes` gives `FAIL C-D6`; the floor rule; the `gap:` excuse | `test_ratchet_member_leaves`, `test_ratchet_floor` |
| A candidate whose changed entries are not the `**Keys:**` line; a key of an earlier ruled document (each `FAIL C-B11`) | `TestKeys.test_c_b11_canaries`, `test_candidate_for_the_keys` |
| C-C14 | `test_c_c14_repeats_the_key_test` |
| Probed (Frama-C): the three-file example fails on the stated goal; the two canary classes make a proof fail | `TestFrameProbed.test_three_file_example`, `test_frame_case_classes` |

**Results.** `make lint` passed. `make test JOBS=12`: 456 tests, 13
skipped, OK.

**Probed runs.** These used Frama-C 32.1 with Alt-Ergo 2.6.3 and Z3
4.13.3.
- The example proves 21 of 22 goals. The one failure is
  `typed_other_reset_call_util_clear_requires_2`. See deviation 16.
- `phi-canary.py frame`: both bases prove (8/8 and 5/5). The mutants fail
  (6/7 and 5/7).
- `TestFrameProbed` passed in 59 s with `CC_TEST_FRAMAC`. Its setUp runs
  `why3 config detect` in the scratch HOME.

## Stage 3b: Measurement (not done)

Out of scope by the task. Nothing was measured and no observation is
recorded. As a consequence, C-V9 stays advisory on campaigns: WARN unless
`--frame` is passed, per §8 question 4. `overlay-ledgers.md` and
`CANARIES.md` say so.

## Stage 4: Evaluation

**Files**
- `bin/cc-lint.sh`:
  - `record_depth(c)`: the depth report of the model of record, computed
    once. Its state is `legacy`, `measured` or `failed`.
  - The R-DEPTH cap. Legacy or failed: ADV_TDS.6. Measured, each case for
    a component inside the boundary:
    - a C-D3 debt on a `safety` P gives ADV_SPM.1;
    - C-D4 or C-D5 gives ADV_TDS.6;
    - an `opaque` contract not covered by a `VERIFIED` verdict that cites
      a catalogue row (`opaque_keys`) gives ADV_FSP.6.
  - The H8 cap on ADV_SPM.1 and ADV_TDS.6, for a measured model only. It
    is stale on a new digest of the system layer.
  - `CAP_RESIDUAL` gains `R-DEPTH` and `H8 → R-STATEMENT`.
  - `boundary()`: an `H1` naming an unknown `C<n>` keeps the full boundary.
  - C-C17: the H8 outcome (`accepted <64 hex>` or `rejected P<n> …`), and
    the `components:` ids of H1.
  - C-C18: a `keys:` cell must name outline keys.
  - C-C20: the ```` ```depth ```` block in READINESS §5 and ETR §5.2.
    `section_raw` keeps the fenced blocks.
  - C-C21: `spm_problems`.
  - C-C22, a WARN: `pass_problems`.
- `skeleton/toy-analysis-cc7/`, pasted again:
  - `READINESS.md` §5 and `ETR.md` §5.2 now hold the depth report;
  - `ETR.md` reads `capped by R-DEPTH ADV_FSP.6`;
  - `SOFT-RESIDUAL.md` §D adds
    `- R-DEPTH — ADV_TDS.6 — legacy: depth not measured.`
- `skills/cc7-sl/references/decisions.md`: the H8 row, the `components:`
  outcome of H1, the R-DEPTH and H8 cap rows, the note that no verdict
  changes, and the C-C22 note.
- `skills/cc7-sl/references/report-format.md`: the pasted block, the two
  residual formats, the TSFI `keys:` cell, and C-C20 to C-C22.
- `skills/cc7-sl/references/toe-profile.md`: the `depth-typed` and
  `depth` oracles.
- `skills/cc-eal7/references/derived-methods.md`:
  - ADV_FSP.6.2C: `opaque` counts as prose, and the oracle must be
    present;
  - ADV_TDS.6.8C: step 4, and FAIL on the floor or on C-D5;
  - ADV_TDS.6.10C: prelude theorems are not refinement theorems.
- `skills/cc-eal7/SKILL.md`: what ADV_SPM.1 accepts as support.
- `skills/cc7-sl/SKILL.md`: the ST author derives from `P<n>`.
- `skeleton/CANARIES.md`: "The evaluation and the depth (stage 4)".

**Tests** (`TestEvaluationLegacy`, `TestEvaluationMeasured`)

| "Done when" | Test |
|---|---|
| Skeleton: all modes pass; `--rollup` gives `capped by R-DEPTH ADV_FSP.6`; no `R-STATEMENT` is asked | `TestEvaluationLegacy.test_skeleton_passes_and_rollup`, and the four modes |
| The residual removed (C-C16), the annotation removed (C-C13), one depth cell changed (C-C20), each alone | `TestEvaluationLegacy.test_canaries` |
| Measured copy: R-STATEMENT is required with no H8 row; not with `accepted <digest>`; required again after one byte of a system file | `test_measured_copy_passes`, `test_statement_residual` |
| `H1` naming an unknown id (`FAIL C-C17` alone); naming one component (the other's debt leaves R-DEPTH) | `test_boundary` |
| H8 outcome format (not in the plan's list, added) | `test_h8_outcome` |
| The `opaque` canary on a `keys:` key with ADV_FSP.6.2C at PASS; the same with a cited `VERIFIED` function, or with `ATTESTED:human` (pass); a key that is not an outline key (`FAIL C-C18` alone) | `test_c_c22` |
| The floor canary with ADV_TDS.6.8C at PASS; the typed file removed, with either row at PASS | `test_c_c22_floor_and_oracle` |
| `spm_theorem` set to the count theorem (`FAIL C-C21` alone), and to an `excludes` theorem | `test_c_c21` |

**Results:** see "Final state" below.

## Deviations, with their reasons

1. **MISMATCH is tested by tampering with an existing typed file**,
   instead of rebuilding a changed model. The result is the same branch
   of the reader, and the level-1 test needs no `lake`. (Reworded in fix
   round 1, finding 23: no test covers a changed model, and none can: a
   changed model has another digest, so another file name, and MISMATCH
   exists only for the same model.)
2. **Withdrawn in fix round 1 (finding 9).** Rocq first ran through a
   stand-in over Coq 8.20.1, and the committed typed file named a Rocq
   9.2 that never ran. Rocq 9.2 was then built from opam; the two Rocq
   files were regenerated on it (`tool: Rocq 9.2 (OCaml 4.14.2)
   rocq-stdlib 9.2.0`), and the probed test compares them, tool line
   included.
3. **System names are printed fully qualified** in the `shape` and
   `members` lines, e.g. `Toy.Session`, and in Rocq
   `Toy.System.Session.Session`. Short names were ambiguous between
   components.
4. **The toy fixture uses P1–P3** with the kinds of §3.5. The plan gave no
   ids.
5. **Rocq shadowing gives C-D1.** A system-layer name that shadows a
   prelude name fails the form check, instead of an unread form. This
   fails closed.
6. **An adopted model prints `depth: 1 (adopted, with a prelude)`.** The
   reason in parentheses says why format 1 applies without a pin.
   C-C20 ignores the reason when it compares.
7. **C-D0 is reported alone.** When the inputs of the measure are not
   trustworthy, the other rules are not run. This keeps each canary to
   its own rule.
8. **Launch-record keys were invented**, because the plan named their
   content but not their keys: `systems: yes`, `systems-sha256:`,
   `laid-sha256:` and `depth-progress:`. Their home is the launch-record
   format in `barrier.md`.
9. **C-V9 has a `--frame` flag.** By default it is WARN, as §8 says until
   3b. `--frame` makes it FAIL, which lets the fixture canaries assert
   "FAIL alone" now.
10. **C-V9 rule 4 reads only the `theorem` column.** An `excludes`
    theorem may be of any kind, K6 included, because it is a non-vacuity
    witness. (Since fix round 1 the rule asks K2 for an invariant row and
    K1 or K4 for a law row; `overlay-ledgers.md` says so.)
11. **The promotion marker's `gap:` line** is `gap: <gap id>` or `gap: -`.
    The plan named the excuse but not its format; its home is
    `barrier.md`.
12. **The lexer writes no depth report file.** `/cc` saves the output of
    `bin/cc-lint.sh --depth` as `repro/depth-<12hex>.txt`; this is in
    `cc.md` and `report-format.md`. This keeps `--depth` a pure reader,
    which C-C20 also runs to recompute the report.
13. **A Rocq depth campaign also stages `model-authoring.md`.** The Rocq
    reference points to its "The two layers" section, which is the one
    home of the format.
14. **`dl_roots` counts top-level directories that hold `.lean` files.**
    A system product has no root file. The change was made in the shared
    block of all three scripts.
15. **Four `TestCcActor` tests are pinned legacy** (`legacy_pin`;
    narrowed in fix round 1, finding 17): `test_T22_copilot_roles`,
    `test_T22_four_roles_two_harnesses`, `test_T22_model_digest_checks`
    and `test_T22_rocq_model_roles`, whose expected stage lists are those
    of a legacy campaign. The other 39 run on the default, depth format 1.
16. **The Frama-C goal counts differ from the design.** It says 28/29;
    Frama-C 32.1 gives 21/22. The one failing goal is the stated one.
    The difference is in the goals that WP splits; the test asserts the
    failing goal, not the count.
17. **The C-V9 member canary uses `TOOL-LIMIT`, not `OPEN`.** An `OPEN`
    row also fails C-V5, so it would not be "C-V9 alone". This is
    recorded in `CANARIES.md`. `test_member_open` asserts that `OPEN` gives
    the FAIL C-V9 beside the C-V5 count (fix round 1, finding 15).
18. **C-C22 is a WARN** (§8, question 1 not decided). The stage-4 "Done
    when" items written as `FAIL C-C22` are tested as `WARN C-C22` with
    the same text, on otherwise passing lint.
19. **C-C22's "no keys" case.** While some TSFI line has no `keys:` cell,
    any `opaque` contract inside the boundary makes the rule fire on
    ADV_FSP.6.2C, as §3.9 says. So the measured copy, as laid, already
    prints one C-C22 WARN. The canary first asserts that line, then the
    one for a `keys:` cell.
20. **Withdrawn in fix round 1 (finding 6).** A failed depth report
    capped ADV_TDS.6 as legacy does. It now keeps the widest caps
    (R-DEPTH on ADV_SPM.1, ADV_FSP.6 and ADV_TDS.6, and H8), with the text
    `not measured: the depth report fails`, and C-C20, C-V9 and C-D6 fail
    on it.
21. **Stage-4 measured copy.** The plan suggested the skeleton's adopted
    copy with the fixture laid over it. Its digests made that impossible,
    so the test builds the measured copy instead:
    - the depth fixture is laid as an adopted model;
    - the skeleton's evaluation directory is renamed and given
      `depth_format: 1`;
    - the barrier is set to none (an adopted model has no chain);
    - the two derived rows are added to the denominator;
    - the three reports are pasted again by the test from `--depth`,
      `--rollup` and `--state`.

    This is the fallback §7 allows, built at test time rather than
    committed.
22. **"A `keys:` cell added on another TSFI changes no number of the
    residual"** is tested as "the components R-DEPTH caps do not change
    when a `keys:` cell is added" (`test_c_c22`). The skeleton has a single
    TSFI, so the cell is on it: the count of opaque contracts in the
    boundary stays 1, and the other two numbers (under a cell, TSFI lines
    without one) move, which C-C16 now sees (fix round 1, finding 11).
23. **C-C20 is silent when the section itself is missing.** C-C2 already
    reports a missing section, and the C-C2 canaries must stay alone.

## Not done

- **Stage 3b** (the measurement on a dqlite system) and every entry of the
  "Observations to record" column: dqlite/doc, dqlite/ref, the Rocq 9.2
  output forms, and the expected R-DEPTH-only line on a dqlite evaluation
  tree, which is not in the checkout. These need new projects, LLM runs
  and human approvals.
- **§8 questions 5 and 6** stay unclaimed: there is no ADV_SPM.1 narrowing
  to cited properties, and no ADV_IMP.2 link to C-V9.
- **The Rocq 9.2 output forms** of stage 3b (the capture on a dqlite
  system) are not taken. The fixture's Rocq files were regenerated on
  Rocq 9.2 in fix round 1.
- **C-C22 and C-V9 stay WARN.** Making them FAIL is a one-line change each
  (`rep.warn` to `rep.fail`; `--frame` by default) once §8 questions 1
  and 4 are decided.

## Final state

- `make lint`: rc 0. shellcheck, `py_compile`, ruff ("All checks
  passed!") and mypy ("no issues found in 18 source files") all passed.
- `make test JOBS=12`: **465 tests, 13 skipped, OK** (143 s).
- The 13 skips:
  - 3: no Rocq toolchain on `PATH`;
  - 1: no `rocq` for `TestDepthRocqProbed`;
  - 2: no Frama-C on `PATH`;
  - 2: no captured Rocq session;
  - 2: CEM and FIPS documents not imported;
  - 3: creusot-launch is not written yet.
- `lake` was on `PATH`, so the Lean probed tests ran in this run:
  `TestDepthLeanProbed` in 29.6 s and `TestToy` in 35.2 s. The Rocq and
  Frama-C probed tests ran separately, with `CC_TEST_ROCQ` and
  `CC_TEST_FRAMAC` (stages 2b and 3a above).
- The first full run of stage 4 failed in two places, both fixed before
  the run above:
  - `test_T17_printers` expected the old `caps:` line; it now ends with
    `R-DEPTH`.
  - The C-C2 canaries also tripped C-C20 (deviation 23).
- The four modes of the unchanged legacy skeleton, all rc 0:
  - `toy-analysis-cc7`: `WARN C-C17` (H2 not decided, unchanged);
  - `--outline`: clean;
  - `--barrier`: `WARN C-B2` (`CRC32`) and `WARN C-B8` (legacy text);
  - `--overlay`: clean.

## Fix round 1

This section applies `design/more-proofs-4-impl-review-1.md` (verdict NOT
YET). Every finding was fixed; none was rejected. The §8 defaults are
kept: C-C22 is a WARN, C-V9 is advisory on campaigns (FAIL with
`--frame`), H8 is as designed, and C-B11 enforces the once-per-key
exception. Tests are in `tests/test_depth.py` unless named otherwise.

### Blocker

| # | Fix | Tests |
|---|---|---|
| 1 | `collect` of a system session lays its product on `PREFIX-formal.next/` only when that directory is a logged product (`logged_product`) or a laid one (`laid_product`). Any other `.next` is moved to `PREFIX-formal.next.untrusted-<actor>/` with a warning, and the product is laid on nothing. The new `.next` is built in a temporary directory: the base minus its system layer, then the product minus its contract files and `README.md`. Each laid project file outside the layer gets a `laid-file: <sha256>  <path>` line in the launch record, before `systems-sha256:` and `laid-sha256:` (the digest of the whole `.next`). The contract session also accepts a laid `.next`; the misleading "not staged" warning is no longer printed for one. | `TestDepthLauncher.test_untrusted_next_is_not_laid`, the reviewer's case: a hand-written `Toy/System/Hand.lean` and `HINTS.md` in `.next` reach no stage and no `systems-sha256`, and are found under `.untrusted-<actor>/` |

### Major

| # | Fix | Tests |
|---|---|---|
| 2 | `stage_layer` stages by allow-list: the system layer (`dl_system_layer`), plus a project file only when its (sha256, path) is a `laid-file:` line of a collected HELD/UNVERIFIED system session. No `README.md`, no contract file, no other file a contract session wrote. | `test_system_session_stage_and_product`, made non-vacuous. Its layer differs from the record, so the record's audit does not apply. After a contract session that copies a full model plus `NOTES.txt` and an edited `lakefile.toml`, `.next` holds `README.md`, `NOTES.txt` and the contracts. The next system auditor's `model/` is exactly the seven files of the layer and the laid project files. |
| 3 | A shared block `audit_gate` (`ag_rows`, `ag_problems`), one text in `cc-actor.sh` and `cc-lint.sh`. A system audit passes only when its body starts with `Auditor: PASS` and has a `statement P<n> faithful` line for every row of grade `thm` or `assumed` (liveness excepted), and a `system <name> C<n> faithful` line for every system of an `invariant` row. A missing line fails, and so does a `weaker` or `unrelated` one. The audit must also have a barrier log with result `HELD` or `UNVERIFIED` (finding 13). The launcher's `no-system-audit` and the lexer's C-D0 both use the gate. | `test_audit_gate_reads_every_line` (launcher). `TestDepthLean.test_fail_canaries`: `PASS` alone, `statement P1 unrelated`, `system` line removed, each C-D0 alone. `test_audit_gate_one_text` |
| 4 | C-D1 fails `needs I<n>` when `I<n>` is not a home line (`- I<n> — …`) of `IDEALIZATIONS.md`. C-D3 drops an `assumed` row's debt only when its `I<n>` is a home line, so the progress pair no longer rewards it. The theorem of an `assumed` row is checked and its axioms printed, as for `thm` (Lean and Rocq readers). | `test_needs_an_idealization`. Without the line: `FAIL C-D1`, `DEBT C-D3 P2 def needs I1`, `progress: 1 0`. With it: no debt, `progress: 0 0`. `test_fail_canaries` (`needs I9`, C-D1 alone) |
| 5 | `opaque_keys` (the ADV_FSP.6 leg of R-DEPTH) and C-C22 count every outline key in scope that has no single declaration. Such a key, with no component, is inside the boundary. The Rocq typed reader lists every constant of type `Contract` (`Search Cleanroom.Contract inside <module>`). A constant the lexer did not read (an `Example`, say) fails C-D9: "a constant of type Contract that is not written `Definition <name> : Contract := …`". `model-authoring-rocq.md` says to write every contract as a `Definition`. | `TestEvaluationMeasured.test_undeclared_key`: `DEBT C-D2 unassigned opaque 1`, R-DEPTH keeps ADV_FSP.6, the C-C22 line stays. `TestDepthRocqProbed.test_typed_canaries`, case `example` (Rocq 9.2) |
| 6 | Deviation 20 is withdrawn. On an exception or an empty output, `depth_report` returns `FAIL C-D0 … cannot be computed` and `judged: not measured (C-D0)`, never `[]`. `depth_state` names the three states (`legacy`, `measured`, `failed`). A failed report of the model of record keeps the widest caps (R-DEPTH on ADV_SPM.1, ADV_FSP.6, ADV_TDS.6, and H8), with the text `not measured: the depth report fails`. It also gives `FAIL C-C20`. C-V9 prints one FAIL when the model has a prelude and its report fails. C-D6 prints one FAIL when the previous model's report fails. `--depth` on an unreadable file prints one line and exits 2 (finding 22). | `test_failed_report_keeps_the_caps` (the caps, C-C20 alone after re-pasting, C-V9 under `--frame`). `TestEnforcement.test_ratchet_previous_not_measured` (C-D6 alone). `TestDepthLean.test_unreadable_file` |
| 7 | C-V9 rule 4: the catalogue row of an `invariant` theorem must be K2, and that of a `law` theorem K1 or K4. Rule 1 now applies to a PROVEN row of any kind, so re-kinding no longer evades it. A member row must be K2 and `def`. | `test_frame_canaries`: `kind-K1`, `kind-K3`, `kind-K4`, `kind-K5` (each C-V9 alone, WARN without `--frame`), `member-k5`, and the updated `k6` text. `test_member_open`: `OPEN` gives FAIL C-V9 beside `INFO C-V5 1 OPEN rows` |
| 8 | The Rocq pairs file closes to depth 2, with two `Print` passes (`DepthPrint1.v`, `DepthPrint2.v`) over the constants of the model that the theorem's type and the system name. A filter drops the row theorems, the system itself and ambiguous short names; identical texts are printed once. The action sets are read from the contracts' source (`rocq_action_sets`, with a balanced-term reader), not from a constant `-`. The regenerated `properties-6a3071b55942.md` holds `OpenedCounted`, `St`, `isOpen`, `opened`, `Act`, `sessionStep` and `frameLen`. | `TestDepthRocqProbed.test_typed_reader_regenerates_the_fixture` compares the pairs file byte for byte (Rocq 9.2) |
| 9 | Rocq 9.2 was built from opam (see *How the checks were run*). Both Rocq files were regenerated on it, and the only change is the tool line, now `tool: Rocq 9.2 (OCaml 4.14.2) rocq-stdlib 9.2.0`. The test no longer strips that line. `TestDepthRocqProbed` skips without `rocq`, or when `rocq -print-version` is not 9.2. Stage 2b is checked on 9.2; deviation 2 is withdrawn. | `TestDepthRocqProbed`: `test_typed_reader_regenerates_the_fixture` (typed file with its tool line, pairs file, `MISMATCH` with the file kept). `test_typed_canaries` (axiom, `Parameter`, not a key, another system, `Example`: each is `DEPTH-CHECK FAIL` with C-D9 alone, then C-D0 alone). `test_trivial_and_foreign`. All ran on Rocq 9.2 |
| 10 | The rebuild path was chosen. In a layered campaign, `start model-author\|model-auditor PREFIX --candidate` exits 1 `layers-changed` when the candidate architecture changes an identified line (`C<n>`, `X<n>`, `P<n>`, a `state` line). `--systems --candidate` exits 1 with the same reason and the procedure. A person approves the new text, it replaces the architecture of record, and `/cc DIR PREFIX --fresh --from=model` rebuilds the model, system sessions first. `barrier.md` (*Changes to the model*, step 4) and `cc.md` (phase 2) say so. A prose-only change keeps the system layer of record. | `TestDepthLauncher.test_layers_changed`: a new `P4` and a changed `state` line are refused for both roles, a prose change is not, and `--systems --candidate` is refused |
| 11 | (a) ETR §3: `uncovered_line` gives `Not covered by an SFR: <P<n> X<n> … \| none>`, `--state` prints it as `etr-3:`, and C-C20 fails without it (measured campaigns only). (b) R-DEPTH text: `rdepth_text` builds the parts, `--state` prints `r-depth: - R-DEPTH — <comps> — <parts>`, and C-C16 fails a line that lacks a part. The parts: `safety not proved: cited by an SFR of the matrix …; cited by none …`, always present, `-` when empty; the liveness ids; the floor lines; `opaque N in the boundary, K under a keys: cell, T TSFI lines without a keys: cell`; the `codes` lines. (c) `cc.md` phase 2, step 6 prints the `component`, `DEBT C-D5` and `judged:` lines and the path of the pairs file. `report-format.md` holds the formats. | `test_rdepth_text_and_etr3`: the parts; a hand-typed R-DEPTH line fails C-C16 alone; ETR §3 without the line fails C-C20 alone. `test_c_c22`: a `keys:` cell changes the numbers, so the line pasted before it fails C-C16 until pasted again. `repaste` uses `r-depth:` and `etr-3:` |

### Minor

| # | Fix | Tests |
|---|---|---|
| 12 | `H1_COMPONENTS` (`^components:((?:\s+C[1-9]\d*(?![\w.-]))+)`) is read by both `boundary()` and C-C17. | `test_boundary`: `components: C2 Codec only` reads `C2` and does not fail C-C17 |
| 13 | `system_audits` (lexer) and `system_audit` (launcher) require a barrier log with `HELD` or `UNVERIFIED`, matching the `collected` result. The depth fixture gains `barrier-log-model-auditor-1.txt` (Lean) and `-2.txt` (Rocq), with `result: HELD` and the product sha of the audit body. | `test_fail_canaries`: barrier log removed, result `NOT-HELD` (each C-D0 alone) |
| 14 | C-D1 compares the README grade with the row's grade at every grade, and a `thm` `law` row needs a `law P<n>` line in the typed file. The debt canaries regrade `P2` without a theorem, as a `def` row has none. | `test_fail_canaries`: a `def` row graded `[thm]` in the README; the `law P2` line removed (each C-D1 alone) |
| 15 | C-V9 checks the evidence cell of a frame line (`-` only on an `assumed` line, otherwise a file that exists), a `ghost` line in the footprint, and the member row's kind and grade (finding 7). | `test_frame_canaries`: `evidence`, `evidence-assumed`, `ghost`, `member-k5`; `test_member_open` |
| 16 | The contract session gets `depth-findings.txt` only on a continue: when the chosen model is not `.next`, or `.next` was logged by a contract (non-`--systems`) session. | `test_system_session_stage_and_product`: no `depth-findings.txt` on the first contract session |
| 17 | `legacy_pin` is kept and applied only to the four tests named in deviation 15, through a `legacy` argument of `full_project` and `rocq_project`. `setUp` no longer pins. | `tests/test_templates.py`, `TestCcActor`: 43 tests OK, 2 skipped. The reviewer's `rv_actor_f1.py` (no pin anywhere) shows the same 8 subtests in the same 4 tests and nothing else |
| 18 | `model-authoring.md` and `model-authoring-rocq.md` get the §2 paragraph *What the rules guarantee, and what they do not*, the audit gate, and the `needs I<n>` rule. `report-format.md` gets the lines the lexer prints (`INFO C-D7 forms:`, `INFO C-D7 grades:`, `DEBT C-D2 unassigned opaque <n>`, the `judged:` and FAIL forms), the failed report, the R-DEPTH parts and the ETR §3 line. `overlay-ledgers.md`: the `excludes` theorem may be any kind, a law row is K1/K4, plus the evidence cell, the ghost line, the member-row check, and C-V9 reading only `PREFIX-acsl`. `decisions.md`: the `attest` column, not the bucket (the dead `bucket` test in C-C22 is gone); the failed-report row; the unassigned keys; the computed text. `barrier.md`: the allow-list, the untrusted `.next`, `laid-file:`, `laid-sha256:` as the digest of the whole `.next`, the gate, step 4. | read; the formats are exercised by the tests above |
| 19 | `.kb/level1-tests.md` §2 names Frama-C (`CC_TEST_FRAMAC` or `frama-c` on `PATH`) and the version skip. `tests/README.md` describes `test_depth.py`. | — |
| 20 | The typed reader's sandbox no longer binds `/`. It binds read-only the system directories (`/usr`, `/bin`, `/sbin`, `/lib*`, `/etc`, symlinks kept), plus the parent of every `PATH` directory outside them and `ELAN_HOME`, which is the toolchain. It adds an empty `HOME`, a tmpfs `/tmp`, and the copy, writable. The project and its C sources are not visible. | The probed Lean (8 toolchains) and Rocq 9.2 runs build under it. By hand, a `cat` of a project file inside the same binds fails |
| 21 | The three C-D4/C-D5 debt canaries (law row, members as `codes`, liveness only) are added to `TestDepthRocq.debt_canaries`. `CANARIES.md` drops "(Lean)". | `TestDepthRocq.test_debt_canaries` (7 cases) |
| 22 | See 6: `--depth` on an unreadable file prints one line on stderr and exits 2. In the evaluation, the report counts as failed. | `TestDepthLean.test_unreadable_file` |
| 23 | Deviation 1 is reworded. | — |
| 24 | `STAGE_2_TEXTS` holds a stage-2 text for each file of `STAGE_2_FILES`. The list adds the four model prompts, `barrier.md`, `cleanroom-sl/SKILL.md` and `cc.md`. Each text was checked to be absent from `main`. | `TestMarker.test_every_file_has_a_text`, `test_marker_commit_holds_stage_2` (the text is now always asserted) |

### Nits

- The usage line of `cc-actor.sh` and its copies in `cleanroom-sl/SKILL.md`
  and `barrier.md` have `[--systems]`. Fixed.
- The header of `cc-lint.sh` reads C-B0..C-B11, and says that C-V8 and C-V9
  read only an overlay named `PREFIX-acsl`. Fixed.
- In the `phi-canary.py` mutant `link-write`, `assigns` is widened to
  `*n, t->opened`, so only the frame postcondition can fail it. Fixed. The
  probed `TestFrameProbed` ran on Frama-C 32.1 and passed: both bases
  proved, both mutants fail.
- `depth_report` still runs `print_depth` in-process. Not done, as a
  choice: an exception and an empty output are now both a failed report
  (finding 6), and an unreadable file exits 2 (finding 22). Splitting
  `print_depth` into a function that returns lines would touch every
  printer of the lexer for no change in behaviour.
- Also fixed: the empty-report message of `depth_report` lacked its
  f-prefix.

### Deviations judged by the review

| # | Verdict | Now |
|---|---|---|
| 1 | wording | reworded (finding 23) |
| 2 | not acceptable | withdrawn: real Rocq 9.2 (finding 9) |
| 3 | correct §3.5 and §7 of the design to `Raft.Node` | the design is read-only in this round; recorded here for its author |
| 10 | write it in `overlay-ledgers.md` | written (finding 18) |
| 15 | narrow | narrowed (finding 17) |
| 16 | correct the count in the design | design read-only; recorded: Frama-C 32.1 gives 21/22 where the design says 28/29 |
| 17 | add the `OPEN` assertion | `test_member_open` |
| 20 | fix | withdrawn (finding 6) |
| 22 | acceptable once 11 is fixed | 11 fixed |

The unrecorded deviations the review lists (findings 2, 3, 8, 10, 11, 13,
16, 20) are fixed above rather than recorded: each now matches the plan,
except finding 10, where the plan offered two paths and the rebuild path
was chosen.

### The review's experiments, re-run

The scripts in the review's experiment directory were re-run against the
fixed tree. The Rocq ones were pointed at the real Rocq 9.2 instead of the
stand-in.
- `rv_launcher`: the second system auditor's `model/` is the layer only.
- `rv_d`: unassigned key keeps ADV_FSP.6 and C-C22; def row graded
  `[thm]` and `needs I9` both FAIL C-D1.
- `rv_d6`: FAIL C-D6.
- `rv_df`: no `depth-findings.txt` on the first contract session;
  `--systems --candidate` exits 1 `layers-changed`.
- `rv_lint`: a failed report keeps the three components and H8, and needs
  `not measured: the depth report fails`; an unreadable file exits 2.
- `rv_ov`: K1/K3/K4/K5 evasion, evidence, ghost and member-kind each FAIL
  C-V9; a removed typed file gives the C-V9 line. One case is unchanged by
  design: an overlay not named `PREFIX-acsl` is not read (the C-V8
  convention, now in the usage).
- `rv_rocq2`: axiom and `Example` give C-D9 FAIL. Its `param` case does
  not compile as the reviewer wrote it; the parameter canary of the suite
  uses a separate lemma.

### Final state after fix round 1

- `make lint`: rc 0. shellcheck, `py_compile`, ruff and mypy all passed.
- `make test JOBS=12`: **479 tests, 15 skipped, OK** (the record first said 478, a miscount; review 2, nit 4). `lake` was on `PATH`,
  so the Lean probed tests (`TestDepthLeanProbed`, `TestToy`) ran. Rocq,
  Frama-C, the captured Rocq sessions, the CEM and FIPS documents and
  creusot-launch were absent and skipped.
- Probed, run separately:
  - with `CC_TEST_LAKE` and `CC_TEST_ROCQ` (the Rocq 9.2 above):
    `TestDepthRocqProbed` (3 tests) and `TestDepthLeanProbed` (3 tests),
    OK;
  - with `CC_TEST_FRAMAC` (Frama-C 32.1): `TestFrameProbed` (2 tests), OK.
- The four modes of the unchanged legacy skeleton, all rc 0, with the same
  lines as before: `WARN C-C17` (H2), `--outline` clean, `--barrier`
  `WARN C-B2` and `WARN C-B8`, `--overlay` clean.

## Fix round 2

This section applies `design/more-proofs-4-impl-review-2.md` (verdict NOT
YET: 1 blocker, 3 majors, 8 minors, 4 nits; round-1 findings 10 and 20
partial). Every finding was fixed; none was rejected. The §8 defaults are
kept. Tests are in `tests/test_depth.py`. The reviewer's experiments
(`.work-more-proofs/review2/exp/`) were run again as regression checks.

### Blocker

| # | Fix | Tests |
|---|---|---|
| 1 | The system layer's grades live in `PROPERTIES.tsv`, which is laid; `README.md` is the contract session's. `model-systems.md` and `-rocq` no longer ask for a README (step 4), `model-authoring.md` says so, and the lexer skips the README comparison under `--systems`, so a correctly laid layer has no C-D1 line. A FAIL line can no longer become an unremovable finding: a system session's FAIL is continued (finding 4) with the lines the session can act on. | `TestDepthLauncher.test_step_two_end_to_end`: system session (product as `collect` lays it, no README) → the real lexer `--systems`, rc 0, no FAIL → continue (findings without a README line) → system audit → contract session (`.next` + contract layer + README) → real lexer, rc 0, `judged: auditor … statements 2/2` → model auditor staged with README, contracts and layer. `test_step_two_end_to_end_probed`: the same with the real typed reader (lake), on both products. `r2_readme.py`, `r2_readme2.py`: no README line |

### Major

| # | Fix | Tests |
|---|---|---|
| 2 | A system layer is valid only when a collected system session (HELD or UNVERIFIED) laid it: its `systems-sha256:` (`system_session_of`, in both scripts). The lexer fails C-D0 `the system layer … is not one a collected system session laid` before reading any audit. `start model-auditor --systems` on such a layer exits 1 `layer-not-of-a-system-session`; a contract session exits 1 `no-system-audit … start model-author PREFIX --systems, which lays it again`; a system session is staged with no layer and its product replaces the whole system layer (the contract layer of `.next` kept). | `test_contract_session_changes_the_layer`: a contract product that adds `Toy/System/Leak.lean` and edits `Session.lean`: C-D0 alone; contract continue and system auditor refused; the next system session is staged without `model/Toy/`, and after `collect` `.next` holds neither `Leak.lean` nor the edit, but keeps the contracts; the system auditor then starts. `test_contract_session_changing_a_system_file` (lexer). `r2_lex.py` "no system-session record" |
| 3 | `--no-model` in a layered campaign means "not the model of record", not "no gate": the audit gate applies (with a `--systems` hint when `.next` is no laid product), and the prelude and the audited system layer of `.next` are staged (outline too); no `audit-findings`, no `changes.txt`. The rebuild procedure is in `barrier.md` (*Changes to the model*, step 4) and `cc.md`: remove `.next`, system sessions, system audit, `--no-model` contract session, model auditor, promotion. | `test_no_model_keeps_the_gate`: refused before the audit with and without `--no-model`; after it, `model/` holds the prelude and the layer, no contract file or README, and the outline. `test_rebuild_after_layers_changed`: `layers-changed`, the new text put in place, the old audit no longer opens the gate (finding 8), `.next` removed, system session staged with the prelude only, `--no-model` refused until the new audit (whose record holds `identified-sha256:`), then staged with the new `PROPERTIES.tsv`. `r2_fresh.py` |
| 4 | A system session whose report has a FAIL line, or whose typed file has a `FAIL C-D9` line, is continued with those lines (`depth-progress: fail`), outside the progress test and within `CC_DEPTH_SESSIONS`. A build is the trailing system sessions back to the first one that was not a continue. Without the typed file, `start` exits 1 `typed-file-missing` and names `bin/cc-model-check.sh --depth PREFIX-formal.next --systems`. A stale `.next` after an architecture change is handled by finding 3's procedure (remove it; a system session starts on nothing). | `test_fail_is_continued`: a missing `PROPERTIES.tsv` row (C-D0), a typed C-D9 line, a C-D1 with progress `0 0`: each continued with `depth-findings.txt` and `depth-progress: fail`; with the budget spent, `depth-loop-ended … with FAIL lines`; no typed file, `typed-file-missing`. `test_depth_loop` unchanged. `r2_loop.py` |

### Minor

| # | Fix | Tests |
|---|---|---|
| 5 (round-1 20) | `toolchain_binds` in `cc-model-check.sh`: the sandbox binds, for each tool the reader runs (`lake`, `lean`, `elan`; the `rocq` binary), the prefix of its `bin/` directory as PATH finds it and as its real path, and `ELAN_HOME`; a prefix that is `/`, `$HOME`, an ancestor of `$HOME` or of the project is replaced by the tool file alone. No neighbour of a PATH directory is bound. The sandbox PATH is the tools' directories and `/usr/bin:/bin`. | `TestDepthLean.test_sandbox_binds_no_home` (a stand-in bwrap records its arguments: `~/bin/lake` as a link, the elan root bound, neither the home nor the project). `TestDepthLeanProbed.test_sandbox_hides_home_and_project` (real lake and bwrap: an `#eval` reading a file of the home and of the project fails; with the guard disabled the test fails). `r2_sandbox.py`, `r2_sandbox_inv.py`. Probed Lean and Rocq 9.2 suites pass in the new sandbox |
| 6 | `collect` writes `moved-aside: <PREFIX-formal.next.untrusted-<actor>> <digest>` in the launch record. `cc.md` has the directory in its file table, with when to delete it; `barrier.md` lists the line. | `test_untrusted_next_is_not_laid` checks the line |
| 7 | The `audit_gate` block strips every line before matching, keys `system` lines by (full name, `C<n>`) against the system and component of the invariant rows, and reads a `weaker`/`unrelated` line wherever it is indented. The auditor prompts and `model-authoring.md` say the name is the full `system` column. | `TestDepthLean.test_fail_canaries`: `system Toy.Session C2`, `system Other.Session C1`, an indented `  statement P1 weaker`, each C-D0 alone. `test_layered_flow_other_harnesses_and_rocq` (Rocq: `system Toy.System.Session.Session C1` opens the gate). `r2_lex.py`, `r2_launcher.py` gate variants |
| 8 | A system auditor's launch record holds `identified-sha256:`, the digest of the identified lines of the architecture it read (`ag_ident_digest`, shared). The gate (launcher) and C-D0 (lexer) require it to equal that of the architecture of record. A prose change keeps the audit. | `test_fail_canaries`: the `P1` statement changed after the audit, C-D0 alone. `TestDepthLean.test_prose_change_keeps_the_audit`. `test_rebuild_after_layers_changed`. The fixture records carry the digest; the liveness canaries re-audit (`reaudit`) |
| 9 | `rstatement_text`: `rejected: <P<n> …>` (the properties of the `rejected` outcome), `stale: H8 accepted another system layer`, or `no person accepted the statements`. `--state` prints `r-statement:`; C-C16 fails an R-STATEMENT line without the part. `report-format.md`, `CANARIES.md`. | `TestEvaluationMeasured.test_h8_outcome`: `rejected P2 …` fails C-C16 on the old line, passes after re-pasting `rejected: P2`. `repaste` uses `r-statement:` |
| 10 | A `thm` invariant row needs its `pair P<n> ok` line in the typed file: `FAIL C-D1` otherwise, as the `law` line. | `test_fail_canaries` (`pair P1 ok` removed, C-D1 alone). `rv_d.py` case f |
| 11 | Tests added: the end-to-end step 2 (level 1 and probed), a contract-changed layer, `--no-model`, the rebuild, the FAIL continue, and the layered flow under `opencode` and `copilot` (Lean) and under `claude` for a Rocq project (`_RocqProject`, `theories/Cleanroom.v`, `theories/Contracts.v` not laid). `depth_project` takes a harness and a language (a stand-in Rocq switch for Rocq). | `test_layered_flow_other_harnesses_and_rocq` and the tests above |
| 12 | `collect` keeps the bytes of every laid project file in `repro/laid-files/<sha256>`; `stage_layer` stages the project files of the system session that laid the layer, from `.next` when the bytes match, else from `repro/laid-files/`. A contract session's edit of `lakefile.toml` or `_RocqProject` does not reach a system session or auditor, which get the bytes the system session laid; `barrier.md` says so. | `test_system_session_stage_and_product`: after a contract session that edits `lakefile.toml`, the system auditor gets `lakefile.toml` with the laid bytes, not the edit |

### Nits

| Nit | Fix |
|---|---|
| `model-authoring.md:56`, `-rocq:174` cite `design/more-proofs-4.md` | the citation removed |
| `.kb/cc-corpus.md` names two shared blocks | it names three, with the scripts that hold each |
| `rmtree(.next)` then `move` in `collect` | the old `.next` is renamed into the temporary directory before the new one is renamed in place |
| 478 tests in the record | corrected to 479 in *Final state after fix round 1* |

### Round-1 findings 10 and 20

10: the rebuild is now implemented and tested end to end (findings 3, 4
and 8 above). 20: finding 5 above.

### Final state after fix round 2

- `make lint`: rc 0 (shellcheck, `py_compile`, ruff, mypy).
- `make test JOBS=12`: **489 tests, 15 skipped, OK** (`lake` on `PATH`:
  the Lean probed tests ran, `test_step_two_end_to_end_probed` and
  `test_sandbox_hides_home_and_project` among them).
- Probed, run separately: `TestDepthRocqProbed`, `TestDepthLeanProbed`
  and `TestToy` with `CC_TEST_LAKE` and `CC_TEST_ROCQ` (Rocq 9.2), OK, in
  the new sandbox; `TestFrameProbed` with `CC_TEST_FRAMAC` (Frama-C 32.1),
  OK.
- The four modes of the legacy skeleton: rc 0, the same lines as before.
- The hostile run of `.kb/level1-tests.md` §3 (`TMPDIR` and `HOME` under
  `/tmp`, outside the repository; a `bwrap` that fails first on `PATH`;
  the `CC_*`, `GIT_*` and token variables; `taskset -c 0,1`): 489 tests,
  25 skipped, OK.
- The reviewer's experiments: every `r2_*` script now shows the fixed
  behaviour (no README line; `layer-not-of-a-system-session` and C-D0 on
  a contract-changed layer; the gate holds under `--no-model`; FAIL
  continues and `typed-file-missing`; the gate variants and the changed
  statement fail C-D0; `moved-aside:` in the record; no host file readable
  from the sandbox with `~/bin` on `PATH`). The `rv_*` scripts give the
  round-1 results again; `rv_actor_f1.py` (the unpinned `TestCcActor`)
  fails the same 8 subtests as before, by design.

## Fix round 3

This section applies `design/more-proofs-4-impl-review-3.md` (verdict NOT
YET: 0 blockers, 2 majors, 9 minors, 5 nits; round-2 findings 4 and 11
partial). Every finding was fixed; none was rejected. The §8 defaults are
kept. Tests are in `tests/test_depth.py` unless named otherwise; the
experiments of `.work-more-proofs/review{1,2,3}/` were run again as
regression checks.

### Major

| # | Fix | Tests |
|---|---|---|
| 1 (round-2 4) | The typed reader writes its reasons into the typed file, one `FAIL C-D9 <reason>` line each before `DEPTH-CHECK FAIL`, made stable by `stable_reason` (no path of the scratch directory `…/cc-depth.xxxx/`, no timing, one line), so a second run gives the same bytes. The lexer repeats them as its own `FAIL C-D9` lines beside the C-D0 gate line; the launcher stages them for the continue (system session: the typed file of `--systems`; contract session: the lexer's FAIL lines), without the C-D0 line that names the coordinator's typed file when reasons are there (nit 4). `report-format.md` (*The typed file*) says so. | `TestDepthLauncher.test_cd9_reason_reaches_the_session` (Lean and Rocq): a system session proves P2 from an axiom; the committed typed files `tests/fixtures/depth-cd9/{lean,rocq}.txt`, written by the real reader on that product, give the lexer's `FAIL C-D9 … depends on axioms: …` lines; the staged `depth-findings.txt` holds them and no `depth-typed-` path; the budget ends with `with FAIL lines: FAIL C-D9 …`. `test_cd9_fixture_regenerates` (probed, Lean and Rocq 9.2): the real reader writes those files byte for byte, and a second run gives no MISMATCH. The hand-written C-D9 case left `test_fail_is_continued`, whose stage contents are now checked (the stand-in harness records the `*-findings.txt` texts) |
| 2 | (i) `prompts/model-author.md` and `-rocq` (product and continue) and `prompts/model-auditor.md` and `-rocq` (check 3): in a model of the depth format the system layer stands for the sections; no section module is asked, and the contract session is told a finding about the system layer is not its to fix. The auditor names the file of each finding. `model-systems.md` and `-rocq` say the systems stand for the sections and that `audit-findings.txt` may hold the whole-model auditor's findings about the layer; `model-authoring.md` (*One module per section*) too. (ii) A route: when the latest collected whole-model auditor read this system layer (its new `layer-sha256:`) and failed it, `start model-author PREFIX --systems` is accepted once (`audit-route: <auditor>` in the record), outside the progress test, staged with the layer as laid and, as `audit-findings.txt`, the lines of that body that name a file or module of the system layer, `PROPERTIES.tsv`, `IDEALIZATIONS.md` or a `P<n>`, and name no key of the outline, no file or module of the contract layer, no contract, count or outline (`system_part`). Justification: the system session may read the architecture and its own layer; such a line tells it nothing else, so the barrier of §3.4 holds; a line that mixes both is dropped, not cut. | `test_model_audit_route_to_a_system_session` (Lean and Rocq): of a three-line body only the line about `Toy/System/Frame.lean` (`theories/System/Frame.v`) is staged; no outline, no contract file; `audit-route:`, no `depth-progress:`; the route is not offered twice |

### Minor

| # | Fix | Tests |
|---|---|---|
| 3 | `cc.md` (phase 2, step 5) and `barrier.md` (*Changes to the model*, step 4): a rebuild after `layers-changed` is measured without `--previous` (and its head with `--rebuilt`). | `test_layered_chain_and_rebuild_probed`: the rebuilt model is clean without `--previous`; with it, `FAIL C-D6 … of the previous model … fails` |
| 4, nit 5 | The reader runs `lake env lean --version` in the sandbox, and refuses a model with a `lakefile.lean` before Lake runs (`FAIL C-D9 lakefile.lean: …`); the lexer fails it on C-D0; `model-authoring.md` says lakefile.toml only. A system session's `lakefile.lean` is not laid and is now refused, so it is not lost silently. | `TestDepthLeanProbed.test_lakefile_lean_is_not_run` (an `#eval` that would write a marker: no marker, the C-D9 line). `TestDepthLean.test_fail_canaries` (`lakefile.lean`, C-D0 alone) |
| 5 | `cc.md` step 1: for a system session the build gate is `bin/cc-model-check.sh --depth … --systems` alone. | (documentation) |
| 6 | One reader of an audit body, `ag_verdicts` in the shared block `audit_gate`: the gate and the report (`audit:` and `judged:`) read the same lines (stripped, CRLF as LF). | `TestDepthLean.test_crlf_audit_body_reads_as_lf`: an indented CRLF body gives `audit:faithful` and `statements 2/2`; an indented `weaker` line fails C-D0 |
| 7 | (a) In a layered campaign `start model-auditor PREFIX` (whole model) is refused (`no-system-audit`, or the rebuild hint) unless the layer of `.next` is one a system session laid and a system auditor passed; `bin/cc-lint.sh --audit` of a depth-format model adds `mismatch system layer …` on the same test. (b) The system auditor is refused without the typed file of the layer (`typed-file-missing`) or when it does not end with PASS (`typed-file-fail`); so no contract session either (it needs that audit). | `test_contract_session_changes_the_layer` (whole-model auditor refused, `--audit` mismatch); `test_cd9_reason_reaches_the_session` (`typed-file-fail`). The launcher tests now type the layer before each system audit |
| 8 | `H8` is `accepted <systems-sha256> <identified-sha256>`; either digest changed makes it stale; C-C17 asks for both; `--state` prints the outcome as `h8-accept:`. `decisions.md`, `CANARIES.md`. | `TestEvaluationMeasured.test_statement_residual` (the old form fails C-C17 and keeps the cap; the `h8-accept:` line lifts it); `test_h8_bound_to_identified_lines` (prose keeps it, a changed `P1` line makes it stale) |
| 9 (round-2 11) | A probed chain with the real reader and the real lexer, Lean and Rocq 9.2, through the launcher, including the rebuild. | `test_layered_chain_and_rebuild_probed`; the C-D9 fixtures (finding 1) |
| 10 | After the architecture is replaced, the contract session, the whole-model auditor and the system auditor (without `.next`) name the rebuild: `layers-changed: … rebuild … start model-author PREFIX --systems …, then --no-model` (`layers_changed_since`: the layer was audited, never against the current identified lines). | `test_rebuild_after_layers_changed` |
| 11 | `dl_typed_name` (shared block `depth_layers`): `--systems` on a model that holds a contract layer writes `depth-typed-<12 hex>-systems.txt` (and the pairs file likewise); the lexer and the launcher read that name under `--systems`. | `TestDepthLeanProbed.test_systems_after_whole_run` (two files, no MISMATCH, the lexer clean); `TestDepthLean.test_systems_after_whole_no_mismatch_name` |

### Nits

| Nit | Fix |
|---|---|
| 1 | `ag_verdicts`: CRLF read as LF; a later `Auditor: FAIL` line and a `system <name> weaker` line without `C<n>` are problems. Canaries in `test_fail_canaries` |
| 2 | `toolchain_root`: a prefix is bound only when it is a toolchain (an elan home, an opam switch, a Rocq installation); under `~/.local/bin` the tool file alone is bound |
| 3 | `latest_audit_fail(…, sdig=…)`: a system session is given the FAIL body of a system auditor of its own layer only |
| 4 | the C-D0 line that names the typed file is not staged when the reasons are (finding 1) |
| 5 | the version is read in the sandbox (finding 4) |

The review's experiments were run again: `review3/exp/r3_chain.py` (Lean
and Rocq 9.2; output in `.work-more-proofs/fix2/out-r3_chain.txt`) shows
the reasons staged (`depth-findings.txt: ['FAIL C-D9 Toy.frame_len_ge
depends on axioms: Toy.cheat']`, the same on Rocq, and the key misspelled
for a contract session), `typed-file-fail` for the system auditor of X3,
the whole-model auditor refused in X1, the rebuild hints, and a staged
reason for a system session that lost its lakefile (now `no
lakefile.toml: …`, which the reader writes before Lake runs). Its two
errors are its own Lean-only cases run in its Rocq class (`lakefile.toml`,
`Toy/System/Frame.lean` of a Rocq layer). `r2_sandbox.py` and
`r2_sandbox_inv.py`: the project and the home stay hidden with this host's
`PATH`.

### Final state after fix round 3

- `make lint`: rc 0 (shellcheck, `py_compile`, ruff, mypy).
- `make test JOBS=12`: **498 tests, 15 skipped, OK**.
- Probed, with `CC_TEST_LAKE`, `CC_TEST_ROCQ` (Rocq 9.2) and
  `CC_TEST_FRAMAC`: `TestToy`, `TestDepthLeanProbed`, `TestDepthRocqProbed`,
  `TestDepthRocq` and the three probed launcher tests
  (`test_cd9_fixture_regenerates`, `test_layered_chain_and_rebuild_probed`,
  `test_step_two_end_to_end_probed`): 18 tests, OK, none skipped;
  `TestFrameProbed`: 2 tests, OK. The committed typed file of the toy's
  `nowitness` variant was regenerated (it now holds the build error as its
  `FAIL C-D9` line).
- The four modes of the legacy skeleton: rc 0, the same lines as before.
- The hostile run (`.kb/level1-tests.md` §3; `HOME` and `TMPDIR` under
  `/tmp`, removed afterwards; a failing `bwrap` first on `PATH`;
  `CC_DEPTH_SESSIONS=0` and the `CC_TEST_*` on missing paths among the
  variables; `taskset -c 0,1`): 498 tests, 29 skipped, OK.

## Fix round 4

Review: `design/more-proofs-4-impl-review-4.md` (NOT YET: 0 blockers,
2 majors, 2 minors, 5 nits). Each finding below is followed by its
outcome and the tests that hold it.

### Major

1. **The audit route stages free text (`system_part`).** Fixed by a
   closed grammar instead of a word filter. The whole-model auditor writes
   each finding about the system layer a second time as a line
   `layer <path> <P<n> | I<n> | -> <class>`, with `<class>` one of
   `build`, `axioms`, `grade`, `idealization`, `non-vacuity` and `digest`
   (`LAYER_CLASSES` in `cc-actor.sh`). `layer_findings` reads only the
   lines that are exactly that form after their blanks. It keeps those
   whose path is a file of `dl_system_layer` of `.next` (or its
   `IDEALIZATIONS.md`) and whose id is a `P<n>` line of the architecture
   of record or a home line of `IDEALIZATIONS.md`. It writes them again
   from their parsed fields. `audit_route` stages `Auditor: FAIL` and those
   lines, and nothing else of the body. The route is offered whenever one
   line is valid, whatever else the body says, so the dead end of a
   finding that holds the word "contract" is gone.
   `system_part`, `outline_key_names` and the banned-word regex are
   removed, so mutations M1 and M2 have no code left to act on. The
   `layer-sha256` match stays.
   - Prompts: `model-auditor.md` and `-rocq.md` ask for the grammar, with
     a path example in the model's own language. `model-systems.md` and
     `-rocq.md` describe what such a line holds.
   - Documents:
     - `barrier.md` (the `model-auditor` row) is rewritten.
     - `cc.md` step 5 is rewritten.
     - `.kb/cc-corpus.md` now lists what reaches a system session. Its
       false claim that "no line about a form or a count is ever
       staged" is corrected: the depth loop stages no such DEBT line, and
       a contract continue gets the lexer's FAIL lines.
   - Tests:
     - `test_model_audit_route_to_a_system_session` (Lean and Rocq) holds:
       - the six smuggling lines of the review and its three lines that a
         word filter dropped;
       - the dead-end line;
       - grammar lines with a contract-layer path, an unknown `P9` or
         `I7`, a class that is a key (`toy_open`), free text after the
         class, a double blank, and a path outside the layer.
       Only the two valid lines are staged, rewritten (one of them was
       indented). Neither `outline.json` nor a contract file is staged.
       With a `layer-sha256:` of another digest (Lean), no route is
       offered. The route is taken once.
     - `test_model_audit_route_without_a_layer_line`: a body of free text
       alone offers no route.
   - Mutations: removing the `layer-sha256` match (M5), the path test,
     the whole field test, or the `laid-sha256` condition, or using
     `match` for `fullmatch`, each turns these tests red.

2. **Readers do not stop at the layer under `--systems` (Rocq).** Fixed in
   both readers:
   - `depth_rocq` with `--systems` drops the files of `_RocqProject` that
     `dl_contract_file` names before it copies and compiles.
   - The lexer, under `--systems`, keeps only the `unread` entries of
     `rocq_model` that are files of `dl_system_layer`.
   - Tests:
     - `test_systems_readers_stop_at_the_layer` (level 1, Rocq, the
       stand-in typed file): the review's `Fail Definition
       toy_open_returns_zero_or_minus_one_when_already_open …` in
       `theories/Contracts/Session.v` reaches neither the lexer's output
       nor the system session's stage, which still holds `DEBT C-D3 P1`.
     - `test_systems_typed_reader_stops_at_the_layer_probed` (Rocq 9.2):
       the review's `Definition c_bad : nat := toy_open_returns_minus_one_…`
       is compiled by neither the typed reader under `--systems` (PASS)
       nor reaches the launcher's stage. The run on the whole model
       reports `does not compile`.
     Each test fails with its fix reverted.
   - `type_next` (the stand-in typed file) now writes the prelude digest
     of the model's own prelude. Before, a Rocq layer got the Lean one.

### Minor

3. **An unstable FAIL typed file.**
   - The reason of a failed Lake build is now `build_reason`: the
     `error:` lines of the output, without `error: build failed`,
     de-duplicated, sorted, each cut at 200 characters, and at most four.
     The job lines and the `trace:` lines are not `error:` lines, so they
     are dropped.
   - `stable_reason` also removes the directories of any other absolute
     path of the host, such as `/home/<user>/.elan/toolchains/…/bin/lean`.
   - A typed file that ends with `DEPTH-CHECK FAIL` is now written again
     instead of compared (the review's alternative). Only a PASS file is
     compared, and a mismatch is still `MISMATCH`.
   - `report-format.md` says so, and also that `--systems` stops at the
     system layer.
   - `test_build_reason_is_stable` uses the shape of Lake 5.0.0's own
     output on two failing modules, captured on this host. In one run
     module A ends first, in the other module B does; the job counters,
     timings, `cc-depth.*` directories and the toolchain path also differ.
     Both runs give the same reason. A scratch-file reason loses its
     directories and timing. The test fails with the sort removed.
   - The committed typed file of the toy's `nowitness` variant was
     regenerated. It now holds four sorted `error:` lines.

4. **Mutants M14, M19 and M20.**
   - `test_system_audit_findings_of_this_layer_only` lays layer A, audits
     it FAIL, then lays layer B, which gets A's body. A body for B that
     fails the gate without a FAIL line then stages no
     `audit-findings.txt`. This fails with the `sdig` filter removed
     (M14).
   - `test_toolchain_root_only_for_a_toolchain`: a `lake` under
     `~/.local/bin` is bound alone, never `~/.local` or the home. This
     fails with `toolchain_root` always true (M19).
   - The `lakefile_lean` fail canary now reseals: the typed file is laid
     again at the digest of the changed model and ends with PASS.
     `test_lakefile_lean_lexer_rule` asserts that the only FAIL line is
     `FAIL C-D0 lakefile.lean: …` (M20).

### Nits

1. **Where the H8 digest is printed.** `design/more-proofs-4.md` §3.6
   says that `--depth` prints the digest of H8. It is `--state` that
   prints it (`h8-accept:`), and `--depth` prints only the verdict on
   `judged:`. The design document is left as it is. `decisions.md` (the
   `H8` cap row), `report-format.md` (R-STATEMENT) and `cc.md` step 6
   name `h8-accept:`.
2. **A route session that writes nothing.** The route now closes only on a
   system session that took it (`audit-route:`) and laid a layer
   (`laid-sha256:`). `test_model_audit_route_without_a_layer_line` starts
   a route session that writes nothing, and the next session still gets
   the route. `cc.md` says so.
3. **`cc.md` step 2.** It now says "and not after the system audit except
   by the audit route of step 5".
4. **Dead code.** Removed: the CRLF handling of `ag_verdicts` (the body is
   read in text mode; `test_crlf_audit_body_reads_as_lf` still passes) and
   the launcher's own `+ c_d9` copy (the lexer repeats those lines).
5. **M11 and M12.** `test_contract_session_changes_the_layer` asserts the
   message of the first condition. `test_no_model_keeps_the_gate`
   asserts the message of the second, on a layer laid and not audited.
   `test_rebuild_after_layers_changed` asserts the rebuild hint of the
   whole-model auditor.

### Regression runs of the review's experiments

`review4/exp/r4_route.py` was run in Lean and in Rocq 9.2. The output is
in `.work-more-proofs/fix4/out-r4_route-*.txt`; the reviewer's files were
not touched.

- `test_after_contract`, `unread` and `nocompile`, both languages: the
  system session after a contract session gets `DEBT C-D3 P1 …` and
  `DEBT C-D4 C1 no-invariant` and nothing else. The Rocq compile error
  of `theories/Contracts/Session.v` is in the typed file of the whole
  model only.
- `test_route` now errors where the review had a route session. Its body
  is free text alone, so no route is offered, which is the intended
  result. Its record read then finds no actor.
- `test_route_filtered`: the line `check 6: …contract…` reaches only the
  contract session.
- The Rocq class's `test_x` and `test_lakefile_lean` are Lean-only cases.
  They erred the same way before this round.

### Final state after fix round 4

- `make lint`: rc 0 (shellcheck, `py_compile`, ruff, mypy).
- `make test JOBS=12`: **505 tests, 16 skipped, OK**.
- Probed, with `CC_TEST_LAKE`, `CC_TEST_ROCQ` (Rocq 9.2) and
  `CC_TEST_FRAMAC`: `TestToy`, `TestDepthLeanProbed`, `TestDepthRocqProbed`,
  `TestDepthRocq`, `TestDepthLauncher` and `TestDepthLean` give 101 tests,
  OK. The one skip is `test_T22_rocq_workshop_sessions_replayed`, which
  has no capture yet. `TestFrameProbed`: OK.
- The four modes of the legacy skeleton: rc 0, the same lines as before.
- The hostile run (as in round 3; `HOME` and `TMPDIR` under `/tmp`,
  removed): 505 tests, 30 skipped, OK.

## Fix round 5

Review: `design/more-proofs-4-impl-review-5.md` (NOT YET: 0 blockers,
1 major, 3 minors, 6 nits; round-4 finding 2 partial; M8 survives). The
coordinator also asked that the onebit toy be renamed away from Raft.

### Major

1. **Under `--systems`, the project files a contract session wrote reach a
   system session.** Fixed both ways the review offers.
   - **The launcher.** `cc.md` step 2 is now a rule of the launcher. In
     the depth-loop branch of `start model-author --systems`, the
     launcher exits 1 with `depth-loop-ended: a contract session wrote
     PREFIX-formal.next/ since the last system session …` when the latest
     collected model author that wrote `.next` is not a system session. A
     system session that laid nothing does not count as a writer;
     otherwise two empty route sessions would reopen the loop. The audit
     route and the continue on a system auditor's FAIL keep their own
     branches.
   - **The reader.** `cc-model-check.sh --depth --systems` now reads a
     *view* (`systems_view`): the files of the system layer, plus the
     project files (`_RocqProject`, `lakefile.toml`, `lean-toolchain`,
     `IDEALIZATIONS.md`, …) with the bytes the system session that laid
     this layer laid. Those bytes come from the `laid-file:` lines of its
     launch record (`laid_by_session`), or from `repro/laid-files/` when
     `.next` holds other bytes.
     - It falls back to the model's own project files when no record
       names the layer, or when the record has no `laid-file:` line (the
       committed depth fixture predates them).
     - No file of the contract layer and no README is in the view. So
       Lean under `--systems` no longer has a root file to build (N24).
     - A line of `_RocqProject` that names no source is quoted cut at 80
       characters, `repr` form.
   - Tests:
     - `test_systems_loop_over_after_a_contract_session` (level 1, stand-in
       typed file; renamed from `test_systems_readers_stop_at_the_layer`)
       covers seven leaks:
       - Lean: `toml-syntax`, `toml-lib`, `toml-args`, and the `-D`
         option;
       - Rocq: `rp-line`, `rp-missing`, `rp-arg`.
       Each is refused, with no secret on its output. It keeps round 4's
       lexer assertions on `Fail Definition …`, and the system start
       after that contract session is refused.
     - `test_systems_typed_reader_stops_at_the_layer_probed` now runs in
       Lean and in Rocq 9.2. For the non-compiling contract file and each
       leak variant of the language, the reader under `--systems` passes,
       and the secret is in neither its output nor its typed file. The run
       on the whole model fails.
     - With `systems_view` replaced by the model, the test fails in both
       languages: Lean on `FAIL C-D9 lakefile.toml: …`, Rocq on
       `_RocqProject names 'toy_open_…'`.
   - The route tests now expect the new refusal where they expected
     `progress 0 0` after a contract session.

### Minor

2. **`I<n>` ids from a file a contract session can write, without a
   bound.** Fixed.
   - `laid_idealizations` reads `IDEALIZATIONS.md` from the bytes the
     system session laid (as `stage_layer` stages them). The path
     `IDEALIZATIONS.md` is valid, and its `I<n>` known, only from those
     bytes.
   - Ids have at most four digits (`P[1-9]\d{0,3}`, `I[1-9]\d{0,3}`).
   - In the route test, the laid file has `I1` and the contract session
     adds `I2`. `layer IDEALIZATIONS.md I1 idealization` is staged; `I2`,
     `I7`, `I12345` and `P12345` are not.
3. **A whole-model FAIL with no valid `layer` line.** Fixed.
   - `collect` of a whole-model auditor of a layered campaign prints
     `layer-lines: <n> valid` and, for each line that starts with
     `layer` (after an optional `- `) and is not read, the reason: not
     the form, the path, or the id. When the body is a FAIL with no valid
     line, it says that no route opens and what answers it.
   - `start model-author --systems` exits with `no-audit-route: …` and
     names `start model-auditor PREFIX` again, or the contract session.
   - `cc.md` step 5 and `barrier.md` say so.
   - `test_model_audit_route_without_a_layer_line` uses the review's
     `axiom` line. The route test checks the collect messages for a
     bullet, a contract path and an unknown `I2`.
4. **Untested parts.**
   - The first line: a body `Auditor: PASS` with a valid line opens no
     route (N12).
   - The path `IDEALIZATIONS.md` and a known `I1` (N9).
   - `strip()` is no longer vacuous: the indented line has its own class
     (`P2 build`) and is staged (N7).
   - The Lean half of finding 2 of round 4 (N24) is the Lean subtest of
     the probed test above.
   - `test_fail_typed_file_is_stable_and_written_again` (level 1) uses a
     stand-in `lake` that prints the copy's path and timings, and fails
     twice for two reasons. The typed file holds the stable reason, and
     the second run writes the file again with no `MISMATCH`. Removing
     `stable_reason` from the reader (M8/N16b), or comparing FAIL files
     again (N17), turns it red.
   - `test_build_reason_is_stable` also checks a repeated line and the cut
     at 200 characters (N15b, N15d).
   - Each of these mutations was applied and turns the suite red.

### Nits

1. Removing `audit-route:` changes nothing in a tested case, because the
   digest also closes the route. The docstring of `audit_route` says so.
   The test is kept for a layer laid back byte for byte.
2. A route that is not taken was open without bound. It now closes after
   `ROUTE_SESSIONS = 2` sessions that took it. The test starts two route
   sessions that lay nothing, then gets `depth-loop-ended`. `cc.md` says
   so.
3. The re-emitted lines are sorted, and at most `LAYER_CAP = 20` are
   kept. Lines beyond the cap are named at collect.
4. The model-auditor prompts (Lean and Rocq) separate "how to write a
   finding about the layer" from "the two checks". They say that a line
   with a bullet, a tab, two blanks or another word is not read, and
   that the lines are sorted.
5. A `lakefile.toml` that Lake cannot read is now `FAIL C-D9
   lakefile.toml: Lake cannot read it: error: …` in the typed file, no
   longer rc 2 without a file (seen on the `toml-syntax` variant when the
   reader reads the model's own `lakefile.toml`).
6. `--audit` with a whole-model auditor whose body is `Auditor: FAIL` is
   left as it is on `main`: the coordinator reads that verdict when it
   promotes (`barrier.md`, *Promoting a model*). It is not in the plan.

### The toy renamed

The coordinator asked that nothing in `skeleton/depth/toys/onebit/`
suggest protocol-specific behaviour.
- Renames:
  - `raft-*` → `toy-*` (`toy-fun.json`, `toy-architecture.md`,
    `toy-formal/`, `toy-cc7/`);
  - namespace `Raft` → `Toy` (`Toy.lean`, `Toy/System/Node.lean`,
    `Toy/Contracts/…`, `Toy.Node`);
  - keys `raft_op_NNN` → `toy_op_NNN`;
  - `election_safety`, `log_matching`, `leader_completeness` →
    `p1_holds`, `p2_holds`, `p3_holds` (`P1Holds`);
  - the Lake package `raft` → `toy`.
- The architecture is now "Toy one-bit component", and its `P<n>` lines
  are neutral statements that the toy's theorems still do not prove. The
  point of the toy is kept: `shape C3 Toy.Node members 278 action-sets 1`,
  no FAIL and no DEBT, `judged: auditor - statements 0/3; H8 PENDING`.
- The six typed files and the pairs file were regenerated with the real
  reader (Lean 4.37.1), and `TestToy` (probed) gives them again.
- `CANARIES.md`, `tests/test_depth.py` (the variants, `TestToy`, and the
  stage-2 file list) follow.
- The design text still names `Raft.Node` (§3.5, §7). It is read-only;
  correction 3 of the earlier record stands, now as `Toy.Node`.

### Regression runs of the review's experiments

The output is in `.work-more-proofs/fix4/out5-*.txt`; the reviewer's files
were not touched.
- `r5_leak.py`, all eight variants (Lean: `toml-syntax`, `toml-lib`,
  `toml-args`, `toml-srcdir`, `toml-opt`; Rocq: `rp-line`, `rp-missing`,
  `rp-arg`): the next `start model-author --systems` is refused with
  `depth-loop-ended: a contract session wrote …`. The script's own classes
  `L5` and `L5Rocq` have no test method, so a wrapper in `fix4/` ran them.
- `r5_route.py`, Lean and Rocq 9.2 (`test_grammar`, `test_first_line`,
  `test_deadend`, `test_full`): all four pass.
  - The forty-line body stages eight sorted lines. The three `I<n>` lines
    of finding 2 are gone.
  - The dead end now gives `layer-lines: 0 valid` and `no-audit-route`.
- `r5_ideal.py` now errs where it read the record of a route session: its
  encoded id has 42 digits and is not in the laid file, so `collect` names
  it and no route opens.
- `r5_typed.py`: both tests OK.

### Final state after fix round 5

- `make lint`: rc 0.
- `make test JOBS=12`: **506 tests, 16 skipped, OK**. One test was renamed
  (`test_systems_readers_stop_at_the_layer` →
  `test_systems_loop_over_after_a_contract_session`) and one added
  (`test_fail_typed_file_is_stable_and_written_again`).
- Probed, with `CC_TEST_LAKE`, `CC_TEST_ROCQ` (Rocq 9.2) and
  `CC_TEST_FRAMAC`: `TestToy`, `TestDepthLeanProbed`, `TestDepthRocqProbed`,
  `TestDepthRocq`, `TestDepthLauncher`, `TestDepthLean` and
  `TestFrameProbed` give 104 tests, OK. The one skip is the Rocq workshop
  replay, which has no capture.
- The four modes of the legacy skeleton: rc 0, the same lines as in round 4.
- The hostile run: 506 tests, 31 skipped, OK. Its temporary directories
  are removed.
