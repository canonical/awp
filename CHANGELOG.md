# Changelog

All notable changes to auto-wp are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

Releases are tagged from 0.11.0 on (`v0.11.0`). Before that, a version is
the value of `VERSION` in `auto-wp.py`, and its date is the day it reached
`main`; changes made after a version bump, without a new bump, are listed
under that version.

## [Unreleased]

### Added

- `cc` driver, depth format 3, revision 5: the approval of the corpus.
  `bin/cc-approve.sh PREFIX corpus-unreviewed [--as-agent-simulated]`,
  run from outside the campaign by a person or the simulated AO, runs the
  gate, then `bin/cc-lint.sh --f3-corpus approve-check PREFIX` in an
  environment it builds (a fixed `PATH`, an empty `HOME`, no proxy, no
  trust store of the caller, no `PYTHON*`, `GIT_*` or `CC_CORPUS_*`
  variable, which the check refuses): every kept row fetched again from
  its locator with no redirect, its text made again from those bytes with
  the recorded extractor and Python, every `tree:` row a document of the
  baseline, the baseline's anchor committed and unchanged since the commit
  that added it (else only a person approves that baseline), and the names
  list made again with `ctags --options=NONE`. It writes what it bound to
  `PREFIX-intent/corpus-approval/<sha256>.tsv` and a `corpus` row to
  `PREFIX-barrier.tsv`. C-S1 fails while the current record has no such row
  whose record binds the files as they are (the hold `corpus-unreviewed`);
  a locator that does not answer during the approval is the hold
  `corpus-refetch-unavailable` (exit 3, no row). A simulated approval keeps
  the new cap `R-CORPUS-ORIGIN` (ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2) until a
  person's row on the same digest, refuses a baseline no person approved,
  and a person's `intent-unreviewed` approves the corpus first or writes no
  intent row. The approval takes the pristine tree from the commit that
  added `toe.json` (its `baseline`, `source_dir` and `scope_dir`; else only
  a person approves that tree), makes the names list from the baseline's
  scope only, and binds both; a row that no longer binds approves nothing
  and the corpus is approved again. A `human:` row, the `corpus` row
  included, is not authenticated, as in format 2 (`barrier.md` says so).
  The lint also decides the fetch's refusals again for every
  kept row (a blocked challenge page, a text under 150 words or over 2 MB,
  an archived GitLab root turned into a kept row by rewriting its cells
  failed no rule before), names both Python versions when an HTML text
  cannot be made again, reads deferred rows in every rule (C-S0's locator,
  C-S2, C-S4), fails C-S5 on a `staged` row (no screener yet), warns C-S6
  on an `X<n>` line with no reference, and prints `R-WIKI-DATE` for a kept
  wiki row. `bin/cc-approve.sh` runs its loader with `python3 -I` and the
  script's arguments.
- `cc` driver, depth format 3, revision 4: the corpus is made safe to
  stage. Nothing is staged yet; the screener and the approval come next.
  The wiki's top-level listing is read through a pipe bounded at 4 MB (a
  larger top level refuses the wiki), as a page already is; a page git
  does not give is `blocked fetch` and never a partial page; the pages left
  when the budget ends are `blocked budget`; a clone the size limit stops
  is counted in the budget; every git read waits for its deadline timer to
  end before the child is reaped. `bin/cc-lint.sh --corpus` no longer takes
  the filter's output on trust: it makes each filtered text again from the
  recorded text (the text, the count of redacted words and the status) and
  `candidates.tsv` with the budget from the filtered texts, and fails on
  any difference. The re-fetch record covers whether each row is blocked.
  The fold decodes only the percent-encodings of printable ASCII, undoes
  every one-letter roff font, removes only what has the shape of a tag in
  its first copy, and keeps a Markdown link's text in place (so a name cut
  by a link joins); names are folded like the text; a call matches only
  after a non-word character. A host that IDNA refuses is refused as
  `seed-host`, and a host is percent-decoded once. A declared directory
  seed (ending with `/`) is crawled under itself. A malformed link of a
  fetched page is a row, not the end of the fetch. Sentences end before any
  word, and each list item is a sentence. A pinned `corpus_age` under 14 is
  refused. The level-1 job installs Universal Ctags, so the names list is
  made with the real tool in CI. A wiki page whose name holds a control
  character (a tab, a line end) is refused as `blocked name`, since it
  would have written cells and rows into the record; no cell of the
  record may hold one, and C-S0 fails a line whose cell count is not the
  header's. A kept or deferred row with no recorded text fails C-S3 and
  is not counted by C-S7. A clone the size limit stops counts as the
  limit. Sentences do not end after `e.g.`, `etc.` or `v1.` when a
  lower-case word follows. The lint also checks what revision 3's lint
  took on trust: it makes each held row's text again from its recorded
  bytes with the recorded extractor (HTML and plain text always; a PDF
  only with the same Ghostscript version, else the text cannot be
  checked) and fails C-S1 when the recorded text differs, so a text
  written by hand with its digest updated no longer passes. A `tree:` row
  must name an admissible document of the baseline under the source
  directory (in the baseline, its content unchanged): the lint fails C-S2
  otherwise, and `verify --refetch` refuses the row. The wiki's
  `ls-remote` is read through a pipe bounded at 4 MB (more refuses the
  wiki as `size`), as the listing already is. C-S0 states what a kept
  row (held or deferred) is: the digests of its bytes, its text and its
  staged text (64 hexadecimal digits), its size and redacted count as
  numbers, an extractor and a licence the fetch writes, and its files; so
  no later rule skips a kept row, and C-S1 reads deferred rows, checks the
  size against the bytes and makes the licence again from the text. The
  HTML extractor is named with the Python minor version that ran it
  (`strip-html-1-py3.12`). A blocked row's locator is cleaned of control
  characters, so a malformed link holding one is a row, not the end of
  the fetch. A well-formed link holding a control character is a `blocked
  malformed-link` row too, and a URL that `http.client` refuses is blocked
  as `malformed-link` instead of ending the fetch (a page of the seed could
  stop the fetch that way since revision 2).
- `cc` driver, depth format 3, revision 3: the corpus of the intent
  author is filtered for the names of the code under study, and its
  candidate sentences are listed. `bin/cc-corpus.sh names PREFIX` writes
  `PREFIX-cc7/repro/names.txt` from Universal Ctags (`--options=NONE`; its
  exit code checked; C files with no tag refused). `filter PREFIX` replaces
  by `[redacted: <n> words]` each paragraph of a fetched text that holds a
  listed name with an underscore (also as the start of a longer word), a
  listed name followed by `(`, or a code shape (`#include`, a diff marker,
  `->`, `struct x *`, dense braces and semicolons). Names are matched on
  two folded copies of the paragraph, with and without its inline tags,
  which undo HTML entities, percent-encoding, compatibility and invisible
  characters, roff font escapes, Markdown links, escapes and marks. A
  title that holds a name is redacted; a document whose locator holds one
  is `quarantined name-in-locator`; one more than 20% redacted is
  `quarantined redacted`; the others wait for the screener as `quarantined
  unscreened`: nothing is staged yet. `candidates PREFIX` lists in
  `PREFIX-intent/candidates.tsv` the sentences that hold a word of a pinned
  list, and defers the documents past the budget (ranked by candidates per
  word). `bin/cc-lint.sh --corpus` gains C-S3 (no listed name in a filtered
  text, its title or its locator), C-S4 (the seeds are those of the
  generation commit and the tree; every kept row has one) and C-S7 (at
  least `corpus_min`, 100, candidate sentences that name the target, else
  the hold `corpus-thin`). The floor and the caps come from the manifest at
  the skill pin; an invalid or lower `CC_CORPUS_MIN` ends the lint with
  exit 2. `auto-wp.py --corpus-age DAYS` (at least 14). The wiki download
  is bounded: the top level listed without sizes and without a lazy fetch,
  at most 200 pages, each page read from git's pipe in chunks that stop at
  the size bound (a page of any size costs at most the bound in memory;
  the fetch of revision 2 read a page whole), every git call in its own
  process group with a deadline and a limit on the files it writes, the
  growth of the clone counted in the fetch budget, a server that ignores
  the no-blobs filter refused, git in C messages and with
  `GIT_CEILING_DIRECTORIES`. Hosts are
  compared after NFKC and IDNA, `cs.github.com` is denied, a directory
  seed is crawled under itself, and the filtered text of a document of
  unknown licence is not committed. The re-fetch record is keyed on the
  rows' ids, locators and digests.
