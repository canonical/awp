# Review 6 of the implementation of `design/more-proofs-4.md`

**Verdict: IMPLEMENTED** — 0 blockers, 0 majors, 1 minor, 7 nits.

Scope as agreed: every stage of §7 except 3b and the column "Observations
to record". The defaults of §8 (C-C22 WARN, H8 as designed, the
once-per-key exception of C-B11, C-V9 advisory, questions 5–6 unclaimed)
and the three corrections of the design text (`Raft.Node`, now `Toy.Node`;
Frama-C 21/22 against 28/29; where the `H8` digests are printed) are not
counted. The tree reviewed is the uncommitted work of the branch
`more-proofs` (`git diff` and the untracked files).

Fix round 5 closed the major and the three minors of round 5, and five of
its six nits (the sixth is left as it is on `main`, which is right). The
suite, the linters, the hostile run, the legacy campaigns and the probed
toolchains are green. The layered chain runs from an empty project to a
promoted record, through a routed FAIL of the whole-model auditor, an
architecture change and a rebuild, in Lean and in Rocq 9.2. The new rule of
the launcher blocks no flow that `cc.md` describes, and I found no dead
end: every refusal I met names a command that is then accepted. The barrier
between the C code and the model is not touched by anything in this
review.

One thing is left of the channel that round 5 counted as major, and I count
it minor: **the reader under `--systems` still falls back to the project
files of `.next` when the system session that laid the layer laid no
project file at all**, and then a line of a `lakefile.toml` that a contract
session wrote reaches a system session (finding 1, reproduced in Lean). It
is minor and not major because it needs a system session that removes
every project file from its own stage, which no prompt asks for and no
session has a reason to do; the paths of round 5 (a coordinator who takes
the wrong step) are closed twice, by the launcher and by the reader. The
fix is one condition and four lines of the fixture. I recommend it before
the merge, because `.kb/cc-corpus.md` now states the property without that
exception.

## 1. Findings of round 5

"Verified" means: by a run of mine in this round, not by the record.

