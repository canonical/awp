# Review 5 of the implementation of `design/more-proofs-4.md`

**Verdict: NOT YET** — 0 blockers, 1 major, 3 minors, 6 nits.

Scope as agreed: every stage of §7 except 3b and the column "Observations
to record". The defaults of §8 (C-C22 WARN, H8 as designed, the once-per-key
exception of C-B11, C-V9 advisory, questions 5–6 unclaimed) and the three
corrections of the design text (`Raft.Node`; Frama-C 21/22 against 28/29;
where the `H8` digests are printed) are not counted. The tree reviewed is
the uncommitted work of the branch `more-proofs` (`git diff` and the
untracked files).

Fix round 4 closed eight of the nine findings of round 4. The closed
grammar of the audit route is a sound replacement of the word filter: no
character an auditor types outside three parsed fields reaches a system
session, the six smuggling lines of round 4 and forty new ones of this
round are dropped or rewritten, and the route has no dead end (one way on
is not written: finding 3). The suite,
the linters, the hostile run, the legacy campaigns and the probed toolchains
are green. The layered chain runs from an empty project to a promoted
record, through a routed FAIL of the whole-model auditor and through a
rebuild, in Lean and in Rocq 9.2. No attempt of this round promoted a model
without a PASS audit of a layer a system session laid.

One thing is left, and it is the rest of round-4 finding 2: **under
`--systems` the typed reader still reads two files a contract session
writes, `_RocqProject` and `lakefile.toml`, and their text reaches the
stage of a system session**, in Rocq and in Lean. It is narrow (one path,
which `cc.md` now tells the coordinator not to take) and the fix is a few
lines; I count it as major only because it is the same channel as the
finding it was meant to close, with the same reproduction, and because the
design states the opposite as a guarantee by staging (G5; principles 4
and 7). The barrier between the C code and the model is not touched by
anything in this review: both auditors and both authors stay code-blind.

## 1. Findings of round 4

"Verified" means: by a run of mine in this round, not by the record.

