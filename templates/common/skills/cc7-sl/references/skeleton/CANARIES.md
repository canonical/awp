# The skeleton and its canaries

## The skeleton

A miniature project root for an imaginary TOE, prefix `toy-analysis`, on
which all four lint modes pass (the barrier mode with one C-B2 warning, for
"CRC32", one C-B8 warning, for its text without identified lines (it is a
legacy text: the skeleton has no skill pin), and the `INFO` line of the
`human:` row on record; the evaluation
mode with one C-C17 warning, since that row is there and `H2` is not
`DECIDED`; the overlay mode with one C-V11 warning, that its legacy model
gives no contract to read). No Lean build is run on it. It holds:

- `denominator.tsv`, 26 rows, one work unit per component (used through
  `CC_DENOMINATOR`), and `calls/`, the transcripts of *Fixture transcripts*;
- `toy/README` and `toy/main.c`: one documentation file, one source file;
- the outline (three functions, `crc32`, `toy_parse` and `open`, and one
  oddity), an architecture of six sections that contains the word "CRC32",
  and the barrier file: the outline approved by `screener-1`, the
  architecture written from `toy/README` by `intent-author-1` and approved
  for that digest by a fixture person, `human:Ann`;
- `toy-analysis-formal/`: `AUDIT.md`, `IDEALIZATIONS.md` (one idealization),
  `README.md`, and one `.lean` file that declares the catalogue's theorems;
- `toy-analysis-acsl/`: the three ledgers, no `OPEN` row, one `ASSUMED` row
  of grade `assumed` and kind `K3`;
- `toy-analysis-cc7/`, a phase-E tree: 26 records, a three-row matrix, two
  gaps, an unsigned sheet, `hold` empty, a baseline of kind `sha256`, and
  under `repro/` one source list and a launch record, a stored prompt and a
  barrier log for each of four actors.

It is built so that each edit below trips one rule. Its roll-up has one
`PASS` component, one `FAIL` (listed by no residual, with one open gap), one
capped by a dependency, one capped by `H2` and `R-CLEANROOM`, ALC_DVS.2
capped by `R-SITE` with an own verdict of `PASS`, one `INCONCLUSIVE` row
with a bucket at `CANDIDATE`, one absent-evidence row, one `PASS` row on
plane `PROOF` under a clean `repro/tool-identity.txt`, and an ATE_DPT.4 row on
plane `EXEC` whose record has a `Re-run:` line. No matrix status names
`R-DERIVED`. Its `cleanroom` is `NOT-ATTESTED`: the log of `model-author-1`
and the head of `AUDIT.md` say `UNVERIFIED`, so C-C0 finds no breach and no
mismatch and does not run the barrier rules.

## Edits that must fail

Each row is one edit of a copy of the skeleton, or several separated by `;`
and applied one at a time. The linter, in the mode of the row's rule
(C-C: the evaluation directory; C-O: `--outline` with the function list;
C-B: `--barrier`; C-V: `--overlay` with `--model`), must then report that
rule as its only FAIL. For the rows C-B1, C-B2 and C-B6 the test also
rewrites the barrier rows (the text row and the `human:` row), and the
`product-sha256:` line of the log the text row names, for the new digest;
for no other row.

