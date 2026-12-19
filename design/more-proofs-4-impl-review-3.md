# Review 3 of the implementation of `design/more-proofs-4.md`

**Verdict: NOT YET** — 0 blockers, 2 majors, 9 minors, 5 nits.

Scope as agreed: every stage of §7 except 3b and the column "Observations
to record". The defaults of §8 (C-C22 WARN, H8 as designed, the once-per-key
exception of C-B11, C-V9 advisory, questions 5–6 unclaimed) and the two
corrections of the design text (`Raft.Node`; Frama-C 21/22 against 28/29)
are not counted. The tree reviewed is the uncommitted work of the branch
`more-proofs` (`git diff` and the untracked files).

Round 2 is closed on every point but one: of its 1 blocker, 3 majors and
8 minors, eleven are fixed and verified by my own runs, and finding 4 (the
continuation after a FAIL) is fixed for C-D0 and C-D1 but not for C-D9,
where the reason of the failure still never reaches the session. That and
one dead end between the two layers are the two majors below. Nothing found
in this round lets a model be promoted without a PASS audit of a layer a
system session laid: every such attempt ends on a `FAIL C-D0` of
`bin/cc-lint.sh --depth`. The suite, the linters, the hostile run, the
legacy campaigns and the probed toolchains are all green.

## 1. Findings of round 2 (and round 1, findings 10 and 20)

"Verified" means: by a run of mine in this round, not by the record.

| # | Finding of round 2 | Status | Evidence |
|---|---|---|---|
| 1 (blocker) | the lexer fails every system layer as laid (`README.md`) | **fixed** | `r2_readme.py`, `r2_readme2.py`: no README line is asked under `--systems`, rc 0. My chain (`r3_chain.py`, Lean and Rocq 9.2, real typed reader): the layer laid by `collect` gives `DEPTH-CHECK PASS`, then `--depth --systems` rc 0, `progress: 1 1` |
| 2 (major) | a system layer changed by a contract session is audited and accepted | **fixed** | `r2_launcher.py`: the system auditor is refused (`layer-not-of-a-system-session`), the contract continue is refused (`no-system-audit … not one a collected system session laid`), the lexer says `FAIL C-D0 the system layer … is not one a collected system session laid`. Reproduced on Rocq in my chain |
| 3 (major) | `--no-model` starts a contract session with no audit and no prelude | **fixed** | `r2_fresh.py` and my chain, rebuild: `--no-model` rc 1 `no-system-audit` until a new system audit, then staged with the layer and the outline |
| 4 (major) | a system session whose product fails C-D0 or C-D9 cannot be continued | **partial** | `r2_loop.py`: C-D0, C-D1 and a typed FAIL are continued inside `CC_DEPTH_SESSIONS`, `typed-file-missing` when no typed file. But the `FAIL C-D9` lines never reach the session: new finding 1 |
| 5 (minor) | the sandbox of the typed reader binds `$HOME` | **fixed** | `r2_sandbox.py`, `r2_sandbox_inv.py`, and my probe with this host's `PATH` (`~/bin`, `~/.local/bin`): a project file, `~/.bashrc`, the repository, `~/.ssh/known_hosts` are hidden; the control (throw when hidden) fails. Residue with a `lakefile.lean`: new finding 4 |
| 6 (minor) | the move to `.next.untrusted-<actor>/` is on stderr only | **fixed** | `moved-aside:` in the launch record |
| 7 (minor) | the gate does not read the `system` line fully | **fixed** | `r2_launcher.py`: indented `weaker`, wrong component, other namespace, trailing text after `PASS`, a tab in a statement line: all refused. Three shapes still open the gate: nit 1 |
| 8 (minor) | an audit is bound to the layer, not to the text read | **fixed** for the audit | `r2_lex.py`: a changed `P1` statement or `C1` state line gives `FAIL C-D0 no collected system auditor …`; `identified-sha256:` in the record. H8 is not bound the same way: new finding 8 |
| 9 (minor) | `R-STATEMENT` need not name the rejected properties | **fixed** | `r-statement:` line of `--state`; test in the suite |
| 10 (minor) | a `thm` invariant row without its `pair` line counts as proved | **fixed** | `rv_d.py` case f; canary in the suite |
| 11 (minor) | the layered flow is tested with stubs that hide its defects | **partial** | the launcher tests now lay real layers and one end-to-end test runs the lexer. Still by hand: the C-D9 case (finding 1), the rebuild (finding 9) |
| 12 (minor) | the allow-list drops a project file a contract session changed | **fixed** | `repro/laid-files/<sha>`, `laid-file:` lines; the stage of a later session holds the bytes laid (`test_depth.py:1579-1613`, and my chain) |
| nits | four | **fixed** | read; the three shared blocks are named in `.kb/cc-corpus.md` |
| r1 #10 | no path for a changed architecture in format 1 | **fixed** | my chain, Lean and Rocq: new `P4` line, `--candidate` refused for both roles (`layers-changed`), the record fails C-D0, system session from the prelude only, typed PASS, lexer `--systems` rc 0, `--no-model` refused until the new audit, contract session, model auditor with `previous/`, `--audit --rebuilt` clean. One trap in the written procedure: new finding 3 |
| r1 #20 | the sandbox of the typed reader binds `/` | **fixed** but for finding 4 | as row 5 |

