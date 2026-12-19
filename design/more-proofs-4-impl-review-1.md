# more-proofs-4: implementation review 1

Review of the uncommitted implementation of `design/more-proofs-4.md` on
branch `more-proofs` (working tree over `72326ff`), 2026-12-19. The
implementer's record (`design/more-proofs-4-implementation.md`) was checked,
not trusted. Scope as agreed: every stage of §7 but 3b and the observations;
the §8 defaults (C-C22 WARN, H8 as designed, C-B11 once per key, C-V9
advisory) are not findings.

Short names: `bin/` = `templates/common/tools/bin/`, `skills/` =
`templates/common/skills/`, `depth/` =
`skills/cc7-sl/references/skeleton/depth/`. Experiments are in
`.work-more-proofs/review1/exp/` (`rv_*.py`, each reuses the classes of
`tests/test_depth.py`).

## Verdict

**NOT YET: 1 blocker, 10 majors** (13 minors, 5 nits).

The breadth is there: every stage has code, documents, a fixture and tests,
`make lint` and `make test` are green, the legacy skeleton and
`examples/cc/apparmor` are unaffected, and the stage-0 numbers are the
expected ones. What blocks is on the two axes the design cares most about:

- **the barrier**: `collect` of a system session lays its product over a
  `PREFIX-formal.next/` that no session logged, and that content is then
  staged for the system auditor and for Author B (finding 1); the stage of a
  system session and of the system auditor holds the README and every other
  non-source file a contract session wrote (finding 2);
- **fail-open rules**: several rules stop applying exactly when their input
  is missing or evaded (a depth report that fails lifts `H8`; a key with no
  contract leaves every cap; `assumed … needs I9` removes debt with no `I9`;
  an invariant row re-kinded `K1` escapes C-V9; `Auditor: PASS` is read from
  one line).

## Findings

### Blocker