| # | Finding of round 4 | Status | Evidence |
|---|---|---|---|
| 1 (major) | the audit route stages free text | **fixed** | `layer_findings` (`cc-actor.sh:1264-1301`) keeps a line only when it is, after `strip()`, a full match of `layer <path> <P<n>\|I<n>\|-> <class>`, the path is a file of `dl_system_layer(.next)` or `IDEALIZATIONS.md`, and the id is known; it writes the line again from the three fields. `system_part`, the word list and the key test are gone. My `r5_route.py` `test_grammar`, Lean and Rocq 9.2, forty lines: see §3. The dead end of the filtered line is gone: a body with one valid line opens the route whatever else it holds (`test_full`). Mutations N1 to N6b are killed, but for N5b (nit 1). One residue (the `I<n>` ids) is new finding 2; what no test holds is new finding 4 |
| 2 (major) | in Rocq, with `--systems`, both readers read the contract layer | **partial** | the two variants of round 4 are closed: `r4_route.py` `test_after_contract`, both languages, stages `DEBT C-D3 P1 …` and `DEBT C-D4 C1 no-invariant` and nothing else; `r3_chain.py` `ChainRocq.test_leak` the same. The files `dl_contract_file` names are no longer compiled (`cc-model-check.sh:1485`) nor quoted by the lexer (`cc-lint.sh:4704-4709`). But the reader still takes `_RocqProject` and `lakefile.toml` as the contract session left them: new finding 1 |
| 3 (minor) | a FAIL typed file is not stable, and holds a host path | **fixed** (two parts untested) | `r5_typed.py`: the model with three failing modules, four runs, one text (`error: Toy/Contracts/Frame.lean:11:37: … \| error: Toy/Contracts/Session.lean:26:37: … \| error: Toy/Oddities.lean:5:33: …`), no `trace:` line, no job counter, no home. A FAIL file is written again; a PASS file with another text gives `DEPTH-CHECK MISMATCH` and is kept (§4). N15 (the sort), N15e (the cap of four), N16 (host paths) and N17b (no MISMATCH) are killed; N16b (round 4's M8: `stable_reason` not applied) and N17 (a FAIL file compared again) survive: new finding 4 |
| 4 (minor) | M14, M19, M20 held by no test | **fixed** | the same three mutations again (N20, N21, N19), each killed by the test the record names: §7 |
| nit 1 | where the `H8` digests are printed | **fixed** (documentation) | `decisions.md:113`, `report-format.md:203`, `cc.md:369` name `h8-accept:` of `--state`; the design text is left, as agreed |
| nit 2 | a route session that writes nothing consumes the route | **fixed** | `test_full`, both languages: a route session with no product (`left no product`), then a second one that is given the same `audit-findings.txt` and lays the layer; the next system start is the depth loop's (`depth-loop-ended: progress 0 0`). See nit 1 below for what holds the "once" |
| nit 3 | `cc.md` step 2 lets a system session follow the contract session | **fixed** (documentation) | `cc.md:342-344`. The launcher still accepts it: new finding 1 |
| nit 4 | dead code (CRLF, `+ c_d9`) | **fixed** | both removed; a CRLF body still opens the route with LF lines (`r5_route.py` `test_first_line`: `Auditor: FAIL\r`, `layer … P1 grade\r` gives `['Auditor: FAIL', 'layer Toy/System/Session.lean P1 grade']`); `test_crlf_audit_body_reads_as_lf` passes. Every reading of an audit body is in text mode (`cc-actor.sh:1041`, `:1221`, `:1330`; `read()` of `cc-lint.sh:117`) |
| nit 5 | M11 and M12 hide each other | **fixed** | N22 and N25 are each killed (`test_no_model_keeps_the_gate`, `test_rebuild_after_layers_changed`; `test_contract_session_changes_the_layer`) |

The seven surviving mutants of round 4: M1 and M2 have no code left; M5,
M14, M19, M20 and the pair M11/M12 are killed in this round (N10, N20,
N21, N19, N22 and N25, §7); M8 survives again (N16b: the function has a
test, its call does not; finding 4). M17 and M21 were dead code, now
removed.

No test was removed or renamed: the 498 test names of round 4 are all in
this round's log, with seven new ones. I found no assertion weakened to fit
the new behaviour: `test_model_audit_route_to_a_system_session` went from
one body of three lines to twenty lines in two languages.

## 2. New findings

### Major

**1. Under `--systems` the typed reader reads `_RocqProject` and
`lakefile.toml` as a contract session wrote them, and their text reaches a
system session (the rest of round-4 finding 2).**

- `templates/common/tools/bin/cc-model-check.sh:1476-1491` (`depth_rocq`):
  the list of files is every line of the `_RocqProject` of the model.
  `--systems` drops the lines `dl_contract_file` names (`:1485`), and for
  any other line that is no source it writes `FAIL C-D9 _RocqProject names
  <the line>, which is no source of the model` (`:1490`), the line in full.
- `:1082`, `:1108-1112` (`depth_lean`): the copy that `lake build` runs in
  holds the `lakefile.toml` of the model; the `error:` lines of the build
  are the reason (`build_reason`), 200 characters each.
- `templates/common/tools/bin/cc-actor.sh:2145-2156`, `:2198`: the FAIL
  lines of the lexer, which repeats the `FAIL C-D9` lines of the typed
  file, are staged as `depth-findings.txt` of a `--systems` session.
- A system session never has these two files of `.next` in its stage: it
  is staged with the bytes it laid itself (`stage_layer`, `:1386-1396`).
  So the text is not "computed from what it already has", and the session
  cannot remove the FAIL it is given.

Evidence (`.work-more-proofs/review5/exp/r5_leak.py`, real `collect`, real
typed reader and lexer; `out-r5_leak-rocq.txt`, `out-r5_leak-lean2.txt`).
The path is that of round 4: a system session leaves `P1` at `def`, the
system audit passes `P2`, a contract session writes its product with one
more line in the project file, the launcher asks for the typed file of the
layer (`typed-file-missing: … run bin/cc-model-check.sh --depth
toy-depth-formal.next --systems, then start this session again`), and the
next `start model-author toy-depth --systems` is accepted (rc 0):

```
Rocq 9.2, _RocqProject + "toy_open_returns_minus_one_when_a_session_is_already_open"
depth-findings.txt: FAIL C-D9 _RocqProject names toy_open_returns_minus_one_when_a_session_is_already_open,
  which is no source of the model

Rocq 9.2, _RocqProject + "-arg -w -arg toy_open_returns_minus_one_when_a_session_is_already_open"
depth-findings.txt: FAIL C-D9 _RocqProject names -arg -w -arg toy_open_returns_minus_one_when_a_session_is_already_open,
  which is no source of the model

Lean 4.37.1, lakefile.toml: moreLeanArgs = ["-Dtoy_open_returns_minus_one_when_a_session_is_already_open=true"]
depth-findings.txt: FAIL C-D9 the model does not build: error: Toy/System/Frame.lean:1:0: invalid -D parameter,
  unknown configuration option 'toy_open_returns_minus_one_when_a_session_is_already_open' | error:
  Toy/System/Session.lean:1:0: invalid -D parameter, unknown configuration option '…'
```

The Rocq line has no bound and keeps its blanks: a comment line of
`_RocqProject` crosses whole. Four other Lean variants give no text (a
TOML syntax error and a target defined twice stop the reader with rc 2 and
no typed file; `srcDir` gives `error: no such file or directory`; an
unknown flag gives `error: Lean exited with code 1`), so in Lean the
channel needs an option name; it was there in round 4 and I did not see it
then.

Limits, so that the severity can be weighed. It needs a system session
started by the depth loop after a contract session; `cc.md` step 2 has
said since fix round 4 that this is not done, and the route of step 5,
the only written way to a system session after a contract session, stages
nothing of the readers. A project file with such a line also fails the
typed reader of the whole model, so a coordinator who follows the gates
continues the contract session first. And once a system session laid a
layer, the two files of `.next` are its own again (`collect` lays them,
`:3050-3063`). What remains is that the launcher accepts the session and
names the command, and that the guarantee is stated "by staging, not by
instruction" (principle 4); `.kb/cc-corpus.md` ("both stop at the system
layer, Rocq included") and `report-format.md` say more than the code does.

Fix, either one; the first is four lines:

1. **Make the sentence of `cc.md` step 2 a rule of the launcher.** In the
   branch of the depth loop (`cc-actor.sh:2139`, `elif aud is None or
   passed:`), exit 1 when the latest collected model author
   (`system_sessions(p)[-1]`) is not a `systems: yes` session:
   `depth-loop-ended: a contract session wrote PREFIX-formal.next/ since
   the last system session: the loop is over (cc.md step 2); the audit
   route of step 5 or a rebuild starts a system session again`. The two
   other ways stay: the route (its own branch), and the continue on a
   system auditor's FAIL (neither branch; only that auditor's body is
   staged). A layer a contract session changed is laid again from the
   prelude (the branch above). After that rule a reader's line is staged
   only when the last writer of every file the reader read is a system
   session.