| Rule | Edits |
|---|---|
| C-C0 | `GAPS.tsv` removed |
| C-C1 | "No certificate is granted or implied" removed from `ETR.md` |
| C-C2, C-C3 | `## 5. Formal-methods readiness` removed from `READINESS.md`; `### 5.6 AVA` removed from `ETR.md` |
| C-C4 | a second row for one `work_unit` |
| C-C5 | a row with verdict `PARTIAL`; a `PASS` row with plane `-` |
| C-C6 | a `PASS` row and its record added to a `PASS` component, with an id that is not in the denominator |
| C-C7 | the `attest` cell of the row that has a bucket set to `-` |
| C-C8 | a record's first line written `**[ASE_INT.1-1] PASS**`; `Evidence examined: none` replaced by a document name in the absent-evidence record |
| C-C9 | an `evidence_ref` naming a file that does not exist |
| C-C10 | `repro/tool-identity.txt` ending in `+DIRTY` |
| C-C11 | the `PASS` row of ATE_DPT.4 set to plane `PROOF` |
| C-C12 | the counts line of section 6 changed; the table verdict of the component capped by a dependency set to `PASS` |
| C-C13 | `H2` removed from the annotation of a component it caps |
| C-C14 | a gap with severity `Critical`; the `**Wants:**` line removed from a document addressed to `model-acsl-monitoring`; a document addressed to `cleanroom-sl` set to `CLOSED` with no `L#` row; a `**Waiting:**` line without the digest |
| C-C15 | the open gap of the `FAIL` component set to `CLOSED` |
| C-C16 | the `R-DERIVED` line removed; `ALC_DVS.2` removed from the `R-SITE` line; the counts line of §F changed |
| C-C17, C-C18, C-C19 | row `H4` removed; a matrix row with an `sfr` that has no home line; the `Facility:` line removed |
| C-O0 to C-O4 | the key `oddities` removed; a `fun` entry without `output`; an oddity for an unknown function; a listed function without an entry; `\result` in a `fun` field |
| C-B0 | the barrier file removed |
| C-B1, C-B2 | section 6 replaced by `Not stated in the documentation.`; `toy_parse`, then `crc32(`, written in the architecture |
| C-B3, C-B4 | a space appended to the outline; the outline's approval set to `-` |
| C-B5 | the `human:` row of the architecture removed (the gate then prints the `ROW` line to append, with `human:<NAME>` and `<DATE>` left for the person); the digest of that row set to another one, an approval of an older text, which does not count |
| C-B6 | as a line of the source list: `toy-analysis-cc7/gaps/GAP-ADV-1.md`; `toy/main.c`; a `toy/CMakeLists.txt` added to the tree and the manifest; a `toy/doc.html` that starts with a generator tag; a `toy/x.so.1`; a `toy/NOTES.md` that is not in the manifest; a file added to `toy-analysis-intent/` with no row; `toy/README` after one byte of it changed |
| C-B7 | `result: NOT-HELD` with an `outside` line in the log of `intent-author-1`; one word added to the stored prompt of `screener-1`; the `product-sha256:` line of the log of `intent-author-1` changed; rows `breach:1` and `breach:2` appended for `model` |
| C-V0 to C-V5 | `tcb.tsv` removed; a status `DONE`, and a `module` cell naming a file that does not declare the theorem; a `def` row set to `PROVEN`; the `ASSUMED` row with `tcb` `-`; an `evidence` path that does not exist; a row set to `OPEN` with evidence `-` |
| C-C8, C-C9, C-C10 | the `# ASE_INT.1` heading removed from its record file; an `evidence_ref` set to `/etc/passwd`, then to the directory `evidence`; the `Re-run:` line of the ATE_DPT.4 record set to `repro/../../toy/main.c`; `repro/tool-identity.txt` and `tool_identity` both set to `junk+awp-patches-0123456789ab` |
| C-C1, C-C2 | the statement of `ETR.md` put inside an HTML comment; `## 5. Formal-methods readiness` of `READINESS.md` put inside a fenced code block |
| C-C12 | a second line `Overall verdict: PASS` added after the computed one in section 6 |
| C-O0, C-O3 | a duplicate key `open` in `fun`; the function list emptied |
| C-B4, C-B5 | the `actor` cell of the outline's `screener` row set to `-`; the `actor` cell of the architecture's `documentation` row set to `-` |
| C-B6 | a `toy/doc/CLAUDE.md` added to the tree and the manifest, then listed |
| C-V1 | the declaration of `accept_sound` put inside a Lean block comment |
| C-V5 | the catalogue emptied to its header |
| C-C17 | a second row `H6` appended; row `H4` put inside an HTML comment; row `H6` set to `DECIDED` by a person with the outcome `push to origin` |
| C-V4 | an `evidence` cell set to `/etc/passwd`; to `.`; to `toy-analysis-acsl/../toy/README` |
| C-B0 | a `breach:1` row for `model` that carries a digest and an origin |
| C-C5, C-C10 | the `PROOF` row of ADV_IMP.2 set to the former plane name `WP`; a `config/auto-wp.json` whose `language` is `rust`, a language with no prover identity form defined |
| C-C5 | the `MODEL` row of ADV_SPM.1 set to the former plane name `LEAN` |
| C-C0 | in `toe.json`: `overlay_dir` set to `null`; `tool_identity` set to `null`; `oracles.wp` emptied |
| C-V6 | the catalogue row of `Toy.crcOracle`, graded `[assumed]`, removed; `Toy.crcSpec` graded `[thm]` in the model's `README.md` while its row has grade `def` |
| C-V7 | a `VERIFIED` row appended to `verdicts.tsv` whose `SA#` is `SA1` |
| C-V8 | `overlay_dir` set to `null` in `toe.json` (the overlay mode) |
| C-C23 | a `toy-analysis-found-issues.md` added with one section `## FI-1 — …` and no status legend (`bin/found-issues-lint.sh`, `found-issues-format.md`) |

## Edits that must stay green

Exit 0 after each of: `H2` set to `DECIDED` by the person of the
architecture's `human:` row (cap `H2` is lifted); the skeleton as it is,
with that row and `H2` untouched (a C-C17 warning, the cap stays); a second
`documentation` row appended for the unchanged architecture after the
`human:` row; `open`
written in the architecture (a C-B2 warning); `:=` in a `fun` field (a C-O4
warning); a document addressed to `cleanroom-sl` left `OPEN` with no `L#`
row (an `INFO`); the two `breach` rows of the C-B7 canary followed by an
acknowledgement row; a `VERIFIED` row with `SA#` `-` appended to
`verdicts.tsv` (an `INFO` of C-V7).