| # | Finding of round 5 | Status | Evidence |
|---|---|---|---|
| 1 (major) | under `--systems` the typed reader reads `_RocqProject` and `lakefile.toml` as a contract session wrote them | **fixed**, one residue (new finding 1) | Both fixes are there. **The launcher** (`cc-actor.sh:2206-2211`): `r5_leak.py`, eight variants (Lean: `toml-syntax`, `toml-lib`, `toml-args`, `toml-srcdir`, `toml-opt`; Rocq 9.2: `rp-line`, `rp-missing`, `rp-arg`), each `start model-author toy-depth --systems` after the contract session: rc 1, `depth-loop-ended: a contract session wrote toy-depth-formal.next/ since the last system session …`. **The reader** (`cc-model-check.sh:1379-1413`, `systems_view`): on a `.next` whose `lakefile.toml` holds `moreLeanArgs = ["-D<secret>=true"]`, `--depth … --systems` gives `DEPTH-CHECK PASS` and the run on the whole model fails (`r6_flow.py` E, `r6b_flow.py` E2; in Rocq with the secret line in `_RocqProject` the same). Through the audit route, where a system session does follow a contract session: the route session, the reader, and the next session of the loop are staged with `DEBT C-D3 P1 …`, `DEBT C-D4 C1 no-invariant` and no character of the secret (`r6_flow.py` B, both languages). Mutations P1, P2, P2b, P4, P5, P6 killed |
| 2 (minor) | the `I<n>` ids of the route come from a file a contract session can write, without a bound | **fixed** | `laid_idealizations` (`cc-actor.sh:1269-1282`) reads the bytes the system session laid. `r5_ideal.py`: the id of 42 digits is `not the form`, `layer-lines: 0 valid`, no route. `r5_route.py` `test_grammar`, both languages: `layer IDEALIZATIONS.md I1 idealization`, `I7`, `I4711` and the 26-digit id are each named by `collect` and not staged (the laid file says `None.`). P7 (the file of `.next` read again) and P20 killed. The bound of four digits is held by no test (nit 3) |
| 3 (minor) | a FAIL of the whole-model auditor with no valid `layer` line: nothing says what to do | **fixed** | `r5_route.py` `test_deadend`, both languages: `collect` prints `layer-lines: 0 valid`, the line and `not the form …`, and `a FAIL with no valid layer line opens no audit route: … start model-auditor toy-depth again, one about a contract by the contract session`; the system start exits 1 with `no-audit-route: …` and the two commands; the auditor again with `axioms` opens the route. `cc.md:362-365` and `barrier.md:1169` say so. P12, P12b, P12c, P13 killed |
| 4 (minor) | parts of fix round 4 held by no test, one test line vacuous | **fixed** | the mutations of round 5 again: the first line (P18), `strip()` (P19), the path `IDEALIZATIONS.md` (P20), `stable_reason` applied (P16, which is M8), a FAIL file compared again (P17), the cut at 200 (P23), the repeated line (P22): each killed. N24 (P21) survives and is now equivalent: the view holds no root file, so `systems or` at `cc-model-check.sh:1110` decides nothing |
| nit 1 | what closes the route is the digest, not `audit-route:` | **fixed** (documentation) | the docstring of `audit_route` (`cc-actor.sh:1360-1370`) says it |
| nit 2 | a route that is not taken stays open without a bound | **fixed** | `r6_flow.py` C, both languages: two route sessions that lay nothing are each staged with the route's lines; the third start is refused (`depth-loop-ended: a contract session wrote …`); the auditor again opens a new route, and the session that takes it lays its layer. P3, P3b (three), P3c (one) killed |
| nit 3 | the lines are staged in the auditor's order | **fixed**, the cap untested (nit 3) | `test_grammar`: eight lines, sorted. `r6_flow.py` G: a body with 36 valid lines gives `layer-lines: 20 valid`, twenty sorted lines in the stage, the sixteen others named `beyond the first 20`. P10 (no sort) killed; P11 (no cap) survives |
| nit 4 | the model-auditor prompts: "two more things", three items | **fixed** | `prompts/model-auditor.md:37-63` and `-rocq`: the form first, then "The two checks"; a bullet, a tab, two blanks or another word "is not read"; "sorted". Neither says "at most twenty" (nit 6) |
| nit 5 | a `lakefile.toml` that Lake cannot read: rc 2 and no typed file | **fixed**, untested (nit 3) | `r6_flow.py` H: the typed file holds `FAIL C-D9 lakefile.toml: Lake cannot read it: error: lakefile.toml:10:60: error: unexpected '='; expected 'false', 'true', array, …`, the lexer repeats it, and the contract continue is staged with it. P14 survives |
| nit 6 | `--audit` exits 0 on a whole-model auditor whose body is a FAIL | **left, as agreed** | the behaviour of `main`; the coordinator reads the verdict (`barrier.md`, *Promoting a model*); not in the plan |

M8 of round 4 (N16b of round 5: `stable_reason` not applied by the reader)
is **killed** in this round: `test_fail_typed_file_is_stable_and_written_again`
fails on the mutant (P16), and on the mutant that compares a FAIL file
again (P17).

No test was removed: 506 tests against 505, one renamed
(`test_systems_readers_stop_at_the_layer` →
`test_systems_loop_over_after_a_contract_session`) and one added. The
renamed test keeps the lexer assertions of round 4 and asserts the refusal
where it started the session before; I found no assertion weakened.

## 2. New findings

### Minor

**1. With `--systems`, the reader reads the project files of `.next` when
the system session that laid the layer laid none, and a contract session's
`lakefile.toml` then reaches a system session.**

- `templates/common/tools/bin/cc-model-check.sh:1397-1406`: `laid =
  laid_by_session(…)`, then `if not laid:` copies every file of the model
  that is neither of the layer, nor of the contract layer, nor `README.md`.
  `not laid` is true for `None` (no record names the layer) and for `[]` (a
  record names it and has no `laid-file:` line). The second case was kept
  for the committed fixture, whose record predates those lines (the record
  of fix round 5 says so).
- `templates/common/tools/bin/cc-actor.sh:3083-3143` (`collect`): the
  product of a system session is laid over the `.next` a contract session
  left; a project file the product does not hold is kept from that base.
  So after a contract session, a system session whose product has no
  project file leaves the contract session's `lakefile.toml` in `.next`
  and no `laid-file:` line in its record.