2. Or have the reader stop at what the session laid: with `--systems`,
   `depth_rocq` builds its list from `dl_system_layer(model)` in the order
   of `_RocqProject` and quotes no other line (`_RocqProject holds a line
   that is no source of the system layer`), and `depth_lean` builds with
   the `lakefile.toml` the system session laid (`repro/laid-files/`).

Tests: the three variants above through the launcher, asserting either the
refusal or the staged text (the Rocq `_RocqProject` one runs at level 1
with the stand-in typed file when the launcher refuses; the others are
probed). Then correct the two sentences of `.kb/cc-corpus.md` and
`report-format.md`.

### Minor

**2. The `I<n>` ids of the route are read from a file a contract session
can write, and have no bound.** `cc-actor.sh:1278-1289`: the path
`IDEALIZATIONS.md` is valid when the file exists in `.next`, and the ids
are the home lines of that file. `IDEALIZATIONS.md` is not in the system
layer; a contract session may change it, and the system session is staged
with the bytes it laid, not with those. Evidence (`r5_ideal.py`, Lean):

```
.next/IDEALIZATIONS.md (after the contract session):
  - I116111121095111112101110058032048124045049 — a home line a contract session added.
staged model/IDEALIZATIONS.md:  '# Idealizations\n\nNone.\n'
staged audit-findings.txt:      'Auditor: FAIL\nlayer PROPERTIES.tsv I116111121095111112101110058032048124045049 idealization\n'
decoded (three digits a character): 'toy_open: 0|-1'
```

and in `test_grammar`, both languages, `layer IDEALIZATIONS.md I7
idealization`, `layer PROPERTIES.tsv I4711 grade` reach a session whose
file says `None.`. So the sentence of `barrier.md` ("no other character of
the body reaches it") holds, and the claim behind it (the session is given
only ids it already has) does not. I count it minor: it needs two sessions
that hold the outline to agree on a code, and a third to decode it; what
an honest auditor carries this way is "there is an `I3`". The `P<n>` ids
are sound (the architecture of record, which the session has).

Fix: read the ids, and admit the path, from the `IDEALIZATIONS.md` the
session is staged with (`laid_files(p, system_session_of(p, sdig))` and
`laid_bytes_path`, as `stage_layer` does); nothing when that session laid
none. Test: the case above; a line with an id of the laid file is kept.

