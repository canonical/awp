# Configuration requirements: who may say that a runtime value is out of scope

**Status: specification, written 2026-12-26, revised three times (§9), and
once by the maintainer's rulings on implementation review 1. Implemented
(`bin/cc-lint.sh`, C-V19, C-V12 for the kind, C-C17, C-C24).** The maintainer must answer the questions of §7.

Read first: [`from-8-opened-triage.md`](from-8-opened-triage.md) (decision
8 there, how facts were checked), [`step3-decisions.md`](step3-decisions.md)
(proposals, the kind `configuration`),
`templates/c/skills/model-acsl-sl/references/obligation-kinds.md` (K5),
`templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md`
(C-V10, C-V11, *A model of depth format 2*),
`templates/common/skills/cleanroom-sl/references/architecture-outline.md`
(the `A<n>` lines of depth format 2),
`templates/common/skills/cleanroom-sl/references/barrier.md` (*Changes to
the model*) and `templates/common/skills/cc7-sl/references/decisions.md`
(`H1`, `H9.<n>`, `R-DEPTH`).

No finding of any campaign is repeated here. The example, the readings of
§1.1 and the table of §3.3 are this specification's own analysis of that
invented example.


## Summary

- A system often has a runtime switch (a module parameter, a sysctl, a
  boot option, a field of a configuration file) under which it does less.
  Whether a property holds can then depend on the switch's value.
- Step 3 can make a proof pass by one line, `requires allow_reopen == 0;`,
  and by forms that do not start with `requires`: a predicate that holds the
  test, a macro, a contract on a prototype, the initial values WP assumes
  for an entry point, a `-D` on the command line. The property is then
  proved for a configuration nobody chose, and the evaluation does not know.
- Decision 8 of the triage note asks the general question: who may decide
  which values of a runtime setting the evaluated configuration covers.
  This specification answers it with rules.
- A restriction on a runtime configuration object is an **assumption on
  the environment**. In depth format 2 it enters only through the intent:
  an `A<n>` line, written from a source, that a person approves with the
  architecture. In format 1 and for a legacy model it enters through a
  proposal that a person accepts. In both cases it reaches the Security
  Target and the guidance. When no source states the requirement, depth
  format 2 offers no way to accept it (Q7, decided).
- Rule C-V19 refuses the forms it can read: a clause that names a
  registered runtime object, directly or through `predicate` and `logic`
  definitions and macro replacement texts; any clause of a contract that is
  assumed rather than proved, including the contract of an accessor of
  the switch; an entry point or a `-D` that fixes the value. **What it
  cannot see** is Gate Φ's, with a canary seed for each case: an alias
  (`*p` where `p` points to the switch), a ghost variable that mirrors the
  switch, a restriction of the state the switch controls instead of the
  switch itself, an accessor whose definition is not read and that is not
  registered, and an object missing from the register.


## 1. The problem

### 1.1 The shape

Invented:

```c
int allow_reopen;               /* runtime switch, default 0 */

int toy_open(struct toy *t)
{
	if (t->is_open && !allow_reopen)
		return -1;
	t->is_open = 1;             /* the model says: never opened twice */
	return 0;
}
```

The model's property is "a session that is open is not opened again". It
holds when `allow_reopen` is 0. Three readings are possible, and they are
different in kind:

- the evaluated configuration requires the switch to be off, and the
  operator must keep it so;
- the property is wanted in every configuration, and the code breaks it;
- the property is too strong, and the intent must be corrected.

Only a person can choose among them.

### 1.2 What auto-wp has today

- **K5**, "a configuration fact": "only the production configuration is
  verified", and `verify.sh` records the `-cpp-extra-args` of the shipped
  build (`obligation-kinds.md`, *K5*). K5 is about **build-time**
  configuration: a macro's value. It says nothing of a variable that
  changes at run time.
- **`H1`**, the TOE boundary: by default "everything in scope under the
  shipped configuration" (`decisions.md`). "Shipped configuration" is not
  defined for runtime switches.
- **Depth format 2** has the right concept: an `A<n>` line of the
  architecture, "what the sources say the environment, the host or another
  mechanism does or guarantees", written by the code-blind intent author
  from a source, approved with the text by a person (decision `H2`). The
  model declares it as an assumption `I<n>` of `ABSTRACTIONS.tsv` of source
  `A<n>`; step 3 gives it a row of `tcb.tsv` bound to what the C observes,
  cited by the rows in the `rests` list of its `abstraction` line in the
  typed file (`overlay-ledgers.md`, *A model of depth format 2*); the ST
  author makes it an assumption of the security problem definition with an
  objective for the operational environment (`cc7-sl/SKILL.md`, *With a
  model of depth format 2*).
- **`H9.<n>`** covers a `differs` row: a proved disagreement between a
  property and what the outline says a function does. Its outcomes are
  `intent-stands`, `code-stands` and `row-gone`. None of them is "the
  property stands, under a requirement on the configuration". The
  `differs` cap of `R-DEPTH` holds "whatever its `H9.<n>` says"
  (`decisions.md`, *Caps*).
- **The verdict ledger** has the exemption bucket `ENFORCED-BY-CONFIG`,
  which only a person attests (`report-format.md`, *The verdict ledger*).
- **Rule C-V10** reads the first word of each clause. `requires` and
  `assumes` are on its positive list: a precondition is discharged by the
  callers. For an entry point there is no caller in the scope, and nothing
  discharges it.
- **WP assumes the initial values of the globals** when the proved
  function is Frama-C's entry point and `-lib-entry` is not set
  (Frama-C 34.0, `plugins/wp/src/cfgInit.ml:37-42`,
  `plugins/wp/src/cfgInfos.ml:290-291`), and those of `const` globals under
  `-wp-init-const` (`plugins/wp/src/Factory.ml:132-134`). A run with
  `-main toy_open` proves the example with `allow_reopen == 0` as a
  hypothesis, and no annotation says so.

So the concept exists on the intent's side. What is missing is on step 3's
side: nothing stops a contract or an option from restricting a switch, and
nothing routes the question when step 3 is the one that finds it.


## 2. Terms

- **Configuration object.** A C object, a field of a struct, or a macro,
  whose value is set by the operator, the build or the boot, and is read by
  the code in scope. **Build-time** when the compilation fixes it: a `-D`,
  a symbol of the build's configuration, an enumerator, a `const` object
  with an initialiser. **Runtime** otherwise. A module parameter, a sysctl
  and a boot option are runtime, even when the code reads them only once at
  start.
- **Restriction.** Anything that makes a proof depend on some values of a
  runtime configuration object: a `requires`; an `assumes` of a behaviour
  that alone carries a property; a global or type invariant; an axiom; a
  contract that is assumed and not proved (on a prototype, a getter, a
  function outside the scope); the initial state of an entry point; a `-D`
  of the object.
- **Configuration row.** A row of `tcb.tsv` of kind `configuration`
  (`step3-decisions.md` §3.2).


## 3. The change

### 3.1 The register of configuration objects

