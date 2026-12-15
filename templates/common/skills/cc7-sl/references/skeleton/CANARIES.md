# The skeleton and its canaries

## The skeleton

A miniature project root for an imaginary TOE, prefix `toy-analysis`, on
which all four lint modes pass (the barrier mode with one C-B2 warning, for
"CRC32", and the `INFO` line of the `human:` row on record; the evaluation
mode with one C-C17 warning, since that row is there and `H2` is not
`DECIDED`). No Lean build is run on it. It holds:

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