## 2. New findings

### Major

**1. A `FAIL C-D9` never reaches a session: the typed reader does not write
it where the launcher reads it (round 2, finding 4, partly vacuous fix).**

- `templates/common/tools/bin/cc-model-check.sh:1331`: the reasons are
  printed on stdout (`print(f"FAIL C-D9 {l}")`); the typed file holds the
  head, the facts and `DEPTH-CHECK FAIL`, nothing else.
- `templates/common/tools/bin/cc-actor.sh:1999-2001`: the launcher takes
  the lines to stage from the typed file (`l.startswith("FAIL C-D9 ")`).
  With the real reader that list is always empty.
- `tests/test_depth.py:1861` and `:1875` (`test_fail_is_continued`): the
  test writes the `FAIL C-D9` line into the typed file by hand, so it
  passes on a file the reader never produces.

Evidence (`r3_chain.py`, `test_cd9`; Lean, and the same on Rocq 9.2): a
system session proves `frame_len_ge` from an axiom.

```
--- typed --systems: rc 1
    FAIL C-D9 Toy.System.Frame.frame_len_ge depends on axioms: Frame.cheat
    DEPTH-CHECK FAIL
    typed file: ['depth-typed 1', 'model-sha256: 7580…', 'prelude-sha256: b91b…',
                 'systems-sha256: 4372…', 'tool: Rocq 9.2 …', 'pair P1 ok', 'law P2 says', 'DEPTH-CHECK FAIL']
--- start model-author toy-depth --systems: rc 0 model-author-2
    depth-findings.txt: ['FAIL C-D0 toy-depth-cc7/repro/depth-typed-758005fc5895.txt: it does not
                          end with DEPTH-CHECK PASS (rule C-D9 of the typed reader)']
    depth-progress: fail
```

The same for a contract session (a key misspelled: stdout says `its name
"toy_flsh" is not a key of the outline`, the session is told only that the
typed file does not end with PASS), and for a model that does not build.
The session is continued, as round 2 asked, but with one line that names a
coordinator file it cannot read and no reason; it spends the budget of
`CC_DEPTH_SESSIONS` guessing. The coordinator may not relay the reason (no
word of the coordinator enters a stage), so the campaign stops there.

Fix: the reader writes its `FAIL C-D9` lines into the typed file before
`DEPTH-CHECK FAIL`, made stable (no temporary path, no timing: the build
message now carries `/tmp/…/cc-depth.xxxx/…`), and `report-format.md` says
so; the launcher stages them for both kinds of session (it already tries
to); the test uses a typed file produced by the real reader (a committed
fixture, regenerated by the probed test) instead of a hand-written line.

**2. A defect of the system layer found after the system audit has no way
back to a system session, and the contract session's prompt asks for what
the gate forbids.**

- `templates/common/skills/cleanroom-sl/references/prompts/model-author.md:37`
  still gives the product of a contract session as "one module per
  architecture section", and `:48` asks a continue to add "a section whose
  module is absent"; `prompts/model-auditor.md:29` (check 3) still fails a
  model without "one module per section of `architecture.md`". In format 1
  any source outside `Contracts/`, `Oddities` and the root file is of the
  system layer (`dl_contract_file`, `cc-actor.sh:773`), which a contract
  session may not change. Neither `prompts/model-systems.md` (its product
  list, items 1–4), nor the system auditor, nor `--depth --systems` asks
  for section modules; the fixture `depth/formal-lean` has none.
- `cc-actor.sh:1013-1039` (`latest_audit_fail`): the body of a whole-model
  auditor is staged for a contract session only; a system session gets the
  bodies of system auditors only. `cc-actor.sh:2034`: with `progress 0 0`
  no system session starts at all.

