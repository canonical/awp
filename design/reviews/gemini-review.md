`canonical/awp` (**auto-wp**) is an unusually disciplined early-stage prototype. Generating self-contained LXD/Workshop formal-verification environments pre-loaded with agent skills, slash commands (`/time-loop`), and provers (Frama-C/WP + `macsl` for C, Creusot for Rust) solves the hardest adoption barrier in deductive verification: toolchain setup and multi-day proof iteration.

The standout strength of this repository is its **empirical engineering rigor**—from documenting measured token decode degradation across OpenCode compaction thresholds to isolating a 4-tier LXD test matrix. To move `awp` from an internal research prototype (v0.8.x, no tagged releases yet) to a resilient, contributor-ready tool, focus your next iterations on Python packaging, commercial solver fallbacks, and user onboarding.

---

## What You Nailed

* **Empirical Local-Inference Tuning:** The OpenCode configuration notes are gold. Catching that subagent prompts share almost no prefix with parent prompts—and routing subagents to a second Ollama server on port `11435` to avoid prompt-cache eviction—saves hours of silent throughput collapse. Similarly, explicitly bypassing OpenCode's Ollama auto-discovery to preserve the 1-hour `headerTimeout`, capping `tool_output` at 300 lines / 12 KiB, and setting `reasoning_effort` in the request body to prevent silent cloud fallback show battle-tested operational depth.
* **Tiered, Non-Destructive Test Architecture:** Splitting verification into four explicit tiers—Level 1 (host Python/template checks in seconds), Level 2 (fresh LXD container builds in minutes), Level 3 (1–4 hour short harness campaigns), and Level 4 (72-hour `/time-loop` + 4-hour resume runs)—keeps fast CI feedback separate from paid, multi-day LLM runs. Namespacing all LXD artifacts under `autowp*` and never touching host `~/.claude/` credentials (`mode 600` token files only, fail-closed harness selection) is exemplary test hygiene.
* **Specification-First Culture:** Maintaining formal specifications alongside the code (`spec/tests.md`, `spec/workshop-autowp-c-base-spec.md`, `spec/workshop-autowp-rust-base-spec.md`) and enforcing `shellcheck` + `bash -n` (`make check-scripts`) keeps shell and template sprawl under control.
* **Upfront Licensing Transparency:** Explicitly flagging that `frama-c-sdk` and `creusot` bundle Alt-Ergo 2.6.4 under the **OCamlPro Non-Commercial Purpose License** prevents nasty legal surprises for corporate users testing `awp` on proprietary codebases.

---

## High-Impact Areas for Improvement

| Area | Current State | Recommended Improvement |
| --- | --- | --- |
| **Python Packaging & Architecture** | Root `auto-wp.py` script + `tests/requirements.txt` | Migrate to `pyproject.toml` and a modular `src/autowp/` package with an entry point (`auto-wp`), enabling `uvx` / `pipx` installs and strict `ruff` + `mypy` checks. |
| **Commercial Solver Mode** | SDKs bundle Alt-Ergo 2.6.4 (Non-Commercial license) | Add a `--commercial-safe` (or `--solvers z3,cvc5`) flag that disables Alt-Ergo in generated WP/Why3 configs so enterprise teams can run campaigns legally. |
| **Platform Portability** | Hard dependency on LXD 6.8+, Snap (`workshop`), and `amd64` SDK revisions | Document an OCI/Docker/devcontainer fallback or VM wrapper so macOS (`arm64`), non-Snap Linux distros, and standard cloud CI runners can use `awp`. |
| **Onboarding & Concrete Artifacts** | Dense operational README; "Squeeze Loops" & ledger outputs lack visual examples | Add a 5-minute miniature walkthrough (`examples/mini-c/`) showing input C code, generated ACSL specs, and the resulting ledger of verdicts/residues. |
| **Releases & Patch Upstream Tracking** | No tagged GitHub releases; carries local patches to Frama-C 32.1 | Cut `v0.8.0-alpha` tags with changelogs, and add an upstream patch-status table in `templates/c/tools/frama-c-patches/README.md`. |

---

## Detailed Recommendations