- `cc-actor.sh:2206-2211`: that session laid a layer, so it is the last
  writer, and the depth loop goes on with the lines of the reader.

Evidence (`.work-more-proofs/review6/exp/r6b_flow.py` `B6.test_A2_empty_laid`,
real `collect`, real typed reader and lexer, Lean 4.37.1;
`out-r6b_flow-lean.txt`). A system session, the system audit PASS, a
contract session whose `lakefile.toml` holds `moreLeanArgs =
["-D<secret>=true"]`, a whole-model auditor's `Auditor: FAIL` with `layer
Toy/System/Frame.lean P2 grade`, then a route session whose product is the
four files of the layer and nothing else:

```
record of the route session:  audit-route: model-auditor-2
                              systems-sha256: fe5d4e63…   laid-sha256: e40283a0…     (no laid-file: line)
bin/cc-model-check.sh --depth toy-depth-formal.next --systems      rc 1
  FAIL C-D9 the model does not build: error: Toy/System/Frame.lean:1:0: invalid -D parameter, unknown
  configuration option 'toy_open_returns_minus_one_when_a_session_is_already_open' | error: …
start model-author toy-depth --systems                              rc 0, model-author-4
  depth-findings.txt: FAIL C-D9 the model does not build: error: Toy/System/Frame.lean:1:0: invalid -D
  parameter, unknown configuration option 'toy_open_returns_minus_one_when_a_session_is_already_open' | …