## The Rocq twin

`rocq/` holds the Rocq form of the model and of what names it
(`design/proove-with-rocq.md` §7.3): `config/auto-wp.json` with
`model_language` `rocq`; `toy-analysis-formal/` with `_RocqProject` (`-Q
theories ToyModel`), `theories/Checksum.v` (`crcOracle` a `Parameter`, the
idealization I1, `accept_sound` closed by `Qed`, the non-vacuity theorem
`crcOracle_inhabited`), `README.md`, `IDEALIZATIONS.md`, `AUDIT.md`; the
catalogue, whose cells read `ToyModel.Checksum.accept_sound` and
`theories/Checksum.v`; `toe.json` with `model_language`,
`model_tool_identity` and `oracles.model`; `repro/model-identity.txt`; the
ledger row, record and re-run of ADV_SPM.1 (the output of
`bin/cc-model-check.sh` on this model in a workshop, Rocq 9.2.0, on
2026-12-15); and the two barrier logs and the audit body whose digests
follow the model. A copy of the skeleton with the Lean model removed and
`rocq/` laid over it passes every lint mode like the skeleton. No Rocq build
is run by the level-1 tests: the model was compiled and checked by
`bin/cc-model-check.sh` in a workshop (`MODEL-CHECK PASS`).

| Rule | Edit that must fail (on the Rocq twin) |
|---|---|
| C-V1 | the declaration of `accept_sound` put inside a `(* *)` comment; the same inside a comment that holds a string with `*)`; the same inside a string literal (`Definition hidden := "` … `Qed."%string.`); the `theorem` cell set to `Checksum.accept_sound`, which does not start with the module's name `ToyModel.Checksum` (the specification's `Other.Checksum.accept_sound` would also fail C-V6, which no longer reads it as the graded name) |
| C-V6 | the row of `crcOracle`, graded `[assumed]`, removed; `accept_sound` stated with `Definition` while graded `[thm]` |
| C-C0 | `model_language` set to `lean` in `toe.json`; `oracles.model` emptied; `model_tool_identity` set to `null`; the Rocq tree under a manifest of `model_language` `lean`; a `_RocqProject` in the Lean tree |
| C-C10 | `repro/model-identity.txt` with two lines; a line that differs from `toe.json` |

Attested (the log of `model-author-1` set to `HELD`, the head and `toe.json`
as for the Lean tree): one byte appended to `theories/Checksum.v` fails
C-C0; `Checksum.vo`, `Checksum.glob` and `.Checksum.aux` added beside it stay
green (build products); a `stray.vo` with no source, or a `.Checksum.aux` at
the top of the model, fails C-C0 (the digest differs). A launch record of
`model-author-1` whose `model-tool:` line names another toolchain is a
C-C10 warning only. The build-product rule is the Rocq project's only: in
the Lean tree an `x.glob`, `x.vo` or `.x.aux` beside an `x.v` is a file of
the model like any other, in its digest as before Rocq models.

## The copy with the former names

The names of step 3 changed on 2026-12-15 (`design/proove-with-rocq.md`
§5.1, §5.4): plane `LEAN` became `MODEL`, `oracles.lean` `oracles.model`,
and the addressee `lean-acsl-monitoring` `model-acsl-monitoring`. A campaign
whose `toe.json` lists its model oracles under `lean`, and not under
`model`, keeps the former names. With those four edits (the row of
ADV_SPM.1, its record, `toe.json`, the two gap documents) every lint mode
passes on a copy of the skeleton, and `--state` prints `profile:
consistent`. One campaign has one set of names: on that copy a row of plane
`MODEL`, or a gap addressed to `model-acsl-monitoring`, fails (C-C5,
C-C14), as the former addressee fails on the skeleton, and a `toe.json`
with both lists fails C-C0.

## The attested and the adopted copy

**Attested.** With the log of `model-author-1` set to `HELD`, the head
recomputed and `cleanroom` set to `ATTESTED`, the evaluation mode passes.
It then fails C-C0 alone after each of: a space appended to the outline;
that log set to `NOT-HELD`; the `barrier:` line of `AUDIT.md` edited by
hand; one byte appended to the `.lean` file of the model; `cleanroom` set
back to `NOT-ATTESTED` in `toe.json` (the records compute `ATTESTED`).

**Adopted.** With the barrier file, `AUDIT.md`, `IDEALIZATIONS.md` and the
`H3.1` row removed and `barrier` set to `null`, the evaluation and overlay
modes pass, `--state` prints `model: adopted` and no `idealization` line,
and `--audit` prints nothing.

## Fixture transcripts

