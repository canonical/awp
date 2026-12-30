# Known limitations

What this project does not do, or does not do yet. Read it before relying
on a result. The terms are defined in the [glossary](glossary.md). Back to
the [README](../README.md).

- **[FIPS level budgets](glossary.md#fips-level-budget) are placeholders.**
  The [Gate-A volume](glossary.md#gate-a-volume) per level
  (about 1–3 [`RQ#`](glossary.md#rq) per area at level 1, up to 3–6 at level 4) is not sourced
  from FIPS 140-3 ([`design/fips-skill-spec.md`](../design/fips-skill-spec.md) §4.6,
  open point 3). Read `--level` as a scope dial, not a compliance claim.
- **ISO/IEC 19790 and 24759 citations are unchecked by default.** These
  standards are licensed per licensee, so `specs/import-specs.py` skips them
  unless you pass `--with-restricted`. Without them, `src:ISO19790:…` and
  `src:ISO24759:…` citations are accepted but not verified (F-C12 INFO)
  ([`specs/README.md`](../specs/README.md)).
- **Frama-C runs patched.** `templates/c/tools/frama-c-patches/` carries
  local fixes to Frama-C 34.0 (most ported from 32.1), four of them (0009,
  0010, 0011 and 0016) for soundness defects, where stock Frama-C proves a
  false property, and 0018 for the soundness of a wrap-mode use. None has
  been submitted upstream yet; a draft report for each, with a reproducer
  run on the stock Frama-C (32.1, or 34.0 for the patches written for it), is in
  [`design/frama-c-upstream/`](../design/frama-c-upstream/README.md). A
  proof that depends on one of them depends on an unreviewed patch.
- **WP carries axioms of ours whose link to WP's operators is not
  machine-checked.** The patch `wp-cbits-bound-lemmas` adds ten axioms to
  WP's `cbits` theory. Four are realised in Coq by one `apply` of a `Zbits`
  theorem each, a proof no tool compiles (WP's `coqwp/` does not build with
  the switch's Coq); a person compares each statement. Six
  (`land_lnot_zero`, `land_lnot_zero_bis`, `land_to_uint32_mask` and the
  mask partition `land_lor_partition`, `_u32`, `_u64`) are proved over
  Coq's `Z` and checked by `coqchk` in the SDK tests; that coqwp's `land`,
  `lor`, `lnot` and `to_uint64` are those of `Z` is
  a table a person reviews (its README, "Trusted base"). Both are signed
  by a maintainer listed in the patch's `SIGNERS` file; the release path
  refuses a cell that is not. The WP checks of the mask partition and its
  comparison on the corpus are not run. They are part of the trusted base of every C
  verdict.
- **Evidence from earlier [campaigns](glossary.md#campaign) is referenced but not shipped.** Patch
  headers and some skill notes cite `bugs-to-report/<item>/`, `spec-to-do/`,
  `23-0545-*.md` and `strongswan-analysis-acsl/` from the campaigns that
  found the defects. Those workspaces are not part of this repository. Each
  patch header still states its rationale and verification.
- **The `cc` sandbox does not confine the network.** The
  [harness](glossary.md#harness) must
  reach its provider, so the sandbox shares the host's network. Lean code a
  model author writes still runs when `lake build` elaborates it. In the
  sandbox it finds no file of the project, but it can open a connection:
  to send out what the session was given, or to fetch the project's public
  source code, which the [barrier log](glossary.md#cleanroom-and-barrier-log)
  does not see. The cleanroom is
  therefore attested for the file system only. Closing it needs a network
  namespace with a proxy that lets only the provider's API through; see
  [SECURITY.md](../SECURITY.md). Under
  OpenCode a Lean session that calls `lean-lsp` is never
  [`HELD`](glossary.md#cleanroom-and-barrier-log).
- **The `cc` sandbox was run in workshops, not in an LXD container.**
  It works on the development host (bubblewrap 0.11.1) and in workshops
  (0.9.0, captured sessions of 2026-12-09; 0.9.11 on arm64, where the
  model audit of the OpenSSL ML-DSA campaign of
  [`examples/cc/openssl-mldsa-analysis-formal/`](../examples/cc/openssl-mldsa-analysis-formal/SNAPSHOT.md)
  records `sandbox: yes`); whether an LXD container
  allows the user namespace it needs is not verified. Without it the
  code-blind sessions keep `HOME`, so `~/.claude/CLAUDE.md`,
  `~/.claude/rules/`, `~/.claude/settings.json` and
  `~/.config/opencode/` reach them without a tool call, a model is never
  attested, and the launch record says so.
- **A Lean session can end `HELD` under Claude Code; long ones are only
  partly observed.** A captured `model-author` session ends `HELD`, and
  the progress events of a build of 70 and of 90 seconds are read. The
  barrier log still treats every event it does not know as unread: a
  session of hours, a long `lean-lsp` call or a context compaction may
  write one, and such a session is `UNVERIFIED` (the model is used,
  `cleanroom` is `NOT-ATTESTED`).
- **A Rocq model (`--model-language rocq`) is experimental.** No
  code-blind Rocq session of a harness has been captured yet (a maintainer
  action, [`tests/fixtures/cc-actor-workshop-rocq/README.md`](../tests/fixtures/cc-actor-workshop-rocq/README.md)),
  so the lists of the barrier log for such a session are those of the Lean
  captures, and no campaign has run on a Rocq model. The sessions see Rocq
  through `rocq compile` only: there is no proof server, as `lean-lsp` is
  for Lean. The model's gate, `bin/cc-model-check.sh`, the sandbox of the
  two model roles and a compile that `Load`s a file outside the stage were
  run in a workshop on the `rocq` SDK (Rocq 9.2.0); the ANSSI and Inria
  requirements on Coq in CC evaluations were not read
  ([`design/proove-with-rocq.md`](../design/proove-with-rocq.md) §8.3).
  The Lean limits above that name `lake`, `lean-lsp` or the Lean captures
  are Lean's only. A Rocq compile can read a file (`Load`), write one
  (`Redirect`, `Print Universes`, extraction), start the OCaml compiler
  (`Extraction TestCompile`) and load an OCaml library of its switch
  (`Declare ML Module`); the sandbox confines each, and in the runs no
  command opened a connection (the reference manual was not read for
  this). A proof by `nia` or `psatz` writes a cache file into the stage,
  which leaves the session `UNVERIFIED`.
- **Code-blind `--driver cc` sessions are not supported under `agy` (Google
  Antigravity CLI).** Observed on `agy 1.5.31` (2026-12-15,
  [`design/reviews/choose-harness-agy-spike.md`](../design/reviews/choose-harness-agy-spike.md)):
  `agy -p` cannot confine tools, shell commands and MCP at the harness boundary
  (`search_web` and `invoke_subagent` bypass `permissions.deny`; custom
  `--agent` definitions lack directory-listing/glob/grep tools for shell-less
  roles; `Deny > Ask > Allow` precedence aborts the headless turn on any
  unlisted command; and there is no `--strict-mcp-config` flag outside `bwrap`).
  `bin/cc-actor.sh` refuses `agy` with `no-fresh-context`, as it does for
  `none`.
- **Code-blind sessions under `copilot` (GitHub Copilot CLI) are verified at
  levels 1 and 2, and by single sessions in a workshop.** `bin/cc-actor.sh`
  starts them in `bwrap` and `bin/cc-lint.sh --barrier-log --format copilot`
  audits their transcripts against captures of Copilot CLI 1.0.109 and
  1.0.125 ([`design/copilot-code-blind.md`](../design/copilot-code-blind.md)).
  A full cleanroom run under `copilot` has not been made. In the level-2
  LXD container `bwrap` cannot mount `/proc`, so there the session runs
  without the sandbox. A login kept in the system
  keyring cannot enter the sandbox: set `CC_COPILOT_TOKEN` to a fine-grained
  token with the *Copilot Requests* permission, or the session runs without
  the sandbox and is at most `UNVERIFIED`. A model other than the Claude
  family is not attested: a GPT model is given no `create` or `edit` tool
  and cannot write the model. Each
  session spends premium requests; the launch record counts them. Unattended multi-hour `/time-loop` campaigns under
  `agy` also remain pending Level 3 verification (only short `schedule` wakes
  and `invoke_subagent` delegation have been verified).
- **Only [level](glossary.md#test-levels) 1 runs in CI.** Levels 2–4 need LXD, hours, and a model
  token ([`design/tests.md`](../design/tests.md)).
