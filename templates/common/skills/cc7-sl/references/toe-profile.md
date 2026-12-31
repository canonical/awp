# The TOE profile `PREFIX-cc7/toe.json`

Everything a per-TOE skill would hard-wire is read from this file. Phase 0 of `/cc` writes it on
the first run and rewrites it at every run; phase 4 refreshes the computed keys before the
evaluation. The layout of the directory around it is in `report-format.md`.

```json
{
  "toe_name": "Example TOE",
  "source_dir": "grub",
  "scope_dir": "grub-core/lib/libgcrypt",
  "baseline": {"kind": "git", "anchor": "<commit>", "files": 523},
  "outline": "grub-analysis-fun.json",
  "architecture": "grub-analysis-architecture.md",
  "barrier": "grub-analysis-barrier.tsv",
  "model_dir": "grub-analysis-formal",
  "overlay_dir": "grub-analysis-acsl",
  "cleanroom": "ATTESTED",
  "push_guard": "EFFECTIVE",
  "hold": [],
  "corpus_missing": ["CC2022-P2"],
  "tool_identity": "34.0 (Selenium)+awp-patches-0123456789ab",
  "oracles": {
    "model": [{"id": "build", "cmd": "cd grub-analysis-formal && lake build"}],
    "wp": [], "gates": [], "tests": [], "witnesses": []
  }
}
```

## The keys

Paths are relative to the project root, except `scope_dir`, which is relative to `source_dir`.

| Key | Type | Written by, when | Value |
|---|---|---|---|
| `toe_name` | string | phase 0, first run | a human-readable name of the TOE |
| `source_dir` | string (path) | phase 0, first run | `DIR`, the pristine source tree |
| `scope_dir` | string | phase 0, first run, from `--dir` (default `.`) | the campaign's scope inside `source_dir`; a later run with another `--dir` is an error without `--fresh` |
| `baseline` | object `{kind, anchor, files}` | phase 0, first run: the object printed by `bin/cc-baseline-verify.sh --pin PREFIX DIR`, stored as is | `kind` `git` (then `anchor` is the commit) or `sha256` (then `anchor` is the manifest path `PREFIX-cc7/repro/baseline.sha256`); `files` the number of files the baseline lists. Pinned once: never rewritten, not even by `--fresh` |
| `outline` | string (path) | phase 0 | `PREFIX-fun.json` |
| `architecture` | string (path) | phase 0 | `PREFIX-architecture.md` |
| `barrier` | string (path) or `null` | phase 0 | `PREFIX-barrier.tsv`; `null` for an adopted model, which has no barrier file |
| `model_dir` | string (path) | phase 0 | `PREFIX-formal` |
| `overlay_dir` | string (path) or `null` | phase 0, and the coordinator of step 3 as soon as the scaffold exists; `null` only while `PREFIX-acsl/` does not exist | `PREFIX-acsl` |
| `cleanroom` | string | computed: pasted from `bin/cc-lint.sh --state PREFIX` (`cleanroom:`) | `ATTESTED` or `NOT-ATTESTED` |
| `push_guard` | string | phase 0: the answer of `bin/cc-pre-push.sh --check` | the word `EFFECTIVE`, `INEFFECTIVE` or `NO-REPOSITORY` (the reason in parentheses that `--check` prints after `INEFFECTIVE` goes in the report, not here) |
| `hold` | list of objects | phase 0, at every run, and when a run ends at a hold, replacing the previous list | each `{"state": "BARRIER-HOLD" \| "PREFLIGHT-HOLD", "reason": "…", "needs": "…", "since": "<ISO date>"}`, in the order of the hold table of the `/cc` command; possibly empty. A hold not found again is lifted. `{"state": "PREFLIGHT-HOLD", "reason": "baseline"}` is in it while the `baseline:` line of `bin/cc-lint.sh --state PREFIX` reads `FAIL tree …` |
| `corpus_missing` | list of strings | computed: pasted from `bin/cc-lint.sh --state PREFIX` (`corpus-missing:`) | the manifest ids of `cc-specs/MANIFEST.tsv` whose text is absent, possibly none |
| `tool_identity` | string or `null` | phase 0, for the phases that need Frama-C: the line printed by `bin/framac-identity.sh`, also stored in `repro/tool-identity.txt` | `null` until a phase that needs Frama-C has run, and never once a ledger of the overlay has a row. It is the identity of the project's prover, which rule C-C10 requires as soon as a row has plane `PROOF`; in a C project the prover is Frama-C |
| `model_language` | string, optional | phase 0: `model_language` of `config/auto-wp.json` | `lean` or `rocq`; absent means `lean` (a profile written before `--model-language`) |
| `model_tool_identity` | string or `null`, optional | for a Rocq model, before the first work unit on plane `MODEL`: the line of `bin/cc-model-check.sh --identity`, also stored in `repro/model-identity.txt` | `null` (or absent) for a Lean model; for a Rocq model, not `null` once a work unit has plane `MODEL` (rule C-C10, second half) |
| `depth_format` | integer or `"legacy"`, optional | computed: pasted from `bin/cc-lint.sh --state PREFIX` (`depth-format:`, the word before the parenthesis) | the depth format of the campaign (`cleanroom-sl/references/barrier.md`, *The depth format*): the integer of `config/skills/cleanroom-sl/references/depth-format` in the skill pin, or `legacy` when the pin has none. Absent means `legacy` (a profile written before the key). In a shallow clone or a copy without `.git` it is the value the format is read from |
| `dialect_flags` | list of strings, optional | computed: pasted from `bin/cc-lint.sh --state PREFIX` (`dialect-flags:`, the words after the colon; `none` is `[]`) | the distinct flags of the build that change the meaning of the C, of the classes `machine`, `defines`, `defines-unmapped`, `machine-unmapped` and `language` of `PREFIX-acsl/dialect.tsv` (`design/build-dialect.md` §3.12); the ST author reads it, not `dialect.tsv`. Absent or `[]` while the overlay has no `dialect-db.json` |
| `oracles` | object of five lists | the coordinator, as oracles become known | planes `model` (`lean` in a campaign started before 2026-12-15, whose records keep the former names), `wp`, `gates`, `tests`, `witnesses`; each entry `{"id": …, "cmd": …}`, the `id` unique in its plane, the `cmd` re-running it from the project root. `wp` holds the proof recipes of step 3: it is not empty once `verdicts.tsv` has a `VERIFIED` row |