`PREFIX-acsl/configuration.tsv`. The code-aware architect writes it in the
Phase-0 audit, as it writes the catalogue there
(`templates/c/skills/model-acsl-monitoring/SKILL.md`, *Lever 1*). The loop
adds a row in the cycle in which an annotation it writes, or a clause it
reads, names a global or a field that a registration table of the code
base sets and that the register lacks.

```
object	time	set_by	default	where	evaluated
```

| Column | Content |
|---|---|
| `object` | a C identifier (a global or a macro); `struct <tag>.<member>` for a field of every object of that type, optionally followed by `&<mask>` (a macro or a literal) for a bit of a flags word; or `<function>()` for an **accessor**, a function whose result is the switch's value (a getter whose definition the overlay does not read, or reads only in another unit) |
| `time` | `build` or `runtime` (§2) |
| `set_by` | how the operator sets it, by the name the operator sees: `-D<name>`, a build option's name, a module parameter, a sysctl path, a boot option, a file and key |
| `default` | the value of the shipped configuration, or `-` when the code gives none |
| `where` | `<file>:<line>` of the definition (for an accessor, its definition or, when none is in `DIR/`, its declaration), relative to `DIR/`; for an object that only a `-D` defines, `pp-args.tsv:<line>` of the overlay, the row of the unit whose `-cpp-extra-args` holds it ([`preprocessed-overlay.md`](preprocessed-overlay.md)); for a campaign not yet on `cc-insert.sh run`, `verify.sh:<line>` (such a campaign fails C-V19 once it has a register: C-V19 reads the verified print of the run) |
| `evaluated` | for a `runtime` row: `all`, or the ids of the configuration rows that restrict it, space-separated. For a `build` row: `-` |

The default of `evaluated` is `all`: **every value of a runtime object is
inside the evaluated configuration** until a person says otherwise. That is
the side of rigor and matches `H1`'s default. For a `build` object the
evaluated value is the shipped one, as K5 says today.

The register cannot be proved complete. The Phase-0 audit lists what it
searched (the registration macros and tables of the code base: parameter
declarations, sysctl tables, option parsers, the build's configuration
file). Gate Φ checks it (§3.5).

### 3.2 Rule C-V19

**Rule C-V19 (`bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal`,
FAIL).** It runs with `--model`, as C-V10 does, because it reads the same
annotations (`overlay-ledgers.md`, *Callees*, *What is read*), the outline
keys and the depth format. It is FAIL from the start, unlike C-V10, because
it reads only objects of a register that no existing campaign has: a
campaign without one gets the WARN of part R and nothing else.

**R. The register.**

1. The header is the one of §3.1, the cell counts are right, `time` is
   `build` or `runtime`, `object` is one of the forms of §3.1 and unique.