### 1. Refactor `auto-wp.py` into an Installable Package

As template logic, interactive argument completion, harness adapters (Claude Code, GitHub Copilot, OpenCode), and FIPS/Gate-A budget flags grow, a single top-level `auto-wp.py` script becomes brittle to maintain and test in isolation.

* **Add a `pyproject.toml`:** Expose `auto-wp` via `[project.scripts]` so users can install it cleanly via `pipx install git+[https://github.com/canonical/awp](https://github.com/canonical/awp)` or `uv tool install`.
* **Split responsibilities:** Separate CLI parsing/completion, template rendering, harness configuration generators (especially the intricate OpenCode JSON/YAML limits), and SDK/Workshop pre-flight checks into distinct modules under `src/autowp/`.
* **Static analysis in Level 1 CI:** Add `ruff check`, `ruff format --check`, and `mypy --strict` alongside `make check-scripts` so Python regressions are caught as strictly as Bash scripts.

### 2. Provide a Commercial-Safe Solver Flag

Right now, the README rightly warns that Alt-Ergo 2.6.4 inside the SDKs restricts usage to non-commercial purposes. However, many developers looking at a `canonical/*` tool will want to run formal verification on production C or Rust systems code (such as `grub`, `gzip`, or kernel/bootloader components) in a commercial context.

* Add a CLI flag like `--free-solvers-only` or `--exclude-alt-ergo` in `auto-wp` that configures Frama-C/WP and Creusot/Why3 in the generated template to rely strictly on **Z3** (MIT) and **CVC5** (BSD-3-Clause), and prints a warning or blocks invocation if an unrestricted binary of Alt-Ergo (e.g., older Apache-2.0 releases or commercial license keys) isn't detected.

### 3. Add a Concrete End-to-End Walkthrough & Explain Domain Jargon

The README dives rapidly into host LXD snaps, SDK Store channels, and OpenCode prompt-cache mechanics, which is great for operators who already know the stack, but steep for newcomers to formal methods or outside Canonical's Workshop ecosystem.

* **Define "Squeeze Loops" and the Ledger early:** Briefly explain the mechanics of a *Squeeze Loop* right in the "At a glance" section (or link directly to its architecture doc in `spec/`), and include a snippet of what the **ledger of verdicts, residues, and suspected tool bugs** actually looks like after `/time-loop` runs. Showing 15 lines of real output—e.g., an unproven loop invariant residue vs. a discharged proof obligation—makes the value proposition click immediately.
* **Pre-flight Doctor Command:** Because `workshop launch` fails with `"SDK: Revision not found"` if a base (`ubuntu@24.04` / `ubuntu@26.04`) is missing from a channel, bake that `sdk info` and `lxc version` check directly into an `auto-wp doctor` subcommand (or run it automatically during project generation) with actionable fix commands.
* **Clarify `Known limitations` context:** Terms like *"FIPS level budgets are placeholders"* and *"Gate-A volume per level"* read like internal milestone shorthand. Either add a two-sentence glossary defining Gate-A and how FIPS verification levels map to campaign budgets, or link directly to the relevant section in `spec/`.

### 4. Close the Host-Mount Gap in Level 2 Tests & Track Patches

* **Test the real host-mount path:** `tests/README.md` notes a subtle divergence: container tests copy the project into the container and push to `~/remote.git` rather than mounting the host directory as instructed in the generated quick-start README. While isolating the host filesystem during `make test-l2` makes total sense, consider adding at least one disposable temporary-directory (`mktemp -d`) mount check in Level 2 so UID/GID permission mapping bugs on mounted Workshop workspaces don't slip through untested.
* **Lifecycle for Frama-C Patches & Releases:** Carrying local patches in `templates/c/tools/frama-c-patches/` for Frama-C 32.1 is pragmatic for a bleeding-edge prototype, but patches bit-rot fast when SDK revisions update. Add a header or table tracking upstream Frama-C GitLab issue/MR links for each patch so you know exact drop criteria. Finally, start tagging `v0.x.0` pre-releases on GitHub—since commit messages already reference versions like `0.8.0`, matching Git tags and release notes will give early adopters a stable commit to pin against while interfaces evolve.