```

The same route session with its project files kept (`r6_flow.py` A and B)
gives four `laid-file:` lines, `DEPTH-CHECK PASS` and no leak. In Rocq the
same product gives no leak and a wrong answer instead
(`out-r6b_flow-rocq.txt`): without `_RocqProject` in the product, `collect`
reads the product as a Lean model and records the three `.v` files of the
layer as `laid-file:` lines; the view then holds no `_RocqProject`, the
reader takes it for a Lean model and stops with `no Lean toolchain: lake is
not on PATH` (rc 2, no typed file; with Lean installed it would be `FAIL
C-D9 no lakefile.toml`), and the system start says `typed-file-missing`.
The way on is a rebuild; no message says so.

Limits, so that the severity can be weighed. It needs three sessions: a
contract session that writes text into `lakefile.toml`, a whole-model
auditor's FAIL with a valid line, and a system session that deletes
`lakefile.toml`, `lean-toolchain`, `IDEALIZATIONS.md` and `.gitignore`
from its own stage. The last holds no outline and needs no code to agree
on, but a session that builds its layer has no reason to delete its
`lakefile.toml`: I do not expect a campaign to meet this by accident, and
with one of the four files kept the view has no `lakefile.toml` and the
reader fails closed (`no lakefile.toml`). What makes it worth a line of
code is that the fallback fails open, and that `.kb/cc-corpus.md:686-687`
now says "a reader's line is staged only when every file it read was last
written by a system session" (and `report-format.md:160-162` "never as a
contract session left them"), which this run contradicts.

Fix:

1. `cc-model-check.sh:1398`: `if laid is None:`. An empty list then gives a
   view without project file, and the reader answers `FAIL C-D9 no
   lakefile.toml` (Lean) for the session that removed it.
2. Give the two fixture records
   (`skeleton/depth/toy-depth-cc7/repro/launch-model-author-1.txt` and its
   Rocq twin in the test) their `laid-file:` lines. With change 1 alone,
   one test fails, `TestDepthLeanProbed.test_systems_after_whole_run`
   (mutation P5b), and no other of the 99 run.
3. For Rocq: take the language of the view from the model, not from the
   view (`depth`, `:1439-1443`), and when the view has no `_RocqProject`
   write `FAIL C-D9 the system session laid no _RocqProject`.
4. Test: the case above at level 1 with the stand-in typed reader is not
   enough (the reader is the subject); add the variant "route session
   without project file" to
   `test_systems_typed_reader_stops_at_the_layer_probed`, and assert that
   the secret is in neither the typed file nor the output.

### Nits

1. **A leftover of the rename.**
   `templates/common/skills/cc7-sl/references/skeleton/CANARIES.md:262`:
   "`toys/onebit/`, the one-bit Raft node of `design/more-proofs-4.md`
   §3.5". No other `raft` or `Raft` is left in `templates/`, `tests/`,
   `bin/` or `.kb/` (`grep -rIi raft`, less `draft`, `craft`, `graft`),
   and none of `election`, `leader`, `log_matching`, `vote`, `quorum`,
   `term` in the toy. The three `P<n>` lines of `toy-architecture.md`
   ("at most one holder is active at a time", "two copies that agree at
   one position agree up to it", "an item once recorded is kept by every
   later holder") are still the three safety properties of Raft in other
   words; if "nothing protocol-specific" is meant strictly, write three
   statements about a bit. The toy keeps its point with any text there:
   the theorems prove none of them.
2. **Three messages of the new rule say less than they could.**
   `cc-actor.sh:2209-2211`.
   - After a contract session that left no product, the launcher says "a
     contract session wrote `.next`" (`r6_flow.py` F): it counts every
     collected contract session as a writer (`:2206-2207`), though "a
     system session that laid nothing wrote nothing" two lines above.
     Count a contract session only when its log has a product.
   - After two route sessions that laid nothing, the same message names
     "the audit route of step 5 or a rebuild"; the way on that works is
     `start model-auditor PREFIX` again (`r6_flow.py` C). `cc.md:360-361`
     says it; the message could.
   - After the architecture of record changed in the middle of a build,
     with `.next` written by a contract session, the system start says
     `depth-loop-ended: a contract session wrote …` where the three other
     starts say `layers-changed: … rebuild … remove
     toy-depth-formal.next/` (`r6c_flow.py` I). The rebuild then runs to
     its auditor. Test `layers_changed_since` first.
3. **Four parts of fix round 5 are held by no test** (the code is right in
   each; my runs show it):
   - the cap `LAYER_CAP` (P11: with a cap of 2000 the suite is green; no
     body of the tests has more than twenty valid lines);
   - the bound of four digits (P8, P9: `I12345` and `P12345` of the test
     are unknown ids in any case; put `I12345` in the laid
     `IDEALIZATIONS.md` and `P12345` in the architecture of that test);
   - `FAIL C-D9 lakefile.toml: Lake cannot read it` (P14: back to rc 2 and
     no test fails; one probed case with the `toml-syntax` variant on the
     whole model);
   - the cut at 80 characters and the `repr` of a `_RocqProject` line
     (P15).
   Two more, smaller: `laid_by_session` matches `systems-sha256:` (P6b
   survives: in every test the latest system session is the one that laid
   the layer; a later route session that laid nothing would show it), and
   what the fallback of the view leaves out (P25).
4. `collect` prints `layer-lines: 0 valid` for a whole-model auditor whose
   body is `Auditor: PASS` (`cc-actor.sh:3158`; every PASS of my chains).
   Print it for a FAIL, or when a line starts with `layer`.
5. `cc-model-check.sh:1110`: `if systems or not mods:`. Since the view,
   `mods` is always empty under `--systems`; `systems or` is dead. Drop it
   or keep it with a comment.
6. The model-auditor prompts say the lines are "sorted" and do not say
   that at most twenty are kept (`prompts/model-auditor.md:55-58`, and
   `-rocq`). An auditor with more findings about the layer than that
   learns it from nobody; `collect` tells the coordinator.
7. `start model-auditor PREFIX --systems` after the architecture changed
   in the middle of a build answers `typed-file-missing` and names the
   reader (`r6c_flow.py` I), not the rebuild. Not of this round; the three
   other starts name the rebuild.

## 3. Regressions looked for in fix round 5

**The launcher rule** (`depth-loop-ended: a contract session wrote …`).
Every flow of `cc.md` and of `barrier.md` runs:

| Flow | Result |
|---|---|
| the depth loop before any contract session (`r3_chain.py` `test_chain`, both languages) | as in round 5 |
| a system auditor's FAIL after a contract session (`r6b_flow.py` E2, both languages) | the system start is accepted, staged with that auditor's body only (`audit-findings.txt`, no `depth-findings.txt`), lays a layer; then the system audit, the contract continue, the reader PASS, the auditor |
| the audit route after a contract session (`r5_route.py` `test_full`, `r6_flow.py` B) | accepted, `audit-route:` in the record; after it the loop is the depth loop's again, because the last writer is a system session: staged with `DEBT C-D3`/`C-D4` lines, or refused with `progress 0 0` |
| a route session that lays a layer that does not build (`r6_flow.py` D, both languages) | the next system start is accepted (`depth-progress: fail`), staged with `FAIL C-D9 … Toy/System/Frame.lean:16:0: unexpected identifier` (Rocq: `Syntax error: illegal begin of vernac`), within the budget |
| two route sessions that lay nothing (`r6_flow.py` C) | the route closes; the auditor again opens a new one (nit 2) |
| a FAIL with no valid line (`test_deadend`) | `no-audit-route`, then the auditor again, or the contract continue |
| the architecture changed after the promotion (`test_full`) | `--candidate`: `layers-changed`; every start names the rebuild; the rebuild runs, with a routed FAIL on `P4` inside it; `--audit … --rebuilt` clean, `changed-modules: ALL` |
| the architecture changed in the middle of a build, after a contract session (`r6c_flow.py` I) | the starts name the rebuild (nits 2 and 7); after `.next` is removed: system session, a continue of the loop (`DEBT C-D3 P4 def …`), system audit, `--no-model` contract session, reader PASS, auditor |
| the architecture changed before any contract session (`r6c_flow.py` J) | the contract start says `layers-changed`; the system start is accepted and staged with `FAIL C-D0 PROPERTIES.tsv: no row for P4` |
| a layer a contract session changed | laid again from the prelude (the branch above the rule; `test_contract_session_changes_the_layer` and `r2_launcher.py`) |

"Laid nothing does not count" is needed and right: with every system
session counted as a writer (P2), two empty route sessions reopen the
loop, and the test fails. `writers[-1]` reads the sessions of the whole
campaign, in order; after a rebuild `.next` is new and the first system
session that lays is the last writer.

**The reader's view.** The files of the layer come from `.next`; the
project files come with the bytes of the `laid-file:` lines of the system
session that laid this layer, from `.next` when the digest matches and
from `repro/laid-files/` otherwise; no contract file and no `README.md`.
`laid_by_session` takes the latest record with `systems: yes`, this
`systems-sha256:` and a `collected:` line, which is the session
`stage_layer` picks. The fallback is reached in a campaign in two cases:
(a) no system session laid this layer (a contract session changed it):
the reader then reads the model's own files, and nothing of it is staged,
because the launcher stages no reader's line for such a layer and refuses
the system auditor (`layer-not-of-a-system-session`); (b) the record has
no `laid-file:` line: finding 1.

**The route.** Ids with five digits are `not the form`; the lines are
sorted (`sorted()` on the rewritten text) and cut at twenty, the others
named. What the staged file can hold is unchanged from round 5 (§3 of that
review) less the `I<n>` ids and the order.

**The toy.** `toys/onebit/` holds `toy-architecture.md`, `toy-fun.json`
(278 keys `toy_op_001` to `toy_op_278`), `toy-formal/` (`Toy.lean`,
`Toy/System/Node.lean`, `Toy/Contracts/{Common,Node,Util}.lean`, Lake
package `toy`) and `toy-cc7/repro/` with six typed files and one pairs
file. `TestToy` at level 1: no FAIL, no DEBT, `shape C3 Toy.Node members
278 action-sets 1`, last line `judged: auditor - statements 0/3; H8
PENDING`; the five variants give their lines. Probed
(`test_typed_files_regenerate`, Lean 4.37.1): the committed typed files
and the pairs file are what the reader writes. One leftover: nit 1.

## 4. End to end

`r5_route.py` `test_full`, Lean and Rocq 9.2 (stub harness; real `collect`,
typed reader and lexer; `out-r5_route-lean.txt`, `out-r5_route-rocq.txt`),
the same sequence in both:

1. system session, reader `--systems` PASS, system audit PASS, contract
   session, reader PASS, lexer rc 0;
2. whole-model auditor: `Auditor: FAIL`, a line of free text that names
   `toy_open`, and `layer <Frame> P2 grade`; `collect`: `layer-lines: 1
   valid`;
3. a route session that writes nothing, then one that lays a new layer,
   both staged with `Auditor: FAIL` and that one line;
4. right after it, each refused: the contract start and `--no-model`
   (`no-system-audit`), the whole-model auditor (`.next/ is not the
   product of a collected model author`), the system auditor
   (`typed-file-missing`), the lexer (`FAIL C-D0` twice), `--audit` with
   the old actors (`mismatch system layer …`);
5. reader `--systems` PASS; a second system session refused
   (`depth-loop-ended: progress 0 0`); system audit PASS; contract
   continue (staged with the auditor's whole body); reader PASS;
   whole-model auditor PASS; a system start refused (`depth-loop-ended: a
   contract session wrote …`); `--audit` clean; promoted; `--depth` on the
   record rc 0, `judged: auditor model-auditor-3 statements 2/2; H8
   PENDING`; `--state`: `caps: … R-DEPTH H8`, `h8-accept: accepted
   <systems> <identified>`;
6. a `P4` line added: `--candidate` gives `layers-changed`; the rebuild; a
   whole-model FAIL with `layer PROPERTIES.tsv P4 grade`, its route
   session, the system audit, the contract continue, the PASS; `--audit …
   --rebuilt` clean with `changed-modules: ALL`.

The probed tests of the suite `test_layered_chain_and_rebuild_probed` and
`test_systems_typed_reader_stops_at_the_layer_probed` pass in both
languages (§6). No attempt of this round promoted a model without a PASS
audit of a layer a system session laid.

The experiments of the earlier rounds, run again: rounds 1 and 2 (fifteen
scripts), each rc 0; `r3_chain.py` Lean 7 OK, Rocq 5 OK (`test_x` and
`test_lakefile_lean` err, being Lean-only, as before); `r4_route.py` and
`r4_misc.py`: `test_route` and `test_route_then_no_change` err where they
read the record of a route session, because their free-text body now
gives `no-audit-route` (intended), the other tests OK; `r5_route.py` four
tests OK in each language; `r5_typed.py` OK; `r5_ideal.py` errs as the
record says (no route opens).

## 5. Completeness, barrier, human-only rules

- **§4, §5, "Done when (tests)" of stages 0–2d, 3a, 4**: nothing missing
  beyond what the record lists under "Not done" (3b, the observations).
  Checked again: the two preludes are byte for byte Appendices A and B
  (sha256 `70e77f35…a79e`, `b91b7e3e…9f26`), each the only entry of its
  list in `PRELUDE_DIGESTS`; the marker holds `1`; every rule id of §5
  (C-B8 to C-B11, C-D0 to C-D9, C-V9, C-C20 to C-C22, `H8`, `R-DEPTH`,
  `R-STATEMENT`) is in the lexer, in a test and (but `C-D7`, an INFO line)
  in `CANARIES.md`; the formats of Appendix D are in `report-format.md`,
  with the view of `--systems` (`:161`).
- **Legacy**: the skeleton in its four modes rc 0 (`WARN C-C17`, `WARN
  C-B2`, `WARN C-B8 … legacy text` only); `--rollup`: `ADV_TDS.6 |
  INCONCLUSIVE | capped by R-DEPTH ADV_FSP.6`; `--state`: `depth-format:
  legacy (no repository)`, `r-depth: - R-DEPTH — ADV_TDS.6 — legacy: depth
  not measured`. `--depth` on `dqlite-analysis-formal` (`thm 30 def 8
  assumed 0 (36 names)`), on `examples/cc/apparmor/lean` (`thm 88 def 84
  assumed 4 (175 names)`) and on the skeleton (3 names): each `depth:
  legacy`, `DEBT C-D5 legacy`, rc 0. `examples/` is unchanged in git.
- **Barrier**: the stage of every `--systems` session and system auditor
  of my chains holds `architecture.md`, the layer, the project files the
  system session laid, and at most the two findings files; never
  `outline.json`, `outline-counts.txt` or a file of `Contracts/`
  (`out-*.txt`, the `stage:` lines). `r2_sandbox.py` and
  `r2_sandbox_inv.py` still hide the project and the home. The only text
  that crosses toward a system session is that of finding 1.
- **Human-only rules**: the launcher writes no `human:` row and no
  `DECIDED` status (it reads `human:` at `cc-actor.sh:2848` and `:3068`;
  it has no `DECIDED`); the change of `cc-approve.sh` only prints the
  C-B8 to C-B10 lines before the person types; `H8` is `PENDING` in every
  report of my chains; the route stages nothing a person typed.
- **Knowledge base**: `.kb/cc-corpus.md` and `.kb/level1-tests.md` keep
  the three headers and the last line of the preface. One sentence of
  `.kb/cc-corpus.md:686-687` is too strong until finding 1 is fixed.

## 6. What was run

| Run | Result |
|---|---|
| `make lint` (shellcheck, ruff, mypy from `.work-more-proofs/venv`) | rc 0; `ok shellcheck`, `ok ruff`, mypy "no issues found in 18 source files" |
| `make test JOBS=6` (Lean on `PATH`) | **506 tests, 16 skipped, OK** (185 s), then the three MCP suites (25, 21, 46 tests) OK. Skips: no Rocq, no Frama-C, no captured Rocq session, the two corpora not imported, creusot-launch |
| hostile run (`env -i`; `HOME` and `TMPDIR` in a fresh `mktemp -d` under `/tmp`, removed afterwards; `CLAUDE.md`, settings, `opencode.json`; tokens; `CC_*` set, `CC_DEPTH_SESSIONS=0`, `CC_TEST_*` on missing paths; `GIT_*`; a failing `bwrap` first on `PATH`; `taskset -c 0,1`) | 506 tests, 31 skipped, OK (482 s) |
| probed, with `CC_TEST_LAKE`, `CC_TEST_ROCQ` (Rocq 9.2) and `CC_TEST_FRAMAC`: `TestToy`, `TestDepthLeanProbed`, `TestDepthRocqProbed`, `TestDepthRocq`, `TestFrameProbed`, `TestDepthLauncher`, `TestDepthLean` | 104 tests, OK (592 s, beside other runs); one skip (no captured Rocq session) |
| legacy skeleton (four modes, `--rollup`, `--state`, `--depth`), `--depth` on dqlite and apparmor | §5 |
| experiments of rounds 1 to 5 | §4 |
| `r5_leak.py`, eight variants | §1, row 1 |
| `r6_flow.py` A to H, Lean and Rocq 9.2 (16 runs); `r6b_flow.py` A2, E2, both languages; `r6c_flow.py` I, J, Lean | §1, §3, finding 1 |
| mutations of the code of fix round 5, in four copies of the tree under `/tmp` (`exp/mutate6.py`; each applied alone, the named tests run with the three toolchains probed) | below |

Mutations (31; "LA" is `TestDepthLauncher`, 67 tests):

| # | Mutation | Result |
|---|---|---|
| P1 | the launcher rule removed | killed (`test_model_audit_route_to_a_system_session`, `test_systems_loop_over_after_a_contract_session`) |
| P2 | a system session that laid nothing counts as a writer | killed (`test_model_audit_route_without_a_layer_line`) |
| P2b | the first writer, not the last | killed |
| P3, P3b, P3c | the route without a bound; closed after three sessions; after one | killed, each |
| P4 | `--systems` reads the model, not the view | killed (`test_systems_typed_reader_stops_at_the_layer_probed`, both languages) |
| P5 | the view always falls back to the model's project files | killed (the same test) |
| P5b | the fallback for `None` only (change 1 of finding 1) | one test fails, `test_systems_after_whole_run`: the fixture record has no `laid-file:` line |
| P6 | the view takes a project file of `.next` whatever its digest | killed |
| P6b | `laid_by_session` without the `systems-sha256:` match | **survives** (nit 3) |
| P7 | `laid_idealizations` reads `.next` whatever its digest | killed |
| P8, P9 | no bound on the digits of `I<n>`; of `P<n>` | **survive** (nit 3) |
| P10 | the lines not sorted | killed |
| P11 | `LAYER_CAP = 2000` | **survives** (nit 3) |
| P12, P12b, P12c | `collect` without `layer-lines:`; without the reasons; without the hint | killed, each |
| P13 | no `no-audit-route` | killed |
| P14 | an unreadable `lakefile.toml` is rc 2 again | **survives** (nit 3) |
| P15 | a `_RocqProject` line quoted whole, not cut nor `repr` | **survives** (nit 3) |
| P16 (M8) | `stable_reason` not applied | killed (`test_fail_typed_file_is_stable_and_written_again`) |
| P17 | a FAIL typed file compared again | killed (the same test) |
| P18 | the first line `Auditor: FAIL` not asked | killed |
| P19 | no `strip()` | killed |
| P20 | `IDEALIZATIONS.md` never a valid path | killed |
| P21 | `depth_lean --systems`: `if not mods` | survives, equivalent since the view (nit 5) |
| P22, P23 | `build_reason`: a repeated line kept; no cut at 200 | killed (`test_build_reason_is_stable`) |
| P24 | a route whose session laid a layer stays open | killed |
| P25 | the fallback of the view also copies `README.md` and the contract files | **survives**: the fallback is tested on the fixture only, whose reader passes either way (finding 1 removes the case) |

Tools: Python 3.14.4, git 2.53.0, bubblewrap 0.11.1, ruff 0.17.7,
mypy 2.4.1, shellcheck 0.11.0, Lean 4.37.1 with Lake 5.0.0, Rocq 9.2
(OCaml 4.14.2), Frama-C 32.1 with Coq 8.20.1.

Scripts and logs: `.work-more-proofs/review6/` (`exp/r6_flow.py`,
`exp/r6b_flow.py`, `exp/r6c_flow.py`, `exp/mutate6.py`, `exp/mutpar6.sh`,
`exp/rerun6.sh`, `hostile.sh`, `lint.log`, `test.log`, `hostile.log`,
`probed.log`, `mutations-*.log`, `out-*.txt`; the scripts of the earlier
rounds are copies, with `r5_leak.py` given a test method for its three
classes). No file of the repository outside that directory and this review
was written, but for the log that `make test` writes under `tests/out/`;
the temporary directories under `/tmp` are removed.

## 7. Before the merge, and what is left to the user

Worth doing before the merge, in this order:

1. finding 1: `if laid is None:`, the `laid-file:` lines of the fixture
   records, the Rocq message, one probed case;
2. nit 1: the word "Raft" in `CANARIES.md:262` (and the three `P<n>`
   lines of the toy, if the rename is meant strictly);
3. nit 3: the four tests (cap, four digits, unreadable `lakefile.toml`,
   the cut of a `_RocqProject` line);
4. nit 2: the three messages.

Nits 4 to 7 can wait.

Left to the user, and not part of this verdict:

- **§8**: confirm or change the defaults taken: C-C22 as WARN (question
  1); `H8` as designed (question 2); the once-per-key exception of C-B11
  (question 3); C-V9 advisory on campaigns (question 4, reopened by stage
  3b); questions 5 and 6 are not claimed by the implementation.
- **Stage 3b**: the measurement of the frame on one real dqlite system,
  and the classification by a person of up to thirty failures as
  *mapping* or *code*; it decides whether C-V9 becomes required.
- **The observations** of §7 (dqlite/doc and dqlite/ref: the C-B9 and
  C-B10 lines, the `component` and `shape` lines, the time a person needs
  to read the pairs file): each needs a new project, an LLM run and a
  human approval.
- **The Rocq workshop replay**: the one skipped test of the probed run
  needs a Rocq session captured in a workshop
  (`tests/fixtures/cc-actor-workshop-rocq/README.md`), and with it the
  Rocq 9.2 output forms of stage 2b.
- **The design text**: the three corrections (`Raft.Node` in §3.5 and §7,
  now `Toy.Node`; the Frama-C versions; where `--state` and `--depth`
  print the `H8` digests) are still to be written into
  `design/more-proofs-4.md`.
- **The commit**: the work is uncommitted. The test of stage 2d asserts
  that the marker `references/depth-format` enters with a commit that
  also holds every file of stages 2a to 2c; commit accordingly.
