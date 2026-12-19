# Review 4 of the implementation of `design/more-proofs-4.md`

**Verdict: NOT YET** — 0 blockers, 2 majors, 2 minors, 5 nits.

Scope as agreed: every stage of §7 except 3b and the column "Observations
to record". The defaults of §8 (C-C22 WARN, H8 as designed, the once-per-key
exception of C-B11, C-V9 advisory, questions 5–6 unclaimed) and the two
corrections of the design text (`Raft.Node`; Frama-C 21/22 against 28/29)
are not counted. The tree reviewed is the uncommitted work of the branch
`more-proofs` (`git diff` and the untracked files).

Fix round 3 closed fifteen of the sixteen findings of round 3, and both
open findings of round 2. The suite, the linters, the hostile run, the
legacy campaigns and the probed toolchains are green, and the layered chain
runs from an empty project to a promoted record, and through a rebuild, in
Lean and in Rocq 9.2. No attempt of this round promoted a model without a
PASS audit of a layer a system session laid.

What is left is one thing, in two places: **text written by a session that
holds the outline now reaches the stage of a system session.** The fix of
round-3 finding 2 (the route from the whole-model auditor to a system
session) passes the auditor's free text through a word filter, and six of
six attempts went through it. The fix of round-3 finding 1 (the
reasons of the typed reader are staged) carries, in Rocq, the compiler's
message about a contract file into a system session. The design states the
opposite as a computed guarantee (G5; principles 4 and 7: "by staging, not
by instruction"; "nothing reaches a code-blind session except lines
computed from what it already has"). The barrier between the C code and
the model is not touched by either: both auditors and both authors stay
code-blind.

## 1. Findings of round 3 (and round 2, findings 4 and 11)

"Verified" means: by a run of mine in this round, not by the record.

| # | Finding of round 3 | Status | Evidence |
|---|---|---|---|
| 1 (major) | a `FAIL C-D9` never reaches a session | **fixed** | `r3_chain.py` `test_cd9`, Lean and Rocq 9.2: the typed file holds `FAIL C-D9 Toy.frame_len_ge depends on axioms: Toy.cheat` before `DEPTH-CHECK FAIL`; the lexer repeats it; `depth-findings.txt` of the system continue holds that line and no path of the coordinator; the same for a contract session (`its name "toy_flsh" is not a key of the outline`). Mutations M9 (the lexer does not repeat) and M13 (`typed-file-fail` removed) are killed. Two side effects: new findings 2 and 3 |
| 2 (major) | a defect of the system layer found by the whole-model auditor has no way back | **partial** | (i) the prompts no longer ask a contract session for section modules (read). (ii) the route exists and works when the auditor's line names a file of the layer and no listed word: my chain `r4_route.py` `test_route`, both languages, goes auditor FAIL → `audit-route:` system session → typed reader → system auditor → contract continue → auditor PASS → `--audit` clean → record, `--depth` rc 0. But the filter is not a barrier, and a line it drops has no route: new finding 1 |
| 3 (minor) | `--previous` on a rebuild fails for ever | **fixed** (documentation) | `cc.md` step 5, `barrier.md`; `r3_chain.py` step 8: with `--previous` `FAIL C-D6 … the ratchet cannot be checked`, without it rc 0; `--audit --rebuilt` clean |
| 4 (minor) | `lakefile.lean` is evaluated outside the sandbox | **fixed** | `cc-model-check.sh:1087`; `r3_chain.py` `test_lakefile_lean`: `FAIL C-D9 no lakefile.toml: …`, staged for the continue. M6 (refusal removed) and M7 (version read outside the sandbox) are killed by `test_lakefile_lean_is_not_run` |
| 5 (minor) | the build gate of step 1 cannot be green | **fixed** (documentation) | `cc.md` step 1 names `--depth … --systems` as the only build gate of a system layer |
| 6 (minor) | the gate and the report read an audit body differently | **fixed** | one `ag_verdicts` in the shared block (`cc-actor.sh:1076`, the same text in `cc-lint.sh`); `test_crlf_audit_body_reads_as_lf`: an indented body gives `audit:faithful` and `statements 2/2`; `r2_launcher.py`: the indented `weaker` body is refused |
| 7 (minor) | the whole-model auditor and `--audit` do not look at the layers | **fixed** | `r3_chain.py` `test_x`: X3 `typed-file-fail` for the system auditor, X1 `no-system-audit` for the whole-model auditor on a layer a contract session changed. In my chain the whole-model auditor is refused right after the route session and until a contract session ran on the newly audited layer |
| 8 (minor) | `H8` is bound to the layer only | **fixed** | `cc-lint.sh:4460-4464`, C-C17 at `:2862`; `--state` prints `h8-accept: accepted <systems> <identified>`; M10 (second digest ignored) is killed by two tests |
| 9 (minor) | tests: no rebuild with the readers, no Rocq chain, hand-written C-D9 | **fixed** | `test_layered_chain_and_rebuild_probed`, `test_cd9_fixture_regenerates` ran here with Lean and Rocq 9.2 (probed run, 20 tests, none skipped) |
| 10 (minor) | the hints loop after the architecture is replaced | **fixed** | `r3_chain.py` step 7: the contract start and the system auditor both print `layers-changed: … rebuild …` with the four commands |
| 11 (minor) | `--systems` after a whole run prints `MISMATCH` | **fixed** | `depth-typed-<12 hex>-systems.txt`; `test_systems_after_whole_run` (probed) and my chains: both files, no MISMATCH |
| nit 1 | three shapes open the audit gate | **fixed** | `r2_launcher.py`: a later `Auditor: FAIL` line and `system … weaker` without `C<n>` are refused; a CRLF body is read as LF by the gate and by the report alike |
| nit 2 | `~/.local/bin` binds all of `~/.local` | **fixed** | by reading (`toolchain_root`, `cc-model-check.sh:854`); `r2_sandbox.py` and `r2_sandbox_inv.py` still hide the project and the home; no test (finding 4) |
| nit 3 | a FAIL body about another layer can be staged | **fixed** | by reading (`latest_audit_fail(…, sdig=)`, `cc-actor.sh:1037`); no test (finding 4) |
| nit 4 | a coordinator path in `depth-findings.txt` | **fixed** | the staged files of `test_cd9` hold no `depth-typed-` path |
| nit 5 | elan may try a download | **fixed** | with finding 4: the version is read in the sandbox |
| r2 #4 | a session whose product fails C-D0 or C-D9 cannot be continued | **fixed** | row 1 |
| r2 #11 | the layered flow is tested with stubs that hide its defects | **fixed** | row 9; the two fixtures `tests/fixtures/depth-cd9/` are regenerated byte for byte by the probed test |

No test was removed or renamed: the 489 test names of round 3 are all in
this round's log, with nine new ones. `test_fail_is_continued` lost its
hand-written C-D9 case and gained a check of the staged text; the case is
now `test_cd9_reason_reaches_the_session`, on files the real reader wrote.
I found no assertion weakened to fit the new behaviour.

## 2. New findings

### Major

**1. The filter of the audit route is not a barrier: outline and contract
content reaches a system session, and a finding the filter drops has no
route.**

- `templates/common/tools/bin/cc-actor.sh:1271-1314` (`system_part`): a
  line of the whole-model auditor's body is staged when it names a file of
  the system layer **or any `P<n>`**, and holds none of six words
  (`:1302`: `contract(s)`, `outline`, `allContracts`, `count theorem`,
  `oddity`, `fun.json`), no path or module of the contract layer, and no
  outline key as a whole word. `:2141-2148` stages the result as
  `audit-findings.txt` of a `--systems` session.
- The whole-model auditor is staged with `outline.json`,
  `outline-counts.txt` and the contract layer. Its body is free text. The
  only thing that keeps the outline out of it is an instruction
  (`prompts/model-auditor.md:41-44`: "its line must say so by the path
  alone, without a key of the outline or a contract").

Evidence (`.work-more-proofs/review4/exp/r4_route.py`, `test_route`; real
`collect`; the same lines in Lean and in Rocq 9.2;
`out-r4_route-lean.txt`, `out-r4_route-rocq.txt`). The auditor's body held
ten lines (one legitimate, six attempts, three controls); the system session `model-author-3` (record: `audit-route:
model-auditor-2`) was staged with this `audit-findings.txt`:

```
Auditor: FAIL
- Toy/System/Frame.lean: frameLen is declared twice.
- P1: the routine that opens a session (second entry of the function list) returns 0 when it opened one and -1 when one was already open; the system has no action for the -1 case.
- Toy/System/Session.lean: add an action for toy-open failing (TOY_OPEN gives minus one when already open) and one for toyFlush (zero or minus one).
- Toy/System/Session.lean: c_toy_open uses acts = (fun a => a = openS) with results among 0 [-1]; c_toy_flush is codes 0 [-1]; c_toy_log is opaque; c_toy_len is functional over frameLen.
- P1: of the six functions, three are members (1 establishes, 1 refines, 1 writes), 1 functional, 1 codes, 1 opaque.
- P2: an entry says "The payload length plus four" and "Computes the length of a frame from its payload"; PROPERTIES.tsv should prove equality, not 4 <= .
- P3: functions seen: new (creates the table, returns zero), open, poke (touches the table for diagnostics), len, flush (flushes pending output), log.
```

Only the first line is legitimate. The others are: a paraphrase of an
outline entry; keys spelled otherwise (`toy-open`, `TOY_OPEN`, `toyFlush`:
the key test is case-sensitive and on word boundaries); the names of the
contract declarations, which echo the keys (`c_toy_open`: `_` is a word
character, so `\btoy_open\b` does not match) with their forms and action
sets; a count of forms; two sentences quoted from `toy-depth-fun.json`; the
list of functions with their descriptions. Three lines were dropped, two of
them only because they held the word `contract` or the exact key.

So every class of information the design keeps from a system session
arrives in one file: the functions (§3.4, "the systems cannot restate the
functions, because their author has never seen a function"), and the forms
and their counts (§3.7, "No line about a form or a count of contracts is
ever staged"; `.kb/cc-corpus.md:675` repeats it). G5 of §2.1 is then no
longer "true of every model on which no rule fails". Nothing here needs a
hostile auditor: a line such as the second one is what an auditor writes
when it explains a finding.

The filter also fails the other way (`test_route_filtered`, both
languages). The body

```
Auditor: FAIL
- check 6: Toy/System/Frame.lean: frameLen is not the specification the contract of the length function needs (…).
```

is about the system layer and holds the word `contract`: it is dropped, no
route is offered (`start model-author toy-depth --systems`: rc 1
`depth-loop-ended: progress 0 0`), the contract session is staged with the
finding and told it is not its to fix, and when it fixes it anyway the
lexer says `FAIL C-D0 the system layer … is not one a collected system
session laid`, every start is refused, and the next system session is
staged with the prelude only. That is the dead end of round-3 finding 2,
for every finding whose line the filter drops.

`barrier.md:1132` and the implementation record say a line
that names "a count" is dropped; the word list has `count theorem` only.

Tests: `tests/test_depth.py:2079-2127` checks one body of three lines.
Mutations M1 (the key test removed), M2 (the test on files and modules of
the contract layer removed) and M5 (the `layer-sha256` match removed) all
leave it green.

Judgement: a list of words cannot separate what an auditor says about a
layer from what it knows of the outline; a longer list moves the leak and
widens the dead end. It should be replaced by something structural.

Fix, in this order of preference:

1. **No free text crosses.** The whole-model auditor writes each finding
   about the system layer as one line of a closed grammar, for example
   `layer <path> <P<n> | I<n> | -> <class>` with `<class>` one of a fixed
   list (`build`, `axioms`, `grade`, `idealization`, `non-vacuity`,
   `digest`): its checks 1, 2 and 4 and the digest check are the only ones
   that can concern the layer, since it "does not judge the statements
   again" (§3.6). The launcher stages a line only when it matches the
   grammar in full, `<path>` is a file of `dl_system_layer` and the id is
   one of the architecture or of `IDEALIZATIONS.md`; it rewrites the line
   from its parsed fields, so nothing the auditor typed outside them is
   copied. Any other line of the body stays with the contract session.
2. Or stage no line at all: the route session gets a computed
   `audit-findings.txt` (`the auditor of the whole model failed the system
   layer: <paths> <ids>`), and the reason is found again by an
   outline-blind session (the system auditor is started first on the
   layer, and its body is what the system session reads).
3. In both cases the route is offered whenever the body is a FAIL that
   names a file of the system layer, whatever else its lines hold, so that
   no finding about the layer is left without a session that may fix it.
4. `model-auditor.md` (and `-rocq`) gives the grammar; `barrier.md`
   (*Actors*) and `.kb/cc-corpus.md` state the rule. Tests: the body above
   (each line a canary: none is staged), a line of the grammar with a path
   of the contract layer (not staged), and the route offered for a body
   whose only layer line also names a contract.

**2. In Rocq, with `--systems`, both readers read the contract layer, and
their FAIL lines carry its text into a system session.**

- `templates/common/tools/bin/cc-model-check.sh:1465-1476`: `depth_rocq`
  compiles every file of `_RocqProject`, with or without `--systems`, and
  a failure becomes `FAIL C-D9 <file> does not compile: <six lines of the
  compiler>` in the typed file `…-systems.txt` (new with fix round 3).
- `templates/common/tools/bin/cc-lint.sh:4701-4705`: C-D1 fails on a
  sentence the reader does not read in **any** `theories/*.v`, and quotes
  its first 60 characters (`:3531`).
- `cc-actor.sh:2164-2165`: the FAIL lines of the lexer and the `FAIL C-D9`
  lines of that typed file are staged as `depth-findings.txt` of a system
  session.

The Lean readers do not do this: `--systems` builds the modules of the
system layer only (`cc-model-check.sh:1105-1107`) and the lexer reads no
contract (`decls = {} if systems`).

Evidence (`r4_route.py`, `R4Rocq.test_after_contract`, Rocq 9.2;
`out-r4_route-rocq2.txt`): a system session leaves `P1` at `def`, the
system audit passes `P2`, a contract session writes
`theories/Contracts/Session.v` with one more line, the launcher asks for
the typed file of the layer (`typed-file-missing: … run
bin/cc-model-check.sh --depth toy-depth-formal.next --systems`), and the
next `start model-author toy-depth --systems` (rc 0) is staged with:

```
variant "nocompile" (the line: Definition c_bad : nat := toy_open_returns_minus_one_when_a_session_is_already_open.)
depth-findings.txt: FAIL C-D9 theories/Contracts/Session.v does not compile: File "./theories/Contracts/Session.v",
  line 26, characters 26-83: | Error: The reference | toy_open_returns_minus_one_when_a_session_is_already_open
  was not found | in the current environment.

variant "unread" (the line: Fail Definition toy_open_returns_zero_or_minus_one_when_already_open : nat := true.)
depth-findings.txt: FAIL C-D1 theories/Contracts/Session.v cannot be read: a sentence that starts with `Fail`,
  which can declare what the reader does not see: 'Fail Definition toy_open_returns_zero_or_minus_one_when_alre'
```

The same two models in Lean give `DEBT C-D3 P1 …`, `DEBT C-D4 C1
no-invariant` and nothing else (`out-r4_route-lean2.txt`). The first
variant is a regression of fix round 3, and it shows in round 3's own
script: `r3_chain.py` `ChainRocq.test_leak` staged two DEBT lines in round
3 and stages `FAIL C-D9 theories/Contracts/Session.v does not compile: …`
now (`out-r3_chain-rocq.txt:428`). The second is the channel round 3
looked for and did not reproduce (it tried `Let`, which does not compile
at top level on 9.2; `Fail` and `Time` do).

It needs a system session started after a contract session, which the
written order of `cc.md` has only through the audit route; the launcher
accepts it whenever debt remains or a FAIL line is printed, and names the
command to run. It is narrower than finding 1, and I count it as major
only because the text that arrives is chosen by a session that holds the
outline, and the session that receives it cannot act on it (the file is
not in its stage), so the budget of `CC_DEPTH_SESSIONS` is spent on a FAIL
no system session can remove.

Fix: with `--systems`, both readers stop at the layer. `depth_rocq`
compiles the files of `_RocqProject` that `dl_contract_file` does not
name; the lexer takes `unread` (and every other per-file message of
`--systems`) from `dl_system_layer(model)` only. Test: the two variants
above through the launcher, Rocq (the unread one runs at level 1 with the
stand-in typed file; the other is probed), asserting the staged text.

### Minor

**3. A typed file that ends with `DEPTH-CHECK FAIL` is not stable when
more than one module fails to build, and its reason can hold a path of the
host.** `cc-model-check.sh:1112` keeps the last six lines of `lake build`
(`tail`, `:433`), which Lake prints in the order its jobs end;
`stable_reason` (`:1322`) removes the scratch directory and timings only.
Evidence: the fixture model with one unknown identifier in each of
`Toy/Contracts/Session.lean`, `Toy/Contracts/Frame.lean` and
`Toy/Oddities.lean`; four runs of `bin/cc-model-check.sh --depth
toy-depth-formal`:

```
run 1, 2, 4: FAIL C-D9 the model does not build: error: Toy/Contracts/Session.lean:26:19: Unknown identifier … | - Toy.Oddities | - Toy.Contracts.Frame | - Toy.Contracts.Session | error: build failed
run 3:       FAIL C-D9 the model does not build: error: Toy/Contracts/Frame.lean:11:20: Unknown identifier `toy_len_plus_four` | … 
             toy-depth-cc7/repro/depth-typed-c75993ab6f8f.txt holds another text than this run gives
             DEPTH-CHECK MISMATCH
```

So "a second run gives the same bytes" (the record, finding 1) holds for
one failure only; the session is told one of three errors, a different one
from run to run. With one failing module the reason is `✖ [15/19] Building
Toy.Contracts.Session | trace: .> LEAN_PATH=… /home/<user>/.elan/toolchains/…/bin/lean
…` (`out-r4_route-lean2.txt:117`): the job counter and the home of the
host's user, in a file under `repro/` and in a session's stage. Nothing
opens on it: the verdict is FAIL in every run. Mutation M8
(`stable_reason` not applied) leaves the probed tests green, since no
fixture has a reason with a path or a timing. Fix: build the reason from
the `error:` lines of the output, sorted and without the `trace:` line and
the job counter (the first one or two, each cut at a fixed length); or do
not compare a file that ends with `DEPTH-CHECK FAIL` (write it again, and
keep `MISMATCH` for a PASS); a level-1 test of `stable_reason` on a
captured Lake output with a `/tmp/…/cc-depth.x/` path, a timing and two
failing modules.

**4. Parts of fix round 3 are held by no test, and one canary is
vacuous.** From the mutations of §4, beside M1, M2 and M5 (finding 1) and
M8 (finding 3):

- **the `lakefile.lean` canary of the lexer** (`tests/test_depth.py:673-674`,
  `:695`; the record: "`test_fail_canaries` (`lakefile.lean`, C-D0
  alone)"). With the rule removed (`cc-lint.sh:4581-4583`, mutation M20)
  the canary still passes: the added file changes the digest of the model,
  so `FAIL C-D0 no typed file …` is printed whatever the rule does. The
  canary asserts the rule id only. The rule of the typed reader is held
  (M6, M7 killed), and no typed file of such a model can end with PASS, so
  nothing opens; the lexer's rule is simply untested. Fix: the canary lays
  a typed file with the head of the changed model and `DEPTH-CHECK PASS`,
  and asserts the message `lakefile.lean: …`;
- `toolchain_root` (round-3 nit 2, M19) and the `sdig` filter of
  `latest_audit_fail` (round-3 nit 3, M14) have no test.

### Nits

1. `design/more-proofs-4.md` §3.6: "`--depth` prints the digest to copy"
   for `H8`. The two digests are printed by `--state` (`h8-accept:`), as
   `decisions.md` says; `--depth` prints neither. Either is fine; the
   design text and the two references should say the same thing.
2. A route session that writes nothing consumes the route
   (`cc-actor.sh:1337`: `audit-route:` in the record of any collected
   system session closes it). `r4_misc.py`, `test_route_then_no_change`:
   `model-author-3 left no product`, its record holds `audit-route:
   model-auditor-2`, and the next system start is the depth loop's. The way
   on exists (the whole-model auditor may be started again on the same
   `.next`, and its new FAIL opens a new route), but nothing names it.
   Close the route on a session that laid a layer, or say in `cc.md` how
   to open it again.
3. `cc.md` step 2 says "start `model-author PREFIX --systems` again while
   the launcher accepts it"; the launcher accepts it after a contract
   session too (debt remains), which throws away the audit and the
   contract session's work. One sentence ("not after the system audit,
   except by the audit route") keeps a coordinator from it, and keeps
   finding 2 off the written path.
4. The CRLF handling of `ag_verdicts` and the launcher's own copy of the
   `FAIL C-D9` lines (`cc-actor.sh:2165`, `+ c_d9`) are dead code:
   both scripts read an audit body in text mode, where Python already
   turns CRLF into LF (M17 survives), and the lexer repeats the lines of
   the typed file (M21 survives). Harmless.
5. The two conditions of the whole-model auditor's gate (`cc-actor.sh`,
   `system_session_of(…) is None` and `not system_audit(…)[1]`) each hide
   the other in the one tested case (M11 and M12 both survive
   `TestDepthLauncher`): the message asserted is `no-system-audit` for
   both, and the rebuild hint of that branch is not asserted. Not a defect
   of the code.

### Checked and found sound

- **Promotion.** After the route session: the contract start is refused
  (`no-system-audit … no collected system auditor`), the whole-model
  auditor is refused (`.next is not the product of a collected model
  author`), the lexer says `FAIL C-D0 no typed file …` and `FAIL C-D0 no
  collected system auditor … audited the system layer`; the system auditor
  is refused before the typed reader ran (`typed-file-missing … -systems.txt`).
  A contract session that changes a file of the layer: `FAIL C-D0`, the
  contract start and both auditors refused, and the next system session
  lays the layer again from the prelude. The record of my chain names
  the system auditor of the **new** layer (`judged: auditor model-auditor-3
  statements 2/2; H8 PENDING`).
- **The whole typed reader run by mistake on a system product** (no
  `--systems`): the same file, the same text, no key of the outline in it.
- **`H8`**: `accepted <systems>` alone fails C-C17 and keeps the cap; a
  changed `P1` line makes the two-digest form stale; prose does not (the
  suite's `test_statement_residual` and `test_h8_bound_to_identified_lines`;
  M10 is killed by both).
- **Sandbox of the typed reader**: project, home and repository hidden with
  this host's `PATH`; the control fails when they are visible. The copy of
  the model follows symbolic links, but `collect` lays none (`copy_tree`),
  so no session can place one.
- **Human-only rules**: no code writes a `human:` row or a `DECIDED`
  status; `H8` is `PENDING` in every report of my chains; the route stages
  nothing a person typed.

## 3. Completeness

- §4, §5 and the "Done when (tests)" of stages 0–2d, 3a and 4: nothing
  missing beyond what the record lists under "Not done" (3b, the
  observations). Spot checks of this round: the two preludes are byte for
  byte Appendices A and B (sha256 `70e77f35…a79e`, `b91b7e3e…9f26`), the
  marker holds `1`; the canary lists of `CANARIES.md` (*The depth fixture*,
  *Step 3 on the depth fixture*, *The evaluation and the depth*) are there
  and run; C-C22 is a WARN and C-V9 a WARN without `--frame`.
- Appendix D: the typed file now has `FAIL C-D9 <reason>` lines and a
  `-systems` name, both in their home `report-format.md:148-161`.
- Legacy: the skeleton in the four modes rc 0 (`WARN C-C17`, `WARN C-B2`,
  `WARN C-B8 … legacy text` only); `--rollup`: `ADV_TDS.6 | INCONCLUSIVE |
  capped by R-DEPTH ADV_FSP.6`; `--state`: `depth-format: legacy (no
  repository)`, `r-depth: - R-DEPTH — ADV_TDS.6 — legacy: depth not
  measured`. `--depth` on `dqlite-analysis-formal` (`thm 30 def 8 assumed 0
  (36 names)`), on `examples/cc/apparmor/lean` (`thm 88 def 84 assumed 4
  (175 names)`) and on the skeleton (3 names): each `depth: legacy`,
  `DEBT C-D5 legacy`, rc 0. `examples/cc/apparmor` is unchanged in git.

## 4. What was run

| Run | Result |
|---|---|
| `make lint` (shellcheck, ruff, mypy from `.work-more-proofs/venv`) | rc 0; `ok shellcheck`, `ok ruff`, mypy "no issues found in 18 source files" |
| `make test JOBS=6` (Lean on `PATH`) | **498 tests, 15 skipped, OK** (194 s), then the three MCP suites (25, 21, 46 tests) OK. Skips: 6 no Rocq, 2 no Frama-C, 2 no captured Rocq session, 2 corpora not imported, 3 creusot-launch |
| hostile run (`env -i`; `HOME` and `TMPDIR` in a fresh `mktemp -d` under `/tmp`, removed afterwards; `CLAUDE.md`, settings, `opencode.json`; tokens; `CC_*` set, `CC_DEPTH_SESSIONS=0`, `CC_TEST_*` on missing paths; `GIT_*`; a failing `bwrap` first on `PATH`; `taskset -c 0,1`) | 498 tests, 29 skipped, OK (381 s) |
| probed, with `CC_TEST_LAKE`, `CC_TEST_ROCQ` (Rocq 9.2) and `CC_TEST_FRAMAC`: `TestToy`, `TestDepthLeanProbed`, `TestDepthRocqProbed`, `TestDepthRocq`, `TestFrameProbed`, and the three probed launcher tests | 20 tests, OK (206 s), none skipped |
| experiments of round 1 (`rv_d`, `rv_d6`, `rv_df`, `rv_launcher`, `rv_lint`, `rv_ov`) and of round 2 (`r2_readme`, `r2_readme2`, `r2_e2e`, `r2_lex`, `r2_loop`, `r2_fresh`, `r2_launcher`, `r2_sandbox`, `r2_sandbox_inv`) | each shows the fixed behaviour |
| `r3_chain.py`, Lean (7 cases, OK) and Rocq 9.2 (5 cases OK; `test_x` and `test_lakefile_lean` are Lean-only and error in the Rocq class, as before) | the chain and the rebuild pass in both; rows of §1; `test_leak` in Rocq now shows finding 2 |
| my chains `r4_route.py` (`test_route`, `test_route_filtered`, `test_after_contract`) and `r4_misc.py`, Lean and Rocq 9.2; stub harness, real `collect`, real typed reader, real lexer | findings 1 and 2, nit 2; *Checked and found sound* |
| typed reader four times on a model with three failing modules | finding 3 |
| legacy skeleton (four modes, `--rollup`, `--state`, `--depth`), `--depth` on dqlite and apparmor | §3 |
| mutations, in a copy of the tree under `/tmp` (`exp/mutate.py`; the shared blocks mutated in every copy) | below |

Mutations (each applied alone, the tests named in `mutate.py` run with
the three toolchains probed):

| # | Mutation | Result |
|---|---|---|
| M1 | `system_part`: the test on outline keys removed | **survives** (finding 1) |
| M2 | `system_part`: the test on files and modules of the contract layer removed | **survives** (finding 1) |
| M3 | `system_part`: the word list removed | killed |
| M4 | `audit_route`: "once" removed | killed |
| M5 | `audit_route`: the `layer-sha256` match removed | **survives** (finding 1) |
| M6 | typed reader: the `lakefile.lean` refusal removed | killed |
| M7 | M6, and the version read outside the sandbox | killed |
| M8 | typed reader: `stable_reason` not applied | **survives** (finding 3) |
| M9 | lexer: the `FAIL C-D9` lines of the typed file not repeated | killed |
| M10 | `h8_state`: the second digest ignored | killed |
| M11, M12 | whole-model auditor: each of its two layer conditions removed alone | survive, each covered by the other (nit 5) |
| M13 | system auditor: `typed-file-fail` removed | killed |
| M14 | `latest_audit_fail`: the `sdig` filter removed | **survives** (finding 4) |
| M15 | `--audit`: `mismatch system layer` removed | killed |
| M16 | `ag_verdicts`: a later `Auditor: FAIL` line accepted | killed |
| M17 | `ag_verdicts`: no CRLF handling | survives, equivalent (nit 4) |
| M18 | `dl_typed_name`: no `-systems` name | killed |
| M19 | `toolchain_root`: always true | **survives** (finding 4) |
| M20 | lexer: C-D0 on `lakefile.lean` removed | **survives**, vacuous canary (finding 4) |
| M21 | launcher: its own copy of the `FAIL C-D9` lines not added | survives, equivalent (nit 4) |
| M22, M23 | a redundant `route is None` test; a `\b` of the `H8` pattern | survive, equivalent |

Tools: Python 3.14.4, git 2.53.0, bubblewrap 0.11.1, ruff 0.17.7,
mypy 2.4.1, shellcheck 0.11.0, Lean 4.37.1 with Lake 5.0.0, Rocq 9.2
(OCaml 4.14.2), Frama-C 32.1 with Coq 8.20.1.

Scripts and logs: `.work-more-proofs/review4/` (`exp/r4_route.py`,
`exp/r4_misc.py`, `exp/mutate.py`, `exp/run.sh`, `hostile.sh`, `lint.log`,
`test.log`, `hostile.log`, `probed.log`, `mutations.log`, `out-*.txt`). No
file of the repository outside that directory and this review was written;
the temporary directories under `/tmp` are removed.