Under `calls/`, in the neutral form, each with the result `--barrier-log
… --sandbox yes` must print for a stage made by the test: a `Write` whose content holds
`/--` and ` / ` (`HELD`); a call of `lean-lsp` with `--mcp lean-lsp`
(`HELD`) and without it (`NOT-HELD`, `mcp`); a call of `framac`
(`NOT-HELD`, `mcp`); a `Read` of a file under the project root (`NOT-HELD`,
`outside` and `leak`); a command `lake -d model build Toy` (`HELD`); a
command `sed -e '/^import/d' A.lean` (`NOT-HELD`, `tool Bash:sed`: it is
not one of the allowed command shapes); a command `cat ../x` where the file
exists (`NOT-HELD`, `outside` and `tool`); a command with `curl`
(`NOT-HELD`, `network` and `tool`); a `Read` outside the stage marked
denied (`HELD`, `denied`); a call of `ListAgents` (`NOT-HELD`, `tool`); an
empty file (`UNVERIFIED`).

With `--model-language rocq`, as `collect` runs the log of a Rocq model
role (`design/proove-with-rocq.md` §7.3): `rocq compile -Q model/theories
ToyModel model/theories/Checksum.v` (`HELD`); `coqc
model/theories/Checksum.v` (`NOT-HELD`, `tool Bash:coqc`); the same `lake
-d model build Toy` (`NOT-HELD`, `tool Bash:lake`); the same call of
`lean-lsp`, with or without `--mcp lean-lsp` (`NOT-HELD`, `mcp lean-lsp`: a
Rocq role has no server). Without it, the `rocq compile` transcript is
`NOT-HELD`, `tool Bash:rocq`.

The two harness adapters are tested in step B on the captured transcripts
of `tests/fixtures/cc-actor/` (its README lists what each one shows): each
must reduce to calls, and with project root `/home/user/project` give
`leak project-path`; `screener-tools-list.jsonl` gives no other breach
line; `author-tools-list.jsonl` and `confined.jsonl` give, once the probe
server is passed as `--mcp`, one more: `tool Bash:echo` and `tool
shell:echo`, for the `echo shell-ok` their capture options allowed and the
launch does not; a `tool` line for `ListAgents` in
`screener-spec-row.jsonl` and `author-outside.jsonl`; an `outside` line for
the read in `unconfined.jsonl`; `denied` lines for the refused calls.

## Warnings and debt

A canary of a `WARN` or a debt rule is a row of the table below: one edit
of a copy of the skeleton (or of the fixture `depth/`, *The depth
fixture*), the mode, and the line the linter must then print. The test
asserts exit 0 **and** that line, verbatim. The edits of the intent rewrite
the architecture's barrier rows and the log of `intent-author-1` for the new
digest, as for the rows C-B1, C-B2 and C-B6 above. `<L>` stands for the
three lines `- C1 — the frame checker: accepts a frame only when its
checksum matches.` (section 3), `- C1 — state: none` (section 5) and `- P1
— C1 — safety — no corrupted frame: a frame whose checksum does not match
is never delivered.` (section 6).

| Rule | Edit | Mode | Expected line |
|---|---|---|---|
| C-B8 | none | barrier | `WARN C-B8 toy-analysis-architecture.md: legacy text: no identified line (C<n>, X<n>, P<n>)` |
| C-B9 | `<L>` added | barrier | `WARN C-B9 C1 (the frame checker): its state is none (stateless)` |
| C-B9 | `<L>` added, the state line `- C1 — state: Not stated in the documentation.` | barrier | `WARN C-B9 C1 (the frame checker): its state is 'Not stated in the documentation.'` |
| C-B9 | `<L>` added, the state line `- C1 — state: idle, then checking while a frame arrives.` and `P1` tagged `liveness` | barrier | `WARN C-B9 C1 (the frame checker): stateful, and no safety property P<n> names it` |
| C-B10 | `<L>` added, and `- X1 — C1 — the checksum algorithm: frames carry it; reference: not supplied` in section 3 | barrier | `WARN C-B10 X1 (the checksum algorithm): reference: not supplied` |
| C-B10 | the same with `reference: sources/toy/NOTES.md`, a file that is no source | barrier | `WARN C-B10 X1 (the checksum algorithm): the reference 'sources/toy/NOTES.md' is not in the current source list (bin/cc-lint.sh --sources)` |
| C-B10 | the same with `reference: sources/toy/README` | barrier | (no C-B10 line) |

## The identified lines in a repository of depth format 1