Evidence (`r3_chain.py`, `test_deadend`, both languages): the model auditor
answers `Auditor: FAIL`, `check 3: sections 1, 4 and 6 of architecture.md
have no module.`

```
(a) start model-author toy-depth --systems: rc 1
    depth-loop-ended: progress 0 0: every safety property is proved and every stateful component has its invariant
(b) start model-author toy-depth: rc 0   audit-findings.txt: ['Auditor: FAIL', '- check 3: …']
    the session adds Toy/Trust.lean; typed: DEPTH-CHECK PASS
    lexer: FAIL C-D0 the system layer c3d256b497fa is not one a collected system session laid
(c) start model-author toy-depth: rc 1 no-system-audit … start model-author toy-depth --systems, which lays it again
    start model-auditor toy-depth --systems: rc 1 layer-not-of-a-system-session
    start model-author toy-depth --systems: rc 0 — staged with the prelude only, no audit-findings.txt
```

So the session that owns the files never sees the finding; the session
that sees it can only break the layer, and the cost of that is the whole
audited system layer (the next system session starts from the prelude).
The same holds for any finding of the whole-model auditor that names a
system file (a grade, an idealization of a system proof). Nothing is
promoted wrongly: it is a dead end, not a hole. It is in part a gap of the
design (§3.6 sends the model auditor's body to the contract session only);
the implementation is where it shows.

Fix: (i) for a model of the depth format, replace "one module per
architecture section" in `model-author.md` and check 3 of
`model-auditor.md` by the layer rule (the sections are the system session's;
state in `model-systems.md` whether it writes section modules, and let the
system auditor check it, or drop the requirement); (ii) give a route: when
the last whole-model audit is a FAIL, allow `start model-author PREFIX
--systems` once, staged with the layer as laid and that body as
`audit-findings.txt`, outside the `progress` test; (iii) a launcher test of
that route.

### Minor

**3. `--previous` on a rebuild fails for ever.** `templates/c/commands/cc.md:350-351`
(step 5) tells the coordinator to keep the output of `--depth PREFIX --model
PREFIX-formal.next --previous PREFIX-formal`. After a change of an
identified line the record can no longer be measured, so the ratchet says
(my chain, step 8, both languages):
`FAIL C-D6 the depth report of the previous model toy-depth-formal fails
(FAIL C-D0 PROPERTIES.tsv: no row for P4): the ratchet cannot be checked`,
rc 1; without `--previous` the same model is rc 0. Fix: the rebuild
paragraph of `cc.md` says that a rebuild is measured without `--previous`
(or C-D6 compares against the kept depth report of the record,
`repro/depth-<12 hex>.txt`, when the record is no longer measurable).

**4. A `lakefile.lean` is evaluated outside the sandbox of the typed
reader, and a system session that writes one loses it (round 1, finding 20,
residue).** `cc-model-check.sh:1069`: `lake env lean --version` runs
unsandboxed in the copy of the model, and Lake elaborates `lakefile.lean`
to answer. Evidence: a model whose `lakefile.lean` holds
`#eval … IO.FS.readFile "<project>/secret.c" … IO.FS.writeFile
"<outside>/marker"`; `bin/cc-model-check.sh --depth` prints `sandbox:
bwrap`, and the marker holds `int secret_c_source;`. The file is of no
layer check: a contract session may add it beside `lakefile.toml`.
Second half: `model-authoring.md:13` allows `lakefile.toml (or
lakefile.lean)`, but `collect` lays only the former for a system session
(`wrote 3 file(s) of the contract layer (README.md, Toy.lean,
lakefile.lean): not laid`), so the layer does not build (`FAIL C-D9 … no
configuration file`), a reason finding 1 then hides. Fix: read the version
inside the sandbox (or from `lean-toolchain` and `lean --version` outside
any project directory), and refuse `lakefile.lean` in a model of the depth
format (C-D0, and one line in `model-authoring.md`), or lay it as a
project file.

**5. The build gate of step 1 cannot be green on a system session's
product.** `cc.md` step 1 keeps "the gates above" for the system loop.
On the layer as laid: Lean `lake build` rc 1 (the root `Toy` is not laid);
Rocq `bin/cc-model-check.sh PREFIX-formal.next` prints `layout: FAIL
README.md is missing`, `MODEL-CHECK FAIL`. Only the typed reader with
`--systems` builds it. Fix: `cc.md` says that for a system session the
build gate is `bin/cc-model-check.sh --depth … --systems` alone.

**6. The gate and the report read an audit body differently.**
`cc-actor.sh:1078` / `cc-lint.sh:4316` (`audit_gate`) strip each line;
`cc-lint.sh:4710` (the report) does not. A body whose `statement` lines are
indented opens the gate, and the report then prints `audit:-` for each
property and `judged: … statements 0/2` (my chain, `test_judged`). Fix: one
reader for both (the report takes the lines `ag_problems` accepted).

**7. The whole-model auditor and `--audit` do not look at the layers.**
(a) `start model-auditor PREFIX` is staged (rc 0) on a model whose system
layer a contract session changed, and `bin/cc-lint.sh --audit PREFIX
--model PREFIX-formal.next --actors …` then prints a clean head (`records:
clean`): only `--depth` (C-D0) holds the promotion, a second command of the
procedure. (b) `start model-auditor PREFIX --systems`, then `start
model-author PREFIX`, are both staged on a layer whose typed file ends with
`DEPTH-CHECK FAIL` (an axiom behind a `thm` row): two sessions spent before
the lexer says C-D0. Evidence: `r3_chain.py`, `test_x`. Fix: the launcher
refuses the whole-model auditor when the layer is not the audited one
(the predicate exists: `system_audit`), and the system auditor when the
typed file of the layer is missing or not PASS; `--audit` of a depth-format
model names the system auditor among the actors it checks.

**8. `H8 accepted <systems-sha256>` is bound to the layer, not to the
identified lines.** `cc-lint.sh:4411-4420` (`h8_state`): the same weakness
round 2 found for the audit (its finding 8), fixed there with
`identified-sha256`, not here. By reading only: a changed `P<n>` statement
with an unchanged layer is caught for the audit (C-D0), so no report shows
`H8 accepted` on such a model today; the binding should still be the same
(`accepted <systems-sha256> <identified-sha256>`), since H8 is the person's
reading of the pairs.

**9. Tests.** `tests/test_depth.py:1798` (`test_rebuild_after_layers_changed`)
runs neither the typed reader nor the lexer on what the rebuild lays, so it
cannot see finding 3; no test runs the layered chain on Rocq with the real
reader (mine passes, so this is cover, not a defect); the C-D9 case is
hand-written (finding 1).

**10. The hints loop after a person replaces the architecture.** With the
record's layer stale, `start model-author PREFIX` says `no-system-audit …
start model-auditor … --systems`, and that command says `… is not the
product of a collected model author` (`cc-actor.sh:1962`). Neither names
the rebuild (`start model-author PREFIX --systems`, then `--no-model`).
Fix: one message that names the rebuild when the identified lines of the
architecture differ from those the record was audited against.

**11. `--depth --systems` after `--depth` on the same model prints
`DEPTH-CHECK MISMATCH`.** `cc-model-check.sh:1333`: both runs write
`depth-typed-<model digest>.txt` with different facts. Met when a system
session is continued after a contract session (the launcher allows it while
debt remains). The lexer reads the whole-model file and goes on, so nothing
stops; the message is false. Fix: `--systems` on a model that holds a
contract layer either names its file by the systems digest or compares the
system facts only.

### Nits

1. The audit gate still accepts a body with CRLF line ends, a body whose
   first line is `Auditor: PASS` and a later line `Auditor: FAIL`, and a
   `system Toy.Session weaker` line without `C<n>` beside a faithful one
   (`r2_launcher.py`).
2. A toolchain under `~/.local/bin` makes the sandbox bind all of
   `~/.local` (read-only).
3. `latest_audit_fail` (`cc-actor.sh:1013`) returns the last FAIL body of
   its kind whatever layer it was written against; a body about a layer
   since laid again can be staged (by reading, not run).
4. The `FAIL C-D0 …/repro/depth-typed-….txt` line staged in
   `depth-findings.txt` carries a path of the coordinator's tree; harmless,
   and gone with the fix of finding 1.
5. Without `ELAN_HOME` and with a `HOME` that holds no toolchain, the
   unsandboxed `lake env lean --version` lets elan try a download (exit 2).
   Contrived; the fix of finding 4 removes it.

### Checked and dropped

A leak of contract text into a system session through the `RocqUnread`
messages of C-D1 (`cc-lint.sh:3440-3540` quote 60 characters of a sentence,
and `--systems` reads every `theories/*.v`): not reproduced. The typed
reader compiles every file first, a sentence that raises `RocqUnread` in
the contract layer either does not compile on 9.2 or is read, and in three
attempts the staged `depth-findings.txt` held only the two DEBT lines of
the system layer. Not a finding; a lexer run restricted to the files of
the system layer under `--systems` would close the question for good.

## 3. Completeness and the rules

- §4/§5, stages 0–2d, 3a, 4 and Appendices A–D: nothing missing beyond
  what the record lists under "Not done" (3b, the observations). The
  preludes are byte for byte the text of Appendices A and B (sha256
  `70e77f35…a79e`, `b91b7e3e…9f26`), the marker holds `1`.
- Barrier: a system session's stage holds the architecture and the prelude
  (then its own layer), never the outline; the system auditor's the same;
  the files a system session writes outside its layer are not laid; no
  count of forms is staged. The one way round the typed reader's sandbox is
  finding 4.
- Human-only rules: no code writes a `human:` row or a `DECIDED` status;
  H8 is `PENDING` in every report of my chains.
- Legacy: the skeleton in the four modes rc 0 (`WARN C-C17`, `WARN C-B2`,
  `WARN C-B8 … legacy text` only), `--rollup` `ADV_TDS.6 … capped by
  R-DEPTH ADV_FSP.6`, `--state` `depth-format: legacy`; `--depth` on
  dqlite (`thm 30 def 8 assumed 0`), on `examples/cc/apparmor/lean`
  (`thm 88 def 84 assumed 4`) and on the skeleton, each `depth: legacy`,
  `DEBT C-D5 legacy`, rc 0. `examples/cc/apparmor` is unchanged in git.

## 4. What was run

| Run | Result |
|---|---|
| `make lint` (shellcheck, ruff, mypy from `.work-more-proofs/venv`) | rc 0; ruff "All checks passed!", mypy "no issues found in 18 source files" |
| `make test JOBS=8` | 489 tests, 15 skipped, OK (234 s). Skips: 6 no Rocq, 2 no Frama-C, 2 no captured Rocq session, 2 corpora not imported, 3 creusot-launch |
| hostile run (`env -i`; a `HOME` under `/tmp` with `CLAUDE.md`, settings, `opencode.json`; tokens; `CC_*` set, `CC_DEPTH_SESSIONS=0`, `CC_TEST_*` on missing paths; `GIT_*`; a failing `bwrap` first on `PATH`; two CPUs) | 489 tests, 25 skipped, OK (370 s); the directory removed |
| probed classes with `CC_TEST_ROCQ` (Rocq 9.2) and `CC_TEST_FRAMAC`: `TestDepthRocqProbed`, `TestDepthRocq`, `TestFrameProbed`, `TestDepthLeanProbed`, `TestToy` | 15 tests, OK (700 s), none skipped |
| experiments of round 1 (`rv_d`, `rv_d6`, `rv_df`, `rv_launcher`, `rv_lint`, `rv_ov`) and of round 2 (`r2_readme`, `r2_readme2`, `r2_e2e`, `r2_lex`, `r2_loop`, `r2_fresh`, `r2_launcher`, `r2_sandbox`, `r2_sandbox_inv`) | each shows the fixed behaviour; the three shapes of nit 1 remain |
| my chain `r3_chain.py` (stub harness; real `collect`, real typed reader, real lexer), Lean and Rocq 9.2: step 2 from an empty project to the promoted record, then a new `P4` line and the rebuild | passes end to end in both languages; findings 1, 2, 3, 5, 6, 7, 11 come from it |
| sandbox probes with this host's environment | project and home hidden; finding 4 |
| legacy skeleton (four modes, `--rollup`, `--state`), `--depth` on dqlite, apparmor, skeleton | as §3 |

Tools: Python 3.14.4, git 2.53.0, bubblewrap 0.11.1, ruff 0.17.7,
mypy 2.4.1, shellcheck (venv), Lean 4.37.1 with its Lake, Rocq 9.2
(OCaml 4.14.2, rocq-stdlib 9.2.0), Frama-C 32.1 with Coq 8.20.1.

Scripts and logs: `.work-more-proofs/review3/` (`exp/r3_chain.py`,
`exp/run.sh`, `hostile.sh`, `lint.log`, `test.log`, `hostile.log`,
`probed.log`, `out-r3_chain-lean.txt`, `out-r3_chain-rocq.txt`,
`out-r3_x.txt`, `out-r3_leak.txt`). No file of the repository outside that
directory and this review was written; the temporary directories under
`/tmp` are removed.
