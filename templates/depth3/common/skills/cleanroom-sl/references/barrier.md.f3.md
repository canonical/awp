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
pinned format is 3, and never from the work tree. So:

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
  of format 3; `module-changed` when a `bin/cc_f3*.py` of the work tree
  differs from the pin's; `module-missing` when the pin is of format 3 and
  holds no module; `format-unsupported` for a pinned format above 3. The
  holds are `format-incomplete`, `format-3-integrity` and
  `format-unsupported` (`cc.md`, the hold table).