**Computed keys are pasted, never typed.** `cleanroom`, `corpus_missing`, `depth_format` and `dialect_flags` come from
`bin/cc-lint.sh --state PREFIX`; `baseline` from `bin/cc-baseline-verify.sh --pin`; `push_guard`
from `bin/cc-pre-push.sh --check`; `tool_identity` from `bin/framac-identity.sh`; `model_tool_identity`
from `bin/cc-model-check.sh --identity`.

**What the linter checks.** Rule C-C0 of `bin/cc-lint.sh PREFIX-cc7` requires valid JSON, every key
above with its type, and that every path it names exists. When `barrier` is not `null` it recomputes
the audit of the model; when `cleanroom` is `ATTESTED` it also runs the barrier rules. A wrong
`cleanroom` value is therefore found, not trusted.

The same rule compares the profile with the tree and with the computed state, and fails on each of:

| Key | Fails when |
|---|---|
| `overlay_dir` | it is `null` while `PREFIX-acsl/` exists |
| `tool_identity` | it is `null` while a ledger of the overlay (`catalogue.tsv`, `tcb.tsv`, `verdicts.tsv`) has a row, or a work unit has plane `PROOF`; in a C project with `frama-c-patches/`, a string that does not end with `+awp-patches-` and the first 12 digits of the patch-set digest `bin/framac-identity.sh` computes (or the digest cannot be computed) |
| `oracles.wp` | it is empty while `verdicts.tsv` has a `VERIFIED` row |
| `model_language` | it is not `model_language` of `config/auto-wp.json` (both absent: `lean`); or the model directory is not of that language (a Rocq model holds `_RocqProject` and no `lakefile.lean`, `lakefile.toml` or `lean-toolchain`; a Lean model holds no `_RocqProject`) |
| `model_tool_identity` | for a Rocq model: it is `null` while a work unit has plane `MODEL`; for a Lean model: it is not `null` |
| `oracles.model` | for a Rocq model: it is empty while a work unit has plane `MODEL` (its entry is `{"id": "check", "cmd": "bin/cc-model-check.sh PREFIX-formal"}`) |
| `hold` | it lists no `PREFLIGHT-HOLD` with reason `baseline` while the `baseline:` line of `bin/cc-lint.sh --state PREFIX` (`bin/cc-baseline-verify.sh --no-rebuild PREFIX`, in a C project) reads `FAIL tree …`: `DIR/` is not the pinned tree |
| `hold` | it lists no `BARRIER-HOLD` while `bin/cc-lint.sh --barrier PREFIX` shows the hold `intent-unreviewed` (the C-B5 line that the architecture is not approved by a `human:<name>` row for its digest) or `outline-rejected` (C-B4 failing with a `rejected:3` row for the current outline) of the hold table of the `/cc` command. A first or second rejection, or a row still being written, is no standing hold |
| `baseline` | the `baseline:` line reads `FAIL overlay …`: the overlay is not faithful to the pristine tree. No key of the profile fixes it, and no hold quiets it: the overlay is repaired (the `/cc` command, after the hold table) |

With a depth format (`depth_format` 1) `oracles.model` also holds
`{"id": "depth-typed", "cmd": "bin/cc-model-check.sh --depth PREFIX-formal"}`
(the re-run regenerates the typed file and fails on a difference) and
`oracles.gates` holds `{"id": "depth", "cmd": "bin/cc-lint.sh --depth
PREFIX"}`.
| `cleanroom` | it is not the word `bin/cc-lint.sh --state PREFIX` computes, in either direction: `NOT-ATTESTED` kept after a promotion that attests the model is a failure too |
| `corpus_missing` | it is not the list `--state` computes (checked when the project has `cc-specs/MANIFEST.tsv`) |
| `dialect_flags` | it is not a list of strings; or, while the overlay has `dialect-db.json`, it is not the list `--state` prints (`dialect-flags:`), or `oracles.gates` does not hold `{"id": "dialect-probe", "cmd": "bin/framac-dialect.sh --probe --check PREFIX"}` (the evaluator re-runs the probe where the build exists; `--check` exits 1 when the result differs from the committed `dialect-probe.tsv`); or it is set while the overlay has no `dialect-db.json` |
| `depth_format` | it is neither a positive integer nor `"legacy"`; or, whenever the skill pin can be read (the project root is the top of a git work tree that is not shallow), it is not the format the pin gives (absent counts as `legacy`). So a campaign cannot become legacy by losing its history, and a wrong value is found on any full clone |

`bin/cc-lint.sh --state PREFIX` prints these as `profile: INCONSISTENT …` lines (`profile:
consistent` otherwise), and `bin/cc-lint.sh --overlay PREFIX-acsl` fails on them as rule C-V8.
**Whoever sees such a line sets the key in the same cycle**: the coordinator of `/cc` in phase 0 and
before phase 4, the coordinator of step 3 when the overlay appears, the `/time-loop` coordinator at
every cycle. The profile is what the evaluation reads; a `null` there hides the work from it.