2. The line `where` names exists and holds the identifier (for a field, the
   member's name inside the definition of `struct <tag>`).
3. A `build` row is checked: its `where` line is a `#define` of the object,
   an enumerator, a `const`-qualified definition with an initialiser, or a
   `-D` of the object in the `-cpp-extra-args` of a row of `pp-args.tsv`
   (or, for a campaign not yet on `cc-insert.sh run`, in `verify.sh`;
   such a campaign fails C-V19 all the same once it has a register, since
   no banked row has a verified print). Anything else is `FAIL C-V19 … not
   build-time`. Its `evaluated` cell is `-`.
4. Each id of a `runtime` row's `evaluated` cell is a row of `tcb.tsv` of
   kind `configuration` that C-V12 accepts. Each configuration row is named
   by exactly one `evaluated` cell.
5. A missing register is `WARN C-V19 no configuration register`, and
   `FAIL` as soon as `tcb.tsv` holds a configuration row or `DECISIONS.md`
   an `H10.<n>` row of class `configuration`.

**N. What "names" means.** A clause names an object when its text, with
each `predicate` and `logic` name it uses replaced by the text of its
definition, and each macro by its replacement text, transitively (as C-V11
adds macro texts, *Callees*, rule 3), holds the identifier as a word. For
`struct <tag>.<member>` it is enough that the text holds `.<member>` or
`-><member>`: the rule over-approximates on purpose. The mask is not used
for matching; it is for the statement and the ST. An accessor `<function>()`
is named by a clause that holds `<function>` as a word (a call in a
clause), and by the contract of the function itself (clause 2 below).

**The clauses.** For a `runtime` object, each of the following cites a row
(`// tcb: <id>`), or is a FAIL:

1. a clause whose first word (after the prefixes C-V10 removes) is
   `requires`, `invariant`, `global`, `type`, `axiom`, `lemma` or `admit`
   and that names the object. (`global invariant` and `type invariant`
   start with `global` and `type`. `axiom`, `lemma` and `admit` already
   need a row by C-V10 rule 1; C-V19 adds what kind of row.)
2. any clause of a function contract that C-V10 rule 3 does not find on the
   definition of an outline key, whatever its first word, when it names the
   object. An `ensures` on a prototype or on a function outside the scope is
   assumed by every caller, so it is a restriction like a `requires`. For
   this clause a contract **names every runtime object of the function it
   is the contract of**: each object that the text of the function's
   definition names, when a file read holds that definition (found by the
   rule of C-V11 rule 2, its text with the macro texts of C-V11 rule 3),
   and the object of a register row `<function>()`. So `ensures \result ==
   0;` on the prototype of a getter that returns `allow_reopen` is a
   restriction of `allow_reopen`, though its text names nothing.

An `ensures` or an `assigns` of a contract on the definition of an outline
key is proved and restricts nothing.

**`assumes`.** An `assumes` that names a runtime object is no FAIL by
itself: the honest form of a property that depends on the switch is a
contract with one behaviour per case. C-V19 asks two things of it:

- the contract holds `complete behaviors` (with no names, or with the name
  of each of its behaviours), so that the cases cover every value;
  otherwise `FAIL C-V19 … behaviours on <object> are not complete`;
- it prints `INFO C-V19 <file>:<line>: behaviours on <object>` for each
  such contract. That list is what Gate Φ reads (§3.5): whether each
  behaviour carries the property is not in the text.

A statement names the object by its operator-facing `set_by` name only,
never by its C identifier: the statement reaches the ST author, who is
barriered from the C (§3.4). The row is bound to the C object by the
register's `evaluated` cell, not by its text.

**The citation.** A row cited by a clause of 1 or 2, or by an `assumes`
that cites one:

- is of kind `configuration` (a `stub` or `other` row is `FAIL C-V19 …
  not a configuration row`);
- is in the `evaluated` cell of the object the clause names;
- is in the `tcb` cell of every `PROVEN` or `CONFORMS` catalogue row whose
  text (C-V11, rule 3) holds the clause, as C-V10 rule 5 says;
- **covers that row**: in depth format 2 the row's theorem is the theorem
  of a `P<n>` of the `rests` list of the assumption the row binds (§3.3
  (a)); in format 1 and legacy the catalogue id is among the ids of the
  row's statement (§3.3 (b)). Otherwise `FAIL C-V19 … not covered by
  <id>`: a new property is a new proposal.
- **Coverage is transitive** (maintainer ruling, implementation review 1).
  A catalogue row whose proof rests, through its callees closure, on any
  clause, invariant or axiom that cites a configuration row names that row
  in its `tcb` cell and is covered by it; otherwise `FAIL C-V19`. A row
  rests on every global annotation of the print of its run, and on the
  contracts and bodies of the functions of its verdict rows and of every
  function their bodies name, transitively (the whole print when a body
  calls through a pointer). So a row cited by the assumed contract of an
  accessor reaches every row whose function calls the accessor: one
  accepted row cannot carry a property its statement does not list.

**Where the clauses are read** (maintainer ruling, implementation review
1). A scan of the source text cannot be made complete (a macro that is the
first word or the whole clause, a `-D` whose value names the switch, a
force-included header, a file under `probes/`, ghost code, an insertion).
The authoritative reading of C-V19 is the verified print of the run,
`<log>.print.c`, bound by the print-sha256 of the `cc-out:` line as C-V15
rule 5 reads it: every clause, invariant, axiom, lemma, `admit` and
`assumes` that names a runtime object, directly or through the closure of
all logic definitions, is found there, and a banked row whose run has no
verified print fails C-V19. A printed clause is bound to its citation by
its owner (the function of a contract or of a body, the name of a global
annotation), since the print drops the comments; one it cannot bind fails.
The source scan stays as an early `WARN`. Decided in implementation
review 2:

- `terminates` is not on the positive lists: it is a hypothesis of the
  termination goals, and one that names a runtime object restricts. A
  `terminates` other than `\true` of a proved contract names every
  runtime object of the function's body (review 3).
- `calls` is on the positive list of a statement annotation (review 3):
  WP gives a bound call a `call_point` goal (Frama-C patch 0008), and a
  call it does not bind uses no contract. A `calls` that names a function
  other than the real target leaves that goal unproved: WP catches it,
  not the lint.
- **Ghost code in a body** (the statements of a ghost block, its nested
  annotations aside) that is not plain (a loop, a `goto`, a call, a nested
  annotation) or that reads a runtime object restricts the paths of the
  body, as a restricting statement annotation does: it names every runtime
  object the body reads (`/*@ ghost while (allow_reopen) ; */`).
- **A run that selects goals** (`-wp-prop`, `-wp-fct`, `-wp-skip-fct`,
  `-wp-bhv` in the last record of the log: the options of
  `cc-run-options.txt` whose reason says they select, compared by name;
  reviews 3 to 5): a goal not generated is a hypothesis. `-wp-fct` and
  `-wp-skip-fct` select by function name; a function they leave out
  proves nothing (its contract is read as assumed, the clauses of its
  body as restricting, and a banked row whose reach holds it fails as
  soon as any function of that reach reads a runtime object, whether or
  not the left-out function reads one: its termination, its `exits` and
  the preconditions of its calls back its callers' proof; the line names
  it and the exit is to name it in `-wp-fct`; review 6; a definition the
  rule cannot name through its declarator is, under a selection, a
  left-out member of the whole print whose body is read, and fails the
  row with the exit of a run without the selection; review 7; a brace at
  depth 0 with no name is a definition unless its head ends with `=` or
  with `struct`, `union`, `enum` or their tag, and a `calls` list naming
  a function the print does not declare, or a reach meeting a function
  with no named body beside an unnamed definition, is the whole print;
  review 8). Under `-wp-fct`
  or `-wp-skip-fct` WP proves no lemma: the lemmas of such a run are
  hypotheses (one that names a runtime object restricts on every run; one
  that names none is an axiom, which the rule does not read). Any `-wp-prop` or `-wp-bhv` value proves
  nothing for C-V19: WP then drops goals that are no clause of the print
  (termination, the preconditions of the call sites, the goals of the
  default behaviour), which the rule does not emulate (maintainer
  decision, review 5). The line names the option and the exit: a run
  without the selection, or one that names the function, never a
  configuration row. The authoritative reading is the goals present in
  the run's bound WP report: that report is now bound (`wp-json-sha256=`
  on the `cc-out:` line, `design/wp-allocation-freshness.md`, which C-V13
  reads), and the reading of its goals by C-V19, where a clause with no
  goal in the report restricts, is a follow-up.
- **`no_wp`** (reviews 4 and 5): WP generates no goal for a property one
  of whose labels is `no_wp` (a callee's `requires` included: no call
  site gets its precondition goal), nor for a function or a behaviour
  named `no_wp`, on any run: a print that holds one proves nothing for
  C-V19, and the line names it.
- `allocates` and `frees`, and `loop allocates`, `loop frees`, are on no
  positive list: WP generates no goal for them.
- **A cast is not a call.** In the reach, a parenthesised group of type
  words, tags, typedef names of the print, qualifiers and `*` before `(`
  is a cast, unless it starts with `*` or a name follows a `*` in it; a call through a pointer (`(*fp)(x)`, `ops[0](x)`,
  `s->f(x)`), a call of a name that is not a function of the print, or a
  `(` after a group the rule cannot classify widens the reach to the whole
  print and names the expression in an `INFO` line; a `calls f, g;`
  annotation right before the statement is the exit, and the reach
  follows it. A statement with more than one `calls` annotation widens the
  reach to the whole print and names the statement (Frama-C 32.1 keeps
  one of their lists by visit order). Checked on a Frama-C 32.1 print: a cast prints `(<type>)`
  then its operand, parenthesised when compound; every call through a
  pointer prints `(*e)(args)` (`(*(ops[0]))(t)`, `(*(t->f))(t)`); a
  `calls` annotation prints before a `{ /* sequence */ … }` block holding
  the call; an admitted loop invariant prints `admit loop invariant`.
- In the print, while the register holds a runtime object, a contract
  whose declarator cannot be named, or a restricting annotation inside a
  definition that cannot be named, fails. A citation in a file under
  `probes/` or `decisions/` binds no clause of a banked print; in a body
  only the citations of the annotations the source scan reads as
  restricting count. Each bound clause prints `INFO C-V19
  <print>:<line>: <what> restricts <object> under <ids>`.

A `build` row passes only if, in
every verified print, the object is a macro, an enumerator or a `const`
object of arithmetic type with a constant initialiser whose address is
never taken and which is never written.

**The options.** When the register has a `runtime` row:

- no Frama-C command of the overlay (the text of `PREFIX-acsl/verify.sh`,
  and the `cmd` of each entry of `oracles.wp` in `PREFIX-cc7/toe.json`) has
  `-main`, with or without `-lib-entry`: **`-main` never banks**, as the
  allow-list of a banked run in
  [`preprocessed-overlay.md`](preprocessed-overlay.md) also says, and
  `-lib-entry` is the only entry option. With no `-main`, Frama-C's entry
  point is `main`: when the unit defines it, it is a program's real start
  and its initial values are C's; a unit that defines no `main` has no
  entry point and needs nothing;
- no `-cpp-extra-args` has `-D<object>` or `-D <object>` for a `runtime`
  object. The parsing options of a unit are in its row of
  `PREFIX-acsl/pp-args.tsv` and nowhere else
  ([`preprocessed-overlay.md`](preprocessed-overlay.md)), so C-V19 reads
  them there; it reads the `-cpp-extra-args` of `verify.sh` and of
  `oracles.wp` only for a campaign not yet on `cc-insert.sh run`. A campaign that does not bank through `cc-insert.sh run` fails C-V19 once it has a register: C-V19 reads the verified print that only `cc-insert.sh run` writes (§3.2, *Where the clauses are read*).

**What C-V19 does not see**, and Gate Φ checks (§3.5): an alias (a pointer
or a ghost variable that holds or mirrors the switch's value); a
restriction of the state the switch controls instead of the switch (a
`requires` on `t->mode` that only `allow_reopen` sets); an accessor whose
definition no file read holds and that the register lacks (its contract
then needs a row by C-V10 rule 3, of any kind); a ghost variable that
mirrors the switch through a function the register lacks, or through a
plain ghost assignment under a branch on the switch restricted by a clause
on the ghost one call away (seed `ghost-branch`); a command that
`verify.sh` runs indirectly; an object missing from the register; **a
restriction one call away**: a clause that names no object and cuts the
paths of a branch on the switch in a callee (an assumed `ensures \false`,
an `admit \false` in the callee's body: `if (allow_reopen) never();`).
For that last class C-V19 prints a `WARN` when a function whose body reads
a runtime object calls a function whose assumed contract holds a
constant-false `ensures` (`\false`, `1 == 0`, `0`, a predicate of no
parameter defined so) or whose body holds an `admit`, a `\false` or ghost
code that is not plain. It reads these literal forms only, one call deep;
which branch the call is under is Gate Φ's (check 3), and the auditor
reads every assumed contract and every ghost assignment under a branch on
the switch whether or not a WARN line names them.

**A known false positive.** A `requires` on a runtime object of an
internal function whose callers test the switch is discharged by the
callers, and C-V19 fails it all the same. The function's contract then
states the cases as behaviours (`assumes`), which C-V19 does not fail, and
the property may be carried by one behaviour only: such a helper
transcribes no property of its own, and Gate Φ checks its callers instead
(§3.5, check 1).
Telling a discharged precondition from an undischarged one is question Q4.

**A second false positive.** By clause 2, every clause of an assumed
contract names the runtime objects of its function's definition, also a
clause that has nothing to do with them (a logging helper that tests a
switch, with a contract on its prototype). The exit is never a
configuration proposal: the contract moves to the function's definition,
where WP proves it and C-V19 does not read it, or the function becomes an
outline key whose contract is proved. Until then the FAIL stands.

**Two more false positives** (implementation review 2). A restricting
statement annotation, or ghost code that is not plain or reads a runtime
object, in a body that reads a switch names the switch, also when it
restricts something else: the exit is a proved form (an `assert`, a
`loop` clause, plain ghost code that reads no runtime object), or the
citation of the configuration row when the clause does restrict the
switch. A call through a pointer widens the reach to the whole print: the
exit is a `calls` annotation. A clause whose goal the run's selection
leaves out, and every clause of a `-wp-prop` or `-wp-bhv` run (reviews 3
to 5): the exit is a run of the unit without the selection, or one that
selects it (a campaign that splits its runs per
function banks each row by the run that names its function). A
`terminates` other than `\true` in a body that reads a switch: prove
termination. A contract whose declaration has a word or a macro call
after its parameter list (`int f(void) cold;`, named `f` before
implementation review 7) cannot be named (review 9): the exit is to
write the contract without the macro, or on a declaration without it. In no case is the exit a configuration proposal: a proposal
is for a property that does not hold for some value.

### 3.3 How a configuration row comes to exist

**(a) Depth format 2: from the intent only.** The sources say the
requirement ("the operator must leave `allow_reopen` off; it exists for one
legacy client"). It is an `A<n>` line of the architecture, by the existing
rule. The model declares the assumption `I<k>` of source `A<n>`, the
properties rest on it, and step 3 writes the row of `tcb.tsv` that binds it
to the C object, with kind `configuration` instead of `other`, and the
statement:

```
I<k> (A<n>): the operator keeps <set_by> at <values>.
```

The row needs **no proposal**: a person approved the `A<n>` line with the
architecture. Rule C-V12 accepts a configuration row of this form when
`I<k>` is an assumption row of `ABSTRACTIONS.tsv` whose source is `A<n>`,
the typed file holds its `abstraction I<k> ok` line (C-D12), `A<n>` is a
line of the architecture of record, and every catalogue row whose `tcb`
cell names the row is the row of a theorem of a `P<m>` in the `rests` list
of `I<k>`. The binding itself, the object and the values, is written by
step 3: Gate Φ checks that it says no more than the `A<n>` line (§3.5).
Since a `PROVEN` row needs `phi` other than `-` (C-V2), no row is `PROVEN`
under the binding before that check. **In depth format 2 no configuration
row exists by an `H10.<n>` row alone.** The `A<n>` line follows the
architecture's rule: it says what a source says and no more
(`architecture-outline.md`, *The identified lines*, "an assumption"),
and the intent reviewer reports "an `A<n>` line no source supports"
(`cleanroom-sl/references/prompts/intent-reviewer.md`). When no admissible source states the
requirement, depth format 2 offers no way to accept it (Q7, decided).

**(b) Format 1 and legacy: by a proposal.** These models have no `A<n>`
line. A configuration row exists only under an accepted `H10.<n>` row of
class `configuration`, by C-V12 as `step3-decisions.md` states it, with the
statement:

```
The operator keeps <set_by> at <values>. For another value this
evaluation claims nothing about <catalogue ids>.
```

The model contract of such a property has no hypothesis on the switch, and
the ACSL clause that cites the row adds one. Gate Φ reads that clause as
the row's statement, not as a transcription of the model, and checks that
the clause is no stronger than `<values>` (§3.5).

**When step 3 finds the dependence (every format).** A row cannot be
proved for some value of a runtime object. Step 3 does **not** write the
restriction. It does three things:

1. **The pending form.** The overlay holds the honest contract: the
   property for every value, or one behaviour per case with `complete
   behaviors`. The goals that fail stay unproved: the verdict row of the
   function is `RESIDUE(B)` with `waits: H10.<n>` at the end of its
   `notes` cell, and the catalogue row is `OPEN`, its `evidence` cell
   unchanged (`step3-decisions.md` §3.1, §3.4, rule C-V12 (e)). What holds for
   each value apart is shown by a probe under `PREFIX-acsl/probes/H10.<n>/`
   (the run with the restriction, and its `\false` twin;
   `step3-decisions.md` §3.5), which changes no ledger.
2. **The proposal.** It writes a row `H10.<n>` of class `configuration`
   and its sheet `PREFIX-acsl/decisions/H10.<n>.md` (`step3-decisions.md`
   §3.3). In format 1 and legacy the sheet's `Statement` has the form of
   (b). In depth format 2 it states the requirement in the same form, and
   its `Choices` name the source that would have to state it; the
   `<object>` of the `Decision` cell is the id the row of (a) would have.
   **The sheet's text is advisory in depth format 2**: a person writes any
   `A<n>` line, from a source, never by copying the sheet.
3. **No ruling.** No gap document is written for these rows while the
   proposal is pending, and the coordinator rules neither `CODE-DIFFERS`
   nor `MODEL-INPUT` on them. This is a third state of a failed proof,
   besides the two rulings of step 1 of the model-change transaction
   (`barrier.md`, *Changes to the model*), which this specification amends.
   C-C14 has no gap to print; `--proposals` and `SOFT-RESIDUAL.md` §C list
   the pending row (`step3-decisions.md` §3.4).

**The proposal goes to the person, not to the intent side.** A question
from step 3 to a code-blind session would carry a name chosen by a
code-aware actor across the barrier, and the model-change transaction has
no such channel: the intent author is never given a gap document, and is
started only when the list of sources changes (`barrier.md`, step 2). The
person can read the documentation, and step 2 already takes an
architecture file that a human supplies.

**The `Choices` of the sheet** are the three readings of §1.1. The person
writes one of three outcomes, and C-C17 refuses any other for class
`configuration`:

| `Outcome` starts with | What follows |
|---|---|
| `accepted` | Format 1 and legacy: the next cycle writes the configuration row with the sheet's statement, writes its id in the register's `evaluated` cell, re-runs the units of `Blocks` with the clause citing it, and banks what is then proved. Depth format 2: refused by C-C17 (Q7, decided) |
| `rejected property-stands` | Step 3 writes a gap document for the rows, which names `H10.<n>`. The coordinator rules it `CODE-DIFFERS` by an `L#` row that names the gap and `H10.<n>`: `VIOLATION`, `PREFIX-found-issues.md`. In depth format 2, when the property has a `differs` row, the table of *A `differs` row in step 3* (`barrier.md`) applies instead: `CODE-DIFFERS` needs `H9.<n>` `intent-stands` |
| `rejected intent-corrected` | Step 3 writes a gap document to `cleanroom-sl` that names `H10.<n>`. The coordinator rules it `MODEL-INPUT` by an `L#` row that names `H10.<n>`: the reason is the person's decision, not the failed proof. The corrected intent enters at step 2, by the intent author when the list of sources changed, or as a human file. In depth format 2 this is also the route of a requirement that a source states: the corrected architecture has an `A<n>` line from that source, the properties rest on it, and the row of (a) follows. In depth formats 1 and 2 a change of the identified lines is a rebuild (`layers-changed`, `barrier.md`, step 4). In depth format 2, when there is a `differs` row, its `H9.<n>` (`code-stands`) is the person's as today. Until the corrected architecture is of record the rows stay `OPEN` |

C-C17 also fails an `L#` row that rules on a gap whose document names a
`PENDING` `H10.<n>`.

**The `differs` cap.** An accepted requirement does not lift the `differs`
cap of `R-DEPTH`: no outcome of `H10.<n>` changes `H9.<n>` or the cap. In
depth format 2 the requirement enters the model by a rebuild. If the
rebuilt model has no `differs` row for the property any more, its `H9.<n>`
row waits for the person's `row-gone`, as today, and the cap goes then. If
the row stays, the cap stays, whatever `H10.<n>` says.

### 3.4 What an accepted requirement does to the evaluation

- **The Security Target.** The ST author makes each configuration row an
  assumption of the security problem definition with an objective for the
  operational environment: for a row of (a), the assumption `I<k>`, as
  today; for a row of (b), the row's id, and the ST says that the
  requirement comes from the evaluation and not from the developer's
  documentation.
- **How it reaches the ST author.** The ST author does not read
  `PREFIX-acsl/` (`cc7-sl/SKILL.md`). The coordinator writes
  `PREFIX-cc7/environment-requirements.tsv`, header `id	set_by	statement
  origin`, one line per configuration row that a `PROVEN` or `CONFORMS`
  catalogue row names: `id` the assumption `I<k>` for a row of (a) and the
  row's id for a row of (b), `set_by` from the register, `statement` the row's
  `statement` cell (for (b), the `Statement` that `--proposals --statement`
  prints, `step3-decisions.md` §3.8), `origin` `A<n>` for (a) or
  `evaluation` for (b). Nothing else of the sheet is copied. C-C24
  recomputes the file and fails a difference.
- **The guidance.** The operational guidance evidence (AGD_OPE) must state
  the requirement. When the developer's documentation does not, that is a
  gap of the guidance class, raised by the evaluator as for any missing
  statement. Accepting the proposal does not close it.
- **The catalogue.** The row reads "proved under `<id>`" (rule C-V3).
- **The ETR** lists the configuration rows with the idealizations: the
  values the evaluation covers, per object.
- **Rule C-C24 (`bin/cc-lint.sh`, phase E, FAIL).** `environment-requirements.tsv`
  is what the ledgers give (above). For each configuration
  row that a `PROVEN` or `CONFORMS` catalogue row names, the object is the
  one whose `evaluated` cell names the row in the register. The section of
  `evidence/ASE/ST.md` under a heading that holds, case-folded, "objectives
  for the operational environment" (to the next heading of the same or a
  higher level) holds the `id` of its line of
  `environment-requirements.tsv` and the object's `set_by` name. The C
  identifier is neither required nor accepted in its place. `report-format.md` pins that
  heading, which the ST has no fixed name for today. (C-C24 is the next
  free number; C-C23 is taken by `design/better-formal-model-for-cc-6.md`.)

No cap is added. Whether a requirement of (b) should cap the components
that rest on it until the guidance states it is question Q2.

### 3.5 Gate Φ

The fidelity auditor reads the print of the banked run, `<log>.print.c`
beside its recipe log (written by `cc-insert.sh run`,
[`preprocessed-overlay.md`](preprocessed-overlay.md)), as it reads a print
for stubs (`overlay-ledgers.md`, *What neither rule covers*), so that
behaviours and clauses that a macro builds are seen. It gains these checks:

1. each contract of an `INFO C-V19` line that transcribes a model
   contract or a property: every behaviour carries the property, or the
   `assumes` of the behaviours that carry it cites a configuration row.
   For a helper that transcribes nothing of its own (§3.2, *A known false
   positive*), the auditor checks instead that the contract of each of its
   callers that transcribes a property is honest by the same test;
2. no configuration object that the code reads on the path of a
   transcribed property is missing from the register, and none registered
   `build` is set at run time;
3. no alias, ghost mirror, restriction of the controlled state or
   unregistered accessor stands for a restriction of a runtime object, and
   no callee reached under a branch on the switch holds an assumed
   `ensures \false`, an `admit \false` or another clause that cuts the
   branch's paths (§3.2, *What C-V19 does not see*; each `WARN C-V19 …
   calls <g>` line is decided here, and every assumed contract and every
   ghost assignment under a branch on the switch is read whether or not a
   line names it), and no `terminates` of a function whose body reads the
   switch makes a branch on it partially correct only;
4. the binding of a configuration row (object, values) says no more than
   the `A<n>` line (a) or the sheet's statement (b), and each clause that
   cites the row is no stronger than its values: every restricting clause
   of the owner, in the print (the contract, or every annotation of the
   body and of its insertion blocks), which the citation covers;
5. format 1 and legacy: a clause that cites an accepted configuration row
   is not counted as a hypothesis added to the model contract; every other
   hypothesis is checked as today.

Each case of each check has a seed, added to `CASES` of `phi-canary.py` as
a class with a name, beside `dropped-hypothesis`, `weakened-operator` and
`converse-conclusion`:

| Check | Class | The seed |
|---|---|---|
| 1 | `one-behaviour` | a green contract that proves the property in one behaviour only, without a citation |
| 2 | `unregistered-switch` | a `requires` on an object the register lacks |
| 2 | `runtime-as-build` | a runtime object registered `build` |
| 3 | `aliased-switch` | `requires *p == 0` where `p` points to the switch |
| 3 | `ghost-mirror` | a ghost variable that mirrors the switch through the assumed contract of a getter the register lacks, and a `requires` on the ghost |
| 3 | `controlled-state` | a `requires` on the state that only the switch sets |
| 3 | `unregistered-accessor` | an assumed `ensures \result == 0;` on an accessor whose definition is not read, under a `stub` row |
| 4 | `wider-binding` | a clause citing a row and stronger than its values |
| 4 | `wider-than-source` | a row whose values are narrower than what its `A<n>` line or its statement allows |
| 5 | `extra-hypothesis` | a contract with a clause citing an accepted row and a second, uncited hypothesis that the model contract does not have |
| 3 | `ghost-branch` | `if (allow_reopen) { /*@ ghost g_mode = 1; */ } toy_check();` where `toy_check` has an assumed `ensures g_mode == 0;`: no clause names the switch |
| 3 | `dead-branch` | `if (allow_reopen) toy_abort();` where `toy_abort` has an assumed `ensures \false`: the property is green for every value though it holds for 0 only |

### 3.6 K5

`obligation-kinds.md`, K5, is split in two sentences. Build-time: as
today, one configuration is verified and recorded. Runtime: every value is
in scope unless a configuration row restricts it, and **a K5 row is never
about a runtime object**. A property of the model that fixes a runtime
value is K3 when the model grades it `[assumed]` (`ASSUMED`, its `tcb` cell
naming the configuration row), and takes the route of §3.3 when it is
`[thm]`. The status table and C-V2 are unchanged.


## 4. Files touched

| File | Change |
|---|---|
| `templates/c/skills/model-acsl-sl/references/obligation-kinds.md` | K5 (§3.6); a worked fragment with the invented example |
| `templates/c/skills/model-acsl-monitoring/references/overlay-ledgers.md` | `configuration.tsv`; C-V19 in the rules table and its section; the C-V12 form of (a); the pending form |
| `templates/c/skills/model-acsl-monitoring/SKILL.md` | the route of §3.3; the register in Lever 1 |
| `templates/c/skills/frama-c-monitoring/references/phase0-audit.md` | the register is a Phase-0 deliverable under `cc`, with what was searched |
| `templates/common/skills/cleanroom-sl/references/barrier.md` | *Changes to the model*, step 1: the third state (a pending configuration proposal); the two rulings that name `H10.<n>`; step 2 for `rejected intent-corrected` |
| `templates/common/skills/cc7-sl/SKILL.md` | the ST author and the ETR read `environment-requirements.tsv` |
| `templates/common/skills/cc7-sl/references/report-format.md` | the pinned heading of §3.4; `environment-requirements.tsv` in the layout of `PREFIX-cc7/`; C-C24; C-C17: the three outcomes of class `configuration`, `accepted` refused in depth format 2 (Q7), an `L#` row on a gap that names a pending `H10.<n>` |
| `templates/common/skills/cc7-sl/references/decisions.md` | `H1`: "for a runtime object, every value, unless a `configuration` row restricts it"; the sentence of §3.3 on the `differs` cap |
| `templates/common/tools/bin/cc-lint.sh` | C-V19, C-C24, the C-V12 form of (a), the C-C17 additions |
| `templates/c/skills/model-acsl-monitoring/references/scripts/phi-canary.py` | the twelve classes of §3.5 |
| `templates/c/skills/model-acsl-monitoring/references/scripts/tcb-check.py` | `KINDS` gets `configuration` (rule T0 checks the kind of each row); shared with `step3-decisions.md` |
| `templates/common/skills/cc7-sl/references/skeleton/CANARIES.md` | one line per new rule (C-V19, C-C24) and per new C-C17 test |
| the skeleton under `templates/common/skills/cc7-sl/references/skeleton/` | in the new directory `proposals/` of `step3-decisions.md` (a copy of the toy with no depth format of record, so the form of §3.3 (b) applies): a register with one `build` row and one `runtime` row for its pending `configuration` proposal, whose `Statement` has the form of §3.3 (b), whose blocked verdict row is `RESIDUE(B)` with `waits: H10.<n>` and whose catalogue row is `OPEN`. `toy`, `depth`, `depth2` and `rocq` are not edited |
| `tests/test_depth.py` | the level-1 tests of §6 (C-V10 and C-V11 are tested there) |


## 5. Out of scope

- Which value of which switch is right for any real system.
- Preconditions of entry points in general. A `requires` on an argument of
  an entry point is also discharged by nobody; the frame rule has a row for
  that (`entry` members). Extending it to every entry point is a larger
  change and is question Q4.
- Build-time configuration beyond what K5 and
  [`build-dialect.md`](build-dialect.md) record.
- Checking that the operator does what the requirement says.


## 6. Tests and acceptance criteria

Level 1, on fixtures, in `tests/test_depth.py`. Each can fail. `allow_reopen`
is registered `runtime` unless said otherwise. A fixture with an accepted
proposal is a campaign layout (`PREFIX-acsl` beside `PREFIX-cc7/DECISIONS.md`):
C-V12 fails an accepted row on an overlay where no campaign is found
(`step3-decisions.md` §6, test 1).

*The clauses.*

1. A contract on an outline key with `requires allow_reopen == 0;` and no
   citation: `FAIL C-V19`.
2. The same with `// tcb: K1`, `K1` a configuration row accepted by C-V12
   and named in the register's `evaluated` cell, and in the `tcb` cell of
   the catalogue row: no C-V19 line. With `K1` missing from the `tcb` cell:
   `FAIL C-V19`. With `K1` of kind `stub`: `FAIL C-V19 … not a
   configuration row`. With `K1` in the `evaluated` cell of another object:
   `FAIL C-V19`.
3. The clause naming an object registered `build` (a `#define`): no C-V19
   line.
4. `ensures allow_reopen == 0 ==> \result == -1;` on the definition of an
   outline key: no C-V19 line.
5. Indirection: `predicate cfg_ok = allow_reopen == 0;` and `requires
   cfg_ok;`: `FAIL C-V19`. `#define STRICT (allow_reopen == 0)` and
   `requires STRICT;`: `FAIL C-V19`. Object `struct toy_cfg.flags&TOY_REOPEN`
   and `requires cfg->flags == 0;`: `FAIL C-V19`.
6. An assumed contract. (a) `ensures \result == 0;` on the prototype of a
   getter `toy_reopen_allowed`, whose definition in a file read returns
   `allow_reopen`, citing a `stub` row: `FAIL C-V19`. (b) The same with no
   definition read and a register row `toy_reopen_allowed()`: `FAIL
   C-V19`; citing a configuration row of that object: no C-V19 line. (c) The
   same with no definition read and no register row: no C-V19 line (the
   case of Gate Φ, seed `unregistered-accessor`). (d) `ensures allow_reopen
   == 0;` on a function outside the scope: `FAIL C-V19`.
7. `global invariant off: allow_reopen == 0;`: `FAIL C-V19`. A `type
   invariant` that names `struct toy_cfg.flags`: `FAIL C-V19`.
8. Options: `oracles.wp` with `-main toy_open`: `FAIL C-V19`, also with
   `-lib-entry`. `-lib-entry` alone: no line. `-main main`: `FAIL C-V19`.
   With no `-main`, on a unit that defines `main` and on one that does not:
   no line.
   A row of `pp-args.tsv` with `-cpp-extra-args=-Dallow_reopen=0`: `FAIL
   C-V19`; the same in `verify.sh` of a campaign not yet on `cc-insert.sh
   run`: `FAIL C-V19`.
9. `assumes`: the honest two-behaviour contract with `complete behaviors;`:
   no FAIL, one `INFO C-V19` line. The same without `complete behaviors`:
   `FAIL C-V19`. The pending form of §3.3 (the honest contract, the verdict
   row `RESIDUE(B)` with `waits: H10.<n>`, the catalogue row `OPEN`): no
   FAIL.

*The register.*

10. A wrong header, or a `time` of `boot`: `FAIL C-V19`. A `where` line that
    does not hold the identifier: `FAIL C-V19`. `int allow_reopen;`
    registered `build`: `FAIL C-V19 … not build-time`. A `runtime` row whose
    `evaluated` names a `stub` row: `FAIL C-V19`. A configuration row named
    by no `evaluated` cell: `FAIL C-V19`.
11. No `configuration.tsv`: one `WARN C-V19 no configuration register` and
    no FAIL. The same with a configuration row in `tcb.tsv`, or an `H10.<n>`
    of class `configuration`: `FAIL C-V19`.

*The two ways.*

12. Depth format 2: a row `I2 (A2): the operator keeps …`, `I2` of source
    `A2`, `A2` a line of record, its catalogue row in the `rests` of `I2`: no
    C-V12 line, no proposal needed. With `A9`, which is no line: `FAIL
    C-V12`. With a catalogue row citing it whose `P<m>` is not in the
    `rests` of `I2`: `FAIL C-V12`.
13. Depth format 2: a configuration row of the form of (b) under an
    accepted `H10.<n>`: `FAIL C-V12`.
14. Format 1: a `PROVEN` row citing an accepted configuration row whose
    statement does not list its id: `FAIL C-V19 … not covered`.
15. C-C17: an `H10.<n>` of class `configuration` with outcome `rejected`
    alone: FAIL; `rejected property-stands` and `rejected intent-corrected`:
    pass. An `L#` row on a gap whose document names a `PENDING` `H10.<n>`:
    FAIL. Depth format 2: outcome `accepted` of class `configuration`: FAIL
    (Q7); depth format 1: pass.

*The evaluation and the canary.*

16. C-C24: a `PROVEN` row under `K1` and an ST whose section under
    "Security objectives for the operational environment" holds neither the
    `set_by` name: FAIL, also when it holds the C identifier instead; with
    the `set_by` name and `K1`: pass. An
    `environment-requirements.tsv` without the line of `K1`, or with
    another `statement`: FAIL.
17. `phi-canary.py`: the twelve new seeds (ten at first) are flagged by a reference auditor
    answer file and a control is not; a missed seed fails `score`.

Frama-C SDK test (not run when this was written; the outcomes are
expected):

18. The invented example, one-contract form: with `requires allow_reopen ==
    0` every goal is proved, and without it the property is unproved. The
    test shows that WP alone cannot tell a restricted one-behaviour contract
    from an honest one, which is why C-V19 and the Gate Φ check exist. In
    the two-behaviour form, `-wp-smoke-tests` (on by default for dead
    `assumes`, `-wp-smoke-dead-assumes`, `plugins/wp/src/cfgAnnot.ml:121-136`)
    is expected to flag behaviour `lax` as dead under `requires allow_reopen
    == 0`.


## 7. Open questions

- **Q1. Intent first?** Resolved in round 1: the proposal goes to the
  person (§3.3). In depth format 2 an `A<n>` line enters only from a
  source, through `rejected intent-corrected` (Q7, decided). A
  question from step 3 to the intent side would widen the barrier, which
  only the maintainer may decide.
- **Q2. A cap for a requirement the guidance does not state?** Proposed:
  no new cap; the missing statement is a gap of the guidance class.
- **Q3. A missing register.** Proposed here: WARN, and FAIL once a
  configuration row or proposal exists (§3.2, R5). Should it be FAIL in
  every campaign of depth format 2 once one campaign has written one?
- **Q4. Entry-point preconditions in general.** Should every `requires` of
  a function with no verified caller in the scope cite a row? It is the
  same hole, wider, and it would also remove the false positive of §3.2 on
  internal functions. It would touch most campaigns.
- **Q5. One row per object, or per object and property?** Resolved: a row
  covers the object, the values and the catalogue rows its statement (b) or
  its `rests` list (a) names; the register's `evaluated` cell may name
  several rows. A new property is a new proposal.
- **Q6. The `ENFORCED-BY-CONFIG` bucket.** Should an accepted configuration
  row let a work unit's row use it, or does the bucket stay for what the
  ST itself excludes? Proposed: unchanged; only a person attests a bucket.
- **Q7. Depth format 2, when no source states the requirement. Decided
  by the maintainer: answer (ii).** In depth format 2, `accepted` is not
  available for class `configuration`: C-C17 refuses it, and the outcomes
  are the two `rejected` ones. No person writes an `A<n>` line that no
  source states. A requirement enters only when a source states it (the
  developer's documentation is amended, or a real source that was missed
  is named), by `rejected intent-corrected`. Why: an `A<n>` line says what
  a source says and no more, and the ST author takes every `I<k>` of
  source `A<n>` as the developer's; a line written because step 3 needed
  it would have the proof as its origin. *Consequence:* no barrier rule,
  prompt or C-B check changes, and every `I<k>` keeps a source. A campaign
  whose documentation is silent is not evaluated under the restriction in
  depth format 2 until the developer documents it; the rows stay `OPEN`,
  or become `VIOLATION` by `property-stands`. AGD_OPE asks for the same
  statement (§3.4). Not taken: (i) a note written by the evaluation staged
  as a source, which would pass the evaluation's requirement off as the
  developer's; (iii) a marked `A<n>` line whose source is `H10.<n>`, the
  widest change to the barrier.

## 8. Dependencies

- `step3-decisions.md` states the C-V12 form of §3.3 (a) as an exception
  to its rule, the three outcomes of class `configuration`, the
  class-specific action on `rejected`, the `waits:` form of a pending
  proposal, the sheets under `PREFIX-acsl/decisions/`, and `--proposals
  --statement` (§3.8 there). It must also follow Q7, decided (ii): its
  §3.6 says that `accepted` of class `configuration` is refused in depth
  format 2, and its `--delta` (§3.9) must count a
  configuration row of form (a) as `named` by that C-V12 form, since it has
  no `H10.<n>`.
- `build-dialect.md` edits K5 too: the sentence "a K5 row is never about a
  runtime object" must survive both edits.
- The Gate Φ checks of §3.5 read the same print, `<log>.print.c` of the
  banked run (`preprocessed-overlay.md`), as
  [`gate-phi-object-bindings.md`](gate-phi-object-bindings.md).


## 9. Revision history

- **Round 1** (2026-12-26). Every tie to the source of the triage note
  removed; the readings and the table are the specification's own analysis
  of the invented example. C-V19 closes over `predicate`, `logic` and macro
  texts, covers `global` and `type`, any clause of an assumed contract, a
  field or a mask, `-main` and `-D`; its residue goes to Gate Φ with seeds.
  The register has its own checks (part R) and a missing register is FAIL
  once a configuration row exists. Depth format 2 admits only rows bound to
  an `I<k>` of an `A<n>` line, checked against its `rests` list; the
  proposal route there ends in a rebuild. The question to the intent side
  is dropped: the proposal goes to the person. The pending state, the three
  outcomes and the two rulings that follow are specified; the `differs`
  cap is unchanged by any outcome. `assumes` gives an INFO line and needs
  `complete behaviors`. The scope of a row is bound to its catalogue rows.
  K5 rows are never about a runtime object. C-C24 reads the object through
  the register and a pinned ST heading. Runtime is defined for module
  parameters, sysctls and boot options. §4 and §6 extended.
- **Round 2** (2026-12-26). A contract that is assumed names every runtime
  object its function's definition names, and a register row may name an
  accessor `<function>()`; the unregistered accessor with no definition
  read is Gate Φ's. The `-main` exception covers the default entry point.
  Gate Φ check 1 applies to contracts that transcribe; helpers are checked
  through their callers. One seed per case (ten classes; twelve since implementation reviews 2 and 3). The pending form
  uses `RESIDUE(B)` with `waits: H10.<n>`; sheets are under
  `PREFIX-acsl/decisions/`; the `Statement` reaches the ST author through
  `PREFIX-cc7/environment-requirements.tsv`, which C-C24 recomputes. Depth
  format 2 without a source is question Q7, with (ii) as proposed default
  (C-C17 refuses `accepted` there) and the consequence of each answer; the
  sheet's text is advisory there. Tests 6, 8, 9, 15, 16 updated; fixtures
  are campaign layouts.
- **Round 3** (2026-12-26). Statements and `environment-requirements.tsv`
  name the object by its `set_by` name only, and C-C24 matches that name
  and the `id` (`I<k>` for (a)). The false positive of an assumed
  contract's unrelated clauses is listed with its exit. Q1 points to Q7.
  The skeleton fixture is in `skeleton/proposals/` of the base
  specification. `-main` never banks (only `-lib-entry`), in line with the
  banked-run allow-list of `preprocessed-overlay.md`. Parsing options are
  read from `pp-args.tsv` (`verify.sh` only before `cc-insert.sh run`), and
  `where` of a `-D` object is `pp-args.tsv:<line>`; Gate Φ reads the
  banked run's `<log>.print.c`. Q7 decided by the maintainer: answer
  (ii); the open question became a decided entry and the text that
  depended on its default now states the rule.
- **Maintainer ruling, implementation review 1** (2026-12-27). Coverage is
  transitive: a catalogue row that rests, through its callees closure, on a
  clause citing a configuration row names it and is covered by it (§3.2,
  *The citation*). C-V19 reads the clauses and the build objects in the
  verified print of each banked run, the source scan an early warning
  (§3.2, *Where the clauses are read*).
- **Implementation review 2** (2026-12-27). Ghost code in a body, a
  `terminates`, a run that selects goals, a cast told from a call, a
  declarator that cannot be named, the citations of `probes/` and
  `decisions/` (§3.2, *Where the clauses are read*); a restriction one call
  away added to *What C-V19 does not see*, to Gate Φ check 3 and as the
  seed `dead-branch` (§3.5); check 4 reads every restricting clause of the
  owner; a campaign that does not bank through `cc-insert.sh run` fails
  C-V19 once it has a register.
- **Implementation review 3** (2026-12-27). `calls` is proved; a goal
  selection keeps the positive lists for what it selects; a `terminates`
  other than `\true` names the body's objects; the cast reading refuses a
  group that starts with `*`; a statement with more than one `calls`
  annotation widens the reach; the WARN one call away reads constant-false `ensures` and ghost
  loops; the seed `ghost-branch` (§3.5).
- **Implementation review 9** (2026-12-28). A contract's function is
  named only when nothing but attributes (any nesting) and an asm label
  follows its parameter list; an `=` at depth 0 of a head makes an
  initialiser, a compound literal included.
- **Implementation review 8** (2026-12-28). A nameless brace at depth 0
  is classified by the end of its head (initialiser, type body, else an
  unnamed definition); a `calls` list naming an undeclared function, or a
  reach meeting a bodiless function beside an unnamed definition, gives
  the whole print; a contract is named through its declarator as the
  definitions are.
- **Implementation review 7** (2026-12-27). A function that returns a
  pointer to function is named through its declarator; a definition the
  rule still cannot name fails a row under a selection.
- **Implementation review 6** (2026-12-27). A function `-wp-fct` or
  `-wp-skip-fct` leaves out fails the row whose reach holds it as soon as
  any function of the reach reads a runtime object; the lemmas of such a
  run are hypotheses.
- **Implementation review 5** (2026-12-27). A `-wp-prop` or `-wp-bhv` run
  proves nothing for C-V19 (maintainer decision: the rule stops emulating
  them); a function `-wp-fct` leaves out also leaves its termination and
  the preconditions of its calls out; a `no_wp` anywhere in the print, or
  a function or behaviour so named, makes the whole print restricting;
  `loop allocates`, `loop frees` restrict; the constant-false reading
  bounds the expansion of the predicates and chains comparisons as ACSL
  does.
- **Implementation review 4** (2026-12-27). Under a goal selection the
  rule keeps the positive lists only where it is certain (functions by
  name, named behaviours, `-wp-prop` of categories only); `no_wp`;
  `allocates` and `frees` restrict; the constant-false reading is a
  bounded evaluator (no shift by 64 or more, no number of 64 bits or
  more, a depth limit).
