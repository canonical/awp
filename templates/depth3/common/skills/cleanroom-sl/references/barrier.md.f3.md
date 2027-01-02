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
texts, rather than trusting them. `bin/cc-lint.sh --corpus PREFIX` checks the record (C-S0 to C-S4, C-S7; a
corpus with fewer than `corpus_min` candidate sentences that name the
target holds at `corpus-thin`). **In this revision no document of the
corpus is admissible:** each is `quarantined` or `deferred` until the
screener of a later revision exists, and the two kinds above are the only
sources of intent.