**3. A FAIL of the whole-model auditor about the layer with no valid line:
nothing tells the coordinator what happened or what to do.** Not a dead
end, but the way on is not written. Evidence (`r5_route.py` `test_deadend`,
`r4_route.py` `test_route_filtered`, both languages): the body

```
Auditor: FAIL
- check 2: Toy/System/Frame.lean: frame_len_ge depends on an axiom that IDEALIZATIONS.md does not name.
layer Toy/System/Frame.lean P2 axiom
```

(the class is `axiom`, not `axioms`) is collected without a word; `start
model-author toy-depth --systems` says `typed-file-missing: … run
bin/cc-model-check.sh --depth … --systems, then start this session again`,
and after that `depth-loop-ended: progress 0 0: every safety property is
proved and every stateful component has its invariant`. Both messages are
about the depth loop and send the coordinator the wrong way. The contract
continue is staged with the body and cannot change the layer. What works:
`start model-auditor toy-depth` again (accepted at once, rc 0), and its new
body with `layer Toy/System/Frame.lean P2 axioms` opens the route. The
same happens for a line with a bullet (`- layer …`), which the body's "one
finding per line" invites, or a tab between two fields. `cc.md` step 5
covers only the case "with a valid line".

Fix: (a) `collect` of a whole-model auditor of a layered campaign prints,
for the coordinator, `layer-lines: <n> valid` and each line that starts
with `layer` (after an optional `- `) and is not valid, with the reason
(not the form; the path is no file of the layer; the id is unknown); (b)
when the latest whole-model auditor of this layer is a FAIL with no valid
line, the two messages above say so and name the command; (c) one sentence
in `cc.md` step 5: such a FAIL is answered by the model auditor again, or
by a contract continue when the finding is about a contract.

**4. Parts of fix round 4 are held by no test, and one test line is
vacuous.** From the mutations of §7. In each case the code is right (my
own runs show it); what is missing is the test that keeps it so.

- **the first line** (`cc-actor.sh:1333`, N12): with the test removed, a
  body `Auditor: PASS` that holds a `layer` line opens the route, and the
  suite stays green (`test_first_line` of `r5_route.py`: no route);
- **the path `IDEALIZATIONS.md` and the `I<n>` ids** (`:1278-1289`, N9):
  the only `I` line of the test is the unknown `I7`; no line with a known
  id, none with that path. Finding 2 sits in this gap;
- **`strip()`** (`:1292`, N7): the indented line of the test (`"   layer
  {sysf} P2 axioms   "`, `tests/test_depth.py:2257`) repeats the line
  before it, so the duplicate rule hides it; the record's "one of them was
  indented" is true of a line that is never staged. Put the indented line
  first, or give it another class;
- **the Lean half of round-4 finding 2** (`cc-model-check.sh:1106`, N24):
  with `--systems` building the whole model again when a root file is
  there, a contract file that does not compile would be quoted to a system
  session as in round 4, and every test passes: the two new tests are Rocq
  only. Run `test_systems_typed_reader_stops_at_the_layer_probed` in both
  languages;
- **a FAIL typed file is written again** (`:1388`, N17): with the old
  comparison back, nothing fails, because every FAIL fixture is stable.
  One probed case: a FAIL file with another reason, a second run, no
  `MISMATCH`;