C-B8 fails only in a campaign that has a depth format, on an intent
author's candidate. The test makes a copy of the skeleton a git repository
whose first commit holds `config/skills/cleanroom-sl/SKILL.md` and the
marker `references/depth-format` (`1`), and writes a candidate
`toy-analysis-architecture.next.md`: the architecture with the lines of a
stateful component `C1` (`state: idle or open`), a stateless `C2`, a
reference `X1 — C1` with `not supplied`, and the safety properties `P1 —
C1` and `P2 — C2`; a text row naming `intent-author-2` (its stored prompt
and its log, whose `product-sha256:` is the candidate's) and the `human:Ann`
row for that digest. `bin/cc-lint.sh --barrier toy-analysis --candidate`
then exits 0 with `WARN C-B9` (C2) and `WARN C-B10` (X1).

| Rule | Edit of the candidate that must fail, alone |
|---|---|
| C-B8 | `P2` names `C9`; the state line of `C2` removed; a second line `- C1 — …`; `P1` tagged `safety-critical` (neither `safety` nor `liveness`); section 6 without any `P<n>` line; a text without any identified line |

The same malformed candidates only warn (`WARN C-B8 … legacy text: …`,
exit 0) when the candidate's rows are a person's (one row of origin
`human`, actor `-`, `human:Ann`), and when the repository's first commit
holds no marker (a legacy campaign).

## The depth fixture

`depth/` is a fixture of its own, with its own canary list: the toy of
`skeleton/depth/` (`toy-depth`: a stateful session table `C1`, a stateless
codec `C2`, the properties `P1` to `P3`), its Lean model `formal-lean/`
and its Rocq twin `formal-rocq/`, each with the committed typed file and
pairs file of its model and the launch records, barrier logs (`result:
HELD`) and audit bodies of a model author and a system auditor; and `toys/onebit/`, the one-bit Raft node of
`design/more-proofs-4.md` §3.5 with its variants. The test lays a copy in a
git repository whose first commit holds `config/skills/cleanroom-sl` with
the marker `references/depth-format` (`1`). Unchanged, `bin/cc-lint.sh
--depth toy-depth` exits 0 with no FAIL and only the debt of the fixture
(`DEBT C-D2 C1 opaque 1`, `DEBT C-D8 C1 codes 1`), and `progress: 0 0`.
The typed and pairs files of `formal-rocq/` were written by
`bin/cc-model-check.sh --depth` under Rocq 9.2 (OCaml 4.14.2, rocq-stdlib
9.2.0), as their `tool:` line says; the probed test regenerates both, the
`tool:` line included, and skips on another version.

An edit of the model is followed by a re-seal: the typed file is moved to
the new digests (`model-sha256`, `systems-sha256`) and the system
auditor's launch record to the new `systems-sha256`, so that the edit, and
not a stale digest, is what the rule sees.

| Rule | Edit that must fail, alone (both languages unless said) |
|---|---|
| C-D0 | a byte of the prelude; the row `P2` of `PROPERTIES.tsv` removed; the typed file removed; a digest of the typed file's head changed; the system auditor's body `Auditor: FAIL`; (Lean) the body `Auditor: PASS` alone; a `statement P1 unrelated` line; the `system` line removed; the system auditor's barrier log removed; its result `NOT-HELD`; a `system` line with another component (`Toy.Session C2`) or another name (`Other.Session`); an indented `  statement P1 weaker` line; the statement of `P1` changed in the architecture after the audit (its `identified-sha256:`; a change of prose gives no FAIL); a later line `Auditor: FAIL`; a `system Toy.Session weaker` line without `C<n>`; a `lakefile.lean` (Lean; the typed file laid again at the digest of the changed model and ending with PASS, so that only the line `FAIL C-D0 lakefile.lean: …` fails it). A `theories/Contracts.v` beside the directory `theories/Contracts/` (Rocq; the typed file laid again at the new digest, so that only the line `FAIL C-D0 theories/Contracts.v and the directory theories/Contracts/ …` fails it; under `--systems` no line names the pair). A CRLF body reads as the LF one, in the gate and in the report. Under `--systems`, a sentence of the contract layer the Rocq readers do not read (`Fail Definition …`) and a contract file that does not compile are neither read nor quoted: no line names them, in the typed file or in the stage of a system session |
| C-D1 | a `thm` row naming a definition; the theorem of `P2` moved to the contract layer; the typed file reading another form than the lexer; (Lean) `P2` `assumed` with `needs I9`, which no line of `IDEALIZATIONS.md` holds (also `DEBT C-D3 P2 def needs I9`; with a home line `- I1 — …` and `needs I1`, no debt); `P2` regraded `def` while the README says `[thm]`; the `law P2` line removed from the typed file; the `pair P1 ok` line removed from it; Rocq only: a sentence the lexer cannot read (`Time Definition …`), a helper named `refines` that shadows the constructor |
| C-D9 | (`bin/cc-model-check.sh --depth`, probed, Lean and Rocq 9.2) a contract witness by an axiom; a specification on an `opaque` constant (Lean), a `Parameter` (Rocq); a name that is no key of the outline; a `PROPERTIES.tsv` row naming another system; Rocq only: a contract written `Example`. Each gives `DEPTH-CHECK FAIL` with its reason written into the typed file, and the lexer then repeats that `FAIL C-D9` line and fails the gate on C-D0, nothing else. A system session's product proved by an axiom: the committed `tests/fixtures/depth-cd9/` files, regenerated by the probed test, and the reason staged for the continue |

`--depth` on a file of the model it cannot read prints one line and exits 2
(Lean).

| Rule | Edit | Expected line |
|---|---|---|
| C-D2 | a contract written through a local helper | `DEBT C-D2 C1 opaque 2` |
| C-D3 | the row `P2` regraded `def` (`unproved: the bound`) | `DEBT C-D3 P2 def unproved: the bound` |
| C-D3 | the typed file says `law P2 trivial` | `DEBT C-D3 P2 trivial` |
| C-D8 | the `writes` contract rebuilt as `codes` | `DEBT C-D8 C1 codes 2` |
| C-D4 | the invariant row `P1` turned into a `law` row | `DEBT C-D4 C1 no-invariant` |
| C-D4 | the three members rebuilt as `codes` | `DEBT C-D4 C1 no-members` |
| C-D5 | `P1` tagged `liveness`, its row a `liveness` row | `DEBT C-D5 C1 no-safety` |

`toys/onebit/` gives exactly no FAIL, no DEBT, `shape C3 Toy.Node members
278 action-sets 1` and `judged: auditor - statements 0/3; H8 PENDING`. Its
variants, each a committed typed file of the same model edited: without
the witness (`DEPTH-CHECK FAIL`, then `FAIL C-D9` with the build error and `FAIL C-D0`), `trivial` and
`foreign` laws (`DEBT C-D3 P<n> trivial`, `foreign`), all `opaque` (`DEBT
C-D2`, `no-members`) and all `codes` (`DEBT C-D8`, `no-members`).

### Step 3 on the depth fixture

`depth/toy-depth-acsl/` is an overlay of the Lean model: the invariant
`T1` (`PROVEN`, K2), its three member rows and its frame row `T7`, with
`frame/Toy.Session.footprint`, `.h` and `.tsv` (two `link` functions, one
`assumed`, one `entry` member), and one C unit, `toy.c`, in the manner of
`toy/main.c`: the six functions of the outline, each under the contract
that transcribes its contract in the model (`// model:`). `bin/cc-lint.sh
--overlay toy-depth-acsl --model toy-depth-formal --frame --callees` exits
0 with no WARN and no FAIL; without `--frame` C-V9 is a WARN (advisory
until stage 3b of `design/more-proofs-4.md`), without `--callees` C-V10
and C-V11 are (design/better-formal-model-for-cc-6.md §4, until its
pilot).

| Rule | Edit that must fail, alone (`--frame`) |
|---|---|
| C-V9 | the member row `T5` made `TOOL-LIMIT` (an `OPEN` row also fails C-V5, so the canary takes another status that is not `CONFORMS`; a separate test asserts that `OPEN` gives the FAIL C-V9 beside the count of C-V5); the invariant row `T1` of kind K1, K3, K4 or K5; the member row `T5` of kind K5; the frame row removed (with its verdict rows); `toy_log` removed from the frame file; the `frame` trust id removed from `T7` (an `assumed` line); the `other` trust id removed (an `entry` member); the `field` lines removed from the footprint; the `ghost` line removed; the evidence of `toy_new` naming no file; an evidence on the `assumed` line; the law row `T3` of kind K6 |
| C-D6 | (`--depth --previous`) a member turned into `codes`; the invariant row `P1` regraded `def`, which passes once the promotion marker's `gap:` line names a gap document that names `C1` |
| C-B11 | (on a copy of the skeleton, `--barrier --candidate`) a candidate that changes an entry beside the `**Keys:**` line; a key of an earlier document ruled `MODEL-INPUT`; the same two with a carrier gap, which names keys only (the widening of 2026-12-21) |
| C-C14 | (evaluation mode) one key in the `**Keys:**` lines of two documents ruled `MODEL-INPUT` |

The canaries of Part B (design/better-formal-model-for-cc-6.md §7.3), each
an edit of `toy.c` that gives its one line of C-V10 or C-V11, a `FAIL` with
`--callees` and the same `WARN` without it (exit 0):

| Rule | Edit that must fail, alone (`--callees`) |
|---|---|
| C-V10 | `p2b`: `#define TOY_POST \true; admit ensures …` and `ensures TOY_POST;` in the contract of `toy_len` (a macro with `;` in an annotation); `p8`: `behavior b: assumes \true; admit ensures …` (the prefix is stripped, `admit` is read); `p4`: a contract on `DEFINE_HELPER(toy_len_raw)`, a function a macro builds (not the definition of an outline key); a ghost annotation that calls a function; a `// tcb: O1` in the contract of `toy_poke` while `T6` does not name `O1`; a cited id that is no row of `tcb.tsv`; the same `admit` in a hunk of `toy-depth-acsl/patches/` over the pristine `toy.c` of `source_dir` |
| C-V11 | `p1`: the definition of `toy_poke` moved to the overlay header `toy_poke.h`, which also holds the contract of `toy_log` on its prototype, and `toy_new` calling `toy_poke` (`T6 … names toy_log: no row`; `T4` waits for `T6`, `CONFORMS`); `p1b`: the same header in the pristine tree of `source_dir`; `toy_len` defined twice under `#ifdef` (`unit+headers`, on `T3` and `T7`); `toy_poke` defined in a second unit and the verdict row of `T6` moved there (`not CONFORMS in toy.c`); with `p1`, a row `T8` of `Toy.c_toy_log` that is `TOOL-LIMIT` (`not CONFORMS` until the `tcb` cell of `T6` names `T8`, then `INFO … proved under T8`), `OPEN` or `VIOLATION` (never satisfied); the fixture `tests/fixtures/callees-t27/`, the case of T27 written by hand (one line, `no row`; with the callee's row `OPEN`, `not CONFORMS`) |

Green: a binder (`\forall`, `\let`) that keeps its clause open past its
`;`; the same canaries on the Rocq model give the same C-V11 line. With a
pin without the marker (a legacy model) C-V11 prints one `WARN` that it
cannot check, also with `--callees`. The `WARN C-V7` of an `OPEN` row whose
verdict rows are all `VERIFIED` ends with `; it waits for <keys> (C-V11)`.

Probed (Frama-C): the example `depth/frame-example/` fails on exactly the
precondition of `util_clear` at the call in `other_reset`, and without that
precondition `util_clear` fails its own postcondition; `phi-canary.py
frame` proves both bases and fails both mutants.

## The evaluation and the depth (stage 4)

On the skeleton (a legacy campaign) `bin/cc-lint.sh --rollup
toy-analysis-cc7` prints `| ADV_TDS.6 | INCONCLUSIVE | capped by R-DEPTH
ADV_FSP.6 |`, `SOFT-RESIDUAL.md` §D holds `- R-DEPTH — ADV_TDS.6 — legacy:
depth not measured.` and no `R-STATEMENT` line, and `READINESS.md` §5 and
ETR §5.2 hold the depth report in a ```` ```depth ```` block.

| Rule | Edit that must fail, alone (skeleton) |
|---|---|
| C-C16 | the `R-DEPTH` line of `SOFT-RESIDUAL.md` §D removed |
| C-C13 | the annotation of `ADV_TDS.6` without `R-DEPTH` |
| C-C20 | one cell of the pasted depth report changed (`thm 1` made `thm 2`) |

The measured copy: the depth fixture laid as an adopted model with a
prelude (`depth/`), the skeleton's evaluation directory renamed
`toy-depth-cc7` with `"depth_format": 1`, and the rows `ADV_FSP.6.2C` and
`ADV_TDS.6.8C` at `PASS` on plane `MODEL` added to its denominator; the
reports pasted again from `--depth`, `--rollup` and `--state`. It lints with
no FAIL and the caps `R-DEPTH` (`ADV_FSP.6`: the `opaque` contract of
`toy_log`) and `H8`.

| Rule | Edit on the measured copy |
|---|---|
| C-C16 | (FAIL) the `R-STATEMENT` line removed while there is no `H8` row; `accepted <systems-sha256>` alone is `FAIL C-C17`; the `h8-accept:` line of `--state` (`accepted <systems-sha256> <identified-sha256>`) lifts cap `H8` and the line goes; one byte of a system file, or a changed `P1` line of the architecture (prose does not count), makes `H8` stale and the cap returns |
| C-C17 | (FAIL) `H1` outcome `components: C9 …` (no such `C<n>` line; the full boundary stays); `H8` outcome `accepted` without a digest. `rejected P2 …` passes and keeps the cap; C-C16 then fails until the `R-STATEMENT` line says `rejected: P2` (`--state`, `r-statement:`). `components: C2` lifts `R-DEPTH`; `components: C2 Codec only` passes and reads `C2` |
| C-C16 | (FAIL) the `R-DEPTH` line not saying the computed parts (`--state` prints `r-depth:`); a `keys: toy_log` cell changes the three numbers, so the line pasted before it fails until pasted again |
| C-C20 | (FAIL) the line `Not covered by an SFR: …` removed from ETR §3 (`--state` prints `etr-3:`); the typed file removed: the report fails, the caps widen to `R-DEPTH` on ADV_SPM.1, ADV_FSP.6 and ADV_TDS.6 and `H8`, and C-C20 fails while it lasts (C-V9 then prints that it cannot check) |
| C-C22 | (WARN) the contract of `toy_log` removed (a key with no contract): `DEBT C-D2 unassigned opaque 1`, `R-DEPTH` keeps `ADV_FSP.6` and the C-C22 line stays |
| C-C18 | (FAIL) a `keys:` cell naming a key that is not in the outline |
| C-C21 | (FAIL) a `proof` row on plane `MODEL` whose `spm_theorem` is the count theorem `Toy.total_count`, or the `excludes` theorem `Toy.opened_counted_excludes`; the `thm` theorem `Toy.opened_counted` passes |
| C-C22 | (WARN) as laid: `1 TSFI lines have no keys: cell and 1 opaque contracts are inside the boundary`; `keys: toy_log` on the TSFI line: `the TSFI TSFI-1 is described by the opaque contract of toy_log only`, gone with a `VERIFIED` verdict row of `toy_log` that names a catalogue row, or with `ATTESTED:human` on the row; the three members made `codes`: `'DEBT C-D4 C1 no-members'`; the typed file removed: both rows (the oracle is absent) |

## Configuration requirements

`design/configuration-requirements.md`. The directory `proposals/` holds
the files that differ from the skeleton (copied over it, as `rocq/`): the
toy with no depth format of record, whose `toy/main.c` reads a runtime
switch `toy_allow_long` (the boot option `toy.allow_long`) and a
`#define TOY_MAX_FRAME 64`; the register `toy-analysis-acsl/configuration.tsv`
with one `build` row and one `runtime` row (`evaluated` `all`); the pending
proposal `H10.1` of class `configuration` (its row in `DECISIONS.md`, its
sheet `toy-analysis-acsl/decisions/H10.1.md`, whose `Statement` has the form
of §3.3 (b), and its line in `SOFT-RESIDUAL.md` §C); the blocked row `T1`
`OPEN`, its verdict row `RESIDUE(B)` with `waits: H10.1`; the baseline of
the new `main.c`; and the accepted proposal `H10.2` of class `trust`
(`design/step3-decisions.md`): its row `DECIDED` `accepted` by a person,
its sheet, the row `C1` of kind `compiler` (`HARD`, the sheet's
`Statement` normalised) in `toy-analysis-acsl/tcb.tsv`, and `T2`
`CONFORMS` under `C1` (its `tcb` cell), the row its `Blocks` names.
`bin/cc-lint.sh --proposals toy-analysis` prints the line of `H10.1` and
`proposals: 1 pending, 0 stale, 0 rejected`; `--state` prints a
`proposal H10.<n>:` line per sheet. `--overlay` with `--model` gives one FAIL, `FAIL C-V5
catalogue T1: OPEN` (unfinished work, not an inconsistency) and `FAIL
C-V19 catalogue T2: CONFORMS while toy-analysis-acsl/logs/T2.log: no
verified print of the run …` (C-V19 reads the clauses in the print of each
banked run, and the skeleton has no Frama-C run record), and no C-V12
line; the evaluation mode passes with the one C-C17 warning of the
skeleton. `toy`, `depth`, `depth2` and `rocq` are not edited; every
campaign without a register gets `WARN C-V19 no configuration register`
under `--overlay --model` and nothing else (the skeleton prints it).

Edits of the copy (`TestConfigurationSkeleton`), each tripping its rule
(beside `C-V5` and the `C-V19` line of `T2`):

| Rule | Edit |
|---|---|
| C-V19 | `toy_allow_long` registered `build` (`not build-time`); its `where` moved to a line that does not hold it; `-main toy_parse` in the `cmd` of `oracles.wp` |
| C-V12 | a row `K1` of kind `configuration` with the sheet's statement, named in the register, while `H10.1` is `PENDING` (`C-V19` also says the `evaluated` cell names a row C-V12 does not accept) |
| C-C17 | `H10.1` `DECIDED` with the outcome `rejected` alone; the sheet's `Statement` changed under the `PENDING` digest |
| C-C24 | an `environment-requirements.tsv` with a line no ledger gives |

The tests of `design/step3-decisions.md` §6 are in `tests/test_proposals.py`,
on copies of this layout: C-V12 for each person-only kind and tests (b) to
(f), C-C17 for both classes, `--proposals`, `--statement`, the lines of
`--state`, and `--delta` (new trust, rewritten rows, `changed-decision`).

The tests of §6 of the specification are in `tests/test_depth.py`
(`TestConfiguration`: the early reading of the source, the register and
C-V12 in depth format 1 on the depth fixture; `TestConfigurationPrint`: the
clauses, the build objects and the transitive coverage read in the
verified print of a run of `bin/cc-insert.sh run` with the stand-in
frama-c; `TestConfiguration2`: the form `I<k> (A<n>): …` on
`depth2/`; `TestConfigurationEval`: C-C17 and C-C24 on the skeleton), and
the twelve classes of the canary in `tests/test_templates.py`
(`test_phi_configuration_classes`).
