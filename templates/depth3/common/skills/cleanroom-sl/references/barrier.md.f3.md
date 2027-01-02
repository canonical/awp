<!-- f3: after: ### The depth format -->
**Depth format 3** (this project was generated with `auto-wp.py --driver cc
--depth-format 3`) asks for a deeper model: a corpus fetched and screened
for the intent, an intent loop with its judges, and contract, tier and
mutation rules for the model. It is built over several changes, so the pin
also holds `config/skills/cleanroom-sl/references/depth-format-3-revision`, a
positive integer: a change that adds a format-3 prompt, role or rule raises
it, and a rule applies only from the pinned revision that brought it. The
code of format 3 is not in the four shared scripts: it is in
`bin/cc_f3*.py`, which the scripts read **at the skill pin** only when the
pinned format is 3, and never from the work tree. The pin protects that
module, and the prompts; it does not protect the four scripts themselves,
which are work-tree files like any other: a campaign that edits one, or
puts a Python module at the project root, is found by the bench, which
compares the project with its generation commit. So:

- `bin/cc-lint.sh --state PREFIX` prints `depth-revision: <n> (<reason>)`,
  `format-incomplete: <roles>` (the roles not ready at that revision, joined
  by `, `; `-` when none) and `format-3: complete|incomplete (revision <n>)`;
- while the project is not complete, `bin/cc-lint.sh --audit PREFIX` prints
  `FAIL format-incomplete` and exits 1, so no model is promoted, and
  `bin/cc-actor.sh start` refuses every role that is not ready
  (`format-incomplete`); in revision 1 no role is ready;
- every mode of the four scripts refuses, with `format-3: <word> (<detail>)`
  and exit 1: `unverifiable` when the pin cannot be read (a shallow clone,
  an export, a run away from the project root) and the project shows a sign
  of format 3; `pin-moved` when the history holds format 3 and the skill
  pin is not its one root commit; `module-changed` when a `bin/cc_f3*` of
  the work tree differs from the pin's; `module-missing` when the pin is of
  format 3 and holds no module; `api-missing` when a script lacks a name
  the module's interface needs; `format-unsupported` for a pinned format
  above 3. The
  holds are `format-incomplete`, `format-3-integrity` and
  `format-unsupported` (`cc.md`, the hold table).
<!-- f3: after: ## Admissible sources of intent -->
**The corpus of depth format 3** (revision 2 on) is fetched and recorded by
`bin/cc-corpus.sh fetch PREFIX`, a script with no model in it, into
`PREFIX-intent/CORPUS.tsv` and `PREFIX-intent/corpus/`. Its seeds are the
declaration of `config/auto-wp.json` (`corpus_seeds`, written at
generation) and the pristine tree (the `W:` lines of the maintainer file
for the scope, and the URLs of the in-tree documents that name the
target); a seed that is a repository or a denied site is refused before any
request. It fetches only when `target_public` is true, each document from
an immutable locator older than the campaign by the age of
`corpus_age` in the pinned manifest (`auto-wp.py --corpus-age DAYS`, at
least 14, the default; `CC_CORPUS_AGE` may only raise it): an archive
snapshot, or the commit of a project wiki. It puts each text in one normal
form. From revision 3 the leak filter redacts every paragraph that names a
function, type, field, macro or enumerator of the scope with an underscore,
calls any of them, or has a code shape (`bin/cc-corpus.sh names`, `filter`;
names of the scope only), and `bin/cc-corpus.sh candidates` lists the
candidate sentences and defers the documents past the budget.
A fetched text is `quarantined unfiltered` until filtered; then
`quarantined unscreened` (it waits for the screener), `quarantined redacted`
(more than 20% redacted), `quarantined name-in-locator` (a name of the
scope in its locator, which cannot change), or `deferred` (past the
budget). Only a staged text is ever given to a code-blind session: the
record `CORPUS.tsv`, its titles and its locators, never. From revision 4 the
lint makes each filtered text and `candidates.tsv` again from the recorded
texts, rather than trusting them, and from revision 5 each text again from
its recorded bytes. `bin/cc-lint.sh --corpus PREFIX` checks the record (C-S0
to C-S7; a corpus with fewer than `corpus_min` candidate sentences that name
the target holds at `corpus-thin`).