**1. A `.next` that no session produced is laundered into a "laid product"
and staged for code-blind sessions.**
`bin/cc-actor.sh:2633-2658` (`collect`, system session), `:1064`
(`laid_product`).
The contract-session `collect` replaces `.next` (`rmtree` then copy). The
system-session `collect` does `os.makedirs(p.next, exist_ok=True)` and copies
its files over whatever is there, then records `laid-sha256: sha_dir(.next)`.
From then on `laid_product()` makes that directory a legitimate source for
every stage.
Evidence (`rv_launcher.py RV.test_rv_launder`): with a hand-written
`toy-depth-formal.next/Toy/System/Hand.lean` and `HINTS.md` ("toy_open
increments n->opened at session.c:42") present before the first
`start model-author --systems`:

```
AUDITOR STAGE:  [... 'model/HINTS.md', ... 'model/Toy/System/Hand.lean', ...]
CONTRACT STAGE: [... 'model/HINTS.md', ... 'model/Toy/System/Hand.lean', ...]
```

`Hand.lean` is also inside `systems-sha256`, so it is the audited system
layer (G5 of §2.1 is false for it). The legacy flow has no such path.
Fix: in `collect`, lay over `.next` only when `.next` is absent or is itself
a logged or laid product (`logged_product`/`laid_product` on its digest
before laying); otherwise move it aside and start from the product alone.
Add the launcher test (a foreign file in `.next` before the first system
session is in no later stage and not in `.next`).

### Major

**2. The system session and the system auditor are staged with files the
contract session wrote.**
`bin/cc-actor.sh:1127` (`stage_layer`), `dl_contract_file` of the shared
block.
§3.4 puts the README in the contract layer ("the README, which grades the
same names") and says the system stage never holds the contract layer.
`stage_layer` copies every file that is not `<Root>.lean`,
`<Root>/Contracts/` or `Oddities`: so `README.md`, `lakefile.toml`,
`IDEALIZATIONS.md` and any other file come along.
Evidence (`RV.test_rv_readme_leak`): after a contract session whose product
holds `README.md` (it lists `Toy.c_toy_open …`), `NOTES.txt` and a changed
lakefile, the next `model-auditor --systems` is staged with
`model/README.md`, `model/NOTES.txt`, `model/lakefile.toml`. A later
`model-author --systems` would be too (here it was refused only because the
pair was `0 0`).
The test that should catch it is vacuous: in
`tests/test_depth.py:1214` the `.next` staged never holds a contract layer,
so "no file of the contract layer" is asserted on a directory that has none.
Fix: stage the system layer by allow-list (`dl_system_layer` plus the
project files a system session itself laid: keep their names in the launch
record, or stage `lakefile`, `lean-toolchain`, `_RocqProject`,
`.gitignore`, `IDEALIZATIONS.md` only when their digest is that of the last
system session's product); never `README.md`. Test it on a `.next` that
holds a full model.

**3. The system-audit gate reads one line.**
`bin/cc-actor.sh:1109` (`system_audit`), `bin/cc-lint.sh:4272` (C-D0).
§2.3 and §3.6: no contract session before a body that says `Auditor: PASS`
*with one `statement` line per proved property* (and one `system` line per
system); any `weaker` or `unrelated` is a FAIL.
Evidence (`rv_d.py D.test_mut`): a body `Auditor: PASS` with `statement P1
unrelated`, and a body that is only `Auditor: PASS`, both pass C-D0 (exit 0;
`judged: … statements 1/2` and `0/2`); the launcher applies the same
one-line test.
Fix: in both places a PASS needs one `statement P<n> faithful` line per row
of grade `thm` or `assumed` and one `system <name> C<n> faithful` line per
system of an `invariant` row; anything else is treated as `Auditor: FAIL`
(C-D0 in the lexer, `no-system-audit` in the launcher). Two canaries.

**4. `assumed` with `needs I<n>` removes C-D3 debt without any `I<n>`.**
`bin/cc-lint.sh:4481`.
Evidence: `P2` regraded `assumed` / `needs I9` on the fixture, whose
`IDEALIZATIONS.md` says "None.": no `DEBT C-D3`, `progress: 0 0`,
`statements 2/2`. An author can empty the debt and end the depth loop by
typing a grade (principle 6 of §2.4).
Fix: C-D1 FAIL when the `I<n>` of a `needs` reason is no home line of the
model's `IDEALIZATIONS.md`; the typed reader should print the axioms of an
`assumed` row's theorem as it does for `thm`.

**5. A key with no contract leaves every cap and C-C22.**
`bin/cc-lint.sh:4473` (`DEBT C-D2 unassigned opaque <n>`), `:1913`
(`opaque_keys`).
A key the lexer finds no declaration for "counts as opaque" (§3.5), but it
is counted under `unassigned`, which `opaque_keys` (the ADV_FSP.6 leg of
`R-DEPTH`) and `pass_problems` (C-C22) never read.
Evidence (`rv_d.py EV.test_undeclared`, measured copy): with the `opaque`
contract of `toy_log` removed, `R-DEPTH` goes from `['ADV_FSP.6']` to no cap
at all, and the C-C22 line on `ADV_FSP.6.2C` disappears. In Rocq the same
is obtained without removing anything, by `Example c : Contract := …` (both
Rocq readers list contracts by the one pattern `Definition … : Contract :=`;
`rv_rocq2.py`, case *Example-contract*: `DEPTH-CHECK PASS`, `DEBT C-D2
unassigned opaque 1`).
Fix: count unassigned keys as inside the boundary in `opaque_keys` and
C-C22 (their component is unknown), and make the Rocq typed reader list
every constant of type `Contract` (`Search` or `Print Module` over the
contract modules), as the Lean one does with `#cc_contracts`, so that C-D1
catches a contract the lexer did not read.

**6. A depth report that fails or cannot be computed switches rules off.**
`bin/cc-lint.sh:1859-1880` (`record_depth`), `:3705-3716` (`depth_report`),
`:3734` (`frame_problems`), `:4528` (`ratchet`). Deviation 20.

| Case | Effect, run |
|---|---|
| typed file of the model of record removed (`rv_lint.py EV.test_failed_caps`) | caps go from `R-DEPTH [ADV_FSP.6]` + `H8 [ADV_SPM.1, ADV_TDS.6]` to `R-DEPTH [ADV_TDS.6]` alone; after re-pasting, the evaluation lint **exits 0** with no `R-STATEMENT` asked; only two `WARN C-C22` |
| same, on the overlay (`rv_ov.py`, last case) | C-V9 prints nothing, even with `--frame` and a function missing from the frame file |
| typed file of `--previous` absent (`rv_d6.py`) | C-D6 prints nothing, exit 0, although `toy_poke` left the members |
| an exception in the lexer (an unreadable file: `EV.test_crash_legacy`) | `--depth` ends in a Python traceback; `depth_report` returns `[]`, which `record_depth` reads as **legacy** |

Deleting one file must not lower the residuals of a format-1 campaign.
Fix: `failed` (and an exception) keeps the widest caps of a measured model
(`R-DEPTH` on ADV_SPM.1, ADV_FSP.6, ADV_TDS.6 and `H8`), C-V9 and C-D6 print
one line of their own rule when the model has a prelude and its report
fails, and `depth_report` distinguishes "legacy" from "could not be
computed". A real FAIL in the evaluation mode would be better than a WARN
here (it is not the §8 question: the oracle is absent).

**7. C-V9 rule 1 is evaded by the kind of the invariant row.**
`bin/cc-lint.sh:3772`.
Only a row of kind `K2` is checked; nothing requires an `invariant` theorem
to be K2 (rule 4 refuses K6 only).
Evidence (`rv_ov.py OV.test_kind_evasion`): row `T1` re-kinded `K1`, `K3`,
`K4` or `K5`, still `PROVEN`, member row `T5` at `TOOL-LIMIT`: `CC-LINT
PASS` under `--frame`.
Fix: a catalogue row whose theorem is an `invariant` row of
`PROPERTIES.tsv` must be K2 (and a `law` row K1 or K4), as
`overlay-ledgers.md` already states; then rule 1 applies whatever the kind.
One canary.

**8. The Rocq pairs file does not show what `H8` must read.**
`bin/cc-model-check.sh:1489-1490` (`"closure": {}`, action set `"-"`).
§3.6: the pairs file prints the predicate, the `System` value and the
constants those name, to depth 2, and per system the distinct action sets.
The committed `depth/toy-depth-cc7/repro/properties-6a3071b55942.md`
(Rocq) holds the type of the theorem and `Print Session` only: no
`OpenedCounted`, no `sessionStep`, `St`, `Act`, `frameLen`; "action sets 1"
is the size of the set `{"-"}`, a constant. The Lean file has all of it.
Not recorded as a deviation.
Fix: `Print` the constants of the model that the theorem's type and the
system name (the `model_names` helper already finds them in a `Check`
output), one more level for depth 2, and read the action set from the
contract's source text as the lexer does.

**9. The committed Rocq typed file claims a tool that never ran; stage 2b is
not accepted.** Deviation 2.
`depth/toy-depth-cc7/repro/depth-typed-6a3071b55942.txt:5` reads `tool:
Rocq 9.2.0 (OCaml 4.14.2) rocq-stdlib unknown`. It was produced by Coq
8.20.1 behind `.work-more-proofs/rocqshim/rocq`, which answers
`-print-version` with `9.2.0` and rewrites `From Stdlib` to `From Coq` in
the copy. A typed file is evidence by design (the `tool:` line is its
toolchain identity, and the evaluation re-runs it as an oracle): one that
names a version that did not run is not acceptable in the tree, fixture or
not, and `tests/test_depth.py:843` strips the `tool:` line before comparing,
so nothing would ever notice.
Also untested for Rocq, against "the same list on `depth/formal-rocq`":
the typed canaries (axiom behind `moves`, wrong key, invariant about another
system) and `MISMATCH`. I ran them by hand through the stand-in: all four
fire (`rv_rocq.py`, `rv_rocq2.py`), and `trivial`/`foreign` are marked. So
the code is plausible; the acceptance is missing.
Right handling, in this order of preference:
1. regenerate both Rocq files with the real Rocq 9.2 of `sdks/rocq` (a
   workshop run, the same that must capture the 9.2 output forms), commit
   them, and add the Rocq typed canaries and `MISMATCH` to
   `TestDepthRocqProbed`;
2. until then, do not commit a false line: either commit the files with the
   truth (`tool: Coq 8.20.1 (stand-in: From Stdlib read as From Coq)`) and a
   sentence in `CANARIES.md` that the Rocq typed file is unverified on 9.2,
   or leave the Rocq typed and pairs files out and let the Rocq level-1
   tests build them from the Lean ones as `type_next` does. In both cases
   stage 2b stays open in the record, and the marker must not ship a Rocq
   format 1 on that basis.

**10. A model change whose architecture changed has no path in format 1.**
`bin/cc-actor.sh:1614` (`--systems` with `--candidate` is a usage error),
`:1891` (the audit test is skipped for a candidate).
§3.8 item 4 relies on "no system session is started in a transaction whose
architecture is unchanged", so one is expected when it changed. A system
session can only read `PREFIX-architecture.md` of record; in the
transaction the new text is `PREFIX-architecture.next.md`. A new `P<n>`
therefore needs a row in `PROPERTIES.tsv`, which only a system session may
write, and none can be started (`start model-author toy-depth --systems
--candidate`: exit 2, `rv_df.py`). Neither `cc.md` nor `barrier.md` says
what to do; no test runs a transaction in a format-1 project.
Fix: accept `--systems --candidate` for both roles (candidate architecture,
never the candidate outline), state the order in *Changes to the model*,
and add one launcher test; or state that such a change is a `--fresh
--from=model` rebuild and make `start … --candidate` refuse with a named
reason when the candidate architecture's `P<n>` set differs.

**11. Three agreed outputs are neither computed nor checked (G6).**
- ETR §3 "lists every `P<n>` and `X<n>` that no SFR covers" (§2.3, §3.9,
  C-C20): absent from the linter, the skeleton and `report-format.md`.
- The text of `R-DEPTH`: "the ids, in two sets: cited by an SFR of the
  matrix, cited by none", and "three numbers" for the ADV_FSP.6 leg. No
  printer gives them; C-C16 reads the components only. An agent types three
  counts (deviation 22 rests on this).
- `/cc` printing the `component`, `DEBT C-D5` and `judged:` lines at the end
  of phase 2 (§3.2, §4): not in `templates/c/commands/cc.md`.
Fix: print the two sets and the three numbers (`--state`, or two lines of
`--depth` in the evaluation), compare them in C-C16; add the ETR §3 list to
C-C20; add the sentence to `cc.md`. Not recorded as deviations.

### Minor

**12.** `bin/cc-lint.sh:2736`: C-C17 fails a valid `H1` outcome whose free
text starts with a capital C (`components: C2 Codec only` gives `FAIL C-C17
… H1 names Codec`), while `boundary()` reads `C2`. Parse with the regular
expression of `boundary()`.

**13.** `bin/cc-lint.sh:4099` (`system_audits`): the lexer accepts a system
audit from `launch-model-auditor-<n>.txt` and `audit-body-…md` alone; no
barrier log, no result (`collected: … NOT-HELD` passes, run). The fixture
has no barrier log at all. Require the log with `HELD`/`UNVERIFIED`, as
`collected_ok` and `logged_product` do, and add the two logs to `depth/`.

**14.** C-D1 gaps (`bin/cc-lint.sh:4347` and around): the README grade is
compared for `thm` rows only (a `def` row graded `[thm]` in the README
passes, run); a `thm` `law` row with no `law` line in the typed file counts
as proved (run: no debt). Require the line; compare every grade.

**15.** C-V9 details not checked (`rv_ov.py OV.test_misc`, all `CC-LINT
PASS` under `--frame`): a member row of another kind or grade; the
`evidence` cell of a frame line naming no file; a footprint without a
`ghost` line. Deviation 17: `TOOL-LIMIT` is a sound choice for "alone", but
add an assertion that the `OPEN` status the plan names also gives a `FAIL
C-V9` (beside C-V5).

**16.** `bin/cc-actor.sh:1903`: the first contract session is staged with a
`depth-findings.txt` that says `FAIL C-D1 no allContracts in the contract
layer` and `… no count theorem` (`rv_df.py`): the lexer was run without
`--systems` on a layer that has no contract yet. Stage it only on a
continue (a logged contract product).

**17.** Deviation 15, `tests/test_templates.py:6983`: all 43 `TestCcActor`
tests run on a legacy pin. With the marker kept (`rv_actor_f1.py`) 35 pass
unchanged; 8 subtests of 4 tests differ only by the prelude,
`depth-findings.txt` and `.refs/model-authoring.md` in the expected stage
lists. Pin those four (or give them both expectations) and let the rest run
on the default, which is what every new project is. Format 1 is untested
under `opencode`, `copilot` and Rocq.

**18.** Documents. `model-authoring.md` and `-rocq` lack the sentence of §2
(§6 promises it there: the absence of debt is not a result).
`report-format.md` omits lines the lexer prints: `INFO C-D7 grades:`, `INFO
C-D7 forms:`, `DEBT C-D2 unassigned opaque <n>`, `judged: legacy (…)`,
`judged: not measured (C-D0)`, the FAIL lines (single home).
`overlay-ledgers.md` says a theorem named in `PROPERTIES.tsv` is never K6
while deviation 10 and row `T2` of the fixture allow the `excludes` theorem:
say so there. `decisions.md` says "bucket `ATTESTED:human`": it is the
`attest` column (`bin/cc-lint.sh:2768` also tests `bucket`, which C-C5
refuses: dead code). `barrier.md` calls `laid-sha256` the digest of the
system layer; it is that of the whole `.next`.

**19.** `.kb/level1-tests.md` §2 lists the host capabilities and was not
updated for Frama-C (`CC_TEST_FRAMAC` or `frama-c` on `PATH`);
`tests/README.md` does not mention `tests/test_depth.py`.

**20.** `bin/cc-model-check.sh:844`: the sandbox of the typed reader is
`--ro-bind / /`, so the code of the model (elaboration, a `lakefile.lean`)
can read the whole project, C sources included; §3.5 asks for a sandbox
"built as for a model session". Bind the toolchain and the copy only.

**21.** 2c on Rocq: the C-D4 and C-D5 debt canaries run on `formal-lean`
only (`CANARIES.md` says "(Lean)"); `TestDepthRocq.debt_canaries` has four
cases. Add the three.

**22.** `bin/cc-lint.sh --depth` ends in a traceback on an unreadable file
(`PermissionError` in `dl_digest`); print one line and exit 2.

**23.** The record is wrong on deviation 1: no probed test "covers a changed
model", and none can (a changed model has another digest, so another file
name; `MISMATCH` exists only for the same model). The cell of §7 should be
reworded; the test is right.

**24.** `TestMarker.test_marker_commit_holds_stage_2` checks the working
tree until there is a commit, and afterwards passes trivially for a listed
file that predates the branch unless its text is in `STAGE_2_TEXTS` (4 of
the 5 are; `model-authoring-rocq.md` is not, and the six changed prompts
and documents are not listed). List a stage-2 text for each changed file.

### Nits

- `bin/cc-actor.sh:389`: the usage line has no `--systems`.
- `bin/cc-lint.sh:16`: the header says `C-B0..C-B10`; C-B11 exists.
- `phi-canary.py`, `link-write`: the mutant also breaks `assigns *n`, so it
  would fail without the frame postcondition; widen `assigns` in the mutant.
- `frame_problems` and `overlay_profile` return nothing for an overlay not
  named `PREFIX-acsl` (the existing convention of C-V8; say it in the usage).
- `depth_report` runs `print_depth` in-process and catches `SystemExit`; a
  function that returns lines would remove the capture and finding 22.

## Completeness

| Plan item | Status |
|---|---|
| **Stage 0** format function, `depth-format:` in `--state`, `depth_format` in `profile_problems`, `--depth` legacy | implemented and tested; nine repositories through `--state`; one text in three scripts tested |
| Stage 0 numbers (dqlite 30/8/36, apparmor 88/84/4/175, skeleton 3) | implemented and tested; re-run by hand, equal |
| Shallow format-1 `start` exits 1 `shallow-repository` | implemented and tested |
| **Stage 1** C-B8 (FAIL only for an intent author's candidate, format 1), C-B9, C-B10 | implemented and tested (each FAIL alone; WARN lines exact; person and legacy: WARN) |
| Skeleton `--barrier`: one new line | implemented and tested |
| Old pin: no C-B8 in `lint-findings.txt`, no `rejected:` | implemented and tested (the `rejected:` half follows from the gate not failing; not asserted on a launcher run) |
| `cc-approve.sh` prints C-B8 to C-B10 | implemented and tested |
| `architecture-outline.md`, two intent prompts, `barrier.md` sentence | implemented |
| **Stage 2a** Lean prelude (Appendix A, digest), `PRELUDE_DIGESTS` last entry | implemented and tested |
| Lexer, C-D0 to C-D3, C-D7, C-D8; exact expected lines; canaries | implemented and tested; divergent: findings 3, 4, 5, 14 |
| Typed reader Lean (C-D9, two files, MISMATCH, exit 2) | implemented and tested (probed, ran here) |
| Prelude under each toolchain | implemented and tested (8 toolchains, ran here) |
| **Stage 2b** Rocq prelude (Appendix B, digest), lexer | implemented and tested at level 1 |
| Rocq typed reader | implemented; probed test = regenerate only, run on Coq 8.20.1 through a stand-in; typed canaries and MISMATCH untested (finding 9) |
| Rocq pairs file | divergent (finding 8) |
| `ROCQ_UNREAD` fails closed; `PROPERTIES.tsv` admitted by the layout step | implemented and tested |
| **Stage 2c** `--systems` sessions, stage, laid product, `systems-sha256:` | implemented; the stage test is vacuous for the contract layer; findings 1, 2 |
| Contract session changing a system file: `FAIL C-D0` | implemented and tested (lexer level) |
| C-D4, C-D5 canaries | implemented and tested (Lean; Rocq missing, finding 21) |
| The toy and its five variants, exact lines | implemented and tested (qualified `Raft.Node`, deviation 3); typed files regenerate (probed, ran here) |
| Authoring references, eight prompts | implemented; §2 sentence missing (finding 18) |
| System auditor's lines as a gate | divergent (finding 3) |
| **Stage 2d** order of §3.7, `depth-findings.txt` content, budget, progress pair, no contract before audit PASS, old pin | implemented and tested |
| `cc.md` phase 2 | implemented; the phase-2 print missing (finding 11) |
| Marker last, test | implemented; the test is weak until committed (finding 24) |
| Transaction in format 1 | missing (finding 10) |
| **Stage 3a** C-V9 (seven canaries) | implemented and tested as FAIL under `--frame`, WARN otherwise; divergent: findings 6, 7, 15 |
| C-D6 | implemented and tested; silent when the previous model is not measured (finding 6) |
| C-B11 (two canaries), C-C14 | implemented and tested |
| Frama-C example; two `phi-canary.py` classes | implemented and tested (probed, ran here) |
| Step-3 documents (`overlay-ledgers.md`, `obligation-kinds.md`, `model-lean.md`, `model-rocq.md`, `SKILL.md`) | implemented |
| **Stage 3b** | out of scope, not done |
| **Stage 4** `R-DEPTH`, `H8`, `CAP_RESIDUAL`; skeleton re-pasted; C-C16, C-C13, C-C20 canaries | implemented and tested; divergent: finding 6 |
| `H8` in C-C17, `components:` of `H1`, boundary | implemented and tested; finding 12 |
| `R-STATEMENT` required, lifted, stale | implemented and tested |
| C-C18 `keys:` cell | implemented and tested |
| C-C21 | implemented and tested (also refuses a prelude theorem and a foreign name, run) |
| C-C22 (WARN) three cases, `VERIFIED` citation, `ATTESTED:human` | implemented and tested as WARN |
| "a `keys:` cell changes no number of the residual" | weaker than the cell (deviation 22; finding 11) |
| ETR §3 list; residual texts | missing (finding 11) |
| `decisions.md`, `report-format.md`, `toe-profile.md`, `cc-eal7`, `cc7-sl/SKILL.md` | implemented; finding 18 |
| **§5** identifiers | all present (`grep`); `functions-excluded.cmd`/`.log` are documentation only, as designed |
| **Appendix A, B** | byte-identical to the stated digests (tested) |
| **Appendix C** | implemented for Lean (two passes, `#bodiless`, probes); Rocq form implemented |
| **Appendix D** | `PROPERTIES.tsv` in `model-authoring.md`; depth report and typed file in `report-format.md` (incomplete, finding 18); frame files in `overlay-ledgers.md` |
| `.kb/cc-corpus.md` | two concepts added; headers and order conform to `agents.md` |
| `examples/cc/apparmor` | unchanged |

## Barrier and human-only rules

- `human:` rows: only `cc-approve.sh` writes them; its change prints lines
  and nothing else. No new code writes a row of a decision.
- `H8`: read, never written; `decisions.md` says only a person sets it; the
  outcome is bound to `systems-sha256` and goes stale (tested). As for `H5`,
  nothing mechanical tells who typed the row: unchanged trust.
- `ATTESTED:human` exempts a row from C-C22 through the existing `attest`
  column, guarded as before by the sign-off line (C-C16).
- No outline, counts or `changes.txt` in a system stage (tested). No form or
  count line in `depth-findings.txt` (tested, exact text). **But** findings 1
  and 2: files that are not the system layer reach the system author, the
  system auditor and Author B.
- The once-per-key exception is bounded by C-B11 before Author B and by
  C-C14 after; a document without a `**Keys:**` line is outside it, as
  designed.
- An agent-typed exemption exists in finding 4 (`needs I<n>`), and the
  ratchet's `gap:` excuse accepts any gap document that mentions `C<n>`
  (as designed; visible in the `O#` row).

## The 23 deviations

| # | Deviation | Verdict |
|---|---|---|
| 1 | MISMATCH tested by tampering | acceptable; the record's last sentence is wrong (finding 23) |
| 2 | Rocq through a stand-in | **not acceptable as committed** (finding 9) |
| 3 | qualified system names | acceptable; correct §3.5 and §7 of the design to `Raft.Node` |
| 4 | toy uses P1 to P3 | acceptable |
| 5 | Rocq shadowing gives C-D1 | acceptable (fails closed; the reference warns about shadowing) |
| 6 | `depth: 1 (adopted, with a prelude)` | acceptable |
| 7 | C-D0 reported alone | acceptable (it is the precondition) |
| 8 | launch-record keys | acceptable; fix the description of `laid-sha256` |
| 9 | `--frame` | acceptable: it is how the WARN default and the FAIL canaries coexist |
| 10 | an `excludes` theorem may be K6 | acceptable; write it in `overlay-ledgers.md` (finding 18) |
| 11 | `gap:` line of the promotion marker | acceptable |
| 12 | the lexer writes no report file | acceptable |
| 13 | a Rocq depth campaign also stages `model-authoring.md` | acceptable |
| 14 | `dl_roots` counts directories | acceptable |
| 15 | `TestCcActor` pinned legacy | **should be narrowed** (finding 17) |
| 16 | Frama-C 21/22 for 28/29 | acceptable: the test asserts one failure and its goal name, which is what matters; re-run here, same result. The fixture is not the file set of §9: correct the number in the design |
| 17 | `TOOL-LIMIT` for `OPEN` | acceptable; add the `OPEN` assertion (finding 15) |
| 18 | C-C22 is a WARN | acceptable (§8 default) |
| 19 | the "no keys" case fires as laid | acceptable: it is §3.9 |
| 20 | a failed report caps ADV_TDS.6 as legacy | **should be fixed** (finding 6) |
| 21 | measured copy built by the test | acceptable (the fallback of §7); it is not a fixture a person can lint by hand, and `CANARIES.md` says how it is built |
| 22 | "changes no number" tested on components | acceptable only once finding 11 is fixed |
| 23 | C-C20 silent on a missing section | acceptable |

Unrecorded deviations: findings 2 (README staged), 3 (audit gate), 8 (Rocq
pairs file), 10 (`--systems --candidate`), 11 (three outputs), 13 (records
without a log), 16 (findings on a first contract session), 20 (sandbox).

## Conventions

- **Single home**: formats are in `report-format.md`, `model-authoring.md`,
  `overlay-ledgers.md`, `barrier.md`; gaps in finding 18.
- **Canaries**: every FAIL canary is asserted alone (C-B8, C-D0, C-D1, C-D6,
  C-V9, C-C13, C-C16, C-C17, C-C18, C-C20, C-C21; C-B11 and C-C14 against a
  base); WARN and debt canaries assert exit 0 and the exact line;
  `CANARIES.md` has the convention and a list for `depth/`.
- **Hermetic**: `tests/test_depth.py` has the two lines, builds every
  environment with `minimal_env`, reads `CC_TEST_LAKE`, `CC_TEST_ROCQ`,
  `CC_TEST_FRAMAC` with `host_env` and skips. Run in a hostile environment
  (below): green.
- **Linters**: clean.
- **Corpus**: no document added; the fixture is 560 KB of text.
- **Legacy skeleton**: unchanged but the three re-pasted reports; four modes
  pass.

## What I ran

Tools: Python 3.14.4, git 2.53.0, bubblewrap 0.11.1; ruff 0.17.7, mypy
2.4.1, shellcheck 0.11.0 (the pins of `tests/requirements-lint.txt`, in a
venv under `.work-more-proofs/review1/`); Lean 4.37.1 and Lake 5.0.0 (elan
toolchains 4.29.1, 4.32.0, 4.33.0, 4.34.0, 4.34.1, 4.35.0, 4.36.0, 4.37.1);
Coq 8.20.1, Frama-C 32.1, Alt-Ergo 2.6.3, Z3 4.13.3 (opam switch
`framac-coq8`); no `rocq`.

| Run | Result |
|---|---|
| `make lint` | exit 0: shellcheck ok, ruff "All checks passed!", mypy "no issues found in 18 source files" |
| `make test JOBS=10`, `lake` on `PATH` | **465 tests, 13 skipped, OK** (264.7 s). Skips: 3 no Rocq toolchain, 1 `TestDepthRocqProbed`, 2 no Frama-C, 2 no captured Rocq session, 2 corpora not imported, 3 `creusot-launch`. The Lean probed tests ran |
| `TestDepthRocqProbed`, `TestFrameProbed` with `CC_TEST_ROCQ` (the stand-in) and `CC_TEST_FRAMAC` | 3 tests OK (60.7 s) |
| `tests/test_depth.py` in a hostile environment (level1-tests.md §3: hostile `HOME`, tokens, `CC_*` including `CC_DEPTH_SESSIONS=0`, `GIT_DIR`, a `bwrap` that fails, `taskset -c 0,1`) | 55 tests OK, 7 skipped |
| Four modes on a copy of the skeleton | all exit 0: `WARN C-C17` (H2); clean; `WARN C-B2`, `WARN C-B8 … legacy text`; clean. `--rollup`: `ADV_TDS.6 … capped by R-DEPTH ADV_FSP.6` |
| `--depth` on `dqlite-analysis-formal` | `depth: legacy (adopted)`, `thm 30 def 8 assumed 0 (36 names)`, `DEBT C-D5 legacy`, exit 0 |
| `--depth` on `examples/cc/apparmor/lean` | `thm 88 def 84 assumed 4 (175 names)`, exit 0 |
| `--depth` on the skeleton | `depth: legacy (no repository)`, 3 names, exit 0 |
| `auto-wp.py --c --driver cc` in a scratch directory | the marker (`1`) and both preludes are installed |
| `TestCcActor` with the marker kept | 43 tests, 8 subtest failures in 4 tests (finding 17) |
| Rocq typed canaries by hand (stand-in) | axiom, wrong key, other system: `DEPTH-CHECK FAIL`; tamper: `MISMATCH`; `trivial`, `foreign` marked |
| My mutations | findings 1 to 7, 10, 12 to 16 (each quotes its script) |

Not run: Rocq 9.2; LXD and container tests; any LLM session.
