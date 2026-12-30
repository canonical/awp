# Repository layout

Back to the [README](../README.md).

| Path | Contents |
|---|---|
| `auto-wp.py` | The generator |
| `templates/` | What it copies: `common/` (all projects), `c/`, `rust/` |
| `specs/` | The FIPS 140-3 corpus for `--driver fips`: `MANIFEST.tsv` and the import script in git, the PDFs and their text local ([`specs/README.md`](../specs/README.md)) |
| `cc-specs/` | The CC:2022 corpus for `--driver cc`: `MANIFEST.tsv` and the import script in git, the PDFs and their text local ([`cc-specs/README.md`](../cc-specs/README.md)) |
| `sdks/` | [Workshop](https://ubuntu.com/workshop/docs/) SDKs with the toolchains: `frama-c-sdk`, `creusot`, `rocq`, `lean` ([`sdks/README.md`](../sdks/README.md)) |
| `tests/` | Program, template, container and SDK tests ([`tests/README.md`](../tests/README.md)) |
| `design/` | The specifications |
| `docs/` | The user documentation linked from the README, with a [glossary](glossary.md) and the [manual install](manual.md) (the careful path and every step by hand) |
| `bin/` | Maintainer scripts: download the SDKs a CI run built, create the macOS Multipass VM (`create-multipass-instance.sh`), prepare a WSL2 distro on Windows 11 (`setup-wsl.sh`) or a Linux host (`setup-linux.sh`) |
| `install/` | The installers of a release: the templates `install.sh.in` and `install.ps1.in`, and `render.sh`, which `.github/workflows/release.yml` runs to check a tag and build the release assets ([`design/easy-install.md`](../design/easy-install.md)) |
| `examples/` | Reports of earlier campaigns (`rmf`, `fips`; `cc`: a snapshot of the AppArmor campaign, its README and its Lean and Rocq models, and the Lean model of a campaign on OpenSSL's ML-DSA), and `mini-c`: a five-minute walkthrough of one hand-written contract, its proof and two mutants that do not prove |

## `design/`, `specs/` and `cc-specs/`

Three directories have similar names and unrelated contents:

- `design/` holds the design documents of this repository: what `auto-wp.py`,
  the drivers, the SDKs and the tests must do, with their review reports.
  It is never copied into a generated project.
- `specs/` is the FIPS 140-3 corpus. `--driver fips` copies it into the
  generated project. Only its index and import script are in git; the
  documents are imported locally ([`specs/README.md`](../specs/README.md)).
- `cc-specs/` is the Common Criteria CC:2022 corpus. `--driver cc` copies it
  into the generated project. Only its index and import script are in git
  ([`cc-specs/README.md`](../cc-specs/README.md)).

## Specifications

- [`design/auto-wp.md`](../design/auto-wp.md): `auto-wp.py`, the generated project, and its README
- [`design/interactive-mode.md`](../design/interactive-mode.md): interactive completion and non-terminal usage
- [`design/choose-harness.md`](../design/choose-harness.md): selecting and switching the agent harness — Claude Code, OpenCode, GitHub Copilot, Google Antigravity CLI (`agy`)
- [`design/agy-as-harness.md`](../design/agy-as-harness.md): adding `agy` (Google Antigravity CLI) as a harness, with its spike report [`design/reviews/choose-harness-agy-spike.md`](../design/reviews/choose-harness-agy-spike.md)
- [`design/tests.md`](../design/tests.md): the test plan
- [`design/easy-install.md`](../design/easy-install.md): the installers `install.sh` and `install.ps1`, the release workflow, their checks and tests
- [`design/workshop-autowp-c-base-spec.md`](../design/workshop-autowp-c-base-spec.md),
  [`design/workshop-autowp-rust-base-spec.md`](../design/workshop-autowp-rust-base-spec.md): the Workshop SDKs
- [`design/gzip-test.md`](../design/gzip-test.md), [`design/sudo-rs-test.md`](../design/sudo-rs-test.md): the GNU gzip 1.9 (C) and sudo-rs (Rust) campaign tests
- [`design/fips-skill-spec.md`](../design/fips-skill-spec.md): the `fips-sl` skill (FIPS 140-3), draft
- [`design/cc-driver-impl.md`](../design/cc-driver-impl.md): the `cc` driver (cleanroom, Lean model, WP enforcement, a simulated CC:2022 EAL7-ready evaluation, no certificate), version 1
- [`design/intent-approval-gate.md`](../design/intent-approval-gate.md): the `cc` driver's intent approval gate: the provenance of a `human:` row and a reject-and-retry path (design note, not implemented)
- [`design/proove-with-rocq.md`](../design/proove-with-rocq.md): the `cc` driver with the code-blind model in Rocq (`--model-language rocq`), the neutral names of step 3, and the decisions of 2026-12-15
- [`design/copilot-code-blind.md`](../design/copilot-code-blind.md): code-blind `cc` driver sessions under GitHub Copilot CLI (`bwrap`, per-role tool flags, `--barrier-log --format copilot`), with its captures in `tests/fixtures/cc-actor/copilot/`
- [`design/fips-corpus-spec.md`](../design/fips-corpus-spec.md): the FIPS 140-3 corpus `specs/` and the `src:<DOC>:<LOC>` citations;
  [`design/reviews/fips-corpus-evaluation.md`](../design/reviews/fips-corpus-evaluation.md): how well the framework digests it
- [`design/frama-c-upstream/`](../design/frama-c-upstream/README.md): draft reports to Frama-C for the patches the C toolchain carries (none filed)
- [`design/`](../design/): all of them, with review reports (`design/reviews/`); `design/release-notes/` holds the notes of each GitHub Release