- `cc` driver, depth format 3, revision 2: the corpus fetch (F2a of the
  format-3 plan). New in the overlay: `bin/cc-corpus.sh seeds|fetch PREFIX`
  and `verify PREFIX [--refetch]`, whose code (`bin/cc_f3_corpus.py`) runs
  through the loader of `bin/cc-lint.sh` and is read at the skill pin. No
  model is in it and no campaign agent selects a URL: the seeds are the
  declaration (`auto-wp.py --corpus-seed CLASS=URL`, format 3 only) and the
  pristine tree (the `W:` lines of the maintainer file's entries for the
  scope, and the URLs of the in-tree documents that name the target, with
  one level of links); a repository, a forge root or a denied site is
  refused before any request (`blocked seed-is-repository`, `blocked
  denied …`). Only with `auto-wp.py --target-public` does it fetch: each
  page or PDF as the newest web-archive snapshot before the cut-off (the
  date of the skill pin minus `CC_CORPUS_AGE` days, 14 by default), its crawl
  under the seed's path prefix, one level, and a project wiki linked from
  them as its `.wiki.git` at the last commit before the cut-off, the only
  git repository ever cloned. Every text is put in one normal form, with a
  `§<n>` anchor before each heading, and recorded in
  `PREFIX-intent/CORPUS.tsv` with its locator, digests, extractor and
  licence. `bin/cc-lint.sh --corpus PREFIX` checks rules C-S0 to C-S2 (the
  record, the digests and a recorded re-fetch, the locators and seeds); an
  archive other than the public one fails C-S2. This revision stages
  nothing: every fetched document is `quarantined unfiltered` until the leak
  filter and the screener exist. The scout is not built
  (`scout-unavailable`). What the fetch trusts is the pin: `target_public`
  and the declared seeds are read from the manifest at the skill pin, and
  `MAINTAINERS` only when it is the baseline's file; `CC_CORPUS_AGE` may
  only raise the pinned age; the lint computes the cut-off from the pin.
  Git runs with a neutral configuration (HTTPS only, no redirect, no
  credential, nothing of the user's or the system's), a wiki is resolved
  only on `github.com` and the pinned GitLab hosts and taken as a partial
  clone; the refusals match the canonical URL, on a longer deny-list; no
  HTTP redirect is followed but the archive's to an earlier capture; a
  deadline per document and a budget for the fetch; the type comes from the
  bytes. The tests' two seams (`CC_CORPUS_ARCHIVE`, `CC_CORPUS_FORGE`) are
  recorded and failed by C-S1 and C-S2; a PASS of `--corpus` remains the
  campaign's own statement, and the evidence of provenance is a re-fetch
  outside the campaign, which comes with the corpus approval.
  `toe.json` gains `depth_format_revision`, compared
  with the pin in a profile of format 3. The fixture `depth3` (a tree with a
  maintainer file and a corpus) is in the overlay. The CI job
  `format3-scope` now runs on every pull request and passes at once when
  `templates/depth3/` is untouched; the loader's comment says that
  `pin-moved` closes a history forged by a merge; the test of
  `format2_fixtures.py write` runs the command (review 3 of #156).
- `cc` driver, depth format 3, the switch (revision 1; format 3 is a deeper
  model: a fetched and screened corpus for the intent, an intent loop with
  its judges, and contract, tier and mutation rules, built over several
  changes). `auto-wp.py --depth-format 2|3`, under `--driver cc` only; **the
  default stays 2**. Format 3 is the new overlay `templates/depth3/`, laid
  over the base templates by `--depth-format 3` only: its markers
  (`depth-format` 3, `depth-format-3-revision` 1), its code `bin/cc_f3.py`,
  and forks of three base texts (a section of `barrier.md`, a row of the
  cleanroom `SKILL.md` file table, three hold rows of `cc.md`; fork files
  `*.f3.md` with the anchors `replace:`, `after:` and `after-row:`, tracked
  in `templates/depth3/FORKED.tsv`). A format-2 project (`cc`, `rmf`,
  `fips`) is generated from the base alone, with the same files, bytes,
  manifest and output as before, the four shared scripts excepted. Those
  (`cc-lint.sh`, `cc-actor.sh`, `cc-model-check.sh`, `cc-approve.sh`) gain
  one loader block, the same text in each, and three hook lines: the
  format-3 code is read at the skill pin, only when the pinned format is 3,
  and is handed one interface object; a test checks that it uses nothing
  else of the base program (a lint of awp's own code, not a boundary). The
  pin protects that module and the prompts, not the four scripts, which are
  work-tree files. Refused in every mode: a work-tree `bin/cc_f3*` that
  differs from the pin's (`module-changed`); a pin of format 3 without the
  module (`module-missing`); a `bin/cc_f3*` in a project of another format
  (`unexpected-module`); a format above 3 (`format-unsupported`); a history
  that holds format 3 whose skill pin is not its one root commit (`pin-moved`,
  so a forged history cannot move the pin to format 2); a script lacking a
  name of the interface (`api-missing`); and a project that shows a sign of
  format 3 where the pin cannot be read (`unverifiable`: a shallow clone, an
  export, a project inside another repository). `--depth-format 3` needs git
  and a repository of the project's own. At revision 1 no role is ready and
  the format is not complete: `--state` prints `depth-revision:`,
  `format-incomplete:` and `format-3:`, `--audit` fails `format-incomplete`
  (so no model is promoted), and `start` refuses every role. New level-1
  tests (`tests/test_depth3.py`) and fixtures that hold format 2: four
  generated format-2 projects (`cc`, `cc` with Rocq, `rmf`, `fips`) compared
  file by file with what the generator makes with `templates/depth3/`
  removed; the digests of the four scripts without the loader and hooks; and
  the golden outputs of 64 runs of the scripts (exit codes, both streams, a
  screener's stage). **A change that means to change one of the four scripts
  runs `python3 tests/format2_fixtures.py write` and says "changes format-2
  code" in its title.** A pull request of a branch `feat/depth-format-3-*`
  is also checked by the CI job `format3-scope` (`tests/format3-scope.sh`):
  it touches no base template outside `templates/depth3/` but the four
  scripts. New `cc` projects become format 3 by default (decided 2027-01-01)
  in a later change, once format 3 is complete.
- `bin/create-multipass-instance.sh --ssh-key FILE` (repeatable): the VM
  authorizes only the public keys named, instead of every `~/.ssh/*.pub`, so a
  VM created for a supervisor's role keys never trusts a personal key. A
  private key, an unreadable file, a file with more than one key line, a
  control character or anything that is not an OpenSSH public key is refused;
  the repository copy uses the private key beside a `.pub` when there is one.
  Every authorized key, `~/.ssh/*.pub` included, is now written to cloud-init
  as a quoted YAML scalar, so a key comment such as `x: y` stays text.
### Changed

- `cc` driver, agent-simulated `H9.<n>` rows (part A of the atlas's CP1, on
  the user's decisions of 2026-12-30 and 2027-01-01): an `H9.<n>` row
  `DECIDED` with `By` `agent-simulated`, written by the bench from outside
  the campaign in the form `<word> (agent-simulated)`, is recognised as
  decided by every text a campaign reads on who decides such a row (`cc.md`
  at its four places, the simulated AO's paragraph and phase 5,
  `decisions.md`, `barrier.md`, `cleanroom-sl`, `cc-eal7`,
  `model-acsl-monitoring`, the two model-authoring references,
  `report-format.md`). No session of the campaign writes or changes one,
  `cc-approve.sh` sets none, and it lifts no cap: the bench's `row-gone` keeps
  ADV_SPM.1, printed `row-gone(agent-simulated)` in the `differs:` part,
  until a person's `row-gone`. The word is a label, not provenance.
  `decisions.md` carries the fixed line `atlas-CP1-A: agent-simulated H9 rows
  are recognised`, by which the atlas recognises the change. The lint prints
  an `INFO C-C17` line for such a row (not on a stale one), fails an outcome
  with free text, and marks the outcome in `differs:`.
- `cc-lint.sh`: an `agent-simulated` signature is a person's on no row but
  `H2` (the simulated AO, capped), `H6` (the bench AO's `push`, as the push
  guard always took it) and an `H9.<n>` row: on `H1`, `H3.<n>`, `H4`, `H5`,
  `H7`, `H8` and `H10.<n>` C-C17 fails it, an `H10.<n>` `accepted` with it is
  not current (no person-only trust row or configuration requirement rests on
  it), and no cap of `H3.<n>`, `H5` or `H8` lifts on it.

- `bin/time-loop-watchdog.py`: each wake is `opencode run --standalone` (a
  private server), so a wake never goes through opencode's managed background
  service, which keeps the config it started with.
- `frama-c-internals` skill, "Persist source patches": a campaign never writes
  in `frama-c-patches/`, an input of the gates (`bin/fetch-sources.sh` applies
  it, `bin/framac-identity.sh` digests it). A new or changed patch goes to
  `frama-c-patches.proposed/` at the project root, laid out the same way; a
  person promotes it (moves it into `frama-c-patches/`, updates the README
  table and `apply.sh`, rebuilds, re-pins where a supervisor pins the gate
  inputs; for an in-project build after removing `framac-src/`, with
  `frama-c-sdk` through auto-wp's own patch set and a new SDK; then the new
  `tool_identity` and every banked log run again). Until then the unit it
  would unblock keeps its verdict. The skill says how to try a proposed patch
  on a separate tree (the release archive, `bin/fetch-sources.sh
  --patch-tree`, the stamp removed, `git apply` with
  `GIT_CEILING_DIRECTORIES="$(dirname "$(pwd -P)")"`, then `git apply --check
  --reverse`), that no verdict rests on it, and that `framac-src/` itself is
  never edited. `frama-c-patches/README.md` states the rule, and its by-hand
  apply uses `pwd -P` and checks each patch reverses.
- `bin/preflight.sh` P8 and P9: the remedies no longer tell the reader to run
  `git checkout -- .workshop/autowp.yaml` or to edit the definition; a person
  restores or edits the workshop definition, and the campaign never edits or
  checks out `.workshop/`.
- `bin/cc-lint.sh`, inputs never written: `--overlay` on a directory with
  none of its three ledgers, and `PREFIX-cc7` (`--phase R|E` too) with none of
  the files of phases R and E and empty directories, run no rule and print
  `NOT-YET-WRITTEN <what>` and `CC-LINT NOT-YET-WRITTEN`, exit 3, in place of
  `FAIL C-V0`/`FAIL C-C0 missing`. `--audit PREFIX` with no
  `PREFIX-formal/AUDIT.md` prints `audit: not yet written`, exit 3, in place
  of `mismatch … has no head`. `--state` prints `overlay: none` until a
  ledger exists. Exit 3 is no pass and no violation. "Never written" means in
  the tree and at `HEAD`: a file `HEAD` has and the tree lacks, and a partly
  written input, are still a FAIL.
- `bin/cc-lint.sh`, standing hold: `toe.json` `hold` must list a
  `BARRIER-HOLD` while the barrier gate shows the hold `intent-unreviewed`
  (C-B5) or `outline-rejected` (C-C0, C-V8, `--state` `profile:
  INCONSISTENT`); `hold: []` beside such a hold read as no hold. A run that
  ends at the hold stores it before it ends.
- `bin/cc-lint.sh --overlay`: more than 20 WARN lines of C-V10 or of C-V11
  print as the first 20 and one count line, so they no longer push the FAIL
  lines out of a capped record; `CC_LINT_ALL_WARN=1` prints them all. FAIL
  lines are never shortened.
- `/cc`, the hold `intent-unreviewed`: its `needs` text names the AO of an
  unattended run beside the person's row, and the handoff note, `toe.json`
  `hold` and the report are rewritten once the hold lifts.

### Fixed

- `bin/ledger`: in a project (the current directory, the project root
  above it, found by its `config/auto-wp.json`, or `AUTOWP_PROJECT_DIR`)
  with no campaign ledger yet, it prints `not yet written: ...` and exits 0
  instead of 2, so a campaign still in set-up shows no FAIL. An empty ledger
  reads the same, whether found or named with `--file` or `LEDGER_FILE`.
  Still exit 2: no project root where it looked (a wrong directory), and a
  named file that does not exist or cannot be read. Run from a subdirectory
  of the project, it finds the ledger at the project root. `-c vo#` names
  the second column as `sa#` does, and the header line shows the file's own
  cell for it (`SA#`, or `VO#` under fips).
- `bin/check-delivery`: a delivery counts only when its report was added or
  changed by a commit whose subject names the cycle, the same rule for one
  report, for each of several and under `--dir <unit>` (which now also
  requires the unit's report to be headed with the cycle). Before, any
  commit naming the cycle was enough, and with several reports only the
  newest by mtime was checked. With several reports headed with the cycle
  (parallel threads), every one is checked, fail-closed: each must be
  non-trivial, have non-empty logs and be committed, or the line reads
  `c<n> NOT-DELIVERED k/m`, names each failed report and why, and exits 1;
  `-v` lists every report. All the commits whose subject names the cycle
  are read, in one `git log` pass over the branches and HEAD (not the stash
  or other refs), however many there are; a commit body that mentions the
  cycle does not count. A subject names cycle 3 through the token `c3`
  anywhere in it, in any case, outside a longer word or number (`c3: ...`,
  `[c3] ...`, `rmf: c3 proved`, `time-loop X c3: ...`), or through
  `cycle 3` (`cc: cycle 3`); before, `c3` counted only at the start.
  `c03`, `cycle-3` and `cycles 3-4` do not name cycle 3, and a range or a
  list names only the ids written in it (`c12-c14:` names c12 and c14,
  not c13). A path that is not UTF-8 in a cycle commit is read instead of
  crashing the tool, and a git failure reads `commit UNREAD | git failed
  ...` instead of "no commit naming" the cycle. `--dir <name>` under C
  means `units/<name>`, and takes the unit's `REPORT*.md` as the
  cycle-wide search does. The commit check compares paths: a report
  rewritten after its commit still counts as committed. The cycle's letter suffix is part of its id on both
  sides: `c1b` takes neither a report headed `c1` nor a `c1:` commit, `c1`
  no longer takes a `c1b:` commit, and `c1/1b: ...` names both. A report
  of a suffixed cycle must now be headed with the suffixed id (`# c191b
  ...`): one headed `# c191 (b)` or `# Cycle 191-b` is MISSING. Commit
  files are read NUL-separated (non-ASCII paths) and a merge commit against
  its first parent.
- `time-loop` (C, Rust, both READMEs): `--dir` on a fresh launch is
  documented (a new campaign, scoped from its first cycle); the skills'
  `check-delivery` gate says how parallel threads are checked and that one
  thread is gated with `--dir <unit>`.
- `time-loop` (C, Rust), `docs/glossary.md`, `crosswalk-generation.md`:
  under the `fips` driver the pinned `verdicts.tsv` header's second column
  is `VO#`, as `bin/crosswalk-gen.sh` reads it (an `SA#` header failed every
  PROVED `fips-ledger.tsv` cell); a campaign started with `SA#` renames that
  cell once. `bin/crosswalk-gen.sh` names a header without its key column in
  its warnings and in the FAITHFULNESS FAIL it causes.
- `sl_disjointness_check.py` (the three copies): the rationale barrier
  check tests that a bound id is declared before it reads its type, instead
  of the loosened `src.get(s, {})` lookup left from outside #153. Since #157
  an undeclared or untyped id is already a `REF` and a `D2` FAIL, so the
  output is unchanged on every input; the check can no longer read as a
  silent skip.
- `sl_disjointness_check.py` (the three copies): a bound on a source id that
  the registry does not declare is reported as the `REF` finding it is, and
  the other checks still run. It ended in a `KeyError` traceback before the
  report was printed.
- `sl_disjointness_check.py` (the three copies), the checks #153 left
  skipping: an undeclared source id, or a declared source with no `type` or
  a type outside the schema's enum, is now a reported `FAIL` naming the id,
  and the checker exits 1. Since #153 the rationale-barrier check (`D2`)
  skipped such a bound and reported the actor's barriers as consistent, and a
  source with an unknown type string passed every check; a source with no
  `type` still ended in a `KeyError` traceback. The registry is now checked
  first (`REF`: no string id, a duplicate id, no or an unknown type), the
  `D2` rationale check fails for a bound it cannot classify, and the
  cross-loop mode reports a shared id with no known type, naming the
  registry that lacks it, and a monitor bound on an undeclared id; in the two
  common copies a monitor-side shared id with no type had also ended in a
  `KeyError` there. No check indexes a source's `type` without first checking
  it is there. The selftest gains an unregistered loop and an untyped
  cross-loop pair; new level-1 tests cover the three copies and check that
  they agree (the two common copies byte for byte, the registry and
  single-loop checks of the older rust copy by source text).
- `no_ceiling_gate.py` (both copies): a ceiling claim whose `twin_verdict` is
  `"no-twin"`, null, missing or any value but `"fails"` is a `REJECT`. Only
  `"proves"` was rejected, so a claim with no non-proving twin passed once
  attested. The Coq verdict was already checked this way.
- `bin/found-issues-lint.sh`, the 500-commit cap on the manifest walk:
  only commits that change `config/auto-wp.json` count (`--full-history
  --simplify-merges`), so a campaign that merges an upstream with no
  `config/` many times is no longer made strict by those merges; a merge
  whose manifest differs from every parent still counts and is read. The
  INFO line reads `more than 500 commits change the manifest`, and the
  header says the cap applies under any driver, `cc` included.
- `bin/found-issues-lint.sh` is strict under `fips` and `rmf` (C, and the
  Rust time-loop) too, not only `cc`: a ledger born under
  `found-issues-format.md` (the oldest commit that added the file holds the
  format file, or no commit holds the file yet and the format file is
  installed) fails, and blocks the push, on per-cycle sections with no
  `FI-<n>` heading, on an FI with no Index and on a follow-up heading. A run
  of `openssl-fips4-2` wrote such a ledger and the checkpoint gate only
  warned. The birth follows renames from another `*-found-issues.md`, not
  copies; a format file installed but never committed counts as present; a
  manifest with no usable `driver` is `rmf`. A manifest of
  `auto_wp_version` 0.12 or later (every such project was generated with
  the format) is strict whatever its history says. Under an older manifest,
  a ledger committed before a committed format file, or whose birth is not
  known (outside a repository, at the boundary of a shallow clone), keeps
  the warnings; an old ledger never committed, first committed with or
  after the format file, committed before a format file installed and never
  committed, deleted and restored in a later commit, or renamed and
  rewritten in one commit, fails like a new one.
  `fips.md`, `rmf.md`, the Rust time-loop and `found-issues-format.md` say
  so.
- Follow-up: `bin/found-issues-lint.sh` takes the highest `auto_wp_version`
  of the work tree's `config/auto-wp.json` and of every commit of HEAD's
  history that held it at its path (`--full-history`; no `--follow`, which
  follows copies; more than 500 such commits is strict), so a
  version lowered or removed once a commit holds a higher one (a project
  regenerated at 0.12, a manifest deleted and re-added, a merge that took an
  older manifest), with the format file deleted or not, no longer silences
  the lint; `driver` is `cc` only if the work tree and every committed
  manifest say so. A version part has nine digits at most (a longer one
  crashed the lint). Its header states that `config/` and `bin/` are trusted
  inputs; a version lowered before `config/` is first committed, and a
  shallow clone whose boundary is above the lowering commit, stay for a
  monitor outside the project. The lint prints one `INFO strict: <why>` or
  `INFO lenient: <why>` line, the rule that decided. `found-issues-format.md` says
  that an old findings file carried into a project regenerated with awp 0.12
  or later is checked strictly and fails if it lacks `FI-<n>` sections.
- `frama-c-internals` skill: the dev-build `frama-c` for an overlay's
  `verify.sh` goes in a directory of your own, put first on `PATH` for that
  run only (was "PATH-shim a `frama-c`, under its own name").
- The time-loop skills with no remote: an `rmf` or `fips` campaign whose
  repository has no `origin` commits every cycle and skips the push, recorded
  once as `push=none (no remote)` in `time-loop.state`, instead of failing the
  push every cycle. The checkpoint is the local commit, as under `cc`.
- `time-loop.state` pins a `terminus=<epoch>` line, appended once when the
  true terminus is reached (after Gate T), never at a pause, so a reader tells
  a finished campaign from a paused one without parsing prose.
- The fips compliance dossier says "paused at the deadline" only once the
  last `deadline=` has passed; before it, "interim, in progress", with the
  deadline.
- Follow-up: a `terminus=` line counts once per budget (one before the last
  `deadline=` line is void); with no remote, Gates R and ND still run before
  the commit; a push that fails with `origin` set is an error, never
  `push=none`; a bare `/fips` run's dossier says "interim, in progress".
- `bin/check-delivery` finds the commit of a cycle whose subject ends with
  the cycle number, as `cc-cycle.md` mandates (`cc: cycle <n>`). The pattern
  `cycle <n>[^0-9]` needed a character after the number, so every such
  cycle was reported `commit MISSING`; it is now `cycle <n>([^0-9]|$)`, and
  `cycle 1940` still does not count for cycle 194.

- `cc` under OpenCode with an OpenRouter route: `bin/cc-actor.sh` passes
  the `OPENROUTER_` variables to its code-blind sessions, like the other
  provider prefixes, and records `OPENROUTER_API_KEY` as `credential:
  env-key`. Before, every such session lost the key.

- No Python bytecode in the project: the time-loop skills and commands run
  the watchdog with `python3 -B`, the watchdog runs its worker with `-B` and
  its `opencode run` wakes with `PYTHONDONTWRITEBYTECODE=1`, and every
  harness's `setup-base` sets `PYTHONDONTWRITEBYTECODE=1` for logins and
  shells (`templates/common/harness/no-bytecode.sh`). A
  `bin/__pycache__/time-loop-watchdog.cpython-314.pyc` had failed a gate that
  hashes `bin/` as tampered.
- The OpenCode watchdog's expected model: with no `--expect-model` it is the
  model OpenCode's config gives the `build` agent (`agents.build.model` (or
  `agent.build.model`), else `model`; global, `$OPENCODE_CONFIG`, then the
  project's `opencode.json` and `.opencode/opencode.json`), no longer always
  the local `qwen3.8:27b-mlx`. A banner that drops the `provider/` segment
  (`deepseek/deepseek-v4.1-flash` for `openrouter/deepseek/deepseek-v4.1-flash`)
  matches, and `start` prints the model and its source. The skills say never
  to pass a model read in a banner: a cloud campaign had pinned the check to
  the free fallback it saw.

## [0.12.0] - 2026-12-30

The first release published by its own workflow, with installers for
Windows 11, macOS and Linux (`design/easy-install.md`).

### Level-3 run

Recorded at the maintainer's decision while the campaign is still running
(2026-12-30T13:36Z); its final result is not part of this release.

- **Test:** `/awp-test openssl-slhdsa cc --host=win --model-language=lean
  --framac-sdk=store`, run `2026-12-30-openssl-slhdsa-cc` of the bench
  `sl-awp-test`: a `cc` campaign (`/time-loop` driving `/cc`) on OpenSSL
  `crypto/slh_dsa`, harness `claude`, campaign model `claude-sonnet-5-5`,
  model language Lean, 48 h (deadline 2027-01-01T13:07Z).
- **Commit:** generated from `53cc130` (#129). The commit of `v0.12.0`
  differs from it only in documentation, `CHANGELOG.md`, these notes,
  `tests/test_docs.py` and one error message of `install/install.ps1.in`.
- **Host and platform:** Windows 11 on x86-64, one WSL2 Ubuntu 26.04 distro.
  Frama-C SDK from the Store, `frama-c-sdk` `latest/edge` revision 33
  (34.0), patch stamp `1cea10cadfa1`, equal to the project's digest.
- **Result so far:** stand-up checks TS-1 to TS-13 passed (TS-5 identity
  included); the campaign line was typed at 13:07Z; the architecture was
  approved by the simulated AO (`cc-approve.sh --as-agent-simulated`,
  after one revision) and the campaign lifted `intent-unreviewed`; the
  system model passed its session and its audit, and contract authoring
  was under way (cycle 7: model-author-4 gates PASS, the model auditor
  asked for a fifth pass). Gates at 13:36Z: barrier, baseline and identity
  PASS; overlay, eval and readiness not yet met. **Campaign result:
  pending.**

### Added

- The simulated AO (`design/intent-approval-gate.md` §6, decided by the
  user on 2026-12-30): `bin/cc-approve.sh PREFIX intent-unreviewed
  --as-agent-simulated`, run from outside the campaign by an agent the
  person instructed, asks nothing, runs the digest and staleness checks of
  the person's path, writes the gate's `ROW` line as `human:agent-simulated`
  and sets `H2` `DECIDED` by `agent-simulated`. The gate passes and prints
  `INFO C-B5 architecture: approved by a simulated AO …`; the `/cc`
  coordinator takes it as such and reports it as agent-simulated; cap `H2`
  (`R-INTENT`) stays active (C-C17 warns) until a person's run of the script
  replaces it. Intent only: no outline, `H9.<n>`, `H6` or sign-off. For the
  intent, the interactive path no longer accepts `agent-simulated` as a name
  (the flag writes it); the outline's interactive path still does.
- Installers, published with every release (`design/easy-install.md`):
  `install.sh` for Linux, macOS and a WSL distro, and `install.ps1` for
  Windows 11, rendered from `install/*.in` with the release's tag, commit
  and the sha256 of its source archive `awp-<version>.tar.gz`, which they
  check before extracting it to `~/awp`. On Linux they run the new
  `bin/setup-linux.sh` (LXD 6, `lxd init`, the `lxd` group, Workshop,
  poppler-utils, the git identity; the README's Linux route now calls it
  too); in WSL, `bin/setup-wsl.sh`; on macOS they install Multipass (its
  cask, or its signed package checked with `pkgutil` and `spctl`), run
  `bin/create-multipass-instance.sh` and wait for the VM's setup.
  `install.ps1` enables WSL by elevating only `wsl.exe --install
  --no-distribution`, installs the distro and runs `install.sh --wsl` in it
  after checking its sha256; `-KeepAwake` and `-NoIdleShutdown` are
  opt-in. They are idempotent, never overwrite a clone or a newer install,
  have `--dry-run`, `--project`, `--uninstall` and documented exit codes.
  awp now offers a piped installer for itself: the README's quick start
  shows, per platform, the one-line install of the pinned tag (`curl -fsSL
  … | bash`, `irm … | iex`), and links to the new `docs/manual.md`, which
  shows how to download the same installer with `SHA256SUMS`, check it,
  read it and run the file, and every step by hand (design Q1).
- `.github/workflows/release.yml`: a pushed tag `v<VERSION>` (or
  `v<VERSION>-rc<N>`, a pre-release) is checked, tested, built, attested
  and published by the workflow, as a draft first, in the protected
  environment `publish`; its actions are pinned by commit id.
  `.github/workflows/installers.yml` runs the installers on GitHub's
  Ubuntu, Debian, Fedora, Arch, macOS and Windows runners. `CONTRIBUTING.md`
  says how a release is made; `SECURITY.md` supports the latest release and
  `main`, and says what the installers check and what that is worth.

- Windows 11, through WSL2 (`design/auto-wp.md` 3.4 item 2A).
  `bin/setup-wsl.sh` prepares an Ubuntu distro for way A: LXD 6, Workshop,
  poppler-utils, and no access to the Windows drives and programs
  (`--keep-windows-access` keeps it). `docs/usage.md` says how to keep the PC
  and WSL running during a campaign. The quick start of the README has one
  section each for Windows 11, Mac OS X and Linux. A generated C project was
  launched on WSL2 and proved a small file; no campaign has been run there.
- `bin/download-sdk-from-github.sh --grep PATTERN` downloads only the
  artifacts of the run whose name matches PATTERN, a regular expression
  (`--grep frama-c`, `--grep=PATTERN`, before or after RUN_ID; `logs-*` stay
  skipped); without a match it lists the run's SDK artifacts and exits 1.
  `--help` (`-h`) prints the header comment of the script, without a token
  or the network. A usage error (an unknown option, a missing PATTERN, a
  second RUN_ID) exits 2. The `logs-*` filter no longer needs `grep -P`.
  Test `tests/test_download_sdk.py` (offline, stubbed `curl`).
- The dialect of the build (`design/build-dialect.md`). `bin/framac-dialect.sh`
  records the compilation database of the scope
  (`PREFIX-acsl/dialect-db.json`), classifies every argument with the shipped
  table `frama-c-launch/references/dialect-flags.tsv` (reasons and sources in
  `dialect-flags.md`), writes the record `PREFIX-acsl/dialect.tsv` (the
  effective setting per family, last spelling wins), the generated machdeps
  `PREFIX-acsl/machdep/<digest>.yaml` and the `-machdep`, `-enums` and `-std`
  of each row of `pp-args.tsv`; `--probe` runs the unit's own compiler on the
  build's exact command and fails a unit whose record or machdep differs from
  its answers (`dialect-probe.tsv`, bound by the compiler's path, its
  `--version` digest and a digest per row; the `toe.json` gate
  `dialect-probe`; it refuses an environment that changes the compiler, such
  as `CCC_OVERRIDE_OPTIONS` or `CPATH`, and runs each command in a bwrap
  sandbox without network and with the build tree read-only, failing on any
  write; under the cc driver it refuses to run without bwrap), `--wraps` lists the overflow guards a function's ISO run
  left open. Rules C-V16 (the record recomputed, every banked record follows
  it, no `unknown` flag, failed probe or carved-out unit, header functions,
  `tcb.tsv` rows about a dialect flag of kind `compiler`) and C-V17 (the list
  of wraps and its dispositions) of `bin/cc-lint.sh --overlay`; `--state`
  prints `dialect:` and `dialect-flags:`, and `toe.json` has the computed key
  `dialect_flags`. Wrap mode (`-no-warn-signed-overflow` per function) is
  implemented and reserved: it waits for a person's acceptance
  (`WRAP_MODE_RESERVED`), so every function stays in ISO mode in version 1.
  Frama-C patch 0018 adds the RTE option `-rte-signed-div-guard`, which keeps
  the guard of `INT_MIN / -1` under `-no-warn-signed-overflow`; SDK tests
  `dialect-16` to `dialect-22`. The parse oracle of `framac-onboard.sh` splits
  a `command` by the shell's word rules.

- The proposals of step 3 (`design/step3-decisions.md`). A row `H10.<n>`
  of `DECISIONS.md` (class `trust` or `configuration`, never `ASSUMED`,
  decided by a person only) with its sheet
  `PREFIX-acsl/decisions/H10.<n>.md` in a fixed form is how step 3 asks for
  what the loop may not take. `tcb.tsv` has five person-only kinds
  (`compiler`, `allocator`, `toolchain`, `binding`, `configuration`; the
  two new words in C-V1 and in `tcb-check.py` T0); rule C-V12 now covers
  every one: a row needs a current proposal of its class whose `Statement`
  is its statement, a `reducibility` of the kind (`IRREDUCIBLE` exactly
  when the sheet says `nothing:`), and the kinds `allocator` and
  `toolchain` stay reserved (`TOOLCHAIN_RESERVED`, Q8); tests (b) to (f):
  an object of a proposal is of its class's kinds, no loop-writable row
  holds a sheet's `Statement`, no `// tcb:` citation names the object of a
  proposal of which no row is current, a `waits: H10.<n>` verdict row is
  `RESIDUE(B)` over `OPEN` rows, and every annotation block that cites an
  accepted row is the sheet's `acsl` block. C-C17 checks the sheet of every
  class, `Evidence`, `Blocks` (computed while `PENDING`, frozen after), one
  open row per object, no digest of a rejected row, a narrower request
  unless the person wrote `narrower`, and `Resembles: H10.<m>`; a stale
  `H10.<n>` is listed by `--state` and `SOFT-RESIDUAL.md` §C.
  `bin/cc-lint.sh --proposals PREFIX [--statement H10.<n>]` prints what
  each proposal blocks, computed from `verdicts.tsv`; `--state` prints a
  `proposal H10.<n>:` line per sheet and the count. `--delta` reports a
  row of `tcb.tsv` whose kind or statement is rewritten, names a
  person-only row only by its current proposal, and prints
  `changed-decision <id> UNNAMED` for a decided `H#` row, or a decided
  sheet's `Statement` or `Blocks`, edited since the last commit. C-V10 to
  C-V15 and C-V19 no longer read `probes/` or `decisions/`. The skeleton's
  `proposals/` layout gains an accepted `trust` proposal; law §7 of
  `.kb/cc-corpus.md`.
- The mask partition for WP's `cbits` theory, and the rule for adding a
  toolchain lemma (`design/wp-cbits-mask-partition.md`). `cbits.mlw.patch`
  adds `land_lor_partition` (`a + b = -1 -> lor (land a x) (land b x) = x`)
  and `land_lor_partition_u32`, `_u64` (the C form, masks converted to 32
  or 64 bits), each proved over Coq's `Z` in a `_Z.v` file;
  `land_to_uint32_mask_Z.v` states its axiom's generated statement, so the
  last unproved axiom of the patch set is proved over `Z`. The README of
  `wp-cbits-bound-lemmas/` has the *Admission* rule (a *realised* proof is
  one `apply` of a `Zbits` theorem, every other proof is *proved over
  `Z`*), the axiom table and the translation table
  (`z-translation.tsv`). `zcheck-gen.py` generates from an axiom the
  statement its `_Z` lemma must have (Why3's `mod`, `div` and any symbol
  without a reviewed table row are refused) and the check file in which
  Coq compares the two. `coqwp-gate.sh --tier1 <coqwp dir> <patch dir>`
  reads the axioms from the patch (each has one entry, `BACK` or `ZFORM`),
  checks the shape of a realised proof with comments removed, and runs on
  the patched tree in `fetch-sources.sh` before the stamp (no stamp when it
  fails). `framac-identity.sh` and `apply.sh` look for every axiom of the
  patch (`apply.sh` refuses a share with only part of them), the SDK build
  also greps `land_lor_partition_u64`. SDK tests: `cbits-z-proofs` (the
  switch's `coqc`, output read whole, `coqchk -o` over the standard library
  too; an `Admitted` copy and eleven bypass fixtures under
  `cases/zcheck/`), the reproducer `partition.c` by Alt-Ergo alone and Z3
  alone, the negatives `partition_neg.c`, the campaign's lemma recorded,
  and `coq-cbits-abstract` (in WP's Coq file `land` and `lor` are
  `Parameter`s). The skills say what a campaign does with a missing bit
  fact (`bitwise-smt-trail.md`; `frama-c-monitoring`'s classification):
  no Coq route through WP, no `toolchain` proposal, the goal stays open
  until the SDK carries the lemma. Level-1 tests of the gate, the
  generator, the README tables and the probes; with `CC_TEST_COQ` (a Coq
  8.20.1), the Coq checks themselves. The patch's axioms are read as Why3
  reads them (any other declaration added is refused). The `compared`
  and `reviewed` cells are signed by a maintainer listed in
  `wp-cbits-bound-lemmas/SIGNERS`; the gate, `fetch-sources.sh` and
  `cbits-z-proofs` accept only `<login> <date>` with the login in that
  file and a real date not after today, and refuse `PENDING-PERSON`. The patch is read whole (text before its header is refused) and
  the gate checks that the patched `cbits.mlw` is what the hunks read and
  GNU `patch` both make of the stock file, whose sha256 is pinned
  (`cbits.mlw.stock.sha256`); control characters other than tab, LF and
  CR are refused in the patch. The WP checks of the
  reproducer, the negatives and the campaign form, the run on stock 34.0
  and the comparison on the corpus are still to do.

- Configuration requirements (`design/configuration-requirements.md`): who
  may say that a runtime value is out of scope. The register of
  configuration objects `PREFIX-acsl/configuration.tsv` (written in the
  Phase-0 audit; `build` or `runtime`, the operator's `set_by` name, the
  `where` line, the `evaluated` cell, `all` by default). Rule C-V19 of
  `bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal` (FAIL): the
  register's own checks; every clause that restricts a runtime object
  (`requires`, `invariant`, `global`, `type`, `axiom`, `lemma`, `admit`, and
  any clause of an assumed contract, which names every runtime object of
  its function), through `predicate`, `logic` and macro texts, cites a row
  of kind `configuration` of that object's `evaluated` cell, named in the
  `tcb` cell of the banked rows whose text holds it and covering them; an
  `assumes` on a switch needs `complete behaviors` and prints `INFO C-V19
  … behaviours on <object>`; no `-main` and no `-D` of a runtime object. A
  campaign without a register gets `WARN C-V19 no configuration register`,
  a FAIL once a configuration row or proposal exists. By the maintainer's
  rulings on implementation review 1, C-V19 reads the clauses and the build
  objects in the verified print of each banked run (`<log>.print.c`, bound
  by its `cc-out:` digest; a banked row without one fails), binds a printed
  clause to the citations of the files read by its owner (a function, a
  body, a global name), decides on the printed first word with positive
  lists of proved words, makes a restricting statement annotation name the
  runtime objects of its body, and makes coverage transitive (a row whose
  proof rests, through its callees, on a clause citing a configuration row
  names it and is covered by it); the source scan is an early WARN, and
  `--state` reads the rule. By implementation review 2: `terminates`
  restricts; ghost code in a body that is not plain or reads a switch
  restricts; a run that selects goals is read by what it selects (below);
  casts are told from calls through a pointer (which widen the
  reach, with an INFO line naming the expression; a `calls` annotation is
  the exit); a declarator that cannot be named fails; citations under
  `probes/` and `decisions/` bind no banked clause; an INFO line per bound
  clause; a WARN for a callee with an assumed `\false` or an `admit` called
  by a function that reads a switch (Gate Φ check 3, seed `dead-branch`). By
  implementation review 3: `calls` is proved; a goal selection keeps the
  proved lists for the functions, behaviours and properties it selects (a
  clause it leaves out restricts, and the line names the exit); a
  `terminates` other than `\true` names the body's objects; the WARN one
  call away reads constant-false `ensures` and ghost loops; seed
  `ghost-branch`. By implementation reviews 4 and 5: under a goal
  selection the proved lists hold only for the functions `-wp-fct` or
  `-wp-skip-fct` selects by name (a function left out proves nothing, its
  termination and the preconditions of its calls included: a row whose
  reach holds one fails once any function of the reach reads a runtime
  object); any
  `-wp-prop` or `-wp-bhv` run proves nothing for C-V19; a `no_wp` label,
  function or behaviour anywhere in the print makes it all restrict;
  `allocates`, `frees` and their `loop` forms restrict; the constant-false
  reading is a bounded evaluator that chains comparisons as ACSL does. The kind
  `configuration` of `tcb.tsv` (C-V1, `tcb-check.py`), and the part of
  rule C-V12 of `design/step3-decisions.md` that it needs: in depth format
  1 and legacy a current `H10.<n>` of class `configuration` whose sheet's
  `Statement` is the row's statement; in depth format 2 only the form `I<k>
  (A<n>): the operator keeps …` of an assumption of the approved intent.
  C-C17 reads the `H10.<n>` rows of class `configuration` (the outcomes
  `accepted`, `rejected property-stands`, `rejected intent-corrected`;
  `accepted` refused in depth format 2, Q7 decided; an `L#` row on a gap
  that names an undecided `H10.<n>` fails). New rule C-C24 (phase E):
  `PREFIX-cc7/environment-requirements.tsv` is what the ledgers give, and
  the ST states each line under `Security objectives for the operational
  environment` by its id and its `set_by` name. Gate Φ gains five checks and
  `phi-canary.py` twelve seed classes with two controls. The skeleton gains
  `proposals/` (a pending configuration proposal). K5 is split into
  build-time and runtime.
- `bin/found-issues-lint.sh FILE [--since <rev>]` (common, so Rust
  projects get it too; register key `templates/c/commands/cc.md
  found-issues-format` of the dqlite bench), the lint of
  `found-issues-format.md`. It fails a file without the status legend
  (block 0 of `framac-gen-report.sh --lint`, moved), a number defined
  twice or a gap in the numbers, an `FI-<n>` with no `Status:` word
  (CANDIDATE, CONFIRMED, REFUTED), an Index that differs from the sections,
  a follow-up heading of no finding and, with `--since`, a number of
  `<rev>` that is gone or retitled, or the file removed. It warns on a
  follow-up heading, on sections that are no finding, legend, Index or
  positive result (run 5's per-cycle sections, with or without findings
  beside them), and on a missing Index once there is an `FI-<n>`, and fails them in a
  `cc` campaign whose skill pin holds the format file (outside a
  repository or in a shallow clone: whose `toe.json` has a `depth_format`
  and whose skill holds the file); rmf, fips, ebios and Rust keep the
  warnings. A ledger of positive results only passes; no file yet passes;
  with no commit yet, `--since` compares nothing; a `--since` rev that does
  not resolve while HEAD does (no upstream: a first push, or one without
  `-u`) compares with the file's whole history, every number any commit
  defined under its first title. Its messages quote `FI-<n>` ids and line numbers
  only. New rule C-C23 of `bin/cc-lint.sh PREFIX-cc7` runs it on
  `PREFIX-found-issues.md` (a canary row in `CANARIES.md`). C-C23 accepts
  a `CANDIDATE`; `LOOP-DONE` asks that one be routed or named as a
  residual, which the coordinator states. The example
  `openssl-4.1.0-analysis-found-issues.md` is migrated by targeted edits
  (the legend, a Status word on every FI, saying where it was read from,
  and `CANDIDATE` for the policy-conditional FI-15, an Index); its addenda
  stay, as warnings. The dossier generated from it
  (`openssl-4.1.0-fips-compliance/`, "do not hand-edit") is not
  regenerated: its generator is not shipped with the example, so the
  dossier still shows the ledger as it was.

- A stated format for the findings ledger, `PREFIX-found-issues.md`
  (register key `templates/c/commands/cc.md found-issues-format` of the
  dqlite bench: run 5 wrote free-form per-cycle sections with no legend,
  so Gate ND's `grep -c '^## FI-'` count was always 0):
  `sl-monitoring-sl/references/found-issues-format.md`, also in the Rust
  layer, which replaces that skill whole. It extends the status legend of
  `campaign-close.md`: the legend, then an Index (`FI`, status, where,
  first and last cycle), then one `## FI-<n> — <title>` (or `## FI-<n>:
  <title>`) section per finding, numbered once in first-found order and
  never renumbered, with a `Status:` word (CANDIDATE, CONFIRMED, REFUTED)
  and a History a later cycle extends by a targeted `Edit`; an addendum
  section is the legacy form, and the positive results keep their sections
  under their legend status. `cc.md` (the files table, phase 3, the
  `evidence` of a catalogue row, `PREFIX-found-issues.md#FI-<n>`, and
  `LOOP-DONE`: an `FI-<n>` still `CANDIDATE` is routed or named as a
  residual), `rmf.md`, `fips.md`, `ebios.md`, `campaign-close.md`,
  `overlay-ledgers.md`, `compliance-dossier.md`, the glossary, Gate ND
  (the source of the FI count) and the Rust time-loop cite it.

- `--driver cc`, the hold `model-blocked` (register key
  `templates/c/commands/cc.md model-blocked-hold` of the dqlite bench, run
  5: the campaign waited 4.4 hours on C-D12 with `"hold": []`).
  `bin/cc-lint.sh --state PREFIX` prints a derived line `model-blocked:
  <launcher reason> <FAIL rule ids> arch <digest12>`, or `model-blocked:
  -`: the next build of the model is one `bin/cc-actor.sh` refuses, by its
  own predicates on the launch records (`depth-loop-ended`, the budget
  `CC_DEPTH_SESSIONS` of the build spent; `contract-refused`, the cap of
  refused contract sessions on the layer), or one it refused with
  `model-fallbacks-exhausted`, while `bin/cc-lint.sh --depth` on
  `PREFIX-formal.next` still prints a FAIL line, whose rule ids are the
  suffix. The predicates are one text in the two scripts (the block
  `launcher_predicates`, compared by a test). Like the launcher, the first
  two do not look at the architecture: the hold stands until
  `PREFIX-formal.next` is rebuilt (`--fresh --from=model`). The launcher
  now records the third, which reads an environment variable, in
  `PREFIX-cc7/repro/model-fallbacks-exhausted-<role>.txt` (the role, the
  count, the routes and the digest of the architecture; removed by the
  next start of the role that is not refused); it holds for that
  architecture until `CC_OPENCODE_MODEL_FALLBACKS` holds more routes than
  it recorded. A missing typed file (the launcher's `typed-file-missing`)
  is no hold. The hold table of `cc.md` gains the row `BARRIER-HOLD
  model-blocked:<rule ids>` (a person supplies a revised architecture with
  its `human:` row, or the missing documentation, then `/cc DIR PREFIX
  --fresh --from=model`, or a route; it blocks extract and model only),
  phase 0 step 7 reads the line as a hold source, and "raise the fork to
  the human" after `contract-refused` and `model-fallbacks-exhausted`
  becomes that hold (`cc.md`, `cc-cycle.md` *Holds and waits*).

- `--driver cc`, the preprocessed overlay (`design/preprocessed-overlay.md`):
  an annotation where a macro builds the code (a loop of a macro's
  expansion, an `asm` statement) is written in an insertion file
  `<overlay_dir>/insertions/<unit>.ins` and inserted into Q, the `.pp`
  text Frama-C parses, giving R (a `.i`). The new `bin/cc-insert.sh`
  builds the view, Q and R, checks the rules I1 to I7, and is the one way a
  run is banked: `cc-insert.sh run PREFIX <unit> --log <log> -- <options>`
  writes the `cc-unit:`, `i-overlay:`, `cc-load:` and `frama-c-run:` lines,
  runs Frama-C under a fixed environment in an empty working directory, and
  writes `<log>.print.c`, `<log>.ins.c` and the WP report `<L>.wp.json`.
  The analysis options are an exact allow-list, `bin/cc-run-options.txt`,
  which also pins the shipped opt-in by sha256; the parsing options of each
  unit are a row of `<overlay_dir>/pp-args.tsv` (and pinned headers of
  `pp-pins.tsv`). `bin/cc-baseline-verify.sh [--no-rebuild]` rebuilds Q and
  R and compares the digests of the banked logs, fails on a cached WP
  result and on an annotation that a patch adds to a directive line. The
  new rule C-V18 of `bin/cc-lint.sh --overlay` checks the run record of
  every recipe log of a banked row (WARN `no run record` for a unit without
  insertions, FAIL with `--callees`); C-V10 and C-V11 read insertion files,
  and so do `tcb-check.py` and `phi-canary.py`. Twelve Frama-C SDK checks
  (`ppov-*`, for spec tests 15 to 19, 21 and 22, the comma split of
  `-cpp-extra-args` and the `cached` key of a WP report) run the shipped
  `bin/cc-insert.sh` and the gate against Frama-C. They were run against a
  Frama-C 32.1 outside the SDK (eleven pass; the Coq check could not run
  there), not yet on the SDK's 34.0.
- `--driver cc`, fresh allocations under WP
  (`design/wp-allocation-freshness.md`): rule C-V13 of `bin/cc-lint.sh
  --overlay`, with `--model`. Parts 2 to 5 read the verified print of each
  banked run (`<log>.print.c`, bound by its `cc-out:` digest, as C-V15
  rule 5 reads it): a macro, an annotation nested in ghost code, a
  declaration in any spelling and the contracts Frama-C merges are read as
  Frama-C elaborated them. A banked log with a record and no verified
  print fails; the source text is read too, as an early WARN, and its
  `// tcb:` citations are bound to the print. An allocation is trusted
  only through a row of the new person-only kind `allocator` (id `AL<k>`,
  the fixed `Statement` of a function outside the scope): its contract on
  the prototype holds only `terminates \true;`, `assigns \result \from
  …;`, `exits \false;`, the validity `ensures` (its cells counted exactly,
  the size and bounds read with the precedence of C) and, for a zeroing allocator, the content `ensures`, each citing the
  row, no `allocates` or `frees`; every freshness `admit` (any
  `\base_addr`, `\separated`, `\fresh`) is an instance in the window ghost,
  check, call statement, admit (`L != \null ==> \base_addr(L) !=
  \base_addr(o_AL<k>_<i>)`), one annotation each, and the WP report of the
  log's last record (`<L>.wp.json`, its rule now stated in
  `overlay-ledgers.md`, *The WP report of a row*) records each check
  passed, matched by its exact property. A freshness `ensures` on a
  contract that is not an outline key's is a WARN (FAIL with
  `--callees`), FAIL beside a `\valid` of `\result`. FAIL otherwise. The
  print's logic symbols are read through the whole table of Frama-C's
  printer (`\in`, `^^`, `\pi` included). The contracts of Frama-C's own
  libc are not in the print (`#include "stdlib.h"` in their place), a
  stated limit: WP 34.0 takes no fact from their `\fresh` (it translates
  neither `\fresh` nor `allocates`), until WP gains an allocation model;
  meanwhile each call a print shows to a libc function whose contract
  holds `\fresh` (the table `AL_LIBC_FRESH`) is an INFO line. The
  kind is **reserved** (Q7, decided): the part of C-V12 it needs fails
  every `allocator` row until SDK test 18 is in the SDK (the constant
  `ALLOCATOR_RESERVED`); the acceptance through an `H10.<n>` sheet is
  implemented for when it is lifted. `bin/cc-insert.sh run` removes
  `<L>.wp.json` before every run and records `wp-json-sha256=` on the
  `cc-out:` line; `bin/cc-baseline-verify.sh` fails a report of a banked
  row that is not the last record's so bound: **a log banked before this
  change fails the gate until its unit is run again into a new log**.
  `tcb-check.py` knows the kind. New: `obligation-kinds.md`, *A fresh
  allocation*; `frama-c-internals/references/wp-allocation-notes.md`. Not
  in this change: the reproducer (SDK tests 15 to 18) and the upstream
  draft, which need WP 34.0 runs and open the kind.
- `--driver cc`, trust in the compiler (`design/compiler-level-trust.md`):
  Frama-C patch **0017** rewrites an extended `asm` statement whose
  templates are all empty and whose operands are one `"=r"` output tied to
  one `"0"` input (or one `"+r"` output, no input) into the assignment
  (or into nothing), only for the type pairs whose C conversion keeps the
  bits (two integers of the same kind, two pointers, a pointer and an
  unsigned integer of a pointer's size), never for `asm goto`, a clobber
  other than `"cc"`, a written contract, a `volatile` or bit-field operand.
  Every banked run passes `-no-asm-contracts` and
  `-kernel-warn-key=typing:implicit-function-declaration=error` after
  `"$@"` (`frama-c-launch`). Two rules of `bin/cc-lint.sh --overlay`, WARN,
  FAIL with `--callees`: C-V14 (every record has `-no-asm-contracts`; a
  statement contract is before an `asm` statement, `assigns` only, and
  cites a row of the new kind `compiler` whose `c` block is the statement)
  and C-V15 (the warning key in every record; no `annot:missing-spec`
  warning for a function of a row's text; no function declared by the
  overlay; a stub or compiler contract with explicit `assigns`, `exits`
  and `terminates`). `tcb.tsv` accepts the kind `compiler` (C-V1,
  `tcb-check.py`); its acceptance by a person (C-V12) belongs to
  `design/step3-decisions.md`. C-V15 also fails a builtin Frama-C declares
  itself (no `missing-spec` warning) named in the print of the run
  (`<log>.print.c`: after macros and token pasting, ghost code included, a
  generic `__sync_*` call as its typed instance) without a contract citing
  a `compiler` row, from the new data
  file `bin/cc-builtins.txt` derived from the 34.0 sources, refuses
  `FC_BUILTIN` under any underscores, and reads warning keys as Frama-C
  normalises them; C-V18 refuses a `-once` status for a key that covers
  `typing:implicit-function-declaration` or `annot:missing-spec`. The run
  record binds its outputs: `cc-insert.sh run` appends `cc-out:
  print-sha256=<hex>` and the `i-overlay:` line holds `ins-c`, the digest
  of `<log>.ins.c` that the gate rebuilds; C-V10, C-V11, C-V14 and C-V15
  read those files as run outputs, not overlay files, only when C-V18
  accepts the log and the digests hold (the first `cc-out:` line after a
  record), and an include whose operand is not a literal is a line. Frama-C
  patch **0019** prints the `annot:missing-spec` warning for a body-less
  builtin whose clauses are generated, as for any declaration (stock 34.0
  prints none); C-V15 fails a builtin of the print that the log says got
  generated clauses, so a contract the preprocessor removed no longer
  passes. SDK checks `patch-0019-*` and `print-*`. What a run read is the
  preprocessor's word: `run` builds Q for every banked run and records the
  files its line markers name and the force-included files, resolved
  (`cc-read:`; `reads=` rebuilt by the gate), and C-V14 and C-V15 fail a
  record that read an output of a run, however the include was spelt; the
  directive scan is a warning. The record holds the installed Frama-C's
  patch stamp (`fc-patches=`), which C-V15 and the gate compare with the
  project's patch-set digest; C-V8 compares the digits of `tool_identity`.
  Run refuses a marker name that is relative, under `/proc`, `/dev` or
  `/sys`, or names no file, and an `#embed` in a file read. **Every log
  banked before this change** has no `cc-read:` line and no stamp: C-V14
  and C-V15 give it a line and the gate fails it, so run it again into a
  new log (or remove the old one first); any later change of
  `frama-c-patches/` makes the gate fail every banked log until it is run
  again with the rebuilt Frama-C.
  SDK checks `patch-0017-*` and the message fixtures of
  `sdks/frama-c-sdk/tests/cases/patches/p0017msg/`.
- `/time-loop XXX N --continue` (C and Rust templates; R-008 of the
  dqlite bench): a new budget of `N` hours for the **same** campaign on its
  own state. It appends `continue=<epoch>` and a new `deadline=<epoch>` to
  `time-loop.state` (the stored `start`, the log and the artifacts are
  kept); the deadline is the last `deadline=` line. Before, after the
  deadline a re-typed `/time-loop` only handed off, and `--fresh` re-ran
  every phase. Under `cc` it is not forwarded to `/cc`. The lines are
  written by `bin/time-loop-watchdog.py continue STATE N --token T`, which
  gives one budget per token (a bare `--continue` is the token `first`),
  running or spent: a token that any `continue-token=` line of the current
  campaign (after its last `start=`) holds appends nothing, and a state
  file with only the legacy `START_EPOCH=`/`DEADLINE_EPOCH=` lines is
  refused;
  a person gives another budget with `--continue=<new word>`. The
  heartbeat's prompt never carries `--continue`; a leftover prompt that
  still does adds at most one budget per distinct token it carries. The deadline is read from complete lines at
  or after `start=` only. A live watchdog worker reads the last
  `deadline=` line of the state file on every turn, so it follows a new
  budget without a restart. `state_json` of `tests/lib/harness.sh` reads
  the last `deadline=` line (which the Rust `--fresh` also appends) before
  a legacy `DEADLINE_EPOCH=`.
- Frama-C patch 0016: GCC's type-generic `__builtin_{add,sub,mul}_overflow`,
  typed by their three arguments and given GCC's semantics by a generated
  contract (a soundness fix for mixed types with the libc).
- `--driver cc`, depth format 2 for new projects (marker 2 at the skill
  pin; `design/better-formal-model-for-cc-6.md` §5, Part C): the intent's
  `A<n>` lines; the system layer's `ABSTRACTIONS.tsv` (assumptions and
  inputs, `abstraction I<n> ok rests …` computed by the typed reader) and
  `IDEALIZATIONS.md`; the contract forms `relates` and `performs`;
  `RELIES.tsv` (`implies` and `differs` rows, each with a digest of every
  definition its closure walks through, a `where` or `let rec` helper, an
  anonymous instance and a matcher included; a closure lists the
  declarations the lexer reads, in both languages: `bin/cc-lint.sh
  --model-decls`); rules C-D10 to C-D15 of the depth report (C-D15 of a
  Lean model asks a toolchain its list was read from: 4.35.0, the Lean
  SDK's, or 4.37.1); the model auditor's `carrier` lines, one auditor per
  component with `bin/cc-actor.sh start model-auditor PREFIX --component
  C<n>`; the `H9.<n>` decision rows of a `differs` row and its cap. The
  reader's walks of a term visit a shared subterm once (Lean) or stop
  after 200,000 nodes (Rocq), so a `let` chain cannot blow them up; the
  Rocq printer also stops past 1 MB a print and quotes a string in linear
  time. A campaign of depth format 1 keeps its pin, its prompts and its
  typed files.
- `--driver cc`, the typed reader of `bin/cc-model-check.sh --depth`
  (`design/better-formal-model-for-cc-6.md` §3, Part A) is a program that
  does not import the model and asks the kernel again. Lean: `CcReader.lean`
  run by the model's own `lean --run`, with the toolchain's search path
  only, replays every constant of the model in an environment of the
  toolchain alone (a refusal is `FAIL C-D9 replay: …`); every name of the
  model must be one word, and each answer is read with its question. Rocq:
  `rocqchk -norec` first (`FAIL C-D9 rocqchk: …`), then a probe whose
  answers are terms the kernel checks and `Redirect` files. Rule A4: the
  project files have an exact shape (`lakefile.toml` holds `name`,
  `defaultTargets` and `[[lean_lib]]` names only; `_RocqProject` is
  `-Q theories <Root>`), checked before anything is built. The build gate
  of a Lean model replays too. A scratch build or reader dies with
  `cc-model-check.sh`, and runs under a memory cap and a timeout
  (`CC_SCRATCH_MEMORY`, default `6G`, a systemd scope when the user
  manager answers and applies the cap, else a best-effort poll;
  `CC_SCRATCH_TIMEOUT`, default 3600 s). The reader keeps at most 64 MiB
  of what a scratch process writes (`FAIL C-D9 a scratch process wrote
  more than …`). The Lean reader's printer stops past 1 MB a line
  (`FAIL C-D9 a term too large to print`). The typed files of depth
  format 1 are unchanged.
- `--driver cc`, step 3: `bin/cc-lint.sh --overlay` rules C-V10 (an
  assumption in an annotation cites a row of `tcb.tsv` or a model name) and
  C-V11 (a `PROVEN` or `CONFORMS` row waits for the contract rows of the
  functions its text names: the function, or the unit and every header
  read, pristine headers that hold a `#define` included, `unit+headers`).
  A `TOOL-LIMIT` callee satisfies the wait only when the waiting row's
  `tcb` cell names its catalogue id (`proved under T<n>`); C-V3 accepts no
  other catalogue id, and an `ASSUMED` or `K3` row still names a row of
  `tcb.tsv`. WARN by default, FAIL with `--callees`
  (`design/better-formal-model-for-cc-6.md` §4, Part B). The old K3 example
  (`/* model: … */` before the annotation, `// frame: tcb S1` on a clause
  line) is not read by C-V10: a campaign that followed it gets C-V10 WARNs
  (FAILs with `--callees`); run `--callees` once and move each citation
  into its annotation (`// tcb: <id>` above the clause).
- `frama-c-sdk` now ships CVC5 1.2.0 (the upstream `static-gpl` release
  binary, GPL-3.0), and the C `--provers no-alt-ergo` list becomes
  `z3,cvc5,coq`: two SMT solvers, then Coq. `--provers all` stays
  `alt-ergo,z3`. The `docs/provers.md` figures were measured before CVC5
  was added, and the SDK still needs rebuilding on its four platforms.
- `bin/create-multipass-instance.sh`: create the arm64 Ubuntu VM of way B of a
  generated project's README on macOS — `multipass launch` with way B's sizes
  (6 CPUs, **24G** RAM, 150G disk), then LXD 6, Workshop, poppler-utils
  (`pdftotext`, which the `cc` driver's `cc-specs/import-cc-specs.py` needs)
  and an **8 GiB swapfile** (`/swap.img`, in `/etc/fstab`) through cloud-init,
  so the VM is ready for way A. The memory and the swapfile are for a
  code-blind Rocq model build (`design/2026-12-17-fix.md` §2: a `rocqworker`
  pool reached 8.6 GiB on a 12G VM with no swap and the kernel OOM-killed it);
  the READMEs (way B) and `docs/usage.md` name the operator path for a VM that
  already exists. It puts your SSH public
  keys (`~/.ssh/*.pub`) in
  the VM, so `ssh ubuntu@<ip>` works when `multipass shell` fails with
  `No route to host` (macOS Local Network privacy), copies this repository
  into the VM as `/home/ubuntu/<name>` so a project can be generated there,
  and sets the VM's git `user.name`/`user.email` from the host so auto-wp.py's
  commit has an author (`--no-git-info` skips it); it reads the instance's
  IPv4 by column name, and when an instance of that name already exists it
  prints the `multipass stop`/`delete`/`purge` commands to recreate it. The
  generated READMEs (way B) and `docs/usage.md` ("Platforms") point to it.
- Code-blind `--driver cc` sessions under GitHub Copilot CLI
  (`design/copilot-code-blind.md`): `bin/cc-actor.sh` no longer refuses
  `"harness": "copilot"`; it stages the skills under a read-only
  `.github/skills`, starts `copilot -p --output-format json` in `bwrap` with a
  synthetic `~/.copilot` (only the `lean-lsp` server of a Lean model role, no
  memory, no auto-update), per-role
  `--available-tools` / `--allow-tool` / `--deny-tool`, a `--session-id` on
  record, `CC_COPILOT_MODEL` / `CC_COPILOT_REVIEW_MODEL`, and either
  `CC_COPILOT_TOKEN` (or `COPILOT_GITHUB_TOKEN`) or a stored plaintext login
  reduced to its auth keys; no `ANTHROPIC_`/`AWS_`/`GOOGLE_`/`OPENAI_`/`OLLAMA_`
  variable passes. The launch record gains `copilot-session:`,
  `harness-version:`, `session-model:` and `premium-requests:`.
  `bin/cc-lint.sh --barrier-log --format copilot` audits the transcript fail
  closed (unknown events, tools and denials hold), and the instruction names
  of Copilot (`.github`, `.copilot`, `copilot-instructions.md`,
  `*.instructions.md`, …) are launch files. Under `copilot` only, a model
  role may run `mkdir [-p]` under `model/` or `.tmp/` (the CLI's `create`
  makes no directory). Fifteen captures of Copilot CLI 1.0.109 and 1.0.125
  (Rocq, Lean, `lean-lsp`, a GPT model, which is not attested) are in
  `tests/fixtures/cc-actor/copilot/`. Levels 1 and 2 pass; a full cleanroom
  run under `copilot` is pending.
- Google Antigravity CLI (`agy`) harness support (`design/agy-as-harness.md`,
  spike report `design/reviews/choose-harness-agy-spike.md`):
  `auto-wp.py --harness agy` (interactive menu choice 4; `None` moves to 5),
  pinned sha256-verified installer (`templates/common/harness/agy.sh`,
  `agy 1.5.31`, installed root-owned under `/opt/autowp/agy/bin/agy` and linked
  to `/usr/local/bin/agy`), README prose (`agy.readme.md`), SDK MCP registration
  (`mcp-register.sh`: `agy mcp add --type stdio <name> -- <bin>`), native
  `schedule` / `invoke_subagent` / `manage_task` / `manage_subagents` heartbeat
  and delegation bullets in both `time-loop/SKILL.md` templates, and
  `HARNESS=agy` container test plumbing (`tests/lib/{selection,secret,harness,workshop}.sh`,
  `tests/{c,rust}/{provision,install-test}.sh`, `tests/test_harness.py`).
  Level 1 and LXD Level 2 (`HARNESS=agy make test-c-l2` and `make test-rust-l2`)
  checks pass; an actual generated Workshop launch remains unverified, and full
  multi-hour Level 3 campaign verification remains pending a Gemini API key.
  Code-blind `--driver cc` sessions are refused under `agy` (`no-fresh-context`)
  per the Phase 0 confinement gate.
- `examples/mini-c/`: a five-minute walkthrough without a campaign. A small
  C function, its hand-written ACSL contract, the WP report of one real
  `make e2e` run (17/17 goals) and two mutants the contract rejects (14/17,
  16/17). `tests/test_examples.py` keeps it in step with `tests/e2e/`.
- Tests of the mounted project directory, the path users take: W.5 in the
  Workshop mode of the campaign tests, and `tests/c/mount-test.sh`
  (`make test-c-mount-l2`), which runs the generated `bin/launch_lxc.sh`.
  Both check that what the guest writes belongs to the host user, and
  that the check leaves `git status --short` of the project as it was.
- `bin/preflight.sh` in every generated project: run on the host before
  `workshop launch`, it checks LXD, Workshop, free disk space and that the
  SDK Store has a revision of each SDK for the project's base and the
  host's architecture, and prints the command that fixes each failure
  (`design/auto-wp.md` §4.1.1; `make test-preflight`).
- `auto-wp.py --provers all|no-alt-ergo`. The default, `all`, is the
  behaviour so far. `no-alt-ergo` generates a project whose tools and skills
  leave Alt-Ergo out: `z3,coq` for C, and for Rust the Creusot skills remove
  it from each `why3find.json`. Alt-Ergo stays installed in the SDKs, and
  the option makes no legal claim. What it costs is measured in
  `docs/provers.md` (`design/auto-wp.md` §4.2.3; `make test-provers`).
  The script of that measurement is `tests/c/provers-measure.sh`; its gzip
  rows used units of a kept campaign that are not in the repository.
- `cc` driver: `auto-wp.py --model-language lean|rocq` (phase 2 of
  `design/proove-with-rocq.md`). With `rocq` the code-blind model is a Rocq
  9.2 development (`_RocqProject`, `theories/`), and the new
  `bin/cc-model-check.sh` is its gate: a build from the sources in an empty
  directory, `Print Assumptions` on every `[thm]` and `rocqchk`, accepting
  no axiom but the idealizations of `IDEALIZATIONS.md`. The manifest key
  `model_language` (absent: `lean`), the `toe.json` keys `model_language`
  and `model_tool_identity`, the second half of rule C-C10
  (`repro/model-identity.txt`), the Rocq readers of rules C-V1 and C-V6 and
  of `--audit`, and a Rocq twin of the skeleton with its canaries.
  Experimental: the code-blind Rocq sessions come with phase 3, and none has
  been captured.
- `cc` driver: the code-blind sessions of a Rocq model (phase 3 of
  `design/proove-with-rocq.md`). The two model roles of a
  `--model-language rocq` project get the `-rocq` prompts,
  `model-authoring-rocq.md` and the `rocq` skill, no MCP server, and a
  shell opened for `rocq compile`, `rocq dep` and `rocqchk` in exact shapes
  (no `coqc`); `bin/cc-lint.sh --barrier-log --model-language rocq` accepts
  those shapes and no Lean one, and writes `model-language: rocq`. Their
  sandbox binds the Rocq switch, recreates the `/opt/rocq` link and
  compiles a probe lemma; without it Rocq's start-up files are recorded.
  A model of the other language is not staged (`model-language-mismatch`),
  and an older pin cannot start a Rocq role (`no-rocq-prompt`). Level 2
  gains C2.9. A Lean session's launch record and barrier log are unchanged.
- `cc` driver: the enforcement and evaluation texts for a Rocq model
  (phase 5 of `design/proove-with-rocq.md`): `model-acsl-sl/references/model-rocq.md`
  (the Rocq side of each obligation kind, worked fragments, what Gate Φ
  watches in a Rocq statement); `phi-canary.py` reads a Rocq model; the
  evaluator's model re-run, ADV_SPM.1 and the ETR name the model's language,
  and no report may say the model and the C proofs share a prover.
- `cc` driver, after an independent check of the Rocq model: the linter's
  module reader follows `Module Type`/`Import`/`Export` and a module on one
  line; `bin/cc-model-check.sh` fails when an idealization matches two
  axioms and runs Rocq in a scrubbed environment; the build-product rule of
  the digests applies to a Rocq project only (Lean digests are as before);
  the stage of a Rocq role has no Lake exemption; the fixture transcripts of
  a Rocq role; the texts name what a Rocq compile can start or load
  (`Extraction TestCompile`, `Declare ML Module`), each confined by the
  sandbox in a test.
- `cc` driver, after a second independent check of the Rocq model:
  `bin/cc-model-check.sh` resolves each idealization to one declaration of
  the model and accepts an axiom only by that declaration's full name (an
  `Axiom crcOracle : False` in an inner module passed beside a field
  `crcOracle`), prints `Print Assumptions` fully qualified and checks each
  idealization with Rocq's `Locate`; the linter's Rocq readers read every
  name of an assumption's binders, a `Module` sentence to its end, nothing
  inside a string, and fail on a functor or a form they do not read; a
  library root (`Stdlib`, `Corelib`, `Ltac2`, …) is refused as the model's
  root; `rocq dep -sort` takes files of its `-Q` directory only.
- `cc` driver, after a third independent check of the Rocq model: Rocq, not
  the reader, says what a declaration is. `bin/cc-model-check.sh` admits an
  idealization as an axiom only when `About <full name>` places it where the
  reader's `ideal` line does and the `.glob` file of its own build records
  an `ax` entry there; the reader names declarations only, and fails closed
  on a sentence it cannot read (`Time`, `Include`, `Let`, an unnamed
  `Instance`, a second statement, …).
- `bin/cc-approve.sh`, the human-run approval of a barrier gate
  (`design/2026-12-16-fix.md` §9): `bin/cc-approve.sh PREFIX <gate>` resolves
  the gate to its file and digest, refuses a stale digest and a decision
  already `DECIDED`, asks the questions, and writes the 7-cell
  `PREFIX-barrier.tsv` row and the `DECISIONS.md` decision together before
  re-running `bin/cc-lint.sh --barrier PREFIX`. It is a scribe, never a
  judge: no role stages it and `bin/cc-actor.sh` never runs it.
- The `cc` cleanroom after a live campaign (`design/2026-12-16-fix.md`):
  the staged `opencode.json` denies the Code-Mode `execute` tool (and
  `search`, `classify`, `generate_image`, `generate_video`) for every
  code-blind role but a Lean model role, which alone keeps `execute` for
  `lean-lsp`, so a session cannot make a call the barrier log cannot attest
  (`barrier.md`, *The launch*; two neutralised captures under
  `tests/fixtures/cc-actor-execute/`); the outline screener's rule
  *behaviour, not purpose* gains the sharp definition and worked examples in
  `outline-format.md` and `prompts/screener.md`, a rejection names the field
  and quotes the offending words, and after one Author A re-audits every
  entry; the three non-model prompts say the harness refuses every other
  tool at the boundary; `.kb/cc-corpus.md` records the deny and the rule.
- `bin/rocq-guard.sh`, the resource guard of a code-blind Rocq model build
  (`design/2026-12-17-fix.md` §3): a wrapper that sets a per-process
  `ulimit -v` (`ROCQ_GUARD_MEM_KB`, default 8 GiB), `oom_score_adj=1000` (so
  `bin/mem-watchdog` can end a runaway), and caps the `rocqworker` pool with
  `-async-proofs-j` (`ROCQ_GUARD_WORKERS`, default 2 — Rocq 9.2's flag,
  `stmargs.ml`), then `exec`s the real rocq. `bin/cc-actor.sh` binds it as
  `rocq` early on a Rocq model role's sandbox `PATH`, ahead of the SDK's
  `rocq`, so `rocq compile …` runs guarded while the barrier log still reads
  the shape `rocq compile …` (grammar, prompts and T17 unchanged).

### Changed

- `bin/cc-baseline-verify.sh` names the failing step: the word after
  `cc-baseline-verify:` is `tree:` (step 1, `DIR/` is not the pinned tree)
  or `overlay:` (steps 2 to 4: a patch, an insertion or a WP report of the
  overlay); exit codes unchanged. `bin/cc-lint.sh --state` prints a
  `baseline:` line (`PASS (no rebuild)`, `FAIL tree <message>`, `FAIL
  overlay <message>`, `ERROR <message>` or `-`): the no-rebuild check, run
  once per process from the directory of `cc-lint.sh`, so `-` where
  `bin/cc-baseline-verify.sh` is absent (it is C-only) or no baseline is
  pinned. The profile (C-C0, C-V8, `profile: INCONSISTENT`) fails while the
  tree is not the baseline and `hold` lacks `PREFLIGHT-HOLD baseline`, and
  while the overlay is not faithful, with or without a hold. A tree change
  stays `PREFLIGHT-HOLD baseline` (`cc.md`, the hold row; phase 0, step 7
  reads the `baseline:` line); an unfaithful overlay is the fourth thing
  that is not a hold: the cycle repairs it before other work, by re-making
  the patch from the pristine file plus its annotations and re-running the
  proofs of the units it names (`model-acsl-monitoring`, *The record of
  enforcement*), or leaves a gap document when it cannot be repaired
  without changing C. Gate B (`cc-cycle.md`): from stage 1 on, once
  `PREFIX-acsl/patches/` exists, a cycle commits past a `tree:` failure
  only with the hold listed and a `hold=` cycle line, and past an
  `overlay:` failure only the gap document and its `cycle <n>:
  repair=<patch>` line. (Register key
  `templates/c/commands/cc.md baseline-hold`; the dqlite bench ran 74
  snapshots in a row with `baseline=FAIL` and `"hold": []`, and committed
  `VERIFIED` cycle lines meanwhile.)

- Gate ND (`checkpoint-gates.md`, the C and Rust time-loops, `cc-cycle.md`;
  register key `templates/c/commands/cc.md found-issues-format`) runs
  `bin/found-issues-lint.sh <file> --since @{upstream}` before a push
  (under `cc` and in the Rust time-loop, `--since HEAD` before every
  commit) in place of `grep -c '^## FI-'`, which counted 0 on run 5's file
  and counts sections, not findings, on the fips example (29 headings, 24
  findings). The Rust time-loop's ledger now starts with the status legend.
  `bin/framac-gen-report.sh --lint` calls it for a found-issues file, so
  there is one legend check; it now also applies the lint's other FAIL
  lines (a missing or unknown Status word, a duplicate or missing number,
  an Index mismatch) to the ledgers of rmf, fips and ebios campaigns, where
  it only checked the legend before.

- `bin/cc-lint.sh --barrier`, C-B9 (register key `templates/c/commands/cc.md
  model-blocked-hold` of the dqlite bench): a fourth message, in depth
  format 2 only, `WARN C-B9 A<n> (<name>): on C<m>, whose state is 'Not
  stated in the documentation.': the model must give A<n> a row of
  ABSTRACTIONS.tsv (C-D12) and C<m> gets no system`. `bin/cc-approve.sh
  intent-unreviewed` shows it with the other C-B8 to C-B10 lines. Run 5's
  approver saw four C-B9 lines that did not say what they would cost; the
  campaign then stalled on C-D12. `architecture-outline.md` (the C-B9 row
  and *An assumption*) tells the intent author to state such an assumption
  as prose, or the component's state.

- `bin/cc-approve.sh` (R-010 of the dqlite bench) re-approves a revised
  architecture: a `DECIDED` `H2` with no `human:` row for the current
  digest is stale (`decisions.md`, *A decision does not outlive what it
  decided*; the predicate of `bin/cc-lint.sh`), so it appends the row the
  gate offers, prints `H2 is DECIDED but stale (no human: row for
  <digest12>; last approved <old12> by <name> <date>): re-approving`, and
  re-stamps `H2`'s By and Date with the new approver. Before, it refused
  with "already DECIDED" and the row had to be appended by hand. Nothing
  else that is `DECIDED` is approved again: a gate that passes has nothing
  to approve, and one that fails for another reason offers no row
  (`design/2026-12-16-fix.md` §9, `design/intent-approval-gate.md` §4).

- `/time-loop XXX N` typed by a person after the deadline (C and Rust
  templates) continues the same campaign with a new budget of `N` hours,
  from its last checkpoint, instead of only writing the report and stopping:
  it runs the `continue` of `bin/time-loop-watchdog.py` (the mechanism of
  `--continue`) with the token `after-<D>`, `<D>` the passed deadline, so a
  retried re-run gives one budget per deadline. Before the deadline a re-run
  still keeps it; `--continue[=<token>]` still gives a budget at any time,
  and `--fresh` still starts a new campaign. Every prompt the loop arms for
  itself (`ScheduleWakeup`, the idle cron, the Antigravity schedules, the
  OpenCode watchdog) now carries `--wake`, a time-loop-level flag that no
  person types and that is not forwarded to `/rmf` or `/cc`: a wake never
  gives a budget, and one past the deadline writes the report if it is
  missing, removes the heartbeat and stops. At the deadline the loop removes
  every heartbeat it armed (`CronDelete` of the idle cron, which the C skill
  did not do: a leftover idle heartbeat kept re-invoking a long campaign
  after its deadline). Under `cc`, the quarter-budget trigger of stage 2 is
  measured on the current budget (from the last `continue=` line) and fires
  once per budget. Acceptance check C4.6b now restarts with `--wake`.

- `design/intent-approval-gate.md` (a design note, nothing implemented;
  R-006 and R-007 of the dqlite bench): how `bin/cc-lint.sh --barrier`
  could tell a `human:` row that a person wrote from one an agent wrote
  (a provenance log of `cc-approve.sh`, checked by a new rule C-B12, which
  stops the campaign agent but not an agent typing into a terminal, as in
  pilot 4; only a host-side signature with a touch-and-PIN key stops that),
  and a `cc-approve.sh
  --reject` that records a person's reasons and starts a new intent
  author from them.

- The default Workshop base of a generated project is `ubuntu@26.04`
  (`.workshop/autowp.yaml`, C and Rust; `ubuntu@24.04` still works, the
  SDKs are built for both), and so is `preflight.sh`'s hint for a
  definition with no `base:` line. The lint and end-to-end CI jobs move to
  `ubuntu-26.04` with it. A project generated before keeps its base.

- `bin/cc-actor.sh`, the cleanroom barrier and the reference
  (`design/2026-12-17-2-fix.md`): a code-blind role's **effective input
  window is the upstream provider's**, not the model's `models.dev` catalog
  `limit.context`. `barrier.md` names the instance (OpenRouter's
  `deepseek-v4.1-flash` served from `ScaleDown` `toolcall-fast` accepts
  100 000 tokens, below the model's declared 1 048 576), and the launcher
  records the operator's `CC_OPENCODE_MODEL_LIMIT` as `model-limit:` when it
  is known — omitted when unknown, never invented. `compaction.auto: false`
  is kept, re-described as a coverage guard, not as the fix (§3–§4).
- `bin/cc-actor.sh` reads `CC_OPENCODE_MODEL_FALLBACKS`, an ordered
  comma-separated list of `provider/model` routes, and advances it when a
  model role stalls (§5g): a per-role counter of consecutive same-outcome
  sessions (the auditor's failing body, an unchanged `staged-model` digest,
  or the `DEAD` reason) reaches K = 2, the launcher records the entry
  (`model-fallback:`) and the model (`model:`), and refuses with
  `model-fallbacks-exhausted` (exit 1) when the list runs out, so the human
  decides. The launcher names no model of its own. The `cc` command and
  `time-loop/references/cc-cycle.md` document the escalation step.
- `bin/time-loop-watchdog.py` (`design/2026-12-17-2-fix.md` §5h) adapts the
  wake cadence to the session's lifetime: a new `--short-idle` (default 300)
  is used for the next ping after a session that ended before a full idle
  window, the long `--idle` after a healthy long run, with `--min-runtime`
  still the floor, and the cadence is recorded in the state file as the
  campaign recorded by hand on 2026-12-17 (`--interval 150 --idle 300, pid
  …`).

- `bin/cc-actor.sh` reaps a code-blind session's whole tree
  (`design/2026-12-17-fix.md` §4): `collect` (and the dead-timeout in
  `status`) now also kills the `opencode-pty` daemon that `opencode run`
  double-forks — found by its `--runtime-dir` under the stage's `.tmp/` —
  beside the leader's group and the processes whose cwd is in the stage;
  `start` runs `opencode service set disabled true` and reaps
  `opencode`/`opencode-pty` whose stage is already gone; and a new
  `bin/cc-actor.sh reap` reports and kills those by hand. The barrier log and
  the stage comparison (`STAGE_OWN`, `STAGE_LAUNCHER`, `LAKE_DIRS`) are
  unchanged.
- `bin/time-loop-watchdog.py` (`design/2026-12-17-fix.md` §5): a run under
  `--min-runtime` stops the watchdog only when it made no progress and
  printed no `build · <model>` banner. A short idle cycle that advanced the
  state file, or printed a `cycle`/`wake` line, is healthy; the 2026-11-25
  signature (died in seconds, no default model) still stops it, and the alert
  names which case fired.
- `auto-wp.py --driver cc` under `--harness agy` or `none` warns, in the
  orange asterisk banner, that the cleanroom phases cannot run
  (`bin/cc-actor.sh` holds them with `no-fresh-context`) and that they need
  `claude`, `opencode` or `copilot`.
- CI: the level-1 job runs on `ubuntu-24.04` and `ubuntu-26.04`, each with
  Python 3.10 and 3.12 (four jobs); the lint and end-to-end jobs run on
  the release of the default Workshop base, now `ubuntu-26.04`.
- `auto-wp.py --driver cc`: the warning that CC corpus documents are missing
  is printed between two lines of 78 asterisks, in orange when stderr is a
  terminal and `NO_COLOR` is unset, with the import command on a line of its
  own.
- **Frama-C 34.0 (Selenium) replaces 32.1** for C projects
  (`design/frama-c-34-plan.md`). The patch set is ported (every defect is
  still in stock 34.0; 0012 also keeps `-wp-rte`'s function-pointer guard,
  which 34.0 drops), `bin/fetch-sources.sh` fetches the 34.0 archive
  (checksum of our own until opam publishes one), the identity line is
  `34.0 (Selenium)+awp-patches-…`, macsl is ported by a patch, and
  `frama-c-sdk` 34.0 builds on OCaml 5.4.1 without GTK. `-wp-detect` is
  `-wp-list-provers` everywhere. The opt-in shift lemma is a header,
  `shift_optin.h`, since 34.0 refuses its driver. A project generated
  before this change keeps Frama-C 32.1: set `channel: 32/stable` for
  `frama-c-sdk` in its `.workshop/autowp.yaml`. Coq scripts saved under
  32.1 are not replayed by WP 34.0 (`-wp-interactive update`, then move
  the proof). On the measured units 34.0 proves two goals more and none
  less (`docs/provers.md`). The e2e check runs on the stock
  `framac/frama-c:34.0` image (pinned by digest; its only prover is
  `alt-ergo-free` 2.4.3), with the same figures; `examples/mini-c/` was
  regenerated from that run.

- The prover list of a C project has one source: the `provers` key of
  `config/auto-wp.json`, printed by the new `bin/framac-provers.sh`. The
  `bin/framac-*.sh` scripts and the skills read it instead of naming
  provers; the list is `alt-ergo,z3` as before, and the skills no longer
  name `cvc5`, which the C SDK does not ship (`design/auto-wp.md` §4.2.3).
- `make lint` and the CI `lint` job also run mypy, at a pinned version, on
  `auto-wp.py`, the two helpers of the level-1 tests and the three MCP
  adapters of the SDKs (`mypy.ini`).
- Every change, the maintainers' included, reaches `main` through a pull
  request (`CONTRIBUTING.md`).
- Docs for newcomers: the README defines a Squeeze Loop in one sentence,
  states that versions are tagged from 0.11.0 and clones over https;
  `docs/glossary.md` defines the terms (ledger, verdict, residue, the
  gates, FIPS level budget…) and `docs/limitations.md` links them;
  `docs/usage.md` gains "Platforms" (what is tested where; arm64 is
  on the Store but untested).
  `design/release-notes/v0.11.0.md` holds the notes of the GitHub Release,
  and `design/reviews/` the external review these changes answer
  (`gemini-review.md`) with its plan (`gemini-plan.md`).
- The generated READMEs no longer say that the arm64 SDKs are missing from
  the SDK Store: it lists arm64 revisions of the four SDKs on
  `latest/edge`. They are published, not tested in a workshop, and the
  READMEs say so; way B takes them from the Store and keeps the build in
  the VM as a fallback (`design/auto-wp.md` §3.4, §3.7.3, §4.5, §7).
- Packaging (`pyproject.toml`, an `auto-wp` entry point, `pipx`/`uv`
  installs) is deferred, with what it must settle first: `auto-wp.py` stays
  a script run from a clone (`design/auto-wp.md` §6).
- `cc` driver: the names of step 3 no longer say Lean (phase 1 of
  `design/proove-with-rocq.md`, no change of behaviour). The skills
  `lean-acsl-sl` and `lean-acsl-monitoring` are `model-acsl-sl` and
  `model-acsl-monitoring`; the plane `LEAN` of the evaluation ledgers is
  `MODEL`; `oracles.lean` of `toe.json` is `oracles.model`; a transcribed
  ACSL clause is tagged `// model: <name>` instead of `// lean: <name>`. A
  campaign started before keeps its names: when its `toe.json` lists the
  model oracles under `lean`, `bin/cc-lint.sh` reads its records with the
  former names, and `phi-canary.py` reads both tags.

### Fixed

- `bin/download-sdk-from-github.sh` finds a token in more places and says
  why it found none: `gh auth token --hostname github.com` (whatever
  `GH_HOST` says), then the github.com password of git's credential helper
  (never a prompt); the "no token" error names what each source answered.
  It also runs a python3 that starts: a `python3` first on PATH built for
  another system ("cannot execute binary file") is passed over for the next
  one, `/opt/homebrew/bin`, `/usr/local/bin` or `/usr/bin`, and `$PYTHON`
  names one.

- `wp-cbits-bound-lemmas`: the axioms `land_lnot_zero` and
  `land_lnot_zero_bis` are *proved over `Z`* (`land_lnot_zero_Z.v`,
  `land_lnot_zero_bis_Z.v`; a `ZFORM` entry of `coqwp-gate.sh`), no longer
  *realised*. Why3 defines `lnot x` as `-x-1`; the `lnot` of
  `Zbits.land_lnot_nilpotent` is `lxor (-1) x`, equal to it only by
  `Zbits.lnot_zlnot_equiv`. So the axioms did not follow from the theorem
  by one `apply`, which is what the *realised* form of the README's
  Admission rule 2 states and what a person was to sign. The axioms
  themselves are unchanged and true. Their statement is now compared by
  Coq (`mechanical`), through the rows `land` and `lnot` of the
  translation table: four `compared` cells are a person's signature, not
  six.
  `Cbits.v.realization` has a comment in place of the two lemmas, and the
  comment of `cbits.mlw.patch` says which axioms are realised, so the
  identity stamp of the patch set changes (a new SDK build). The README
  says that the realised form is for axioms over the operators Why3
  leaves abstract, and no longer calls each realised axiom a literal
  restatement of its theorem (only `lor_ge_l` is).
- `--driver cc`, the depth check of a large Rocq model (format 2): the
  answer files of the probe were read under one bound of 64 MiB in all,
  and the digests of a model of about 400 contracts and 400 `RELIES.tsv`
  rows go past it, each well under it. The run failed `FAIL C-D9 a scratch
  process wrote more than 67108864 bytes to the answer files of the probe`
  with no typed line, whatever the model's author changed (an AppArmor
  campaign). Now one answer file is bounded at 64 MiB, and so are the
  answers the reader keeps, in all; a digest is reduced to its 12 hex as
  it is read and is not kept, so the driver still holds at most about
  twice 64 MiB. A C-D9 past the sum says so, with the size of the answer
  it stopped at, so it is not read as one contract too large to print.
  Then `bin/cc-actor.sh` refused the contract session that was to correct
  it (`no-system-audit`): it read the system actions from the full run's
  typed file, which held no `action` line, and not from the passing run of
  `--systems`. A typed file that failed and holds no `action` line is now
  skipped there, in both copies of `audit_gate`. The Lean reader keeps its
  bound of 64,000,000 bytes on all its answers.
- `--driver cc`, the grades of a model's `README.md`: in a table, a cell that
  holds a tag and no name now grades the nearest cell before it in its row
  that holds a name, so the row that `model-authoring-rocq.md` gives as the
  way to grade, ``| `Name` | [thm] | … |``, grades `Name`. Before, every
  cell was its own block, the row graded nothing, and
  `bin/cc-model-check.sh` failed with "README.md grades 0 [thm]" (two
  contract-session rounds of an AppArmor campaign). Every other cell is
  still its own block, so a module named in the first column, or the prose
  of a legend row after its tag, is not graded. A test feeds every inline
  grading example and every legend row of the authoring references to the
  grader.

- `--driver cc`, Rocq model roles: a solver cache left at the stage root no
  longer marks the session UNVERIFIED. `lia`, `nia`, `nra` and `psatz` write
  `.lia.cache`, `.nia.cache`, `.nra.cache` and `.csdp.cache` in the
  directory of the compile, and a session's working directory is the stage
  root, so every Rocq session that used `lia` was collected with
  `stage-changed: .lia.cache`, cap R-STAGE and the cleanroom NOT-ATTESTED
  (seen on all 12 model sessions of an AppArmor campaign). `stage_changes()`
  now takes exactly those four names, as regular files, at the stage root
  and at any depth under `model/` and `previous/`; any other `*.cache`,
  `model/theories/` included, is a difference, where any `*.cache` under
  `model/` or `previous/` was accepted before. The docs no longer name
  `.psatz.cache`, which no Rocq 9.2 solver writes.

- `cc` driver, depth format 2, a Lean model: the system-session prompt
  (`prompts/model-systems.md`) and `model-authoring.md` (*Layout*) state the
  exact `lakefile.toml` that rule A4 accepts (the keys `name` and
  `defaultTargets` and `[[lean_lib]]` tables that hold `name` only, with
  the depth fixture's file as the example, and no `roots`, `globs`,
  `srcDir`, `moreLeanArgs` or `[leanOptions]`); `prompts/model-systems-rocq.md`
  points at the exact `_RocqProject`. A code-blind author no longer guesses
  a `globs` or `roots` line that fails C-D9 on a file no later session may
  repair (the dqlite pilot stalled 46 h on it). `tests/test_depth.py`
  (`TestLakefileShapeTexts`) checks the texts against the reader.
- `cc` driver, a layered campaign: a contract session could change the
  audited system layer it was given, and `collect` laid its product all
  the same; the depth check then failed `FAIL C-D0 the system layer … is
  not one a collected system session laid`, which only a new system
  session or a rebuild clears (the dqlite pilot: the contract session
  added `Dqlite/Contracts.lean`, a file of the system layer, beside
  `Dqlite/Contracts/`). `start` now records the digest of the layer it
  stages (`layer-sha256:`), and `collect` refuses a product whose system
  layer is not that one: `PREFIX-formal.next/` is unchanged, the product
  is kept in `PREFIX-formal.next.refused-<actor>/` and is no product, and
  the record gains `refused: system-layer-changed <paths>`; the coordinator
  starts the contract session again (`cc.md` step 4), and after two
  refusals in a row on one layer `start` exits 1 `contract-refused` (a
  person decides). The contract prompt says that `<Root>/Contracts.lean`
  is of the system layer.
  `tests/test_depth.py` (`test_contract_session_layer_change_is_refused`).
- `cc` driver, `bin/cc-actor.sh` and `bin/cc-model-check.sh`
  (`design/2026-12-17-2-fix.md` §5, §5b–§5e, §5i–§5j): the metadata defects
  that stalled the 2026-12-17 campaign, each now fail-closed.
  `bin/cc-model-check.sh` names the fix for the recurring `_RocqProject`
  defect (a blank line: "drop the blank line"), rejects a **stub**
  `allContracts` — a body that is one value repeated (`repeat`/`List.repeat`,
  a constant `map`, an all-equal list or cons chain, a recursive `Fixpoint`,
  or an alias of any of these), however it is introduced (a `Notation`, a
  `Local`/`Global`/`Program` prefix, an attribute, a comment), parsed to the
  true end of the definition — and fails **loudly** when it grades 0 `[thm]`
  or locates 0 idealizations (a silent zero read as success, §5i). `bin/cc-actor.sh` stages the outline's
  `fun`/`oddities` counts as `outline-counts.txt` beside the outline (§5) and
  stages a model auditor's `Auditor: FAIL` body as `audit-findings.txt` for a
  model-author continue (§5e: a continue is not a structural no-op); the model
  author prompts and references of **both** languages say so. The
  Rocq solver caches (`lia` writes `.lia.cache` too, `nia`/`psatz` theirs)
  are build products — `stage_changes()` treats `*.cache` like `X.vo`, the
  model `.gitignore` template gains `*.cache`, and the digest excludes them
  (§5j) — so an allowed compile is no longer a false-positive `R-STAGE`.
  `barrier.md` states that the pin freezes a running campaign's method and
  that a skill fix reaches only new projects (§5f), and the reference states
  the exact `_RocqProject`, a distinct contract per key, the input contract
  (a whole-tree model must be split, not stubbed, §5d) and the two parseable
  formats (§5i).
- `cc` driver, two verdicts the judges of the dqlite bench read as
  contradictions (four to six times a run):
  `bin/cc-baseline-verify.sh PREFIX` passed with an empty output, which a
  reader shows as `absent` beside exit 0; it now prints one line saying
  what it verified (`baseline: PASS <kind> <anchor> files <n>; overlay:
  …`). And an idle hold rewrote the handoff note `XXX.md` only when the
  hold's reasons changed, so after a person edited the architecture under
  `intent-unreviewed` the note kept the old sha256; `cc-cycle.md` now has
  it rewritten when a digest or row it names changes. `tests/test_templates.py`
  (`TestCcBaseline`, `test_T14_handoff_note_follows_the_digests`).
- `bin/time-loop-watchdog.py`: after repeated restarts the pidfile could hold
  a **dead** pid while a worker kept running, so `status` reported `stopped`
  and `stop` was a silent no-op (observed 2026-12-17 in a container: pidfile
  `177887`, live worker `342307`). `status` and `stop` now find the live worker
  **of this directory** by its `/proc` command line (`… run …
  time-loop-watchdog.py`), scoped by the worker's working directory so a second
  campaign — or a concurrent level-1 test shard — on the same host is not
  matched (and by the command line alone when that directory is unreadable, a
  container worker seen from the host); `start` keeps the pidfile's
  process-start identity and its lock. `tests/test_harness.py` and the two
  `time-loop` skills say so.
- `cc` driver under `claude` with a token login (R-005 of the dqlite bench):
  Claude Code 2.1.353 removes `CLAUDE_CODE_OAUTH_TOKEN` from the commands
  its Bash tool runs, so `bin/cc-actor.sh`, started by `/cc` through that
  tool, gave every code-blind session no login (`dead: api_error
  no_credential`, then the hold `no-fresh-context`).
  The launcher of `tests/lib/harness.sh` now writes `export
  CLAUDE_CODE_OAUTH_TOKEN=…` to `/run/autowp/claude-env` (tmpfs, mode 600)
  and sets `CLAUDE_ENV_FILE` to it, which Claude sources before each Bash
  command; `harness_stop` deletes it. `cc.md`, `barrier.md`,
  `docs/usage.md` and `design/tests.md` tell anyone who starts `claude`
  with a token to do the same. `tests/test_harness.py` runs the launcher
  with a `claude` that drops the variable as 2.1.353 does.
- `cc` driver: a code-blind `opencode` session could die at the V2 server's
  auto-compaction step and produce no product. The compaction request is
  refused by some providers — `provider.invalid-request` (a "toolcall model"
  needs a non-empty `tools` array; OpenRouter's upstream `ScaleDown`) or a
  summary that misses OpenCode's template raises `compaction.failed` — and it
  fires far below the declared window (2026-12-17, a Rocq `model-author` over
  the 1556-entry outline died at ~75 k tokens of context against a declared
  1 M window, the account setting no `limit`/`compaction`). The launcher now
  stages `"compaction": {"auto": false}` and a bounded `"tool_output"` in every
  code-blind session's `opencode.json`: their input is bounded and their
  coverage must be exact, so a lossy summary is both a crash and a correctness
  hazard. A long-lived coordinator or wake keeps auto-compaction. `barrier.md`,
  a `getting-better` note and T22 say so.
- `cc` driver: a code-blind OpenCode session could invoke tools the barrier
  log cannot attest. The launcher wrote the deprecated **V1** `permission`
  object, which OpenCode V2 does not read (its base policy is
  `{action:*,resource:*,effect:allow}`), so tools added since were not denied
  and a screener came back `NOT-HELD` on 2026-12-17 (`automation_create`,
  `automation_delete`, `opencode_list_mcp_events`). The staged
  `opencode.json` now also sets the V2 `permissions` **ordered rule array**,
  deny-first: `read`, `glob`, `grep`, and `edit` on a text role's product
  file only; a model role keeps `edit` `*` and its language's shell shapes, a
  Lean model role keeps `execute` for `lean-lsp`. The array bounds the agent
  tools only — `opencode_*`/`automation_*` session tools run regardless and
  the log is the backstop — and a role reading a large input needs
  `CC_OPENCODE_MODEL` set to a large-context model (the launcher names none
  itself). `barrier.md`, `.kb/cc-corpus.md`, two `getting-better` notes and
  T22 say so.
- `cc` driver: a code-blind OpenCode session in the sandbox could not resolve
  a model and died, because the derived credential database carried only the
  five credential tables and not the model catalog. `opencode_credentials`
  now also copies, from the `kv` table, the rows whose key has the
  `models-dev:` prefix (the models.dev catalog OpenCode 2 resolves the bundled
  `opencode/*` provider models from; found in the 2.5.1 schema, 2026-12-16).
  `barrier.md` and `tests/test_templates.py` (T22) say so; the account's other
  `kv` rows stay out.
- Copilot, again: `/time-loop <dir> N` still asked for its arguments in the
  interactive CLI. The CLI substitutes the arguments into the skill body
  (`$ARGUMENTS`, and `$0`, `$1`, …), so the awk `$1` of the C skill took them
  and the model never saw them. The `time-loop` skills now hold one
  `$ARGUMENTS` placeholder near the top, awk fields are written `$(1)` in the
  skill and in `commands/cc.md`, and `tests/test_templates.py` forbids
  `$<digit>` in a `SKILL.md` or a command file.
- Copilot: `/time-loop <dir> N` no longer stops to ask for its arguments.
  The CLI loads the `time-loop` skill, not the command that parses
  `$ARGUMENTS`, and the skill said Copilot was not enabled. The C and Rust
  skills now read the arguments from the message and run a supervised
  in-session campaign (no heartbeat, verifier inline). The generated README
  for `--harness copilot` now describes this mode instead of telling users to
  skip `/time-loop`.
- Nits of the final checks of the Frama-C 34.0, Rocq and review plans:
  `bin/fetch-sources.sh` patches `macsl` aside and moves it into place only
  once checked, applies `cbits.mlw.patch` without fuzz and checks all of it;
  the Rocq gate refuses a `theories/X.v` beside `theories/X/` and a name
  listed twice, sets Rocq's print width (long names), and the reader fails
  closed on bulleted declarations, `Derive` and an admitted `Goal`; C2.7
  expects the `, simulated` driver line; stale counts, specification lines
  and "Lean role" wording corrected; the test and contributor docs list the
  newer targets and `make lint`.
- **`bin/fetch-sources.sh` stamped an unpatched Frama-C tree** when run at
  the root of a generated project, as the skills say: the project is a git
  repository, and `git apply` run from `framac-src.tmp/` skipped every path
  of the `diff --git` patches and exited 0, so nothing was patched while
  `.awp-patches.sha256` was written and `bin/framac-identity.sh` attested
  the patch set. Every `git apply` of `apply.sh` and `fetch-sources.sh` now
  runs with `GIT_CEILING_DIRECTORIES` set to the tree's parent; the stamp
  is written only after a check that each patch is in the tree
  (`apply.sh --verify`, the `cbits` lemma, the `Cbits.v` realization);
  `apply.sh --check` exits 1 when a patch would conflict. The SDKs were not
  affected (their tests run a reproducer of each patch). A tree built from
  an earlier project's `framac-src/` should be fetched again.
- Frama-C patch tracking: the table of
  `templates/c/tools/frama-c-patches/README.md` gains the columns
  *upstream reference* and *drop when*, lists the three unnumbered
  directories, and names the Alt-Ergo the SDK pins (2.6.4, not 2.6.3).
  `design/frama-c-upstream/` holds a draft report for each patch, with a
  reproducer run on the stock Frama-C 32.1; 0009 to 0011 are soundness
  defects. None is filed. A push that changes only the notes of the
  patch directory or an SDK README no longer starts the SDK builds.
- `sdks/README.md` and the two SDK specifications said the arm64 builds
  were not uploaded. The Store lists arm64 revisions of the four SDKs on
  `latest/edge`; they are published, not tested in a workshop.

## [0.11.0] - 2026-12-13

Changes made in answer to an external review of the repository.

### Added

- `CONTRIBUTING.md`, `SECURITY.md` and this changelog.
- `docs/`: usage, known limitations, local inference, campaign tests,
  repository layout and licensing, moved out of the README without loss.
- An end-to-end CI job (`.github/workflows/e2e.yml`, `make e2e`,
  `tests/e2e/run.sh`): a generated project proves a small C file with the
  stock Frama-C 32.1 image, and two mutants of it must fail to prove.
- A lint job in CI and `make lint`: shellcheck and ruff, at pinned versions
  (`tests/requirements-lint.txt`, `.shellcheckrc`, `ruff.toml`).
- `tests/hermetic.py` and `tests/parallel.py`: the level-1 tests run in a
  scrubbed environment with a scratch `HOME`, in parallel.

### Changed

- `spec/` is renamed `design/`; the review, feedback and evaluation reports
  are in `design/reviews/`. `specs/` and `cc-specs/` keep their names, which
  generated projects use; `docs/layout.md` explains the three.
- The README is cut to one screen: what the tool is, its status, a quick
  start and links.
- The `fips` and `cc` drivers are marked experimental. `auto-wp.py` prints
  a `note:` line saying so, and the generated README carries the same
  sentence. "EAL7-ready" is introduced as a simulated evaluation with no
  certificate in the output, the generated README and the `--help` text.
- No installer is piped into a shell: Claude Code (signed manifest),
  OpenCode and the Copilot CLI (release checksums), rustup-init (published
  sha256) and opam (pinned sha256) are pinned to a release and verified;
  Renovate updates the versions.
- `--dangerously-skip-permissions` is documented as for the disposable
  container only, next to every occurrence.
- The level-1 tests no longer depend on the host's environment, git
  configuration, `bwrap` or exported provider and `CC_*` variables, and run
  in about half the time.

### Security

- The network gap of the code-blind sandbox is documented in `SECURITY.md`,
  `docs/limitations.md` and `barrier.md`: the cleanroom is attested for the
  file system only, and what closing the gap would take.

### Fixed

- The level-3 token check (K2/G.8) flagged every file when the token file
  ended with a blank line.
- The level-3 Workshop helper did not find the hook's install line once
  `byobu` was added to it.

## [0.10.0] - 2026-12-11

### Added

- `--driver cc`: a C code base goes through the three-step cleanroom
  (English extraction, a code-blind Lean model, WP enforcement of the
  model), then through a simulated Common Criteria CC:2022 EAL7 evaluation.
  It installs `/cc`, the skills `cleanroom-sl`, `cc-eal7`, `cc7-sl`,
  `lean-acsl-sl` and `lean-acsl-monitoring`, `bin/cc-lint.sh`,
  `bin/cc-actor.sh`, a git push guard and the tool-identity scripts.
- The bubblewrap sandbox for the code-blind sessions of the `cc` driver.
- `cc-specs/`, the index of the CC:2022 corpus; `import-cc-specs.py
  --download` fetches the documents after asking. No document is
  committed, and projects get the text only.
- Captured harness transcripts as test fixtures, and template tests T14 to
  T22.
- The `cc` workshop installs Universal Ctags and `poppler-utils`.
- Frama-C patch 0015 for frontend gaps met on Zephyr.
- `bin/download-sdk-from-github.sh`: download the SDKs a CI run built.
- A forced human review of the architecture before the `cc` campaign goes
  on, with an optional model review.

### Changed

- `cc` driver: step 3 is wired into the records the evaluation reads, and
  checked; plane WP becomes PROOF; barrier-log fixes from the Pouch
  campaign; sessions that hit a full disk are `DEAD`.
- `design/`: all documents proofread; status claims checked against the
  code.

## [0.9.0] - 2026-11-19

### Added

- `specs/`, the FIPS 140-3 corpus: an index of 53 documents pinned by
  sha256, and `import-specs.py`. It replaces the single vendored FIPS PDF.
  ISO documents are imported only on opt-in.
- `fips-lint.sh` checks `src:<DOC>:<LOC>` citations against the corpus.
- `--no-byobu`, and byobu auto-attach for Rust projects too.
- `--local-inference` for the OpenCode harness, with the tuning for a
  single-slot local server; the configuration is written from
  `setup-project`, and the configured model is checked against the server.
- The SDKs' MCP servers (`framac-mcp`, `creusot-mcp`, `rocq-mcp`,
  `lean-lsp`) are registered in the container at launch, for Claude Code,
  OpenCode and Copilot.
- Specifications for the Rocq, Frama-C and Creusot MCP servers.
- Frama-C patches 0008 to 0014, several for WP soundness.
- CI runs `make test` on Python 3.10 and 3.12; SDKs are built for amd64
  and arm64.
- README: what you get, what it costs, known limitations, licensing.
- The frama-c-sdk SDK installs the patch-set stamp `awp-patches.sha256`.

### Changed

- The generated project is always its own git repository, with the
  generated files as its first commit.
- The harness prose of the generated README lives in template files.
- frama-c-sdk pins Alt-Ergo 2.6.4; the SDKs install their MCP servers
  offline.

## [0.8.0] - 2026-11-09

### Added

- Interactive completion of missing arguments (language, harness,
  directory) when stdin and stderr are terminals. Scripts must give every
  choice.
- `--harness copilot` for project generation and supervised manual use.
- `fips-sl` always generates the compliance dossier `XXX-fips-compliance/`.
- The R6 resource guard for heavy jobs, shipped by default.
- byobu configuration for shell sessions.
- Example reports under `examples/` (Mbed TLS, OpenSSL, sudo-rs).

### Changed

- New project repositories start on branch `main`.

## [0.7.0] - 2026-11-09

### Added

- `--harness claude|opencode|copilot|none`; Copilot stays gated for
  automated campaigns.
- The specification of interactive completion.

### Fixed

- Fixes to the OpenCode lifecycle.

## [0.6.0] - 2026-11-08

### Added

- `/time-loop` for Rust projects (Creusot).
- The knowledge base (`.kb/`), seeded with the verified OpenCode claims.
- The specification of `--harness` and its reviews.

## [0.5.0] - 2026-11-07

### Added

- `--driver rmf|fips` and `--level 1-4`: the `fips-sl` skill, `/fips`,
  `bin/fips-lint.sh`, and the Mbed TLS fips campaign test.

## [0.4.0] - 2026-11-06

### Added

- OpenCode as a second harness: `.opencode/` links to the same skills and
  commands.

### Changed

- Campaign tests run 96 hours by default, with a deadline and a heartbeat.
- Skills time-box their verifiers and build in a copy.

### Fixed

- The Claude Code prompt pattern accepts the no-break space after the
  prompt character.

## [0.3.0] - 2026-11-06

### Added

- The gzip and sudo-rs campaign tests in a generated project's Workshop.
- `rmf-sl` and `rmf-lint.sh` for Rust projects.

## [0.2.0] - 2026-11-05

### Added

- Each generated project gets a Workshop definition in `.workshop/`, with
  the SDKs from the SDK Store and a project-local SDK for apt packages.

## [0.1.0] - 2026-10-28

### Added

- `auto-wp.py`: a project directory with the Frama-C (`--c`) or Creusot
  (`--rust`) agent configuration, a README and a git repository.
- Templates, specifications and tests (unit tests and LXD container
  tests).
- Projects run in LXD; the C tools are vendored, and Frama-C and macsl are
  fetched from public sources.
- Workshop SDKs (Frama-C, Creusot, Rocq, Lean) with their tests and arm64
  builds.
- The GPL-3.0 licence.

[Unreleased]: https://github.com/canonical/awp/compare/v0.11.0...HEAD
[0.11.0]: https://github.com/canonical/awp/releases/tag/v0.11.0