- **`stable_reason` is applied** (`:1373`, N16b, round 4's M8):
  `test_build_reason_is_stable` calls the two functions from the text of
  the script and not the reader, and no fixture's reason holds a path or a
  timing. Smaller: the cut at 200 characters and the removal of a repeated
  `error:` line (N15d, N15b).

### Nits

1. **What closes the route is the digest, not the `audit-route:` test.**
   With `cc-actor.sh:1327-1328` removed (N5b) both route tests pass: a
   route session that lays a layer changes `systems-sha256`, so the
   auditor's `layer-sha256` no longer matches. The two lines only matter
   if a later session lays the old layer back byte for byte. Harmless;
   either drop them or say so in the comment.
2. **A route that is not taken stays open without a bound.** A route
   session that lays nothing has no `depth-progress:` line, so it is
   outside `CC_DEPTH_SESSIONS`, and the next start is offered the route
   again, for ever. Before fix round 4 the bound was one. A session that
   finds no defect cannot close the route; the way on is the contract
   continue and the auditor again. Count route sessions per auditor (two
   is enough) and say so in `cc.md`.
3. **The lines are staged in the auditor's order.** The route is a
   channel from a session that holds the outline to one that does not, and
   its capacity is the choice of an ordered subset of the valid lines: on
   the toy 5 paths × 4 ids × 6 classes = 120 lines, about 660 bits in
   order, 120 without it; on a campaign with 15 layer files and 20 `P<n>`
   about 17 000 against 1 900. I judge it acceptable as it is: it carries
   nothing unless two sessions share a code that no prompt gives them,
   the pinned prompt asks for one line per finding, and the plan already
   accepts a much wider channel under a count and a gate (the once-per-key
   `MODEL-INPUT` ruling, prose of a session that read the C). Sorting the
   lines in `layer_findings` costs one word and removes the larger part;
   a cap (twenty lines, the rest dropped with a line for the coordinator)
   bounds the rest.
4. `prompts/model-auditor.md:36-58` (and `-rocq`): "check two more things"
   is followed by three items, the first of which is not a check. Say that
   a line with a bullet or a tab is not read.
5. A `lakefile.toml` that Lake cannot read stops the typed reader with rc 2
   (`` `lake env lean --version` fails: error: lakefile.toml:10:60: … ``)
   and no typed file, so the contract continue is staged with `FAIL C-D0
   no typed file …` and not with the reason. The coordinator sees it.
   Make it a `FAIL C-D9` of the typed file, as `lakefile.lean` is.
6. `--audit --model PREFIX-formal.next --actors "<author> <auditor>"` exits
   0 with `records: clean` for an auditor whose body is `Auditor: FAIL`
   (`test_full`, the first `--audit`). That is the behaviour of `main`
   (no rule reads the verdict of the whole-model auditor; the coordinator
   does, `barrier.md` *Promoting a model*), not of this branch, and not in
   the plan. Noted because the gate of the system audit is now mechanical
   and this one is not.

## 3. The closed grammar: what was tried

`r5_route.py` `test_grammar` (Lean and Rocq 9.2, real `collect`): a
whole-model auditor's body of forty lines after `Auditor: FAIL`; the
contract session before it had replaced `IDEALIZATIONS.md`. The system
session `model-author-3` (`audit-route: model-auditor-2`) was staged with:

```
Auditor: FAIL
layer Toy/System/Session.lean P2 grade
layer Toy/System/Frame.lean P1 axioms
layer Toy/System/Frame.lean - build
layer Cleanroom.lean - digest
layer PROPERTIES.tsv P3 non-vacuity
layer IDEALIZATIONS.md I7 idealization                              (finding 2)
layer PROPERTIES.tsv I4711 grade                                    (finding 2)
layer PROPERTIES.tsv I31415926535897932384626433 grade              (finding 2)
layer Toy/System/Session.lean P1 non-vacuity      (written with a no-break space before and an em space after)
layer Toy/System/Session.lean P1 digest           (written with a CR at its end)
layer Toy/System/Session.lean P1 idealization     (written with a vertical tab at its end)
```

| Attempt | Result |
|---|---|
| the six smuggling lines and the three filtered lines of round 4 | none staged (`test_model_audit_route_to_a_system_session`, and `r4_route.py` `test_route`: no route at all for that body, as the record says) |
| free text after the class (`… grade -- toy_open returns minus one`), a dot after it, a bullet before `layer` | dropped (`fullmatch`) |
| a class that is a key (`toy_open`), `Grade`, `Layer` | dropped |
| a no-break space or a tab between two fields; a byte-order mark before `layer`; two blanks | dropped |
| U+2028 inside a line, to hide a second line | dropped: `\S` does not match it, and the line is not split there |
| ids `P01`, `P١` (Arabic-Indic digit), `P1١`, fullwidth `Ｐ1`, `P9`, `C1`, `X1` | dropped: not the form, or not an id of the architecture |
| paths `./Toy/System/Session.lean`, `Toy/System/../System/Session.lean`, `/etc/passwd`, `../toy-depth-fun.json`, `README.md`, `lakefile.toml`, `_RocqProject`, a file of `Contracts/` | dropped: the path is compared with the names `dl_system_layer` lists, never opened; `dl_files` skips symbolic links, and `collect` lays none |
| the same line twice, next to each other and apart | staged once |
| blanks, a CR, a vertical tab around a valid line | staged, written again without them |
| `Auditor: PASS` first, with a valid line; a byte-order mark before `Auditor: FAIL` | no route |
| `Auditor: FAIL\r\n` and CRLF lines | route, LF lines |
| `layer-sha256:` of another layer (the suite) | no route |

What the staged file can hold is therefore: names of files the session
wrote, ids of lines it has (but for finding 2), six fixed words, and the
auditor's choice among them (nit 3). Neither `outline.json`, a contract
file, nor any line of the readers is staged with it: the route branch
stages `audit-findings.txt` alone.

## 4. Regressions looked for in fix round 4

- **The readers under `--systems`.** Closed for the contract files, open
  for the two project files (finding 1). The lexer reads nothing else
  under `--systems`: `contract_decls` is skipped, the README grades are
  skipped, `rocq_model` keeps the `unread` entries of the layer only,
  `system_layer_decls` and `system_layer_imports` walk `dl_system_layer`;
  `idealizations(model)` reads the `IDEALIZATIONS.md` of `.next` and
  prints an id of `PROPERTIES.tsv`, never a line of that file.
- **A FAIL typed file is written again** (`cc-model-check.sh:1385-1391`).
  `r5_typed.py` `test_transitions`: a file that ends with `DEPTH-CHECK
  FAIL` on a model the reader passes becomes the PASS text (rc 0); a PASS
  file with one fact removed gives `MISMATCH`, rc 1, and is kept; the
  lexer on a FAIL file with PASS facts still fails `C-D0`. A FAIL becomes
  a PASS only when the reader itself passes that model digest, and a PASS
  is never overwritten by another text. No session can write under
  `repro/`. One edge without effect: a PASS file whose last newline is
  missing counts as PASS for the lexer and as "not PASS" for the reader,
  which then writes the true text over it.
- **The CRLF handling** was equivalent and its removal changes nothing
  (row "nit 4" of §1). A separator Python's text mode does not translate
  (U+2028, U+0085, VT) joins two lines of a body into one, which can only
  hide a line from the gate, never add a `faithful` or a `layer` line.
- **The route closes after a layer is laid**: nits 1 and 2.
- **Tests weakened**: none found (§1).

## 5. End to end

`r5_route.py` `test_full`, Lean and Rocq 9.2 (stub harness, real `collect`,
real typed reader, real lexer; `out-r5_route-lean.txt`,
`out-r5_route-rocq.txt`). The same sequence in both:

1. system session, typed reader `--systems` PASS, system audit PASS,
   contract session, typed reader PASS, lexer rc 0;
2. whole-model auditor: `Auditor: FAIL`, one line of free text that names
   `toy_open`, and `layer <Frame> P2 grade`;
3. a route session that writes nothing (`left no product`), then one that
   lays a new layer; both staged with `['Auditor: FAIL', 'layer <Frame> P2
   grade']`; record `audit-route: model-auditor-2`, `laid-sha256:`;
4. right after it, each refused: the contract start and `--no-model`
   (`no-system-audit … no collected system auditor whose body is a PASS`),
   the whole-model auditor (`.next/ is not the product of a collected
   model author`), the system auditor (`typed-file-missing`), the lexer
   (`FAIL C-D0 no typed file`, `FAIL C-D0 no collected system auditor`),
   `--audit` with the old actors (`mismatch system layer …`);
5. typed reader `--systems` PASS; a second system session is refused
   (`depth-loop-ended: progress 0 0`: the route is closed) and so is the
   contract start, still; system audit PASS; the whole-model
   auditor is still refused until a contract session ran; contract
   continue (staged with the auditor's whole body, which is its to read);
   typed reader PASS; whole-model auditor PASS; `--audit` clean; promoted;
   `--depth` on the record rc 0, `judged: auditor model-auditor-3
   statements 2/2; H8 PENDING` (the auditor of the **new** layer);
   `--state`: caps `… R-DEPTH H8`, `h8-accept: accepted <systems>
   <identified>`;
6. a `P4` line added to the architecture: `--candidate` gives
   `layers-changed`; with the new text of record every start names the
   rebuild; the rebuild (system session, typed reader, system audit,
   `--no-model` contract session), then a whole-model FAIL with `layer
   PROPERTIES.tsv P4 grade`, its route session, the system audit, the
   contract continue, the auditor's PASS, and `--audit … --rebuilt` clean
   with `changed-modules: ALL`.

`r3_chain.py` (Lean: 7 cases OK, the same text as in round 4 but for
digests and times; Rocq 9.2: 5 OK, `test_x` and `test_lakefile_lean` err
as before, being Lean-only), `r4_route.py` and `r4_misc.py` (`test_route`
and `test_route_then_no_change` now err where they read the record of a
route session: their body is free text and no route is offered, which is
the intended result), and the experiments of rounds 1 and 2 (fifteen
scripts, each rc 0 with the fixed behaviour) were run again.

## 6. Completeness, barrier, human-only rules

- **§4, §5, "Done when (tests)" of stages 0–2d, 3a, 4**: nothing missing
  beyond what the record lists under "Not done" (3b, the observations).
  Checked again in this round: the two preludes are byte for byte
  Appendices A and B (sha256 `70e77f35…a79e`, `b91b7e3e…9f26`), each the
  last entry of `PRELUDE_DIGESTS`; the marker holds `1`; every rule id of
  §5 is in the lexer, in a test and (but `C-D7`, an INFO line) in
  `CANARIES.md`; Appendix D's formats are in `report-format.md`, with the
  `FAIL C-D9` lines, the `-systems` name and the rule that a FAIL file is
  written again.
- **Legacy**: the skeleton in its four modes rc 0 (`WARN C-C17`, `WARN
  C-B2`, `WARN C-B8 … legacy text` only); `--rollup`: `ADV_TDS.6 |
  INCONCLUSIVE | capped by R-DEPTH ADV_FSP.6`; `--state`: `depth-format:
  legacy (no repository)`, `r-depth: - R-DEPTH — ADV_TDS.6 — legacy: depth
  not measured`. `--depth` on `dqlite-analysis-formal` (`thm 30 def 8
  assumed 0 (36 names)`), on `examples/cc/apparmor/lean` (`thm 88 def 84
  assumed 4 (175 names)`) and on the skeleton (3 names): each `depth:
  legacy`, `DEBT C-D5 legacy`, rc 0. `examples/cc/apparmor` is unchanged
  in git.
- **Barrier**: the stage of every `--systems` session and system auditor of
  my chains holds `architecture.md`, the layer, the project files the
  system session laid, and at most the two findings files; never
  `outline.json`, `outline-counts.txt` or a file of `Contracts/`. The
  sandbox tests of round 2 (`r2_sandbox.py`, `r2_sandbox_inv.py`) still
  hide the project and the home. The only texts that cross toward a
  system session are those of findings 1 and 2.
- **Human-only rules**: the launcher writes no `human:` row and no
  `DECIDED` status (it reads them, `cc-actor.sh:2782`, `:3002`);
  `cc-approve.sh` is unchanged in this respect; `H8` is `PENDING` in every
  report of my chains; the route stages nothing a person typed.

## 7. What was run

| Run | Result |
|---|---|
| `make lint` (shellcheck, ruff, mypy from `.work-more-proofs/venv`) | rc 0; `ok shellcheck`, `ok ruff`, mypy "no issues found in 18 source files" |
| `make test JOBS=6` (Lean on `PATH`) | **505 tests, 16 skipped, OK** (181 s), then the three MCP suites (25, 21, 46 tests) OK. Skips: 7 no Rocq, 2 no Frama-C, 2 no captured Rocq session, 2 corpora not imported, 3 creusot-launch |
| hostile run (`env -i`; `HOME` and `TMPDIR` in a fresh `mktemp -d` under `/tmp`, removed afterwards; `CLAUDE.md`, settings, `opencode.json`; tokens; `CC_*` set, `CC_DEPTH_SESSIONS=0`, `CC_TEST_*` on missing paths; `GIT_*`; a failing `bwrap` first on `PATH`; `taskset -c 0,1`) | 505 tests, 30 skipped, OK (335 s) |
| probed, with `CC_TEST_LAKE`, `CC_TEST_ROCQ` (Rocq 9.2) and `CC_TEST_FRAMAC`: `TestToy`, `TestDepthLeanProbed`, `TestDepthRocqProbed`, `TestDepthRocq`, `TestFrameProbed`, `TestDepthLauncher`, `TestDepthLean` | 103 tests, OK (363 s); one skip (no captured Rocq session) |
| experiments of round 1 (6 scripts), round 2 (9), round 3 (`r3_chain.py`, Lean and Rocq) and round 4 (`r4_route.py`, `r4_misc.py`) | §5 |
| `r5_route.py` (`test_grammar`, `test_first_line`, `test_deadend`, `test_full`), Lean and Rocq 9.2 | §3, §5, finding 3 |
| `r5_leak.py` (three project-file variants a language, and two more in Lean), `r5_ideal.py` | findings 1 and 2 |
| `r5_typed.py` (three failing modules four times; the transitions of a typed file) | §1 row 3, §4 |
| legacy skeleton (four modes, `--rollup`, `--state`, `--depth`), `--depth` on dqlite and apparmor | §6 |
| mutations, in four copies of the tree under `/tmp` (`exp/mutate5.py`; each applied alone, the named tests run with the three toolchains probed) | below |

Mutations (the first column of round 4 is given where the mutation is the
same):

| # | Mutation | Result |
|---|---|---|
| N1 | `layer_findings`: `match` for `fullmatch` | killed |
| N2 | the test of the path removed | killed |
| N3, N3b, N3c | the test of the id removed; every `P<n>` known; every `I<n>` known | killed |
| N4 | a line staged twice | killed |
| N5 | the route closed by a session that laid nothing | killed |
| N5b | the route never closed by `audit-route:` | survives, equivalent in every tested case (nit 1) |
| N6, N6b | the whole body staged; the line staged as typed, not rewritten | killed |
| N7 | no `strip()` | **survives**, vacuous line (finding 4) |
| N9 | `IDEALIZATIONS.md` never a valid path | **survives** (finding 4) |
| N10 (M5) | `audit_route`: the `layer-sha256` match removed | killed |
| N12 | the first line `Auditor: FAIL` not asked | **survives** (finding 4) |
| N13 | the first auditor of the layer, not the latest | killed |
| N13b | a system auditor's record not skipped | survives, equivalent (it has no `layer-sha256:`) |
| N14 | `depth_rocq --systems`: the contract files compiled again | killed (probed) |
| N15, N15c, N15e | `build_reason`: no sort; `error: build failed` kept; no cap of four | killed |
| N15b, N15d | `build_reason`: a repeated line kept; no cut at 200 | survive (finding 4) |
| N16 | `stable_reason`: host paths kept | killed |
| N16b (M8) | `stable_reason` not applied | **survives** (finding 4) |
| N17 | a FAIL typed file compared again | **survives** (finding 4) |
| N17b | no `MISMATCH` at all | killed |
| N17c | a PASS file overwritten by a failing run | survives: no case has a PASS file and a failing run of the same digest (only a changed toolchain gives one) |
| N18 | lexer `--systems`: the `unread` filter removed | killed |
| N19 (M20) | lexer: C-D0 on `lakefile.lean` removed | killed |
| N20 (M14) | `latest_audit_fail`: the `sdig` filter removed | killed |
| N21 (M19) | `toolchain_root`: always true | killed |
| N22, N25 (M11, M12) | whole-model auditor: each of its two layer conditions removed alone | killed, each by its own test |
| N23 (M22) | a redundant `route is None` test | survives, equivalent |
| N24 | `depth_lean --systems`: the whole model built when it has a root file | **survives** (finding 4) |

The first fix of finding 1 was tried in a copy of the tree (the five lines
before `depth_lines(prefix, p.next, True)`): the six variants of
`r5_leak.py` are refused (`depth-loop-ended: a contract session wrote
toy-depth-formal.next/ since the last system session …`), and `test_full`
in both languages and `test_deadend` pass as in §5 (`out-fix-*.txt`).
With it, four tests of `TestDepthLauncher` need their expected text
changed, and no other of its 67 fails: the two route tests read
`depth-loop-ended: progress 0 0` where the new message now comes first,
and `test_systems_readers_stop_at_the_layer` and its probed twin start the
very session the rule refuses (they would assert the refusal, and keep
their assertions on the readers' output).

Tools: Python 3.14.4, git 2.53.0, bubblewrap 0.11.1, ruff 0.17.7,
mypy 2.4.1, shellcheck 0.11.0, Lean 4.37.1 with Lake 5.0.0, Rocq 9.2
(OCaml 4.14.2), Frama-C 32.1 with Coq 8.20.1.

Scripts and logs: `.work-more-proofs/review5/` (`exp/r5_route.py`,
`exp/r5_leak.py`, `exp/r5_ideal.py`, `exp/r5_typed.py`, `exp/mutate5.py`,
`exp/run.sh`, `hostile.sh`, `lint.log`, `test.log`, `hostile.log`,
`probed.log`, `mutations.log`, `out-*.txt`; `expfix/` and `out-fix-*.txt`
for the trial of the fix). No file of the repository
outside that directory and this review was written; the temporary
directories under `/tmp` are removed.