**The approval of the corpus** (revision 5) is a `corpus` row of
`PREFIX-barrier.tsv`, written by `bin/cc-approve.sh PREFIX corpus-unreviewed`
from outside the campaign, by a person or by the simulated AO
(`--as-agent-simulated`). The script runs the gate, then checks the corpus in
an environment it builds (a fixed `PATH` whose system directories come
first, then `/usr/local/bin` and `/opt/homebrew/bin`, which a user may write
on macOS; an empty `HOME`; no proxy, no trust store of the caller, no
`PYTHON*`, `GIT_*` or `CC_CORPUS_*` variable): every kept row fetched again
from its locator with no redirect, its text made again from those bytes with
the recorded extractor and Python, the fetch's refusals decided again, and
every `tree:` row a document of the baseline. The pristine tree is checked,
not taken from the campaign's files: the `baseline`, `source_dir` and
`scope_dir` of `toe.json` must be those of the commit that added `toe.json`,
and a `sha256` anchor committed and unchanged since the commit that added it;
otherwise only a person approves that tree, asked explicitly, and the
simulated AO only one a person's earlier approval bound. The names list is
made again with `ctags --options=NONE` from the baseline's scope: every file
under the scope listed by the baseline with its content, and every file it
lists there present. The check runs with the Python that runs the script;
an HTML text recorded by another minor version of Python cannot be made
again, so the person runs the approval with that one
(`ROCQ_PYTHON_BIN=python3.12 bin/cc-approve.sh PREFIX corpus-unreviewed`).
The path and version of each tool are printed and recorded. It writes what
it bound to `PREFIX-intent/corpus-approval/<sha256>.tsv` (the digests of
`CORPUS.tsv`, of the seeds and of the names, the pin, the cut-off, the
baseline, the scope and toe.json's baseline keys, and the cells of every kept
row) and the row `corpus <sha256 of CORPUS.tsv>
documentation <sha256 of that file> - human:<name> <date>`. Rule C-S1 fails
while the current record has no such row whose file binds the files as they
are: the hold `corpus-unreviewed`. A row whose record no longer binds the
files approves nothing, and the corpus is approved again. **A limit, as for
every `human:` row:** the `corpus` row is not authenticated. Whoever can
write `PREFIX-barrier.tsv` and run the check can write a person's row, which
also lifts `R-CORPUS-ORIGIN`; the protection is that no role has the barrier
file or `bin/cc-approve.sh` in its tools or its stage, and the bench's
record of who ran what. Signing `human:` rows would be a change of its own. A locator that cannot be fetched again
during the approval is the hold `corpus-refetch-unavailable`: no row is
written, and the approval is run again. A simulated approval keeps cap
`R-CORPUS-ORIGIN`, which a person's row on the same digest lifts, and a
person's `bin/cc-approve.sh PREFIX intent-unreviewed` approves the corpus
first (or writes no intent row) while the corpus has no person's row.
**In this revision no document of the corpus is admissible:** each is
`quarantined` or `deferred` until the screener of a later revision exists
(C-S5 fails a `staged` row), and the two kinds above are the only sources of
intent.

<!-- f3: after: ## The rule -->
**The simulated AO and the corpus (depth format 3, revision 5).** The
simulated AO may also approve the corpus of depth format 3, with
`bin/cc-approve.sh PREFIX corpus-unreviewed --as-agent-simulated`, from
outside the campaign's sessions like its approval of the intent: the script
asks nothing, runs every check of the person's path, and writes the `corpus`
row as `human:agent-simulated` (*Admissible sources of intent*). It lifts the
hold `corpus-unreviewed` and nothing more: cap `R-CORPUS-ORIGIN` stays active
on ADV_SPM.1, ASE_OBJ.2 and ASE_REQ.2 until a person's row approves the same
digest of `CORPUS.tsv`, and a person's approval of the intent does not lift
it. It approves no corpus on a baseline other than the one a person
approved before.
