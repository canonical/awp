# `--driver cc` — implementation specification

This document specifies a third campaign driver for `auto-wp.py`, next to
`rmf` and `fips`:

- a new value `cc` of `--driver`, which generates a project that carries a C
  code base through the **Three-Step Cleanroom Methodology** and then through
  the **CC-EAL7-ready process** (Common Criteria CC:2022, assurance package
  EAL7; a simulated evaluation, no certificate, §1.2);
- five new skills (`cleanroom-sl`, `model-acsl-sl`, `model-acsl-monitoring`,
  `cc-eal7`, `cc7-sl`), a campaign command `/cc`, a corpus directory
  `cc-specs/`, and five scripts: the linter `bin/cc-lint.sh`, the launcher of
  code-blind sessions `bin/cc-actor.sh`, the tool-identity gate
  `bin/framac-identity.sh`, the baseline script `bin/cc-baseline-verify.sh`
  and the push guard `bin/cc-pre-push.sh`;
- the behaviour of `/time-loop` in a `cc` project.

**Status (2026-12-12).** The driver is implemented and merged on `main`, in
`auto-wp.py` 0.10.0: the option, the five skills, `/cc`, `cc-specs/`, the
five scripts and the `cc` reading of `/time-loop`, with tests T14 to T22 and
the class `TestCcDriver`. The first campaign (Pouch, December 2026) gave
rules C-V6 to C-V8 (§9.5). Three things follow for the reader:

- The sections that describe a change ("adds", "gains", the tables of §10 to
  §12) keep the wording of a specification. The change is made unless the
  text says otherwise, and the line numbers are those of the current files.
- What is not done is in §13 (the prerequisites), §14 (deferred) and §17.2
  (unverified or unsettled), and nowhere else.
- After the audits and the workshop captures of 2026-12-09 the
  implementation went further than Appendices A, B, C, F and I, always
  toward a stricter reading: the sandbox of the code-blind sessions, three
  more caps, the launch options of the Lean roles, a barrier log that
  accepts only exact command shapes, the single form of `DECISIONS.md`, a
  stricter push guard. §17.1 lists the decisions. This document has not
  taken them into its appendices yet: until it does, the shipped reference
  files are the text.

The document follows the structure of
[`fips-skill-spec.md`](fips-skill-spec.md), which specified the `fips`
driver, and it stands alone.

**How the document is organised.** Sections 1 to 17 are the specification.
Appendices A to I are the text of reference files of the skills: each
appendix names the file it becomes, and that text is stated there and
nowhere else. The body refers to an appendix section as `A.3`; §5.1 gives
the rules for turning an appendix into its file. Each rule has one home.

**The source material is external.** The facts about the methodology and its
two real runs come from a separate repository, checked out as `lean-model/`
at the root of this one and read at its commit `a3d1afb`. Every
`lean-model/` path cited here is tracked at that commit. The repository is
not tracked here and must never be added, not even in part
(`.kb/cc-corpus.md` §5; the root `.gitignore` ignores it): it bundles the CC
and CEM texts (about 2.4 MB), which `.kb/cc-corpus.md` §1 forbids. A
`lean-model/` path is a
citation of evidence, not a file an implementer needs. Where the sources
contradict each other or are silent, §16 says so and names the choice made.

**Binding decisions** (taken by the user; not open):

1. The command line is just `--driver cc`. The process is always EAL7: there
   is no `--eal` option, and `--level` is still refused (§2).
2. The driver has its own campaign command, `/cc`, with its phases,
   artifacts and flags (§6).
3. `/time-loop` behaves as the time-loop that drove the EAL7 evaluation in
   `lean-model/`; each departure is stated and justified (F.6).
4. The linter `bin/cc-lint.sh` checks the format of the process's reports
   (§8, §9).

**Two policies** bind every run, attended or not. Each has one home:

- **The cleanroom barrier holds.** When it cannot be met, or when a breach
  is detected, the run holds; it never proceeds on a weaker barrier, and it
  never keeps a product made under a breached one (Appendix A; the hold
  states are in §6.4).
- **Nothing is pushed or published without a recorded human decision**
  (F.4).

Every other choice is a recommendation of this document, stated as the
specified behaviour. The choices that weigh an alternative are in §15, and
those that needed a decision of the user are in §17.1, with what was
decided.

## 1. Background

### 1.1 The Three-Step Cleanroom Methodology

The methodology produces a formal model that states what the code *should*
do, then proves the code against it. Its value comes from one barrier: the
author of the model never sees the code.

1. **English Extraction** (code visible, no math). Author A reads the C code
   and writes descriptive English into a JSON file, the *outline*: for each
   function its description, inputs, outputs and assumptions, plus a list of
   *oddities*, behaviours that looked wrong, recorded without judging them.
   The second input of the model is the *architectural intent*: a prose
   document that says what the system is for and which security properties
   it is meant to have, and that names no file, function or struct.
2. **Code-Blind Formalization** (code forbidden, math only). Author B reads
   *only* those two inputs and writes the model in Lean 4, so the model
   cannot restate a bug as if it were the specification.
3. **Enforcement** (code meets math). Each Lean theorem is transcribed into
   ACSL contracts, and Frama-C/WP, with the `macsl` plugin, proves them on
   the pristine C. There is no WP-to-Lean backend, so whether the ACSL says
   the same thing as the Lean is not machine-checked: it is a trust item
   that ends in human judgment, called **Gate Φ** (fidelity) below.

The barrier applies to both inputs. The outline describes the code and may
come from an actor that read it. The *intent* must not: inferred from the
C, it would make the model state what the code does (Appendix A).

In the reference run, step 1 produced `lean-model/pouch-fun.json` (370
functions with the four fields, 8 oddities) and an architecture document
(`lean-model/config/skills/pouch/SKILL.md`); step 2 `lean-model/formal-pouch/`
(a Lake project, pure Lean 4, no Mathlib); step 3 the overlay
`lean-model/pouch-annotated/`.

### 1.2 The CC-EAL7-ready process (definition)

The process performs the Common Criteria evaluator workflow at EAL7 on the
three artifacts the cleanroom leaves (the Lean model, the pristine C, the
ACSL/WP overlay): every applicable work unit gets a verdict against real
evidence, and the result is a readiness report and a simulated Evaluation
Technical Report (ETR).

It is called **CC-EAL7-ready**, not CC-EAL7-certified. It is a simulated
evaluation. **No certificate is granted or implied.** A real certification
requires a certification body working with a licensed evaluation facility
(ITSEF/CLEF). One actor of the process is named "certification-body
monitor"; it is an agent that reviews the evaluator agent's records, not a
scheme, and its review is not a certification. Every report of the process
says this once (B.2).

The model is the basis of the process: it is the starting point of the
formal security policy model (ADV_SPM.1), the Lean theorem statements are
the authority of Gate Φ, and the Security Target is written from the two
inputs of step 2, never from the C. This is why the driver carries the
whole chain (§6) and is not one more study in front of the Frama-C
campaign, as `rmf` and `fips` are.

### 1.3 The EAL7 package

EAL7, "formally verified design and tested", is the highest pre-defined
evaluation assurance level of CC:2022. Three numbers fix the driver's data;
`cc-eal7` holds the details (§5.4).

- **26 components in six classes** (CC:2022 Part 5, Table 8): ASE 7, ADV 6,
  AGD 2, ALC 6, ATE 4, AVA 1. They are the first column of Appendix G.
- **47 dependency edges** (Appendix G), re-derived from the `Dependencies`
  clauses of Part 3 by the reference run
  (`lean-model/pouch-cc7/gaps/gap-01-remediation-dependency-map.md`). A
  dependency names the lowest qualifying level, and a higher component of
  the same family that the package includes satisfies it. The map has
  cycles; the roll-up rule (B.5) makes them harmless.
- **210 rows in the coverage denominator**: 176 work units of CEM:2022 for
  22 components (ASE 77, ADV 27, AGD 11, ALC 36, ATE 13, AVA 12), and 34
  *derived* work units for the four components that have none. For
  ADV_FSP.6, ADV_TDS.6, ATE_DPT.4 and ATE_IND.3 the CEM only restates the
  Part 3 elements and adds "There is no general guidance; the scheme should
  be consulted for guidance on this sub-activity." (for ADV_TDS.6 it names
  "the evaluation authority",
  `lean-model/config/skills/cc-eal7/references/cem2022-evaluation-methodology.txt:11058`).
  A coverage check that reads "every CEM work unit has a verdict" would pass
  these four vacuously, so each gets one work unit per Part 3 element: 12,
  12, 5 and 5. The text conversion of the reference run shows 175 headings:
  that of AVA_VAN.5-5 was lost, while the body of the CEM still refers to
  the work unit (`lean-model/pouch-cc7/repro/DENOMINATOR.md`; the same text,
  lines 17708 to 17789). The denominator counts it (§4.2).

**Verdicts.** The CEM knows three: PASS, FAIL, INCONCLUSIVE. "Evidence
absent" is INCONCLUSIVE; "evidence examined and inadequate" is FAIL.
Verdicts roll up from work unit to component to evaluation and are never
averaged. A work unit whose own text states a condition under which it "is
not applicable and therefore considered to be satisfied" (84 occurrences of
"considered to be satisfied" in the same text; line 1413 is one) is a PASS
by the CEM's own rule when the condition holds (B.3).

### 1.4 What the two reference runs taught

The process was run twice, with per-TOE skills: on Pouch
(`lean-model/pouch-cc7/`, skill `cc7-sl`) and on the AppArmor LSM
(`lean-model/apparmor-cc7/`, skill `cc7-apparmor-sl`). Neither run produced
a PASS (Pouch: 1 PASS, 10 FAIL, 13 INCONCLUSIVE, 2 CANDIDATE-PENDING,
`ETR-REV9.md` §9). Four lessons shape this specification: the vocabulary is
the CEM's three verdicts, with exemptions in separate columns; the two runs
share no format, so one is pinned and linted (§8, §9); the process
corrected its own authorities (a wrong dependency list, four components
without work units, a patched Frama-C that reported the stock version), and
the corrections are built in (§5.4, §5.6); and the barrier that mattered
was on intent (`lean-model/pouch-cc7/READINESS.md` §0; `cc7-sl/SKILL.md` §7,
"the endogenous ST").

## 2. Command line

```
./auto-wp.py [-h] [--c|--rust] [--driver rmf|fips|cc] [--level 1|2|3|4]
             [--model-language lean|rocq]
             [--harness claude|opencode|copilot|agy|none]
             [--provers all|no-alt-ergo]
             [--local-inference|--no-local-inference] [--no-byobu]
             [<directory-name>]
```

- `--driver cc` installs `/cc` instead of `/rmf` or `/fips`. The process is
  always EAL7: there is no `--eal` option.
- `--level` stays a `fips` option. The check that existed before the driver
  (`auto-wp.py:188-189`) refuses it for any other driver and is unchanged.
- `--driver cc` is a C driver. With `--rust` it is a usage error: no path
  from a Lean model to Creusot contracts is described. When neither `--c`
  nor `--rust` is given, `--driver cc` sets the language to C: the language
  is not asked and is not reported as missing.

| Command line | Result |
|---|---|
| `auto-wp.py --c --harness claude --driver cc foobar` | driver `cc` |
| `auto-wp.py --driver cc --harness claude foobar` | the same: the language is C |
| `auto-wp.py --c --harness claude --driver cc --level 3 foobar` | usage error: `--level is only valid with --driver fips` |
| `auto-wp.py --rust --harness claude --driver cc foobar` | usage error: `--driver cc is only available with --c` |
| `auto-wp.py --c --harness claude --driver cc --eal 7 foobar` | usage error (argparse: unrecognized arguments) |

Every usage error exits 2 and creates nothing, like the existing ones.

*Note, 2026-12-15.* `--model-language lean|rocq` chooses the language of the
code-blind model ([`proove-with-rocq.md`](proove-with-rocq.md) §2): valid
with `--driver cc` only (`--model-language is only valid with --driver cc`,
exit 2), default `lean`, fixed for the project. With `rocq` the model is a
Rocq 9.2 development checked by `bin/cc-model-check.sh`; the output gains
`  model:    rocq (Rocq 9.2, standard library only)` and a `note:` line
that the Rocq model is experimental (no Rocq session captured), after the
driver's own note; the README gains a paragraph after `CC_NOTE`; the commit
summary reads `driver cc, model rocq, harness …`. A Lean project's output
and README are unchanged.

**Where the checks run.** Inside the function `parse_args()`, with the other
dependency checks that follow its call of `parser.parse_args(argv)`
(`auto-wp.py:186-203`), so before the list of missing arguments is computed
and before any prompt (`auto-wp.py:205-211`): first the `--rust` refusal,
then the default `args.language = "c"` (`auto-wp.py:193-196`).

## 3. What `auto-wp.py` records

`config/auto-wp.json` gets `"driver": "cc"`. **No other key is added.** The
manifest records choices (`fips_level` is one, `auto-wp.py:333-334`), and
under `cc` there is none: the level is fixed and the editions of the texts
are pinned by `cc-specs/MANIFEST.tsv` (§4).

*Note, 2026-12-15.* One key is added since: `"model_language": "lean"` or
`"rocq"`, under `cc` only and always written (`proove-with-rocq.md` §2.2).
An absent key means `lean`: a project generated before the option keeps its
Lean model, and the scripts and skills read the key at run time.

The output is that of a default C run, with these lines changed or added:

```
  driver:   cc (CC:2022 EAL7-ready, simulated)
  note:     The cc driver is experimental: the evaluation is simulated, no certification body takes part, and no certificate results.
  skills:   28
  commands: 3
copied  foobar/cc-specs (corpus: N of 6 documents)
```

- The counts are those of §10.4. The manifest's `commands` list is `cc,
  ebios, time-loop`: each driver installs its own campaign command only.
- The `driver:` line follows `created foobar/config (language: c)`, as under
  `fips`. The `cc-specs` line follows the tool lines (`copied
  foobar/no-ceiling.md` is the last) and precedes `.workshop`, where the
  `specs` line is under `fips` (`install_specs` runs between `install_tools`
  and `install_workshop`, `auto-wp.py:856-858`). `N` is the number of
  manifest rows whose text is present (§4.3). When `N < 6`, a `warning:`
  goes to stderr. When `cc-specs` already exists in the target the line
  reads `kept    foobar/cc-specs (already exists)`.
- The commit message summary (`auto-wp.py:812-817`) reads `language c, driver
  cc, harness claude`.
- When the generator creates the project's repository, it also installs the
  push guard (§10.2). The hook is not a tracked file and adds no output line.

## 4. The normative corpus `cc-specs/`

### 4.1 Why not inside the skill

In `lean-model/`, CC:2022 Parts 1, 3, 4 and 5 and CEM:2022 are bundled in
the evaluator skill as five text files. Here they are kept out of the skill:
`.kb/cc-corpus.md` §1 forbids committing normative documents, and a skill
is copied into every generated project and committed there
(`auto-wp.py:805`), while a corpus directory with its own `.gitignore` stays
out of that commit. **Part 2 is missing** from the bundle, which cost both
runs their SFR identifiers (`lean-model/pouch-cc7/GAPS.tsv`, row GAP-ASE-2);
a manifest makes a missing document a visible row.

### 4.2 Layout

```
cc-specs/
├── MANIFEST.tsv        committed: one row per document
├── README.md           committed: where to obtain the documents, usage
├── import-cc-specs.py  committed: populate text/
├── .gitignore          committed: *.pdf, /pdf/, /text/
├── text/<ID>.txt       local: the text the skills read
└── text/<ID>.source    local: the sha256 and name of the PDF it came from
```

It is a sibling of `specs/`, not part of it: `specs/MANIFEST.tsv` is the
FIPS corpus, its row count is tested, and `install_specs` copies `specs/`
whole under `fips`.

`MANIFEST.tsv` has the columns of `specs/MANIFEST.tsv` (`id`, `kind`,
`status`, `license`, `pages`, `sha256`, `source_name`, `title`). Six rows:

| `id` | Document | Identifier printed in the text | Needed for |
|---|---|---|---|
| `CC2022-P1` | CC:2022 Part 1, Introduction and general model | CCMB-2022-11-001 | terms, ST structure |
| `CC2022-P2` | CC:2022 Part 2, Security functional components | CCMB-2022-11-002 | SFR identifiers: ASE_REQ.2, ASE_ECD.1, ASE_CCL.1 |
| `CC2022-P3` | CC:2022 Part 3, Security assurance components | CCMB-2022-11-003 | elements and dependencies of every component |
| `CC2022-P4` | CC:2022 Part 4, Framework for the specification of evaluation methods and activities | CCMB-2022-11-004 | the vocabulary of the derived methods of §5.4 |
| `CC2022-P5` | CC:2022 Part 5, Pre-defined packages of security requirements | CCMB-2022-11-005 | the EAL7 package, Table 8 |
| `CEM2022` | CEM:2022, Evaluation methodology | CCMB-2022-11-006 | work units, verdict rules, attack potential |

All six are CC:2022 Revision 1, November 2022, in the edition published on
the Common Criteria portal (the CCMB files). The ISO/IEC 15408 and 18045
editions of the same texts are sold under licence and are never imported
(`.kb/cc-corpus.md` §4). `kind` is `core`, `status` `final` and `license`
`public` for all rows. No document is committed, and the committed files of
the skills cite elements by identifier and paraphrase them (§5.4).

The `pages`, `sha256` and `source_name` cells, read from the published PDFs
(page counts by `pdfinfo`):

| `id` | `pages` | `sha256` | `source_name` |
|---|---|---|---|
| `CC2022-P1` | 167 | `62cccce618919ea3458fa4bf701cbff5ecf908a6f89f43f9c87cfbf2563452f2` | `CC2022PART1R1.pdf` |
| `CC2022-P2` | 297 | `16c853ad1ccf6eb10120726b15fe9ecfa95ac381f85d8edb84c12b0d0ecf1b01` | `CC2022PART2R1.pdf` |
| `CC2022-P3` | 211 | `96d471dec3b1d79da2429dd71cbde379b31d6d866be8ae3e5b2b081d6846a5b8` | `CC2022PART3R1.pdf` |
| `CC2022-P4` | 26 | `fd57a19ef0f623fc8376c23a583fde47547c05ab634228269cebd3243af75e96` | `CC2022PART4R1.pdf` |
| `CC2022-P5` | 39 | `c64f45dd82cfc6f8e4c289d4faad79f75e759f14e17c27b4c8cb2b69ff96daf6` | `CC2022PART5R1.pdf` |
| `CEM2022` | 471 | `da5b991a457eb32040a15849bfe6d8da1870aef91f6b7255f767f0b186e89a83` | `CEM2022R1.pdf` |

Each document prints "Revision 1" and "November 2022". The notice of each
grants a non-exclusive licence to use the text in the evaluation of IT
products, which is what `license` `public` records.

`import-cc-specs.py --download` fetches the PDFs of the missing documents
from the Common Criteria portal (`https://www.commoncriteriaportal.org/files/ccfiles/`
+ `source_name`, checked 2026-12-11), after asking on the terminal (`--yes`
for a script), refuses a file whose sha256 is not the manifest's, imports it
as below and removes it. `import-cc-specs.py DIR…` matches PDFs to rows by
sha256, writes `text/<id>.txt` with `pdftotext -enc UTF-8`, without
`-layout` (`.kb/cc-corpus.md` §3), and records the PDF's digest and name in
`text/<id>.source`; it copies no PDF (decided 2026-12-10: the skills read
only the text, and the originals stay where they are). Unlike
`specs/import-specs.py`, there is no `pdf/` (`.kb/cc-corpus.md` §1).
`--status` prints one line per row, present or
`MISSING`. **The text is not post-processed.** The skills navigate it with
two searches, both case-insensitive and tolerant of leading section numbers:

- `Evaluation of sub-activity (<COMPONENT>)` finds a component's sub-activity
  in the CEM;
- `Work unit <COMPONENT>-<n>` finds a work unit (one heading of the CEM is
  spelled "Work Unit", hence case-insensitive).

The acceptance check of an import is test T16 (§12): every work-unit id
found in `text/CEM2022.txt` for the 26 components is a `CEM:2022` row of the
committed denominator, and the only row that may lack a heading is
AVA_VAN.5-5. The heading is missing from the published PDF itself, not only
from a conversion: with `pdftotext` 26.01, page 390 runs from work unit
AVA_VAN.5-4 (§17.2.5.6.1) to action AVA_VAN.5.4E (§17.2.5.7), and the
sentence "explained in greater detail in B.2.1.-consideration if the
evaluator determines" joins the end of AVA_VAN.5-4 to the body of the
missing work unit. The `source` cell of that one row is therefore
`CEM:2022-RECONSTRUCTED`, and the README of the corpus says so. The same
conversion finds headings for the other 175 work units of the 26 components,
and none for ADV_FSP.6, ADV_TDS.6, ATE_DPT.4 and ATE_IND.3 (§5.4).

### 4.3 Installation

`auto-wp.py --driver cc` copies `cc-specs/` to `<project>/cc-specs`, with
the rules of `install_specs` (`auto-wp.py:423-455`; the `cc` part is
`install_cc_specs`, `:457-492`): `IGNORED_COPIES`
skipped, a missing `MANIFEST.tsv` is an error (exit 1, rollback), an
existing `<project>/cc-specs` is kept. The count `N` is the number of rows
whose `text/<id>.txt` exists: the text is counted, not the PDF as under
`fips`, because the skills read only the text. When `N < 6`, stderr gets:

````
******************************************************************************
warning: K of 6 CC corpus documents are not in <repo>/cc-specs
run:

```
cc-specs/import-cc-specs.py --download
```

See cc-specs/README.md
******************************************************************************
````

The three lines are printed in orange (ANSI 256-colour 208) when stderr is a
terminal and `NO_COLOR` is unset, and plain otherwise.

Under a harness other than `claude`, `opencode` or `copilot` (`agy`, `none`;
`CC_FRESH_HARNESSES` of `auto-wp.py`), `install_specs` also prints, in the
same banner, that the cleanroom phases cannot run: `bin/cc-actor.sh` refuses
those harnesses with `BARRIER-HOLD` `no-fresh-context`
(`cleanroom-sl/references/barrier.md`). The project is still generated.

The project's own `cc-specs/` holds the manifest and the import script, so a
project that was generated without the texts, or cloned elsewhere, is
completed in place with `cc-specs/import-cc-specs.py <directory holding the
PDFs>`. Under `rmf` and `fips` nothing is installed.

### 4.4 What a missing document costs

`/cc` records the ids of the missing documents in `toe.json`
(`corpus_missing`, B.1).

| Missing | Effect |
|---|---|
| `CC2022-P3`, `CC2022-P5` or `CEM2022` | the evaluation does not start: `PREFLIGHT-HOLD`, reason `corpus:<ids>` (§6.3), with the import command of §4.3. The earlier phases run. The evaluation never answers from memory, and these three are its authority |
| `CC2022-P1` | the ST author works from the ASE elements of Part 3 alone; recorded as a gap of class `LOOP` |
| `CC2022-P2` | SFR content is written now, SFR identifiers stay provisional with an extended-component fallback; cap `R-CORPUS` applies (C.3) |
| `CC2022-P4` | the derived methods are still used (they are shipped in the skill), and the ETR says that Part 4 was not available to check their vocabulary against |

## 5. The skills

### 5.1 Overview

| Skill | Layer | Role | Reference skill it generalises |
|---|---|---|---|
| `cleanroom-sl` | common | steps 1 and 2: the outline, the architectural intent, the barrier, the Lean model | none: the reference run had no skill for these steps (§16, row 1) |
| `model-acsl-sl` | c | step 3, one translation unit: `framac-sl` with a Lean theorem as upper bound and Gate Φ | `pouch-sl`, `apparmor-sl` |
| `model-acsl-monitoring` | c | step 3, the whole code base: `frama-c-monitoring` with the model as mission and completeness reference | `pouch-monitoring`, `apparmor-monitoring` |
| `cc-eal7` | common | the TOE-independent evaluator knowledge: package, dependencies, work units, derived methods | `cc-eal7` |
| `cc7-sl` | common | the evaluation run as a squeeze loop of disjoint actors | `cc7-sl`, `cc7-apparmor-sl` |

All five are installed whatever the driver, like `rmf-sl` and `fips-sl`
(§10.1). The generated workshop already has the `lean` skill and SDK
and a Frama-C built with `macsl` (`templates/c/workshop/autowp.yaml:12,16`),
so no SDK is added. Under `cc` the `setup-base` hook of the workshop also
installs three apt packages (`templates/common/harness/cc-sandbox.sh`):
`bubblewrap` for the sandbox of the code-blind sessions, `universal-ctags`
for the function list of phase 1, and `poppler-utils` for the import of the
corpus.

Each new `SKILL.md` has a front matter whose `description` is at most 1,024
characters (`test_agent_skills_frontmatter`,
`tests/test_templates.py:95-116`) and whose first sentence ends with the
words **"only in a project generated with `--driver cc`"**. The sentence
keeps an agent from selecting them in `rmf`, `fips` and Rust projects, where
they are listed and cannot run.

**From appendix to file.** Nine reference files are given as appendices A
to I; each heading names its file, and §10.3 gives the layer. The file is
the text under the appendix heading, with each `### X.n Title` written as
`## Title`. An appendix never cites a section number of this document: it
names rule ids, which `bin/cc-lint.sh` prints and lists in its
header, and other reference files by their name, which is their path under
`config/skills/` in a project. Where an appendix says "see *Title*", the
title is a heading of the same file. `PREFIX` and `DIR` are the placeholders
of §6.1; Appendix F uses `XXX` as the templates' `time-loop` does. "The hold
table of the `/cc` command" is the table of §6.4. Additions the file needs
beyond the appendix are listed in the "required content" table of its
skill.

### 5.2 `cleanroom-sl` — steps 1 and 2

The skill has a `SKILL.md` and the five `references/` entries of the table
at the end of this section. The barrier policy and everything that enforces
it are Appendix A; this section specifies what steps 1 and 2 produce.

**Step 1 outputs.**

- `PREFIX-fun.json`:

  ```json
  {
    "fun": {
      "<function name>": {
        "description": "…", "input": "…", "output": "…", "assumptions": "…"
      }
    },
    "oddities": { "<function name>": "…" }
  }
  ```

  One entry per function name defined in the scope (§6.2, `--dir`). A name
  defined several times (a static function in two files) has one entry that
  describes each definition and names its file. The four fields are English
  and say what the function does, never what it ought to do. An oddity is an
  observation with its source location, not a verdict. The linter's rules
  are in §9.3.
- `PREFIX-architecture.md`, with these sections in this order; more may
  follow: `## 1. Purpose and roles`, `## 2. Data model`, `## 3. Structure`,
  `## 4. Identity and trust model`, `## 5. Lifecycle and state`,
  `## 6. Intended security properties`. File, function and struct names are
  left out. A section the sources do not cover holds the one line `Not
  stated in the documentation.` When section 6 holds that line, the sources
  state no security intent and the file is not an input of the model: the
  gate fails (C-B1).

**The human review of the intent (added 2026-12-12, at the user's
request).** `PREFIX-architecture.md` is an input of the model only after a
person approved it: whoever wrote the text (an intent author from the
documentation, a human, an actor that read the C), the barrier gate fails
(C-B5, §9.4) until a `human:<name>` row of `PREFIX-barrier.tsv` approves the
digest the file has now, and `/cc` ends at `BARRIER-HOLD` with the reason
`intent-unreviewed` (§6.4) before Author B is started. Before this change a
text of origin `documentation` passed the gate without a person and the
model was built under cap `H2`. To help the person, the coordinator starts
one **intent review** per text that waits: a fifth code-blind role,
`intent-reviewer`, on a Fable-class model (`CC_REVIEW_MODEL`, default
`claude-fable-5-2`), staged with the text and the admissible sources and
never with the code, the outline or the model. The review is advice: it is
encouraged and not required, it appends no row, and its failure blocks
nothing (A.1, A.4, A.6).

**Step 2 output.** `PREFIX-formal/`, a Lake project in pure Lean 4:

| Part | Content |
|---|---|
| one module per architecture section | typed models and proved invariants |
| `Contracts/` | one `Contract` value per outline function, and a theorem that the catalogue has as many entries as the outline (in the reference run, `total_count : allContracts.length = 370`) |
| `Oddities.lean` | the oddities, collected and labelled |
| `README.md` | the module map, and for each property its **grade**: `[thm]` (Lean proved it), `[def]` (Lean only states it) or `[assumed]` (an abstract field that step 3 will assume) |
| `IDEALIZATIONS.md` | every idealization, one home line each, `- I<n> — <name>: <statement>`. An idealization is a property the model assumes of something it does not model (in the reference run, the four security fields of an abstract authenticated cipher). Each one is a decision `H3.<n>` (C.1): it may be carried into the Security Target as an environment assumption, never counted as a proof about the TOE |
| `AUDIT.md` | a computed head and the model auditor's body (A.9) |

**The gates of step 2.** They run on the staged model, before it becomes the
model of record (A.4, A.7). Machine: `lake build` is green with no `sorry`;
`#print axioms` on every `[thm]` shows only `propext`, `Classical.choice`,
`Quot.sound` and the axioms named in `IDEALIZATIONS.md`. Coverage: every
outline function has a contract, every architecture section has a module.
Audit: the auditor's body says `Auditor: PASS`, and `bin/cc-lint.sh --audit`
exits 0 (no breach, no mismatch). A learned note is squeezed before it is
cited as a reason, as in the other squeeze loops; it is never staged for a
code-blind actor (A.3).

**What the reference files must contain.**

| File | Required content |
|---|---|
| `outline-format.md` | the JSON shape above; one key per function name, several definitions in one entry; the four fields are descriptive English: no formal notation, no code block, no statement of what the function should do; oddities carry a file and a line and no judgment; the function list is extracted mechanically and not by Author A; what the screener checks (each entry reads as a description, no entry states intent or a security judgment, no entry copies code) and the form of its answer (A.6); rules C-O0 to C-O5 |
| `architecture-outline.md` | the six sections and what each answers; no file, function or struct name; the line for an unsourced section and its effect in section 6; that the author writes from the staged files only; what `lint-findings.txt` is when present (A.6); rules C-B1 and C-B2 |
| `barrier.md` | Appendix A; rules C-B0 to C-B7 |
| `model-authoring.md` | the layout of the Lake project, with a `.gitignore` that holds `.lake/`; pure Lean 4, no Mathlib unless a human decides otherwise; one module per section; the `Contract` structure and the count theorem; the three grades and that only `[thm]` may later be recorded as proved; the home line of an idealization and a non-vacuity theorem for each (the assumed fields are satisfiable); the allowed axioms; what `changes.txt` is when present (A.8); that files are written with the file tools, not through the shell; what the auditor re-runs (the two machine oracles, the coverage counts, one home line and one non-vacuity theorem per idealization) and the form of its body (`Auditor: PASS` or `Auditor: FAIL` on the first line, then findings) |
| `prompts/<role>.md` | one file per code-blind role, five in all (`screener`, `intent-author`, `model-author`, `model-auditor`, and the advisory `intent-reviewer`, whose product is `review.md` and which is asked for the unsupported claims with their sources, the gaps against the sources, the ambiguities, the contradictions and the implementation detail of an architecture text): the role, the files present in `{{STAGE}}` under the names of A.6, the product and its name in `{{STAGE}}`, and the sentence "Work only inside `{{STAGE}}`; open no path outside it and use no network." No other placeholder |

*Note, 2026-12-15.* In a project generated with `--model-language rocq` the
model is a Rocq 9.2 development written and audited by the same two
code-blind roles with the `-rocq` prompts and `model-authoring-rocq.md`; its
machine gate is `bin/cc-model-check.sh`, and the launcher, the shapes of the
log, the sandbox and the record of such a role are in Appendix A's
`barrier.md`, *A Rocq model role* ([`proove-with-rocq.md`](proove-with-rocq.md)
§3, §4).

### 5.3 `model-acsl-sl` and `model-acsl-monitoring` — step 3

Both are thin skills: they load `framac-sl` and `frama-c-monitoring` for the
unchanged machinery and state a two-lever delta.

**Lever 1, the upper bound is a Lean theorem.** For a unit, the upper bound
is the theorem or theorems of `PREFIX-formal/` mapped to it, not an English
requirement. The spec author, still blind to the C body, transcribes the
Lean statement into ACSL according to the obligation kind, K1 to K6
(Appendix E).

**Lever 2, the fidelity auditor and Gate Φ.** One actor and one gate are
added. The fidelity auditor is disjoint from the spec author. Its mechanical
half: the cited theorem is axiom-clean, and each transcribed ACSL clause
carries a comment naming the Lean symbol it mirrors. Its human half: a
person confirms that the ACSL says the same thing as the Lean, with the same
hypotheses, operators and conclusion (decision `H5`). The gate is calibrated
by a canary: seeded contracts that are green and mis-transcribed, which the
auditor must flag.

**What `model-acsl-monitoring` adds to `frama-c-monitoring`.** The mission
and the completeness reference are `PREFIX-formal/`; Gate Φ is a fifth
per-unit gate beside faithfulness, Gate B, non-vacuity and completeness; and
two ledgers, `catalogue.tsv` and `tcb.tsv`, live in the overlay beside the
per-unit `verdicts.tsv` that the common tools already read (Appendix D).
The catalogue is written in the Phase-0 audit by the code-aware architect:
this is where the model first meets the code. Its status words are not CEM
verdicts and never appear in a CC report.

**The record of enforcement.** The coordinator has three duties, stated at
the head of the skill. It wires the profile when step 3 starts
(`overlay_dir`, `tool_identity`, then `oracles.wp`). It keeps
`catalogue.tsv` as the record, one row per `[thm]` and `[assumed]` property
of the model, updated in the cycle in which a verdict lands, with
`verdicts.tsv` as the working ledger only. And it runs `bin/cc-lint.sh
--state` and `--overlay … --model …` every cycle and repairs any
inconsistency (every `FAIL` but the `OPEN` rows of C-V5) before other work.

**Gap intake.** At the start of each cycle the loop reads the open gap
documents addressed to it and turns each into work (B.7): catalogue rows for
a gap that wants a proof, the named evidence file for one that wants a
document.

**DONE.** `model-acsl-monitoring` is DONE when `bin/cc-lint.sh --overlay
PREFIX-acsl --model PREFIX-formal` exits 0 (in particular no catalogue row
is `OPEN`), `bin/cc-baseline-verify.sh PREFIX` exits 0,
`bin/framac-identity.sh` exits 0 and no open gap document is addressed to
it. The state is computed, not declared. Rows of `tcb.tsv` tagged
`LOOP-DISCHARGEABLE` do not block DONE (F.3), and DONE does not end a
`/time-loop` campaign.

**What the reference files must contain.**

| File | Required content |
|---|---|
| `obligation-kinds.md` | Appendix E with one worked ACSL fragment per kind; for K2, how to tie the ghost step to the real state; for K5, how the production configuration is named; the comment form that names the mirrored Lean symbol |
| `overlay-ledgers.md` | Appendix D; rules C-V0 to C-V8, the split between unfinished and inconsistent, and the definition of DONE; the two per-TOE scripts the Phase-0 audit copies from `references/scripts/` (`phi-canary.py`, `tcb-check.py`) into `PREFIX-acsl/scripts/` and what each must do: a Gate Φ canary (at least three seeded mis-transcriptions and three clean controls; it fails unless the auditor flags exactly the seeded ones), and a trusted-base check (every ACSL `axiom` and every assumed stub clause is named in `tcb.tsv`) |

### 5.4 `cc-eal7` — the evaluator knowledge, corrected

Its `references/` holds `eal7-package.md`, `dependencies-eal7.tsv`,
`workunits-eal7.tsv` and `derived-methods.md`.

The skill keeps the workflow of the reference skill (scope the engagement;
load the package; ASE first; ADV, AGD, ALC in dependency order; ATE;
AVA_VAN.5 last; verdicts) and its judgment guidance (formal means formal;
dependencies are normative; do not inflate verdicts; recommend a smaller TOE
when the TSF is large). It differs from it as follows:

| Point | Specified | Why |
|---|---|---|
| Where the texts are read | `cc-specs/text/<ID>.txt`, with the two searches of §4.2 | §4.1 |
| Number of classes | six | the reference file says seven and lists six |
| Dependencies | Appendix G | the reference list diverges from Part 3 in four places: `ADV_TDS.6 ← ADV_FSP.5` in place of ADV_FSP.6, two edges of ADV_SPM.1 missing (ASE_OBJ.2, ASE_REQ.2), and a remark on ADV_SPM.1 presented as an edge |
| Navigation example | a component that has work units | the reference example greps work units of ADV_TDS.6, which has none |
| Denominator | `workunits-eal7.tsv` and `derived-methods.md` | §1.3 |
| Not applicable | a work unit whose own CEM text states a condition under which it does not apply is `PASS` when the condition holds; the record cites the condition | §1.3; the CEM calls such a unit satisfied |
| Report formats | stated once, in `cc7-sl/references/report-format.md`; the ETR has six class subsections | one contract for the author and the linter |

`dependencies-eal7.tsv`: a header `component<TAB>depends_on<TAB>part3_edge`
and 47 rows, one per edge of Appendix G; `depends_on` is the component
included in EAL7, `part3_edge` the dependency as Part 3 states it
(`ADV_FSP.1`).

`workunits-eal7.tsv`: a header
`work_unit<TAB>component<TAB>class<TAB>source` and 210 rows. `source` is
`CEM:2022` (175 rows), `CEM:2022-RECONSTRUCTED` (one row, AVA_VAN.5-5, the
case of §4.2: 176 work units of the CEM in all) or `DERIVED:Part3` (34
rows). A derived work unit is named
by its Part 3 element, for example `ADV_FSP.6.3C` or `ATE_IND.3.2E`, so no
numbering is invented. Identifiers are not text of the standard, so the list
commits no document.

`derived-methods.md` gives one method per derived work unit, 34 in all,
grouped by component, after the opening of Appendix H; the method given
there is the pattern. The file cites each element by identifier and
paraphrases it. The elements to cover are: for ADV_FSP.6, `.1C` to `.10C`,
`.1E`, `.2E`; for ADV_TDS.6, `.1C` to `.10C`, `.1E`, `.2E`; for ATE_DPT.4,
`.1C` to `.4C`, `.1E`; for ATE_IND.3, `.1C`, `.2C`, `.1E` to `.3E`. Where
the CEM has a work unit for the same requirement in the component one level
below (ADV_FSP.5, ADV_TDS.5, ATE_DPT.3, ATE_IND.2), the method is modelled
on it and says so; where the element is new at this level (the formal ones),
the method says which Lean or WP oracle is re-run. A method for a
formal-correspondence element never accepts plane `EXEC` or `CONFIG` (B.3).

`eal7-package.md` must contain: the 26 components by class and the table of
Appendix G, with a pointer to the TSV; the sentence that Part 5 Table 8 is
the authority; a checklist of the developer deliverables per class; the
attack-potential factors and the thresholds of the CEM annex, cited by
section and not copied.

### 5.5 `cc7-sl` — the evaluation as a squeeze loop

**Parameters, not text.** Everything that a per-TOE skill would hard-wire is
read from `PREFIX-cc7/toe.json` (B.1), which `/cc` writes in phase 0.

**Who writes where.** `PREFIX-cc7/` is the only directory the actors of the
evaluation write. `DIR/`, the two step-1 files, `PREFIX-formal/` and
`PREFIX-acsl/` are read-only evidence for them, at every moment. A finding
that needs a change in one of those leaves as a gap document addressed to
that tree's own loop; this is the only way the evaluation sends work back to
steps 1 to 3. Conversely, exactly three things under `PREFIX-cc7/` are
written by another loop, and B.7 states them once: a gap document with its
register row; the status lines of a gap document, by its receiver; and a
file of `evidence/` that a gap of kind *document* names, by the developer of
record. `bin/cc-baseline-verify.sh` must exit 0 before any verdict that
relies on faithfulness.

**Bounds.** The upper bound is the corpus (`cc-specs/text/`) and the
references of `cc-eal7`, cited by identifier in every verdict. For the ST
author it is also the outline and the architecture, and deliberately not the
C. The lower bound is the set of oracles of `toe.json`. **The evaluator
never accepts a log; it re-runs the recipe.** A figure quoted from a ledger
of the overlay is a claim, not evidence.

**The cast.** Every actor is a fresh context that receives files, never a
transcript.

| # | Actor | Upper bound | Lower bound | Must not see |
|---|---|---|---|---|
| 1 | coordinator | Part 5 Table 8, the dependency map | the gate outputs | developer rationale, evaluator deliberation |
| 2 | ST author (ASE) | the architecture, the outline, Part 1 | every SFR is statable in Lean | `PREFIX-acsl/`, `DIR/`, the submission |
| 3 | SPM author (ADV_SPM.1) | the ST's SFRs, Part 3 | `lake build`, `#print axioms` | the C |
| 4 | developer of record (sub-loop `model-acsl-monitoring`) | the ST, the FSP and TDS obligations | the WP recipes, the gates | the independent tests, the flaw hypotheses |
| 5 | evaluator | Part 3 elements, the work units | its own re-run of every oracle | developer rationale |
| 6 | independent tester (ATE_IND.3) | the documented surface | execution of the compiled TOE | the developer's tests while devising its own; the C |
| 7 | vulnerability analyst (AVA_VAN.5) | the AVA work units, the attack-potential annex, public sources | penetration witnesses, Gate E | developer rationale (not the source: CC gives the analyst everything) |
| 8 | correspondence auditor (Gate Φ) | the Lean theorem statements | the ACSL text, a WP re-run, the canary | the annotator's rationale |
| 9 | ALC auditor | the ALC elements | repository forensics | developer rationale |
| 10 | probe | one design claim | the tool's actual behaviour | developer rationale |
| 11 | certification-body monitor | the verdict rules, Table 8 | the evaluator's records and spot re-runs | the TOE-side rationale |
| 12 | human | the ST and the package | none | — |

Actor 11 squeezes the evaluator. It reads records, not the TOE, and checks:
every work unit has a verdict; no PASS sits on a non-PASS dependency; the
rate of non-PASS verdicts is neither zero (a rubber stamp) nor everything
(saturation); every exemption is a `CANDIDATE` or is attested by the human.
It issues no certificate.

**Gates.**

| Gate | Check |
|---|---|
| A, editorial | The coordinator approves each evidence plan and each work-unit interpretation before work, and challenges the TOE boundary both ways: a boundary that excludes a component with a known confirmed defect needs a non-bypassability argument (ADV_ARC.1) and is recorded in ETR §3 |
| B, machine | `bin/cc-baseline-verify.sh`, then the tool-identity gate (§5.6), then the evaluator's own re-run of every cited oracle |
| C, coverage and no blend | One verdict per row of the denominator; two-way traceability from SFR to TSFI to module to implementation to proof or test; every leaf claim carries a plane and planes are not blended (B.3, B.6) |
| D, dependency admissibility | `PASS(c)` implies `PASS(d)` for every dependency `d` of `c` (B.5) |
| E, exemption | The exemption buckets are named, so none can be invented quietly (B.3). No agent may issue an exemption: the most an agent produces is a `CANDIDATE`, and the verdict belongs to the human. A `CANDIDATE` is evidence-bearing. Its lower bound is the three scripts the common layer ships under `config/skills/sl-internal/scripts/`: `refutation_probe.py` for every candidate, `no_ceiling_gate.py` for a `BLOCKED-ON-TOOLING` claim, `conservation_gate.py` where an artifact was transformed. Their output is stored under `repro/` and named by the record's `Re-run:` line (B.4) |
| Φ, fidelity | inherited from step 3 |
| S | learned notes are squeezed before being cited |

Gates C and D, the form of Gate E and the format of every record are
mechanised in `bin/cc-lint.sh` (§9).

**Fixed rules** (settled in the reference run as rules of the process, not
open per TOE):

- Readiness first, then the full ETR. The ETR proceeds unless readiness
  finds the one show-stopper: no boundary on which ADV_SPM.1 and ADV_FSP.6
  are both reachable. A projected FAIL is not a show-stopper. (A failing
  baseline never reaches phase R, nor a failing tool identity phase E:
  phase 0 holds first.)
- Any verdict the evidence supports may be emitted, including AVA_VAN.5 =
  FAIL and an overall FAIL.
- The cast has a developer side (actors 2 to 4, who write the ST, the SPM
  and the files of `evidence/`) and an evaluation side (actors 5 to 11),
  which never writes developer evidence. An evaluator re-run that diverges,
  or evidence that CC requires and that does not exist (above all the
  functional specification, ADV_FSP.6, and the design, ADV_TDS.6), is a gap
  document addressed to `model-acsl-monitoring`, of kind *proof* or
  *document* (B.7). The evaluation never starts that loop itself.
- Actors 2 and 3 are kept from the C and the overlay by their instructions
  only: they are ordinary fresh contexts, not sessions of A.3, and no log
  covers them. Residual `R-ST` says so in every report (B.8; §17.2, row 9).

**Order.** Phase R (readiness over the whole package; `PENDING` rows and
absent evidence are allowed), then phase E (the ETR). In each: the E-0 pilot
on ADV_SPM.1; ASE whole class; ADV (FSP.6, TDS.6, SPM.1 against the real
ST, IMP.2, INT.3, ARC.1); AGD; ALC; ATE; AVA_VAN.5 last. Each component
goes: stage the evidence, Gate A, evaluator, class-specific actors, gates B,
D, C, E, the monitor's review, then close or a gap document.

**What the reference files must contain.**

| File | Required content |
|---|---|
| `report-format.md` | Appendix B, as the single statement of the formats; the rule that a format change is made there and in `bin/cc-lint.sh` together; rules C-C0 to C-C19 |
| `toe-profile.md` | the JSON example of B.1; each key, its type, who writes it and when; that the computed keys are pasted from `bin/cc-lint.sh --state` |
| `decisions.md` | Appendix C |
| `skeleton/` | Appendix I |

### 5.6 The tool-identity gate

`frama-c -version` prints the stock version whether or not local patches are
installed (`lean-model/pouch-cc7/READINESS.md` §0), and a generated
project's Frama-C is built with `frama-c-patches/` applied
(`patch_tree` in `templates/c/tools/bin/fetch-sources.sh`).

`bin/framac-identity.sh` (C layer) prints one line and exits 0 only if the
identity is established:

```
34.0 (Selenium)+awp-patches-<first 12 hex digits of the patch-set digest>
```

- **The patch-set digest** is the first field of the output of this command,
  run from the project root. It covers exactly the files that
  `fetch-sources.sh` applies (`apply.sh` and the `0*.patch` files it loops
  over, then the three files `patch_tree` of `fetch-sources.sh` names), in a fixed
  order:

  ```
  (cd frama-c-patches && export LC_ALL=C && sha256sum apply.sh 0*.patch \
      cabs2cil-c23-auto/cabs2cil-c23-auto.patch \
      wp-cbits-bound-lemmas/cbits.mlw.patch \
      wp-cbits-bound-lemmas/Cbits.v.realization) | sha256sum
  ```

  Nothing else in the directory (scripts run in place, their build
  products, the `README.md`) changes the identity.
- **The stamp travels with the installed tool.** `bin/fetch-sources.sh`
  writes the digest of the patch set it applied to
  `framac-src/.awp-patches.sha256`, in the branch that patches the sources,
  and only after a check that each patch is in the tree (each `git apply`
  runs with `GIT_CEILING_DIRECTORIES` set to the tree's parent: inside the
  project's repository a bare `git apply` skips the paths of a `diff --git`
  patch and exits 0; `apply.sh --verify` reverses every patch in a scratch
  copy).
  Each recipe that installs Frama-C from that tree then copies the file to
  `$(frama-c -print-share-path)/awp-patches.sha256`: the SDK build, after
  its `opam pin` (`sdks/frama-c-sdk/sdkcraft.yaml:63`), and the in-project
  build, after its `dune install` (`templates/c/skills/frama-c/SKILL.md:38`,
  `references/install.md:120`, `frama-c-launch/SKILL.md:378`). The gate reads
  the installed copy only, so it identifies the binary on `PATH`.
- **The gate fails closed** (exit 1, a message on stderr) with the suffix
  `+UNKNOWN` on stdout when `frama-c` is not found or the installed stamp is
  missing, and `+DIRTY` when the stamp differs from the project's digest or
  when the lemma `land_le_l`, one of the axioms of the `cbits.mlw.patch`
  that `fetch-sources.sh` checks, is absent from the installed `wp/why3/frama_c_wp/cbits.mlw`. On
  `+DIRTY` the message prints both digests and the recovery: regenerate the
  project with the revision of `auto-wp.py` that built the SDK, or rebuild
  Frama-C from the project's own `frama-c-patches/`.

Use: `/cc` runs it in phase 0 for the phases that need Frama-C (§6.3) and
stores the line in `PREFIX-cc7/repro/tool-identity.txt` and in `toe.json`;
every record on the `PROOF` plane cites a re-run made under it;
`model-acsl-monitoring` runs it at the start of every cycle, and a mismatch
stops the cycle. The gate attests what the install step wrote: a stamp
copied by hand would pass.

*Note, 2026-12-15: the identity of a Rocq model's toolchain*
([`proove-with-rocq.md`](proove-with-rocq.md) §6.3, decision D7). In a
project generated with `--model-language rocq` the model is checked by
`bin/cc-model-check.sh` (Rocq 9.2 of the `rocq` SDK), and the toolchain that
checked it is identified too: `bin/cc-model-check.sh --identity` prints one
line, `Rocq <version> (OCaml <version>) rocq-stdlib <version>`, the
standard library's version read from the opam switch that holds `rocq`
(`unknown`, and exit 1, when it cannot be read). `/cc` stores the line in
`PREFIX-cc7/repro/model-identity.txt` and in `toe.json` as
`model_tool_identity` before the first work unit on plane `MODEL`; rule
C-C10 checks it (its second half, §9.2). The launch record of a Rocq model
role holds the same line as `model-tool:`; when the line of the model's
author differs from the one re-run, C-C10 warns. Nothing gates the Lean
toolchain: its version is pinned by `lean-toolchain`, inside the model's
digest, and a Lean project's records are unchanged.

### 5.7 The baseline script

The campaign has one anchor for the pristine tree: the `baseline` object of
`toe.json` (B.1). `bin/cc-baseline-verify.sh` (C layer) both pins and checks
it, so the two cannot disagree. It never writes under `DIR/`, and it is
shipped in `bin/`, not instantiated per TOE, so an adopted overlay can be
evaluated.

**`bin/cc-baseline-verify.sh --pin PREFIX DIR`** prints the `baseline`
object on stdout; phase 0 stores it in `toe.json`.

- Kind `git` when `DIR/.git` exists (a directory or a file). Asking git
  whether `DIR` is inside a work tree is not the test: for a plain directory
  inside the project, git answers with the project's own repository, whose
  HEAD moves at every checkpoint. The anchor is `git -C DIR rev-parse HEAD`,
  `files` is the number of paths of `git -C DIR ls-tree -r --name-only
  <anchor>`, and the commit of each submodule is written to
  `PREFIX-cc7/repro/baseline-submodules.txt`.
- Kind `sha256` otherwise: the manifest `PREFIX-cc7/repro/baseline.sha256`
  lists every regular file under `DIR/` in the format of `sha256sum`, paths
  relative to `DIR/`, sorted under `LC_ALL=C`; `files` is its line count.
- **A baseline is pinned once.** When `toe.json` already has one the script
  exits 1, and `--fresh` does not re-pin (§6.2): a second pin would turn any
  file an actor left in `DIR/` into a baseline file that the allow-list
  admits as documentation. A campaign on a changed source tree uses a new
  prefix (§14).

**`bin/cc-baseline-verify.sh PREFIX`** reads `PREFIX-cc7/toe.json` and
checks two things:

1. *The tree is the baseline.* Kind `git`: the HEAD of `source_dir` is the
   anchor, no tracked file differs from it, and no submodule is off its
   recorded commit. Kind `sha256`: every file of the manifest exists with
   the same digest. A file the baseline does not list (a build product) is
   not an error here; it can never be a source of intent (C-B6).
2. *The overlay only adds annotations.* For each patch of
   `<overlay_dir>/patches/`, the script applies it to a scratch copy of the
   pristine files it names, removes the ACSL annotations (`/*@ … */` blocks
   and `//@ …` lines, whitespace normalised, the rule of
   `bin/framac-monitor-check.sh`), and compares the result with the pristine
   files. This part is skipped while `overlay_dir` is `null` or has no
   `patches/`.

It exits 0 when both hold, 1 with the first difference on stderr, 2 on a
usage error or an unreadable `toe.json`.

## 6. The campaign command `/cc`

`templates/c/commands/cc.md`, installed only under `--driver cc` (§10.1).
Its front matter:

```
---
description: Run the cleanroom (English extraction, code-blind Lean model, WP enforcement) then the CC-EAL7-ready evaluation on a directory
argument-hint: <source-dir> [artifact-prefix] [--from=<phase>] [--to=<phase>] [--dir=<subdir>] [--readiness-only] [--fresh] [--no-coq] [--machdep=<name>]
---
```

### 6.1 Arguments and artifacts

`DIR` is the first positional token and `PREFIX` the second, or a root-safe
slug of `DIR` when absent, exactly as in `/rmf` and `/fips`
(`templates/c/commands/fips.md`, "Resolve these placeholders first"). `DIR/`
must exist. Every artifact lives at the project root, never inside `DIR/`,
which stays pristine.

| Artifact | Written by | Kind |
|---|---|---|
| `PREFIX-fun.json` | phase 1, Author A | the outline |
| `PREFIX-architecture.md` | phase 1, the intent author; or a human | the architectural intent |
| `PREFIX-barrier.tsv` | `bin/cc-actor.sh` and the coordinator; a human for `human:` rows | the barrier record (A.9) |
| `PREFIX-intent/` | a human, optional | documents a human supplies as sources of intent (A.2) |
| `PREFIX-fun.next.json`, `PREFIX-architecture.next.md`, `PREFIX-formal.next/` | phases 1 and 2, a model change | candidates; none is ever read as a file of record (A.4, A.7) |
| `PREFIX-formal/` | phase 2, by promotion (A.7); or a human, for an adopted model | the Lake project |
| `PREFIX-formal.rejected/` | the coordinator | a model set aside after a breach, or a replaced adopted model: kept for a human, never staged, enforced or evaluated |
| `PREFIX-acsl/` | phase 3 | the overlay, with `catalogue.tsv`, `tcb.tsv`, `verdicts.tsv`, `scripts/`, `patches/` (the name of the other drivers, so `bin/ledger` and `bin/check-delivery` find it) |
| `PREFIX-found-issues.md` | phase 3 and phase 4 | consolidated |
| `PREFIX-cc7/` | phases 0, 4, 5 | the evaluation's write target (B.1) |

**The state of the model** is one word, printed by `bin/cc-lint.sh --state`:
`record` when `PREFIX-barrier.tsv` exists and `PREFIX-formal/AUDIT.md`
starts with the head of A.9 (the *model of record*); `adopted` when
`PREFIX-formal/` exists and there is no `PREFIX-barrier.tsv` (a model made
elsewhere, §6.3); `none` otherwise.

### 6.2 Flags

Any `--`-prefixed token is a flag and is stripped before the positionals are
read. The phases have names: `extract` (phase 1), `model` (phase 2),
`enforce` (phase 3), `evaluate` (phases 4 and 5). Phase 0 always runs.

| Flag | Effect |
|---|---|
| `--from=extract\|model\|enforce\|evaluate` | start at that phase and reuse what the earlier phases left. Default: `extract`. It is an error when the input of that phase is missing: `model` needs the two step-1 files; `enforce` and `evaluate` need a model (`record` or `adopted`) |
| `--to=extract\|model\|enforce\|evaluate` | stop after that phase and report its gate. Default: `evaluate`. `--to` earlier than `--from` is an error |
| `--readiness-only` | stop after phase R of phase 4, at `READINESS-DONE`. With `--from=evaluate` it needs the model only: the overlay may be absent (`overlay_dir` is then `null`) and the tool-identity check is not required |
| `--dir=<subdir>` | the scope of the campaign: a subdirectory of `DIR/`, recorded as `scope_dir` in `toe.json` on the first run. Later runs reuse the recorded value; a different value is an error without `--fresh`. Default: `.` |
| `--fresh` (`--force` is a synonym: `/time-loop` forwards both) | skip the reuse decisions of phase 0 and run every requested phase again; the model is rebuilt by an Author B that is not given the old one, and promoted with `changed-modules: ALL` (A.7). It does not re-pin the baseline (§5.7), and it never deletes `gaps/`, a `DECIDED` row, a row of `PREFIX-barrier.tsv`, or a file whose approval is a `human:` row |
| `--no-coq`, `--machdep=<name>` | as in `/rmf`: no escalation of hard goals to interactive Coq in phase 3; Frama-C's machine model for phase 3 |

**What the scope changes.** `--dir` gives a campaign a TOE smaller than
`DIR/`, which EAL7 needs in practice. In phase 1 the function list and the
outline cover the functions defined in files under `DIR/<subdir>`; the
default boundary of decision `H1` is `DIR/<subdir>`; in phase 3 the
onboarding still covers the real build of the whole of `DIR/`, the
catalogue targets units under the scope, and a function outside the scope
that the scope calls is a stub with a contract, hence a row of `tcb.tsv`.
The baseline and the search for documentation cover the whole of `DIR/`.

### 6.3 Phases

**Phase 0 — reconcile and preflight.** The campaign is resumable and
idempotent. In order:

1. Create `PREFIX-cc7/` if needed, with `gaps/`, `repro/` and a `GAPS.tsv`
   that holds its header (B.7). On the first run pin the baseline with
   `bin/cc-baseline-verify.sh --pin PREFIX DIR`. On later runs
   `bin/cc-baseline-verify.sh PREFIX` must exit 0 (hold reason `baseline`).
2. **Recover.** If `PREFIX-cc7/repro/promotion.txt` exists, complete the
   promotion (A.7). For each launch record without a `collected:` line, run
   `bin/cc-actor.sh status` and, unless the session is still running,
   `collect` (A.3). Candidates are kept: a step that spans several runs
   resumes from them.
3. **The push guard.** Run `bin/cc-pre-push.sh --install`, then `--check`
   (F.4), and store the answer in `toe.json` (`push_guard`). A guard that is
   not `EFFECTIVE` blocks no phase of `/cc`, which never pushes; the report
   says so in its first lines.
4. Write or update `toe.json`: the computed keys are pasted from
   `bin/cc-lint.sh --state PREFIX` (§9.1); `barrier` is the path of the
   barrier file, or `null` when there is none; `overlay_dir` is
   `PREFIX-acsl` as soon as that directory exists. `--state` must then
   print `profile: consistent`. Create `DECISIONS.md` if needed and add
   every `H#` row that is missing, at `PENDING` (a human may
   have written the file before the first run). Add the missing `H3.<n>`
   rows for the home lines of `IDEALIZATIONS.md` and refresh the digest of
   those that are not `DECIDED`. Never change a `DECIDED` row.
5. **The record, when the model is `record`.** Run `bin/cc-lint.sh --barrier
   PREFIX` and `bin/cc-lint.sh --audit PREFIX`. A step-1 file that no longer
   has an approved row, or a model whose digest is not the recorded one (a
   `mismatch` line), was edited outside the process: it is restored from the
   last commit when the committed version has the recorded digest; otherwise
   the hold is `record-mismatch`. An architecture that still has its text
   row and lacks only the `human:` row for its digest was not edited (a
   model built before the review of the intent was required, or a removed
   row): the hold is `intent-unreviewed` (phase 1, step 5) and the model of
   record is kept. A breach shown by either command is
   handled as A.4 says: the model is set aside and rebuilt.
6. The checks each requested phase needs:

   | Check | Needed by | Hold reason when it fails |
   |---|---|---|
   | the skill of the phase is installed (`config/skills/<name>/SKILL.md`) | each phase, for its own skill | `missing-skill:<name>` |
   | `bin/framac-identity.sh` exits 0 | `enforce`; `evaluate` without `--readiness-only` | `tool-identity:<suffix>` |
   | `cc-specs/text/` holds `CC2022-P3`, `CC2022-P5` and `CEM2022` (§4.4) | `evaluate` | `corpus:<ids>` |

   A failed check does not stop the phases that do not need it: `/cc` runs
   every requested phase that precedes the first blocked one, then ends at
   `PREFLIGHT-HOLD` (§6.4). A run with `--to=model` needs neither the corpus
   nor Frama-C.
7. Store the holds found in steps 1, 5 and 6 and by the barrier gate in
   `toe.json` (`hold`, B.1), replacing the previous list: a hold that is not
   found again is lifted.
8. Decide, per phase, `reuse`, `continue` or `(re)generate`, and say so up
   front. A phase is reused when its output exists and passes its gate:

   | Phase | Reused when | Otherwise |
   |---|---|---|
   | 1 | `bin/cc-lint.sh --outline` with the function list (and `--exclude` once the exclusion list exists) exits 0, `bin/cc-lint.sh --barrier PREFIX` exits 0, and no open gap document addressed to `cleanroom-sl` is due (one that carries a `**Waiting:**` line for the current inputs is not due, A.8) | with a model of record and a due gap: `continue`, the transaction of A.8. Without a model: (re)generate, resuming from the files and launch records that exist |
   | 2 | `lake build` is green in `PREFIX-formal/` and, for a model of record, `bin/cc-lint.sh --audit PREFIX` exits 0 and prints the digests of the two current step-1 files | input digests that differ: `continue`, a new Author B updates the model, which is promoted with the computed `changed-modules:` (A.7). A breach: regenerate (A.4) |
   | 3 | `bin/cc-lint.sh --overlay PREFIX-acsl --model PREFIX-formal` exits 0 and no open gap document is addressed to `model-acsl-monitoring` | `continue` on the `OPEN` rows and on those gaps |
   | 4 | never as a whole | when `.workunits.tsv` exists: `continue` on the `PENDING` rows, the absent-evidence rows, the rows the open gaps name, and the rows of gaps closed since the last pass |

**Adopting a model.** `/cc DIR PREFIX --from=evaluate` (or `--from=enforce`)
on a prefix that has no `PREFIX-barrier.tsv` adopts a model made elsewhere.
A human first gives the files the pinned names: `PREFIX-fun.json` (it must
pass C-O0 to C-O2), `PREFIX-architecture.md` (any Markdown), `PREFIX-formal/`
(a Lake project in which `lake build` is green) and, optionally,
`PREFIX-acsl/`. `PREFIX-cc7/` is written by the run. Then `barrier` is
`null` and the model is `adopted`: step 5 of phase 0, rules C-B0 to C-B7
and `--audit` are not run; an absent `IDEALIZATIONS.md` means no
idealization; `cleanroom` is `NOT-ATTESTED` and cap `R-CLEANROOM` applies
(C.3). Without `catalogue.tsv` in the overlay, step 3 is not DONE and the
evaluation records the proofs as absent evidence. `--from=extract` or
`--from=model` on an adopted model is an error without `--fresh`, which
moves it to `PREFIX-formal.rejected/`.

**A step that needs a code-blind actor** is always `bin/cc-actor.sh start`,
a wait, `bin/cc-actor.sh collect` (A.3). The session runs in the background
and can last hours. `/cc` waits with `bin/cc-actor.sh status ACTOR PREFIX
--wait 540`, repeated; run by `/time-loop`, it stops waiting when the
cycle's time box ends and ends at `PHASE-INCOMPLETE:<phase>` with the first
report line `waiting: <actor>`. The next run collects in phase 0. A phase
starts no session while a launch record of that role is not collected.

**Phase 1 — English Extraction (code visible, no math).**

1. The coordinator extracts the function list mechanically (for example
   with `ctags`), not through Author A: the names of the functions defined
   in files under the scope, `sort -u`, one per line, in
   `PREFIX-cc7/repro/functions.txt`. The tool does not know the build
   configuration, so the list can hold names the build leaves out (code
   under `#if 0`, an unbuilt port, tests), and on the first pass Author A
   describes them all. Once the build of phase 3 has shown which names are
   left out, they go to `PREFIX-cc7/repro/functions-excluded.txt`, and an
   outline entry for such a name is allowed and not required (C-O3).
2. Author A writes `PREFIX-fun.json`. It reads `DIR/` and writes no Lean, no
   ACSL and no intent. Gate: `bin/cc-lint.sh --outline PREFIX-fun.json
   --functions` with that list exits 0. The coordinator appends the
   outline's row of origin `code`.
3. The screener accepts the outline, or returns entries to rewrite; after a
   rejection Author A rewrites them and a new screener reads the whole file
   again. Three rejections in a row are the hold `outline-rejected`.
4. The intent author writes the candidate architecture from the admissible
   sources (A.2). Rules C-B1 and C-B2 are run on the candidate (`--barrier
   PREFIX --candidate`); when it prints no `FAIL C-B1` and no `FAIL C-B2`
   line the candidate becomes `PREFIX-architecture.md` (that gate still
   fails, on C-B5, until step 5). On a failure of C-B1 or C-B2 the
   coordinator appends a `rejected:<n>` row and a new intent author tries
   again, three attempts in all (hold `intent-rejected`). A file that a
   human wrote or approved is kept as it is; so is an architecture that
   waits for its review, and one a person edited (no row at all): no intent
   author is started over any of them.
5. **The human review of the intent.** Gate: `bin/cc-lint.sh --barrier
   PREFIX` exits 0; otherwise the command ends at `BARRIER-HOLD`. It exits
   0 only when a `human:<name>` row approves the digest the architecture
   has now, whatever its origin (C-B5); **Author B is never started before
   that**. While the row is missing the coordinator starts one intent
   review of the text unless one exists (`bin/cc-actor.sh start
   intent-reviewer PREFIX`, once per digest, never retried; its failure is
   no hold and no incident), then reports the hold `intent-unreviewed`
   with the file and its sha256, the `ROW` line the gate printed, and the
   path of each intent review the gate lists
   (`PREFIX-cc7/repro/intent-review-<actor>.md`) or the sentence that none
   is available. The same holds for the candidate architecture of a model
   change (A.8, step 3): its review is started with `--candidate`, it is
   not promoted and no Author B is started on it before a `human:` row
   approves its digest, and the gap waits (`**Waiting:** intent-unreviewed
   <inputs>`) while the run continues on the model of record; that wait is
   not a hold. No agent writes a `human:` row, and none approves on the
   strength of a review.

**Phase 2 — Code-Blind Formalization (code forbidden, math only).** Author B
is started, only after the gate of phase 1 exited 0, with the two step-1 files and, on a `continue`, the model of
record or its own work in progress. Its result leaves the stage only as
`PREFIX-formal.next/` and only after the breach gate (A.4). The gates of
step 2 (§5.2) run there, with the model auditor; when they pass, the
directory is promoted to `PREFIX-formal/` (A.7). When they do not, it is
kept as work in progress and the command ends at `PHASE-INCOMPLETE:model`.

**Phase 3 — Enforcement (code meets math).** Run `frama-c-launch` for the
onboarding (the real build, the preprocessing context, the overlay
scaffold), then `model-acsl-monitoring`, which drives `model-acsl-sl` on each
unit, leaf first. The build runs out of tree or on a copy of `DIR/`: an
in-tree build that touches a tracked file would fail the baseline check and
hold the campaign. The phase runs unsupervised as the two loaded skills say
(pure WP, no EVA; a Timeout is unfinished work; parallel units each in
their own worktree). When the scaffold exists, before any proof work,
the coordinator sets `overlay_dir`, `tool_identity` and, with the first
`VERIFIED` verdict, `oracles.wp` in `toe.json`; the record of the phase is
`catalogue.tsv`, and `verdicts.tsv` is the working ledger only (§5.3, D.1).
Real defects and the residue that survives the refutation probe go to
`PREFIX-found-issues.md`. Gate: the DONE of §5.3. A
phase 3 that is not DONE does not stop phase 4: the evaluation records what
is absent.

**Phase 4 — the CC-EAL7-ready process.** First refresh `toe.json` from
`bin/cc-lint.sh --state` and the `H3.<n>` rows of `DECISIONS.md`: phase 0
ran before phases 1 to 3 changed them; the refresh is done when `--state`
prints `profile: consistent`. Then run `cc7-sl` (§5.5): phase R, which
writes `READINESS.md`, the gap register and the frozen
`.workunits.tsv` with `PENDING` rows; then, unless the show-stopper was
found or `--readiness-only` was given, phase E, which writes the verdict
records, `ETR.md`, `traceability-matrix.tsv` and `cb-monitor-review.md`.
Section 6 of the ETR is pasted from `bin/cc-lint.sh --rollup PREFIX-cc7`. A
later pass that changes no record and no computed verdict writes nothing and
says "no delta".

**Phase 5 — the list for the human.** Write or update `SOFT-RESIDUAL.md`
(B.8), run `bin/cc-lint.sh PREFIX-cc7`, and report: the roll-up, the lint
result, the open decisions, every `human:` row on record, and the sign-off
state.

`/cc` itself neither commits nor pushes, and it never signs, sends,
publishes or lands anything. The checkpoint commit is `/time-loop`'s (F.4).

### 6.4 End states and holds

| State | Kind | Reached when | What is left |
|---|---|---|---|
| `BARRIER-HOLD`, `PREFLIGHT-HOLD` | hold | a row of the hold table below applies; for a preflight hold, the phases before the blocked one have run | what the row names |
| `PHASE-INCOMPLETE:<phase>` | end | phase 1 or 2 ended without passing its gate for a reason that is not a hold (a session still running, a model that does not build yet), or the run was `--to=enforce` and step 3 is not DONE | the next run continues the phase; nothing waits for a human |
| `READINESS-DONE` | end | `--readiness-only`, or the show-stopper in phase R, and `bin/cc-lint.sh --phase R PREFIX-cc7` exits 0 | `PENDING` rows; the show-stopper, if any, is a `Blocker` row of `GAPS.tsv` |
| `LOOP-DONE` | end | phase 5 ends: the ledger is complete; every finding is recorded in `PREFIX-found-issues.md`, routed by a gap document or named as a residual; `SOFT-RESIDUAL.md` lists what is left; `hold` is empty; and `bin/cc-lint.sh PREFIX-cc7` exits 0 | the list for the human |
| `SIGNED` | end | a human ticked the sign-off line of `SOFT-RESIDUAL.md` | nothing the loop can do |

`PHASE-INCOMPLETE:extract` and `:model` end the command, since the next
phase has no input. An incomplete phase 3 inside a run that goes on to
phase 4 is not an end state: the report's first line reads `enforcement:
INCOMPLETE (<n> OPEN)` and the end state is the evaluation's. `LOOP-DONE`
does not mean PASS; its lint condition is machine-checked, and the others
are the coordinator's statement. `SIGNED` needs a human: no agent may tick
the box, so the driver reports the signature state and does not wait for
it. A failing linter at the end of phase 5 is an error, reported with its
findings.

**The hold table.** This is the one statement of the holds; `cc.md` carries
it, with what the workshop captures added to the rows `barrier-breach` and
`no-fresh-context` (§17.1), and `barrier.md` and `cc-cycle.md` point to it.
A hold is reported as a hold, never as progress and never as an error.

| State | Reason | Raised when | A human supplies | Phases blocked |
|---|---|---|---|---|
| `BARRIER-HOLD` | the failed rule ids, for example `C-B6` | the barrier gate fails and no row below applies | the row the gate prints (§9.4), or documentation | all |
| `BARRIER-HOLD` | `outline-rejected` | the last three screeners rejected the outline; a run that finds `rejected:3` on the unchanged outline holds at once | a `human:` approval of the outline, or `--fresh` | all |
| `BARRIER-HOLD` | `intent-rejected` | three intent authors in a row wrote a text that fails C-B1 or C-B2, and the source list is unchanged | documentation that states the intent, or an architecture with its `human:` row | all |
| `BARRIER-HOLD` | `intent-unreviewed` | the barrier gate fails and every `FAIL` line it prints is the missing `human:` approval of the architecture: `FAIL C-B5 architecture: … is not approved by a human:<name> row for this digest`, or `FAIL C-B3 architecture: no current row` for a text a person edited. Raised for every origin of the text, also on a campaign whose model was built before the review was required, and again whenever the text changes | a reading of `PREFIX-architecture.md`, helped by the intent review the message names (encouraged, not required; A.6), then the `ROW` line the gate prints (§9.4), appended with the person's name and the date; and row `H2` set to `DECIDED` | all |
| `BARRIER-HOLD` | `barrier-breach:<actor>` | two breaches in a row for one product (A.4) | an inspection of the logs, then the acknowledgement row of A.4 | all |
| `BARRIER-HOLD` | `no-fresh-context` | the harness is `agy` or `none` (`copilot` is supported since `design/copilot-code-blind.md`), or two sessions in a row for one product ended `DEAD` (A.4); for `agy` 1.5.31 `agy -p` cannot confine tools, shell and MCP at the harness boundary (`design/reviews/choose-harness-agy-spike.md`, spike (g)) | a supported harness; for dead sessions, the acknowledgement row | all |
| `BARRIER-HOLD` | `no-skill-pin` | no commit of the project holds the skills (A.3) | a commit of the generated files | all |
| `BARRIER-HOLD` | `record-mismatch` | an input or the model of record was edited outside the process and the last commit has no recorded version (phase 0, step 5) | the file as recorded, an approval of the new text, or `--fresh` | all |
| `PREFLIGHT-HOLD` | `baseline` | `bin/cc-baseline-verify.sh PREFIX` fails | the pristine tree restored | all |
| `PREFLIGHT-HOLD` | `missing-skill:<name>` | a skill is not installed | a project generated by a later `auto-wp.py` (§13) | `cleanroom-sl`: extract and model. `model-acsl-sl`, `model-acsl-monitoring`: enforce. `cc-eal7`, `cc7-sl`: evaluate |
| `PREFLIGHT-HOLD` | `tool-identity:<suffix>` | `bin/framac-identity.sh` fails | the patched Frama-C (§5.6) | enforce, and phase E of evaluate |
| `PREFLIGHT-HOLD` | `corpus:<ids>` | a required text is missing | the import of §4.3 | evaluate |

A phase whose input is missing because an earlier phase is blocked is
blocked too. Three things are not holds: a model change that failed, or
whose candidate architecture waits for its `human:` row (the
gap waits with its `**Waiting:**` line and the run continues on the model
of record, A.8); a `PHASE-INCOMPLETE` end; a push guard that is not
effective. `hold` in `toe.json` lists every hold that stands (B.1); what
`/time-loop` does with them is in F.5.

## 7. `/time-loop` under the `cc` driver

### 7.1 What is taken from which time-loop

A `cc` project has two models for `/time-loop`: the one of the templates
(`templates/c/skills/time-loop/`, `templates/c/commands/time-loop.md`), and
the one that drove the EAL7 evaluations
(`lean-model/config/skills/time-loop/SKILL.md`,
`lean-model/config/skills/commands/time-loop.md`).

**The behaviour is the reference's. The machinery is the templates'**, as
unchanged text: the invocation `/time-loop <source-dir> <hours> [flags]`,
the state file `XXX-analysis-acsl/time-loop.state` with its pinned lines
(`start=`, `deadline=`, `wake=`, `cycle <n>:`, plus the lines `stage=` and
`stage2-fired=` under `cc`, F.2), the heartbeat and, under OpenCode,
`bin/time-loop-watchdog.py`, the 45-minute time box, the resource guard,
pure WP without EVA, and `XXX/` kept pristine. The whole `cc` reading is one
new file, `templates/c/skills/time-loop/references/cc-cycle.md`, which is
Appendix F: it ends with the thirteen departures from the reference and
their reasons (F.6) and with the nineteen clauses of the existing text that
read differently (F.7): in a skill of a thousand lines, each override must
be explicit.

### 7.2 Changes to the existing `time-loop` files

`templates/c/skills/time-loop/SKILL.md` and
`templates/c/commands/time-loop.md` each have a driver table
(`SKILL.md:20-38`, `commands/time-loop.md:11-26`). Both have a `cc` column:

| | `cc` |
|---|---|
| base command | `/cc` |
| report | `XXX-analysis-cc7/READINESS.md`, then `XXX-analysis-cc7/ETR.md` |
| gaps | `XXX-analysis-cc7/GAPS.tsv` and `gaps/` |
| feedback | none: gap documents are the return path |
| linter | `bin/cc-lint.sh XXX-analysis-cc7` |
| ranked item and scale | the non-PASS rows of `.workunits.tsv`, in three tiers: closeable now, bounded engineering, fundamental |
| Plane W (WP) | catalogue rows of kinds K1, K3, K4 |
| Plane H (macsl system properties) | catalogue rows of kind K2 |
| outside both planes | K5 (configuration), K6 (architecture), and every row of the evaluation whose plane is `DOC` or `EXEC` |
| terminus | none before the deadline; a human signs `SOFT-RESIDUAL.md` |

The "compliance dossier" row of SKILL.md is `—` under `cc`. The sentence
that follows the table there names the two other drivers: "The driving loop
itself is the same under the `rmf` and `fips` drivers" (`:43-45`). Under
each table stands one sentence: **"Under `driver: cc`, read
`skills/time-loop/references/cc-cycle.md` first; where it differs from this
file, it wins."** Nothing else in the two files is changed. In particular
the **Stop** bullet, the front-matter description and the sentences on the
stored deadline and `--fresh` stay word for word, because test T6 matches
them (`tests/test_templates.py:236-275`, `:310-317`). `time-loop.sl.json` is
not changed.

## 8. The formats of the process's reports

The formats are pinned in three places, which the authors write to and
`bin/cc-lint.sh` parses: Appendix B (everything under `PREFIX-cc7/`, with
the decisions of Appendix C), A.9 (the cleanroom record) and Appendix D
(the overlay ledgers).

Two conventions hold in all of them. **Paths** in a file of the campaign are
relative to the project root, unless the format says otherwise. **A list of
headings "in this order"** means: the listed headings all appear, in that
order; other headings may stand before, between or after them; a heading
matches when it starts with the pinned words.

## 9. The linter `bin/cc-lint.sh`

### 9.1 Form

Built as `bin/rmf-lint.sh` and `bin/fips-lint.sh` are: a bash wrapper around
an embedded Python 3 script (`PY="${ROCQ_PYTHON_BIN:-python3}"`), standard
library only. It lives in the **common** layer, so every project has it
(§15, row 2). Exit 0 means pass (WARN and INFO allowed), 1 violations, 2 a
usage or format error. Each finding is one line, `FAIL <id> …`, `WARN <id> …`
or `INFO <id> …`; the last line is `CC-LINT PASS` or `CC-LINT FAIL`.

It has **four lint modes** and **six printers**. A printer computes a value
that an agent would otherwise type; the agent, or `bin/cc-actor.sh`, stores
its output.

```
bin/cc-lint.sh [--phase R|E] DIR                    lint an evaluation directory, PREFIX-cc7   (§9.2)
bin/cc-lint.sh --outline FILE [--functions LIST [--exclude LIST]]   lint a step-1 outline      (§9.3)
bin/cc-lint.sh --barrier PREFIX [--candidate]       the barrier gate                            (§9.4)
bin/cc-lint.sh --overlay DIR [--model DIR]          lint the overlay ledgers, PREFIX-acsl       (§9.5)

bin/cc-lint.sh --rollup DIR                         print the computed roll-up (B.5)
bin/cc-lint.sh --state PREFIX                       print the computed state of the campaign
bin/cc-lint.sh --sources PREFIX                     print the admissible sources of intent (A.2)
bin/cc-lint.sh --delta PREFIX                       print what entered the trusted base or regressed since HEAD
bin/cc-lint.sh --barrier-log ACTOR STAGE TRANSCRIPT PRODUCT [--format claude|opencode|calls]
                     [--pin COMMIT] [--mcp NAME]…   print the barrier log of one actor (A.9)
bin/cc-lint.sh --audit PREFIX [--model DIR --actors IDS [--previous DIR | --rebuilt]]
                                                    print the head of AUDIT.md (A.9)
```

- `--state` prints `key: value` lines: `model` (§6.1), `cleanroom` (C.3),
  `corpus-missing` (manifest ids or `-`), `inputs` (the first 12 hex digits
  of the sha256 of the outline's digest, the architecture's digest and the
  digest of the output of `--sources`, in that order, one per line), `caps`
  (the active cap ids), `stale` (the stale `H#` ids), one `idealization
  I<n>: <12 hex>` line per home line of `IDEALIZATIONS.md` (the sha256 of
  the line without its newline; none when the file is absent), one
  `approval <file>: human:<name>` line per `human:` row on record, then the
  two lines a cycle reads first: `profile: consistent`, `profile: none`
  (no `toe.json` yet) or one `profile: INCONSISTENT <what>` line per profile
  check of rule C-C0 that fails; and `overlay: none`, `overlay: <dir>
  consistent` or `overlay: <dir> INCONSISTENT <rule>:<count> …`, the `FAIL`
  lines of the overlay rules on `overlay_dir` (or on `PREFIX-acsl/` when it
  exists) with the model, the `OPEN` rows of C-V5 left out. It still exits 0.
- `--sources` prints the list in the format of `sha256sum`, paths relative
  to the project root, sorted under `LC_ALL=C`, with one `INFO` line on
  stderr per file left out for its size or as generated.
- `--delta` compares the working tree with `HEAD` and prints one line per
  fact: `new-trust <id>` for an id of `tcb.tsv` or a home line of
  `IDEALIZATIONS.md` that `HEAD` does not have; `regressed <id>` for a
  catalogue row that left `PROVEN` or `CONFORMS`, and for a component whose
  verdict in the table of section 6 of `ETR.md` left `PASS`. Each line ends
  with `named` when the id occurs as a whole word in a row of `DECISIONS.md`
  or in a gap document that is not `CLOSED`, and with `UNNAMED` otherwise.
  It exits 1 when a line is `UNNAMED`, and 0 with no line when the project
  has no commit. The command finds the silent cases; a reader judges the
  reasons.
- `--barrier-log` reduces the transcript to tool calls and applies the rules
  of A.9. With `--format calls` the transcript is already the neutral form
  of A.9; the two harness formats are adapters to it, written from captured
  sessions (P3, §13). A transcript it cannot reduce gives `UNVERIFIED`,
  never `HELD`.
- `--audit PREFIX` recomputes the head from the model of record and the
  actors its `AUDIT.md` names, then prints one `mismatch <what>` line per
  disagreement (A.9); it exits 1 when it printed `barrier: NOT-HELD`,
  `prompts: DIVERGED` or a `mismatch` line, and prints nothing and exits 0
  for an adopted model. With `--model DIR --actors IDS` it computes the head
  of a staged model; `--previous DIR` or `--rebuilt` decides its
  `changed-modules:` line.

It is run from the project root. The lint modes and `--rollup`, `--state`
and `--audit` read only files of the project; `--sources` and `--delta` also
read the git repositories; `--barrier-log` reads a stage and is run once,
when a session ends. The evaluation and roll-up modes read the denominator
and the dependency map from `config/skills/cc-eal7/references/`; a missing
file is exit 2 with a message. Two environment variables override this,
documented in the script header as test hooks only: `CC_EAL7_REFS` and
`CC_DENOMINATOR` (another denominator file). `--phase` overrides the phase
read from the tree (B.1).

### 9.2 Rules for an evaluation directory

| Check | Rule | Severity |
|---|---|---|
| C-C0 | Layout. `DIR` holds `toe.json` (valid JSON, every key of B.1 with its type, every path it names exists), `DECISIONS.md`, `READINESS.md`, `.workunits.tsv`, `GAPS.tsv`, `workunits/`, `gaps/`, `evidence/`, `repro/`; in phase E also `ETR.md`, `SOFT-RESIDUAL.md`, `cb-monitor-review.md`, `traceability-matrix.tsv`. When `barrier` is not `null`, the recomputed audit shows no breach and no mismatch (A.9). When `cleanroom` is `ATTESTED`: rules C-B0 to C-B7 pass on the prefix, and the recomputed head has the digests of the current files `outline` and `architecture`, `barrier: HELD` and `prompts: TEMPLATE`. The profile follows the tree and the computed state: `overlay_dir` is not `null` while `PREFIX-acsl/` exists; `tool_identity` is not `null` while a ledger of the overlay has a row or a work unit has plane `PROOF`; `oracles.wp` is not empty while `verdicts.tsv` has a `VERIFIED` row; `cleanroom` is the word `--state` computes; `corpus_missing` is the list `--state` computes, when the project has `cc-specs/MANIFEST.tsv`; the model's language (note below): `model_language` is that of `config/auto-wp.json` (both absent: `lean`) and the model directory is of that language, `model_tool_identity` is not `null` for a Rocq model while a work unit has plane `MODEL` and is `null` for a Lean model, `oracles.model` is not empty for a Rocq model while a work unit has plane `MODEL` | FAIL, precondition |
| C-C1 | The scope-honesty statement is in each of the four reports, at the place B.2 gives. Matching ignores case, line breaks and Markdown emphasis | FAIL |
| C-C2 | `READINESS.md` has the sections of B.11, in order | FAIL |
| C-C3 | `ETR.md` has the sections of B.11, in order | FAIL (phase E) |
| C-C4 | `.workunits.tsv`: the header of B.3; nine cells per row; `work_unit` unique; for an id of the denominator, `component`, `class` and `source` equal to the denominator's | FAIL, precondition of the ledger checks |
| C-C5 | Vocabulary: `verdict` is `PASS`, `FAIL` or `INCONCLUSIVE` (`PENDING` in phase R only); `bucket`, `attest` and `plane` are values of B.3; plane `-` occurs only on a `PENDING` row or an absent-evidence row (`INCONCLUSIVE`, bucket `-`), so a `PASS` or `FAIL` row always has a plane | FAIL, precondition of the ledger checks |
| C-C6 | Coverage: the set of `work_unit` ids equals the denominator, none missing and none extra, in both phases. In phase E no row is `PENDING`; in phase R the `PENDING` count is reported | FAIL; INFO for the `PENDING` count in phase R |
| C-C7 | Exemptions kept apart: the four implications of B.3 between `verdict`, `bucket` and `attest`; the `Bucket:` line of the record agrees with the row | FAIL |
| C-C8 | Records: `workunits/` holds one file per component with a non-`PENDING` row, 26 in phase E; every non-`PENDING` row has exactly one record, with the ledger's verdict and the lines B.4 requires for it; `Evidence examined: none` stands on the absent-evidence rows and on no other; a record with no row fails | FAIL |
| C-C9 | Evidence resolves: every `evidence_ref` other than `-` names an existing path (resolved as B.3 says); `-` occurs only on a `PENDING` or an absent-evidence row; every `Re-run:` file exists | FAIL |
| C-C10 | Prover identity: when any row has plane `PROOF`, `repro/tool-identity.txt` holds one line, the identity of the project's prover, without `+DIRTY` or `+UNKNOWN`, equal to `tool_identity` in `toe.json`. The form of the line goes with the project's language (`language` of `config/auto-wp.json`; absent, C): for C, the only language implemented, it is the Frama-C line of §5.6 (`bin/framac-identity.sh`). A language with no identity form defined fails the rule. Second half, for a Rocq model (`model_language` `rocq`) when any row has plane `MODEL`: `repro/model-identity.txt` holds one line of `bin/cc-model-check.sh --identity` (§5.6), equal to `model_tool_identity`; a launch record of the model's author whose `model-tool:` line differs is a warning | FAIL; WARN for the author's toolchain |
| C-C11 | No blend of planes: the three plane rules of B.3 on `PASS` rows, and `BEYOND-HIGH` only in AVA_VAN.5 | FAIL |
| C-C12 | Roll-up: the table of section 6 of `ETR.md` has the 26 components once each, with the verdicts B.5 computes; the counts line and the `Overall verdict:` line equal the computed ones. Dependency admissibility and "no `PASS` under an active cap" hold by construction of the computed verdicts | FAIL (phase E) |
| C-C13 | Annotations: the annotation of every capped component contains, as whole words, the ids B.5 computes for it (`H3.1` is not found in `H3.10`) | FAIL (phase E) |
| C-C14 | `GAPS.tsv`: the header of B.7; ten cells per row; unique ids; the enumerations; valid components; a `ROUTED` row has its document with the six header lines; every file of `gaps/` has a row; a document addressed to `model-acsl-monitoring` has a `**Wants:**` line of one of the two forms; a `CLOSED` document addressed to `cleanroom-sl` has an `L#` row in `DECISIONS.md` that names its id, with `By` `MODEL-INPUT` or `CODE-DIFFERS`; a `**Waiting:**` line has the form `**Waiting:** <gate> <12 hex digits>`. An `OPEN` document addressed to `cleanroom-sl` without such a row is reported | FAIL; INFO for the unruled document |
| C-C15 | Closure: every component whose own verdict is not `PASS` is named by a row of `GAPS.tsv` that is not `CLOSED`, or is listed by a residual line of `SOFT-RESIDUAL.md` §D | FAIL (phase E) |
| C-C16 | `SOFT-RESIDUAL.md`: the sections of B.8 in order; every ledger row with a bucket is named in §A; the residuals that must be present are in §D, in the line format, with at least the components of their row in B.8 or C.3; every `ROUTED` gap id is in §E; the counts line and the `Overall verdict:` line of §F equal the computed ones; the sign-off line exists; an `ATTESTED:human` row requires it to be ticked | FAIL (phase E) |
| C-C17 | `DECISIONS.md`: rows `H1`, `H2`, `H4` to `H7` present; exactly one `H3.<n>` per home line `I<n>` of `<model_dir>/IDEALIZATIONS.md` (none when the file is absent); the status, `By`, date, `Decision` and outcome rules of B.10 for `H#` rows; a catalogue row with `phi` `ACCEPTED` requires `H5` `DECIDED` with `accepted <commit>`; every `H#` that is not `DECIDED`, or is stale, is named in `SOFT-RESIDUAL.md` §C (phase E). Three cases only warn: an `H3.<n>` row without a home line; a stale row (C.2); and an architecture approved by a `human:` row while `H2` is not `DECIDED` (the cap stays active; the message names row `H2`) | FAIL / WARN |
| C-C18 | Traceability: the header of B.6; no empty cell; the enumerations; the discharge and plane pairs; every SFR and TSFI home id is in the matrix and every matrix id has a home line; a `KNOWN-GAP:` status names an id of `GAPS.tsv` or of §D | FAIL (phase E) |
| C-C19 | `cb-monitor-review.md`: the sections and `Result:` lines of B.9; every `OR-` heading has its `Disposition:` line; the `Facility:` line | FAIL (phase E) |

*Note, 2026-12-15* ([`proove-with-rocq.md`](proove-with-rocq.md) §6.2,
§6.3). `toe.json` has two optional keys, `model_language` (`lean` or
`rocq`; absent means `lean`, a profile written before `--model-language`)
and `model_tool_identity` (a string or `null`). A Rocq model directory holds
`_RocqProject` and no `lakefile.lean`, `lakefile.toml` or `lean-toolchain`;
a Lean model holds no `_RocqProject` (the skeleton's Lean model has no Lake
file, so none is required). The checks of the model's language are in
`profile_problems` with the others, so C-C0, C-V8 and the `profile:` line of
`--state` print them alike; `--state` also prints `model-language:`. The
text of record is `cc7-sl/references/toe-profile.md` (*What the linter
checks*) and `report-format.md` (the rows C-C0 and C-C10).

**Two preconditions.** When C-C0 fails, the linter reports C-C0 alone and
exits 1. When C-C4 or C-C5 fails, the checks that read the ledger (C-C6 to
C-C13, C-C15, C-C16) are not run, and the linter says so: one bad verdict
cell would otherwise also be reported as a record mismatch and a roll-up
mismatch.

**What the linter does not check.** Whether a verdict is right; whether an
oracle was really re-run (a re-run file is cited and exists); whether a
barrier log or a launch record says what the session did (the transcripts
are not committed, and the records are files an agent can edit). These stay
with the disjoint actors and the human.

### 9.3 Rules for an outline

| Check | Rule | Severity |
|---|---|---|
| C-O0 | The file is a JSON object with exactly the keys `fun` and `oddities`, both objects | FAIL, precondition |
| C-O1 | Every entry of `fun` is an object with exactly the four keys `description`, `input`, `output`, `assumptions`, each a non-empty string | FAIL |
| C-O2 | Every key of `oddities` is a key of `fun`, and its value is a non-empty string | FAIL |
| C-O3 | With `--functions LIST` (one name per line; duplicates ignored): every key of `fun` is in the list (no invented function), and every name of the list that is not in the `--exclude` list is a key of `fun` (no missing function) | FAIL |
| C-O4 | No math in a `fun` field. FAIL: `∀`, `∃`, `⊢`, `\forall`, `\exists`, `\result`, `\valid`, or a line starting with `theorem` or `lemma`. WARN: `:=`, which also occurs in quoted C | FAIL / WARN |
| C-O5 | Counts of `fun` entries that contain a source file name, and of those that contain `->`, `::`, `#include` or `#define` | INFO |

"No math" is the definition of step 1, so the unambiguous tokens fail; the
reference outline has none of them, and no `:=`, in its 370 entries. C-O5 is
not a failure because that outline, which did its job, has such content: 69
entries contain a source file name and 185 contain `->` or `::`. They are
what the screener reads first. The oddities are source-anchored by design
and are not scanned.

### 9.4 Rules for the barrier

`--barrier PREFIX` reads `PREFIX-fun.json`, `PREFIX-architecture.md`,
`PREFIX-barrier.tsv`, the files of `PREFIX-cc7/repro/` that A.9 names and,
for `source_dir` and `baseline`, `PREFIX-cc7/toe.json`. With `--candidate`,
each of the first two is read from its candidate when one exists. The
vocabulary (*current row*, *approved by*, *incident row*) is that of A.9.

| Check | Rule | Severity |
|---|---|---|
| C-B0 | The four files exist; the barrier file has the header of A.9, seven cells per row and the enumerations; `toe.json` has `source_dir` and `baseline` | FAIL, precondition |
| C-B1 | The architecture has the six sections of §5.2 in order, and section 6 is not the line `Not stated in the documentation.` | FAIL |
| C-B2 | The architecture names no function of the outline. FAIL: a key of `fun` that contains an underscore and occurs as a whole word, case-sensitively; or any key immediately followed by `(`. WARN: any other key that occurs as a whole word, whatever the case. An algorithm named after what it computes (`crc32`, `AES`) and an English word (`open`) therefore only warn. The message quotes the matched word and its line number, nothing else of the outline | FAIL / WARN |
| C-B3 | Each of the two files has a current row | FAIL |
| C-B4 | The outline's current rows have origin `code`, and the outline is approved by `screener` or `human:<name>` | FAIL |
| C-B5 | The architecture's current rows are either of origin `documentation`, with a `sources` digest, and not `rejected`; or of origin `human` or `code`. **Whatever the origin, the architecture is approved by `human:<name>`**: one of its current rows is a `human:` row, so the approval is of the digest the file has now, and a row for an older text does not count (the forced human review of the intent, A.1) | FAIL |
| C-B6 | Admissible sources (A.2). The source list named by the `sources` cell exists under `repro/` and has that digest. Each of its lines names a regular file whose resolved path, with no `..` and no symbolic link leaving the tree, is under `<source_dir>/` or `PREFIX-intent/`, with the listed digest. Under `<source_dir>/`: the file belongs to the baseline with unchanged content (kind `git`: its blob at the anchor equals the file; kind `sha256`: its manifest line matches), and it is on the documentation allow-list or is approved by `human:<name>`. Under `PREFIX-intent/`: it is approved by `human:<name>`. Any other path fails | FAIL |
| C-B7 | No breach and no open incident. For every actor named by a current row: its stored prompt and its barrier log exist, the log's `result:` is `HELD` or `UNVERIFIED`, the prompt has the log's `prompt-sha256`, and the log's `product-sha256` equals the row's `sha256`. For every product: its last incident row is not `breach:2` or `dead:2`, unless an acknowledgement row follows it | FAIL |

C-B4 to C-B6 and the per-actor part of C-B7 are not run for a file that has
no current row. For git the linter calls `git -C <source_dir> cat-file` and
`hash-object`; a source inside a submodule is not resolved and fails, so a
human who wants it copies it to `PREFIX-intent/` and approves it.

**What a human is told to do.** When the only failures are missing `human:`
approvals (C-B5 on the architecture, whatever its origin; C-B3 on an
architecture that has no row at all, because a person wrote or edited it;
C-B6 on a source), the gate prints, for each, the row to append, as a `ROW`
line with the seven cells, the digest filled in and `human:<NAME>` and
`<DATE>` left for the person; for the architecture the row repeats the
origin and the `sources` cell of its text row (origin `human` for a text
without a row), and the line also says that row `H2` of `DECISIONS.md` is
to be set to `DECIDED`. The C-B5 message names the file and its whole
digest, and says so when a `human:` row approves another text (a stale
approval). When the architecture's approval is among them, the gate also
prints, as `INFO C-B5` lines, the intent reviews of that digest (A.6) with
their path, actor and result, or the command that starts one; it prints
none for a text that fails another rule. When the
gate passes it prints every `human:` row on record as an `INFO` line. The
gate never passes without the architecture's `human:` row: a review is
advice and is not read by any rule.

**What an approval is worth.** The gate cannot tell who typed a `human:`
row, and one appended row passes C-B5 or C-B6, while a cap is lifted only by
the row *and* decision `H2` (C.3). The row is required before any model is
built (C-B5); the decision is recorded next to it. So every skill forbids an agent to write
one, and each run and each handoff note lists the `human:` rows on record.

### 9.5 Rules for an overlay

`--overlay DIR` reads `DIR/catalogue.tsv`, `DIR/tcb.tsv` and
`DIR/verdicts.tsv` (Appendix D), with `--model` the files of the model (the
`.lean` files of a Lean model, the `.v` files under `theories/` of a Rocq
model) and its `README.md`, and `PREFIX-cc7/toe.json` when `DIR` is
`PREFIX-acsl` and that file exists.

| Check | Rule | Severity |
|---|---|---|
| C-V0 | The three files exist with their headers and cell counts | FAIL, precondition |
| C-V1 | Vocabulary and ids: the enumerations of the two ledgers; unique ids; the `verdict` values of `verdicts.tsv`. With `--model`: the file of each `module` cell exists and declares the row's theorem, that is, holds a line where `theorem`, `lemma`, `def`, `abbrev`, `structure`, `inductive`, `instance`, `axiom` or `opaque`, possibly after modifiers and attributes, is followed by the last component of the name. When several files declare it, the recorded one is kept if it is one of them, otherwise the first under `LC_ALL=C`. For a Rocq model: the `module` cell is `theories/….v`; the file declares the name by a sentence that starts with a keyword of the Rocq reader (notes below), outside a `(* *)` comment and a string literal; and the `theorem` cell starts with the module's name, `<Root>` of `_RocqProject` then the path under `theories/` (the prefix check) | FAIL |
| C-V2 | Grade caps: each terminal status only for the grades and kinds the status table allows; a `PROVEN` or `CONFORMS` row has `phi` other than `-` | FAIL |
| C-V3 | Trust: every id in a `tcb` cell is a row of `tcb.tsv`; every `ASSUMED` row and every `K3` row names at least one | FAIL |
| C-V4 | Evidence: every terminal row has an `evidence` path that exists, and so has an `OPEN` row whose `evidence` is not `-`; every `PROVEN` or `CONFORMS` row is named in the `SA#` cell of at least one row of `verdicts.tsv`, and every row that names it is `VERIFIED` | FAIL |
| C-V5 | Done: no row is `OPEN`. The count of `OPEN` rows and of `LOOP-DISCHARGEABLE` items is reported | FAIL for `OPEN`, INFO for the counts |
| C-V6 | Coverage, with `--model`: every name `README.md` of the model grades `[thm]` or `[assumed]`, and the model declares, has a catalogue row (for a Rocq model a theorem is a sentence of `Theorem`, `Lemma`, `Fact`, `Remark`, `Corollary`, `Proposition` or `Property` closed by `Qed`, and a name graded `[thm]` that the model declares only otherwise fails); a row of grade `thm` or `assumed` names a property graded so, and a row whose name is graded has that grade (D.1, *What must have a row*). A missing `README.md`, or one that grades no such name, fails. Not run on an empty catalogue, which C-V5 fails | FAIL; INFO for the counts, and for the `[def]` names without a row |
| C-V7 | The working ledger names the record: every id in an `SA#` cell of `verdicts.tsv` is a row of the catalogue. An `OPEN` row with evidence `-` whose naming verdict rows are all `VERIFIED` is reported, and so is the count of `VERIFIED` rows that bear no catalogue id. Not run on an empty catalogue | FAIL; WARN for the `OPEN` row; INFO for the count |
| C-V8 | The profile follows the overlay: when `DIR` is `PREFIX-acsl` and `PREFIX-cc7/toe.json` exists, the profile checks of rule C-C0 pass (`overlay_dir`, `tool_identity`, `oracles.wp`, `cleanroom`, `corpus_missing`) | FAIL |

**Unfinished or inconsistent.** A `FAIL C-V5 catalogue T<n>: OPEN` line is
unfinished work and stands until step 3 is DONE. Every other `FAIL` line is
an inconsistency of the records, repaired before any other work of the
cycle; `--state` prints that split as its `overlay:` line. Rules C-V6 to
C-V8, this split and the profile checks of C-C0 come from the first campaign
(Pouch, 2026-12-12): its coordinator kept 207
function verdicts in `verdicts.tsv` while the catalogue held six `OPEN` rows
for a model of some 190 graded properties, `toe.json` still said
`overlay_dir: null` and `tool_identity: null`, and for eighty cycles the
only failure the linter showed was C-V5, which a campaign in progress always
shows.

*Note, 2026-12-15: the Rocq readers of C-V1 and C-V6*
([`proove-with-rocq.md`](proove-with-rocq.md) §3.3). For a project whose
`config/auto-wp.json` says `model_language` `rocq`, `rocq_code` strips the
nested `(* … *)` comments, lexing strings inside a comment too (a `*)` in a
string closes nothing), and a file it cannot lex declares nothing. A
declaration is a sentence that starts a line with `Theorem`, `Lemma`,
`Fact`, `Remark`, `Corollary`, `Proposition`, `Property` (the theorem set),
`Definition`, `Fixpoint`, `CoFixpoint`, `Function`, `Inductive`,
`CoInductive`, `Variant`, `Record`, `Structure`, `Class`, `Instance`,
`Example`, or an assumption keyword (`Parameter`, `Axiom`, `Conjecture`,
`Variable`, `Hypothesis`, `Context` and their plurals), after attributes
`#[…]` and the prefixes `Local`, `Global`, `Polymorphic`, `Monomorphic`,
`Program`; a record or class field is a declaration too. An inner module
adds its name until its `End`: `Module`, `Module Type`, `Module Import` and
`Module Export` open a module of the name that follows, a `Module`,
`Section` or `End` sentence is read at the start of a line or after the `.`
that ends a sentence on the same line, `End N` closes the innermost open
`N`, a `Module A := M.` opens nothing, and a section adds nothing (the
independent check of 2026-12-15 found that the first reader took `Import`
for a module's name and never closed it). The same reader serves
`bin/cc-lint.sh --model-names`, the printer `bin/cc-model-check.sh` reads,
so the gate and the two rules read a model the same way. The shipped text is
`model-acsl-monitoring/references/overlay-ledgers.md`.

*Note, 2026-12-15: the readers after the second independent check*
([`proove-with-rocq.md`](proove-with-rocq.md) §3.3, §3.5). `rocq_code` now
replaces each comment by a space and the contents of each string literal by
spaces, so nothing inside a string is read (`idtac "Qed". Admitted.` read
as closed before; an `End M.` or `Module X.` in a string moved the module
stack). The readers go sentence by sentence (a `.` followed by white space
ends one), so a `Module` sentence is read to its end: `Module M <: S :=
N.` and a `:=` outside the `with … :=` clauses open nothing, `Module M : S
with Definition t := nat.` and `Module⏎ M.` open `M`. A functor of the
model, an assumption binder without a name and a type, and any other
sentence the readers do not read make the file declare nothing: C-V6 fails
on it, and `--model-names` prints an error. Every name of an assumption's
binders is read (`Context (h : P) {A : Type}`, `Variables (a b : T) (c :
U)`), and record fields with their module's name. `--model-names` resolves
each code span of `IDEALIZATIONS.md` to the one declaration it names
(`ideal <full name> <keyword> <span>`); a span that names two is an error
until written in full, and the gate admits an axiom only by that full name,
declared by an assumption keyword. A `<Root>` of a library of the switch
(`Corelib`, `Stdlib`, `Ltac2`, `Coq`, `Rocq`, `Top`) is refused.

*Note, 2026-12-15: after the third independent check*
([`proove-with-rocq.md`](proove-with-rocq.md) §3.3, §3.5). The reader
fails closed on what it used to skip: a sentence that starts with a control
prefix (`Time`, `Timeout`, `Redirect`, `Fail`, `Succeed`, `Instructions`,
`Optimize`, `Profile`), `Include`, `Declare`, an obligation command, `Let`,
`Canonical`, `Add`, `Primitive` or `Load`, an `Instance` without a name and
a theorem with a second statement make the file declare nothing. A
`Variable`, `Hypothesis` or `Context` of a section has the keyword
`discharged`, another assumption of a section `in-section`, one of a module
type `module-type`: none is an axiom an idealization admits. The `ideal`
row of `--model-names` ends with the place of the name
(`<file>:<line>:<a>-<b>`, in bytes, as `About` prints it), and the gate
admits an axiom only when Rocq confirms it there: `About` places the
constant at that name, and the `.glob` file of its build records an `ax`
there.

### 9.6 Pilot and canaries

The known-good fixture is `cc7-sl/references/skeleton/`: a miniature project
root for an imaginary TOE, so that every lint mode has something to pass on
and every path of its `toe.json` resolves. Its content, the broken copies
that must each trip one rule, and the edits that must stay green are
Appendix I, which becomes its `CANARIES.md`. Test T17 holds the edits as
code and checks that it covers every rule id the file lists.

## 10. What `--driver cc` installs and changes

### 10.1 The rule

The rule of the `fips` driver is kept (`fips-skill-spec.md` §6, option B):
**each driver installs its own campaign command; everything else is
installed for every driver.** A `cc` project has `/cc` and neither `/rmf`
nor `/fips`. The five skills of §5 and the five scripts are in every project
of their layer. The corpus `cc-specs/` is installed under `cc` only, as
`specs/` is under `fips` only, and so is the push guard hook.

### 10.2 Changes to `auto-wp.py`

The changes are made; the line numbers are those of the file as it is now.

| Where | Change |
|---|---|
| `VERSION` (`:29`) | `0.10.0` |
| module docstring (`:4-7`) | the usage line of §2 |
| `DRIVERS` (`:46`) | `["rmf", "fips", "cc"]` |
| `DRIVER_COMMANDS` (`:48`) | adds `"cc": "cc.md"`. `copy_commands` needs no change: its skip set is every other driver's file (`:378`) |
| new constant (`:36`), next to `SPECS` (`:33`) | `CC_SPECS = Path(__file__).resolve().parent / "cc-specs"` |
| `--driver` help (`:156-160`) | names `cc` and says it is a C driver |
| `parse_args()`, dependency checks (`:186-203`) | `--driver cc` with language `rust` is `parser.error("--driver cc is only available with --c")`; then, with no language given, `args.language = "c"` |
| `install_config` (`:318-353`) | no manifest key; the line `  driver:   cc (CC:2022 EAL7-ready, simulated)` and the `note:` line |
| `install_specs` (`:423-455`), with `install_cc_specs` (`:457-492`) | handles both corpora: `specs/` under `fips` as before; `cc-specs/` under `cc`, counting `text/<id>.txt`, with the messages of §4.3 |
| `install_workshop` (`:520-524`) | under `cc`, appends `cc-sandbox.sh` to the `setup-base` hook (§5.1); the hook of `rmf` and `fips` is unchanged byte for byte |
| `write_readme` (`:667-738`) | the values of §11.3; the `cc` sentence after the quick-start command |
| `init_git` (`:740-768`), with `install_push_guard` (`:770-783`) | under `cc`, after a successful `git init` and before `commit_generated`, runs `bin/cc-pre-push.sh --install` in the new project (the script was copied by `install_tools`). A non-zero exit raises `AutoWpError`, so the run is rolled back |
| `commit_generated` (`:785-847`) | nothing to change: the summary already prints the driver, and a hook is not a tracked file. Its docstring names `cc-specs/.gitignore` next to `specs/.gitignore` |

*Note, 2026-12-15: `--model-language`* ([`proove-with-rocq.md`](proove-with-rocq.md)
§2; line numbers of `auto-wp.py` as it is on `rocq-models`). The rows below
are added; the row of `install_config` above ("no manifest key") is
superseded by the second.

| Where | Change |
|---|---|
| module docstring (`:5`), `MODEL_LANGUAGES`, `MODEL_LINE`, `ROCQ_EXPERIMENTAL` (`:114-125`) | the option, its two values, the output line of `rocq` and its `note:` |
| `parse_args()` (`:244-248`, `:286-289`) | `--model-language lean\|rocq`; with another driver `parser.error("--model-language is only valid with --driver cc")`, exit 2; under `cc`, absent means `lean` |
| `install_config` (`:434-435`, `:453-456`) | writes the manifest key `"model_language"` under `cc`, always; prints `  model:    rocq (Rocq 9.2, standard library only)` and the `note:` that the Rocq model is experimental, only for `rocq`, so a Lean project's output is today's |
| `CC_ROCQ_NOTE` (`:188-196`), `write_readme` (`:843`) | for `rocq` only, a paragraph after `{{CC_NOTE}}`: the model is a Rocq development checked by `bin/cc-model-check.sh`, the language is fixed for the project, the Rocq model is experimental |
| `commit_generated` (`:955-956`) | the summary reads `driver cc, model rocq, harness …` for `rocq` |

**The three git cases.** *A repository the generator creates*: the guard is
installed by the program phase 0 uses, so a hook copied by `git init` from a
template directory is chained and a global `core.hooksPath` is handled
(F.4). *A `.git` that already existed*: `init_git` returns before touching
it (`auto-wp.py:751-759`); phase 0 of the first `/cc` installs the guard.
*Rollback* removes the repository the run created, with its hooks
(`auto-wp.py:864-876`).

### 10.3 New and changed files

At the repository root:

| File | Note |
|---|---|
| `cc-specs/MANIFEST.tsv`, `README.md`, `import-cc-specs.py`, `.gitignore` | new (§4.2); the only tracked files of `cc-specs/` |
| `.kb/cc-corpus.md` | new: the laws of `.kb/fips-corpus.md` restated for `cc-specs/` (no document in git; tests must not depend on local imports; extract without `-layout`), and three more: only the CCMB edition from the Common Criteria portal is imported, never the ISO/IEC 15408 or 18045 editions; `lean-model/` is never added to this repository; the captured transcripts of `tests/fixtures/` are neutral and all replayed. `AGENTS.md` lists the file |
| `tests/fixtures/cc-actor/`, `tests/fixtures/cc-actor-workshop/` | new: the captured sessions of P3 (§13), each directory with a README |
| `sdks/frama-c-sdk/sdkcraft.yaml` | one line after the `opam pin`: copy the stamp to the share directory (§5.6) |
| `tests/fixtures/cc-actor-workshop-rocq/` | new, 2026-12-15: the directory of the Rocq captures with its README (the table of what each capture settles, the procedure, the probe prompt `stage/prompt-probe-rocq.md`); no transcript until a maintainer captures one ([`proove-with-rocq.md`](proove-with-rocq.md) §7.4) |

In the templates:

| File | Layer |
|---|---|
| `skills/cleanroom-sl/` (§5.2) | common |
| `skills/cc-eal7/` (§5.4), without any text of the standard | common |
| `skills/cc7-sl/` (§5.5), with `references/skeleton/` | common |
| `tools/bin/cc-lint.sh` (§9), `tools/bin/cc-actor.sh` (A.3) | common, next to `rmf-lint.sh` |
| `harness/cc-sandbox.sh`: the apt packages of a `cc` workshop (§5.1) | common |
| `skills/model-acsl-sl/`, `skills/model-acsl-monitoring/` (§5.3) | c |
| `commands/cc.md` (§6), installed only with `--driver cc` | c |
| `tools/bin/framac-identity.sh` (§5.6), `tools/bin/cc-baseline-verify.sh` (§5.7), `tools/bin/cc-pre-push.sh` (F.4) | c |
| `tools/bin/fetch-sources.sh`: writes `framac-src/.awp-patches.sha256` (§5.6) | c |
| `tools/.gitignore`: two more lines, `/*-cc7/repro/transcripts/` (A.9) and `/*-formal*/.lake/` | c |
| `skills/frama-c/SKILL.md`, `skills/frama-c/references/install.md`, `skills/frama-c-launch/SKILL.md`: the install step copies the stamp (§5.6) | c |
| `skills/time-loop/SKILL.md`, `commands/time-loop.md`: the `cc` column and the pointer sentence; new `skills/time-loop/references/cc-cycle.md` (§7.2) | c |
| `skills/frama-c-launch/SKILL.md`, `skills/frama-c-monitoring/SKILL.md`, `skills/frama-c-monitoring/references/crosswalk-generation.md` (§11.1) | c |
| `skills/sl-monitoring-sl/SKILL.md`: `/cc` in the two lists of use modes (`:140`, `:157`) | common |
| `README.md`: `{{CC_NOTE}}` and the new scripts in the `bin/` list (§11.3) | c; the two common scripts also in rust |

*Note, 2026-12-15: the files of a Rocq model* ([`proove-with-rocq.md`](proove-with-rocq.md)
§7.2). New in the templates, installed in every project of their layer
(§10.1): the option selects them at run time from `model_language`.

| File | Layer |
|---|---|
| `tools/bin/cc-model-check.sh`: the machine gate of a Rocq model and `--identity` (§5.6) | common |
| `skills/cleanroom-sl/references/model-authoring-rocq.md`, `references/prompts/model-author-rocq.md`, `references/prompts/model-auditor-rocq.md`: the reference and the two prompts of a Rocq model role (A.3, A.6) | common |
| `skills/model-acsl-sl/references/model-lean.md`, `references/model-rocq.md`: the language-specific side of each obligation kind (§5.3) | c |
| `skills/cc7-sl/references/skeleton/rocq/`: the Rocq twin of the skeleton's model and of what names it (Appendix I); `skeleton/calls/rocq-compile.jsonl`, `skeleton/calls/coqc.jsonl` | common |

A Lean project gains these files as any project gains every skill, and its
README the sentence of `bin/cc-model-check.sh` in the `bin/` list; its
output, its prompts and `model-authoring.md` are unchanged.

The `frama-c-sdk` SDK is rebuilt and published after these changes
(prerequisite P2, §13).

### 10.4 Counts

| | Before the driver | With the driver |
|---|---|---|
| common skills | 14 | 17 |
| C-layer skills | 9 | 11 |
| skills in a C project | 23 | 28 |
| skills in a Rust project (specified / installed while `creusot-launch` is pending) | 19 / 18 | 22 / 21 |
| command files in `templates/c/commands/` | 4 | 5 |
| commands in a C project | 3 | 3 |
| `*.sh` in `templates/common/tools/bin/` | 1 | 3 (recounted on 2026-12-15: 5, the driver's `cc-actor.sh`, `cc-lint.sh`, `cc-model-check.sh`, with `rmf-lint.sh` and `preflight.sh`, added since) |
| `*.sh` in `templates/c/tools/bin/` | 22 | 25 (recounted on 2026-12-15: 26, with `framac-provers.sh`, added since) |
| `*.sh` in the `bin/` of a C project | 23 | 28 (recounted on 2026-12-15: 31, the 5 common and the 26 of the C layer) |
| scripts of the driver | — | 5 (6 with `cc-model-check.sh`, 2026-12-15) |
| rules of `bin/cc-lint.sh` | — | 43: C-C0 to C-C19 (20), C-O0 to C-O5 (6), C-B0 to C-B7 (8), C-V0 to C-V8 (9) |
| modes of `bin/cc-lint.sh` | — | 4 lint modes, 6 printers (7 with `--model-names`, 2026-12-15) |
| prompt files of `cleanroom-sl` | — | 5 (7 with `model-author-rocq.md` and `model-auditor-rocq.md`, 2026-12-15) |
| departures from the reference time-loop; override rows | — | 13; 19 |

A Rust project gains `bin/cc-lint.sh`, `bin/cc-actor.sh` and the three
common skills, inert there as `fips-sl` is in an `rmf` project. "With the
driver" is what the tests expect (`tests/test_auto_wp.py:46-68`);
`design/auto-wp.md` §3.6 and `design/tests.md` (C2.1, C2.6, R2.1) still carried
older counts when the driver was merged (§12). These counts and the per-step
table of §13 are the only places where they are stated; the tests of §12 pin
them.

## 11. What the other files need

### 11.1 The C skills that name a driver

| Where | Change |
|---|---|
| `frama-c-launch/SKILL.md:55-56`, "`--machdep=<name>` via `/rmf` or `/fips`", "When `/rmf` or `/fips` forwards" | adds `/cc` |
| `frama-c-launch/SKILL.md`, the list of drivers (the FIPS entry is at `:192-202`, the new one at `:203-210`) | a new entry: under `cc` the exogenous bound is the Lean model `PREFIX-formal/`, the queue is ranked by `PREFIX-acsl/catalogue.tsv`, the build runs out of tree or on a copy, and there is no crosswalk and no feedback packet; the return path is the gap documents |
| `frama-c-monitoring/SKILL.md`, step 10 (`:464-477`), which runs `bin/crosswalk-gen.sh` at campaign close | under `cc` the step is skipped. `bin/crosswalk-gen.sh` exits 2 when it finds no study report (`crosswalk-gen.sh:55`), and a `cc` campaign has none; its coverage roll-up is `catalogue.tsv`. `bin/ledger-ratchet.sh` already skips when there is no ledger |
| `frama-c-monitoring/references/crosswalk-generation.md:65`, "In the `/rmf`, `/fips` and `/ebios` campaigns" | one sentence: a `/cc` campaign generates no crosswalk |
| `frama-c-monitoring/SKILL.md` and `framac-sl/SKILL.md` otherwise | unchanged: `model-acsl-monitoring` and `model-acsl-sl` load them and state their own delta |

`bin/crosswalk-gen.sh`, `bin/ledger-ratchet.sh`, `bin/rmf-lint.sh`,
`bin/fips-lint.sh` and `bin/ebios-lint.sh` are unchanged.

### 11.2 Rust

Nothing. `--driver cc` is refused with `--rust` (§2). The common skills and
the two common scripts are installed in a Rust project because the common
layer is; the Rust `time-loop` is not changed.

### 11.3 README

The C README composes file names from `{{DRIVER}}` and `{{FEEDBACK}}`
(`templates/c/README.md:279-281`, `:323-326`, `:375`). The two placeholders
are kept, and under `cc` they take the values `cc` and `cc-feedback`. The
names so composed do not exist in a `cc` campaign, so one placeholder is
added, `{{CC_NOTE}}`, written on line 3 directly after `{{DRIVER_LINE}}`.
Under `rmf` and `fips` its value is empty, which leaves their README
unchanged byte for byte. Under `cc`, `{{DRIVER_LINE}}` is `Evaluation:
Common Criteria CC:2022, simulated EAL7-ready process (cleanroom-sl,
cc7-sl). No certificate is granted or implied.`, followed by the `note:` of
the output, and `{{CC_NOTE}}` is two line breaks
followed by this paragraph, kept in `auto-wp.py` as one constant:

> **This project uses the `cc` driver.** The list here replaces the file
> names this README composes from the driver. Results:
> `grub-analysis-fun.json`, `grub-analysis-architecture.md`,
> `grub-analysis-barrier.tsv`, `grub-analysis-formal/`,
> `grub-analysis-acsl/`, `grub-analysis-found-issues.md` and
> `grub-analysis-cc7/` (the readiness report, the simulated ETR and the list
> for a human); there is no `-cc-report.md` and no numbered feedback file.
> Single pass: `/cc grub grub-analysis`; `--from=evaluate` runs the
> evaluation alone. Linter: `bin/cc-lint.sh grub-analysis-cc7`. The campaign
> commits locally, and git refuses a push until decision `H6` in
> `grub-analysis-cc7/DECISIONS.md` says `push`, so a lost disk loses the
> campaign. The run holds, and says what it waits for, until a person has
> read and approved `grub-analysis-architecture.md` (`BARRIER-HOLD`,
> `intent-unreviewed`: the message gives the row to append and an intent
> review to read), when no intent can be written from the documentation,
> and when the corpus or the patched Frama-C is missing (`PREFLIGHT-HOLD`).

The static list of lines 376 to 379 names `bin/cc-lint.sh`,
`bin/cc-actor.sh`, `bin/cc-baseline-verify.sh`, `bin/cc-pre-push.sh` and
`cc7-sl`; `bin/framac-identity.sh` is covered by the `bin/framac-*.sh` glob
the README already used. The Rust README names `bin/cc-lint.sh` and
`bin/cc-actor.sh` in its `bin/` list (`templates/rust/README.md:394`). Both
follow from `test_readme_names_every_installed_tool`.

The quick start stays `/time-loop grub 72`. Under `cc`, `write_readme`
inserts one sentence after it, the way it inserts the `fips` sentence
(`auto-wp.py:716-725`): EAL7 is only tractable for a small, security-focused
code base, so scope the campaign to it with `/time-loop <dir> <hours>
--dir=<subdir>`. No path is suggested, since none has been verified.

## 12. Tests and documents to update

The tests of this section exist on `main`; the state of the documents is
given at its end. Every count below is one of §10.4. Tests that list skills
read the constants `COMMON_SKILLS` and `C_LAYER_SKILLS`, so they followed
each step of §13. A test names the section it checks; the section is the
specification.

**`tests/test_auto_wp.py`.** Changed: the two constants (`cc-eal7`,
`cc7-sl`, `cleanroom-sl`; `model-acsl-monitoring`, `model-acsl-sl`); the
hard-coded counts of `test_02_rust_layout`, `test_02b`,
`test_rust_output_spec_count_19` (renamed `…_22`) and `test_c_output_exact`;
`test_04c_driver_usage_errors` (the `--level 3` and `--eal 7` rows of §2,
and `--c --driver cc drv-ok3`, accepted);
`test_t7_help_and_explicit_errors_before_prompts` (`--rust --driver cc`,
refused before any prompt); `test_11_manifest` and the commit test (version
`0.10.0`); `test_13b`, `test_13c` (the two common and the three C scripts
are installed and byte-identical to their templates; a Rust project's
`bin/` holds the two common ones only); `TestInitialCommit` (the driver
loop gains `cc`; the message holds `driver cc`; new
`test_the_cc_corpus_is_never_committed`: the tracked files under
`cc-specs/` are exactly the four of §4.2, even when the program copy holds
a stub PDF and a stub text).

New class **`TestCcDriver`**, eleven tests:

| Test | Checks |
|---|---|
| `test_cc_output_exact` | the output of §3, with `N` computed by the test |
| `test_cc_workshop_installs_bubblewrap` | §5.1: under `cc` the workshop's `setup-base` hook holds `cc-sandbox.sh` (`bubblewrap`, `universal-ctags`, `poppler-utils`), before the harness snippet; under `rmf` and `fips` the hook is unchanged |
| `test_cc_generation` | §3, §10.1: the manifest has `"driver": "cc"` and exactly the keys of a default run's; `commands` is `cc, ebios, time-loop`; `cc.md` present, `rmf.md` and `fips.md` absent; the skills, the scripts and `cc-specs/MANIFEST.tsv` present; no `specs/` |
| `test_cc_implies_c` | §2: `--driver cc --harness none foo`, with no language option and no terminal, exits 0 with `language: c`; on a pseudo-terminal the language question is not asked |
| `test_other_drivers_have_no_cc_command_or_corpus` | §10.1: a default run and a `fips` run have no `cc.md`, no `cc-specs/` and no `pre-push` hook, and do have the skills and the common scripts |
| `test_cc_readme` | §11.3: the driver line, the note, the inserted sentence, no `{{`; a default README does not contain the note |
| `test_cc_specs` | §4.3, with a program copy whose `cc-specs/` holds the manifest, one stub `text/CEM2022.txt` and a `notes~` file: `corpus: 1 of 6 documents`, the warning, `notes~` not copied |
| `test_cc_specs_missing_manifest`, `test_cc_refused_with_rust`, `test_cc_rollback` | exit 1 and nothing left; exit 2 and nothing created; test 19 re-run with `--driver cc` |
| `test_cc_push_guard` | the three git cases of §10.2, with a bare repository as remote, and with a global `core.hooksPath` and an `init.templateDir` that holds a `pre-push` hook (through `GIT_CONFIG_GLOBAL`) |

**`tests/test_templates.py`.** The constants, T3 and T7 take the new
skills, `C_COMMANDS` (`cc, ebios, fips, rmf, time-loop`), the counts, and
the rule that every mention of a new script has its `bin/` prefix. T5: the
C README has today's placeholders plus `CC_NOTE`. T6 is unchanged and must
still pass. T17, T18 and T20 to T22 run shipped scripts on fixtures in a
temporary directory, as T10 to T12 do.

| New test | Content |
|---|---|
| **T14**, the skills | the five `SKILL.md` and every reference file of §5.2 to §5.5 and §7.1 exist; each description has the sentence of §5.1; the statement of B.2 is verbatim in `cc7-sl/SKILL.md`, `report-format.md`, `cc-eal7/SKILL.md` and `cc.md`; `derived-methods.md` has the sentence of H.1 and one `###` heading per derived row; `cc.md` holds every reason of the hold table, `intent-unreviewed` among them; the prompt files are the five of §5.2; each prompt file has `{{STAGE}}`, the sentence of §5.2 and no other `{{`; no file of the five skills exceeds 200 kB |
| **T15**, the package data | §5.4: `dependencies-eal7.tsv` equals Appendix G; `workunits-eal7.tsv` has 210 rows, 176 and 34 by source (175, 1 and 34 in the case of §4.2), and 77, 51, 11, 36, 23 and 12 by class; `eal7-package.md` says six classes |
| **T16**, the corpus | §4.2: the six ids, the columns, six sha256 cells of 64 hex digits, the `.gitignore`; with `text/CEM2022.txt` imported, the acceptance check, which skips otherwise (`.kb/cc-corpus.md` §2) |
| **T17**, the linter | §9 and Appendix I, on copies of the skeleton: every edit of I.2 to I.4, each printer on what the skeleton records, the transcripts of I.5; the forced review of the intent (`test_T17_architecture_needs_a_human_row`: without the `human:` row of the architecture the gate fails C-B5 alone and prints the `ROW` line, a row for another digest does not count, the printed row makes it pass, an edited text asks for the row of origin `human`, a candidate is held to the same rule; `test_T17_gate_lists_the_intent_reviews`: the reviews of the waiting digest are named, no other, and none makes the gate pass); exit 2 without the reference files; `--phase R` with the phase-E files removed; the first campaign's situation (`test_T17_enforcement_not_wired_into_the_records`: the profile with `overlay_dir`, `tool_identity` and `oracles.wp` unset beside an overlay, a catalogue written for an older model, verdicts under ids that are no rows), which `--state`, the overlay mode and the evaluation mode must each report |
| **T18**, the identity gate | §5.6, with a stub `frama-c` on `PATH`: the line and exit 0; unchanged by an edit of `README.md` or an added `.vo` file; `+UNKNOWN` without the installed stamp or without `frama-c`; `+DIRTY` when the stamp differs or `land_le_l` is absent |
| **T19**, the time-loop | §7.2 and Appendix F: the `cc` column and the pointer sentence in both files; in `cc-cycle.md`, the mission question, "The deadline is the only stop", the push policy sentence, `--no-verify`, `core.hooksPath`, both hold states, thirteen departure rows and nineteen override rows |
| **T20**, the baseline script | §5.7 on a copy of the skeleton: each exit status of the check; `--pin` answers `sha256` for a plain directory inside a git repository and `git` once `toy/.git` exists, and exits 1 on a pinned campaign |
| **T21**, the push guard | F.4 in scratch repositories: the hook's exit status for each state of `H6`; `--install` twice, over a foreign hook, and with `pre-push.chained` present; under a global `core.hooksPath`, a push from the main work tree and one from a linked worktree are refused; `--check` after the project moved; a directory inside another repository |
| **T22**, the launcher | A.3 in a scratch repository, with a stub harness on `PATH` that writes a fixture transcript: the stage holds exactly the files of the role, taken from the pin and not from an edited working copy; the environment the stub sees; `status` for a running, an ended and a killed session; `collect` for `HELD`, for a breach (nothing copied out, a `breach:1` row) and twice (no second row); `no-skill-pin` without a commit. The intent reviewer (`test_T22_intent_reviewer`, `test_T22_intent_reviewer_under_opencode_and_an_old_pin`): its stage holds the architecture (the candidate with `--candidate`), the sources and its reference, and no outline, model or C file; `--model claude-fable-5-2` by default and the value of `CC_REVIEW_MODEL` when set, recorded as `model:`; under `opencode`, `-m` from a `CC_REVIEW_MODEL` of the form `provider/model`, else from `CC_OPENCODE_MODEL`; `collect` copies `review.md` to `repro/intent-review-<actor>.md` and leaves the barrier file byte for byte as it was, also after dead reviews, which fail no gate; a pin without the prompt gives `no-review-prompt` |

**Other levels.** Level 2: `tests/c/install-test.sh` has **C2.7**, after
C2.6: a third project with `--driver cc` exits 0, prints the `driver:` line
and the counts, and its manifest has `driver` `cc` and no `fips_level`; C2.1
and C2.6 take the new skill count. It also has **C2.8**, which this
specification did not plan: the probe of the sandbox (`bin/cc-actor.sh
sandbox`) runs and answers in the container, and the test reports the
answer. Level 3, tool level, no harness credential: **C3.I**
(`tests/c/identity-test.sh`), in the provisioned base container: generate a
`cc` project, run `bin/fetch-sources.sh`, then `bin/framac-identity.sh`
exits 0 with neither `+UNKNOWN` nor `+DIRTY`. It needs the SDK of P2.

**Documents.** Done: `README.md` at the repository root (the usage line,
`:92`; the `cc` driver beside `fips`; a `cc-specs/` row in the layout
table); `AGENTS.md` and `.kb/cc-corpus.md`; `sdks/README.md` and
`sdks/frama-c-sdk/README.md` (the stamp file). Not done when the driver was
merged: `design/auto-wp.md` and `design/tests.md`, wherever they state the usage
line, the manifest, the output, the counts (the Rust ones corrected), the
installed files and the tests T3, T5, T7, T14 to T22, C2.1, C2.6, C2.7 and
C2.8 (`design/tests.md` had C3.I only). Not written: `design/cc-driver-status.md`,
the counterpart of `fips-driver-status.md`; it is also to take the
comparison of the two reference runs and the inconsistencies of the sources
that fix no rule here.

*Note, 2026-12-15: the tests of a Rocq model*
([`proove-with-rocq.md`](proove-with-rocq.md) §7.4). Level 1, on a fresh
clone with no Rocq toolchain: `TestCcDriver.test_cc_model_language` (the
option, its usage errors, the manifest key, the output and README lines);
**T14** `TestCcRocqPrompts.test_T14_rocq_prompts` (the three Rocq files, one
placeholder, the paragraphs shared with the Lean twins, the shapes the
prompts show); **T17** `test_T17_rocq_skeleton` (every mode on the Rocq twin
and its canaries, I.3b), `test_T17_rocq_build_products_and_attestation`,
`test_T17_lean_digests_keep_build_product_names` (the product rule is a Rocq
project's only), `test_T17_rocq_readers` (`rocq_code`, the declarations, the
module forms, the `Require` reader with a partly qualified name and its
`ALL` fallback), `test_T17_rocq_shell_shapes`, the Rocq rows of
`test_T17_fixture_transcripts` (I.5), `test_T17_former_names_still_lint`,
`test_T17_rocq_code_run_at_compile_time` and
`test_T17_rocq_workshop_captures` (skips until a Rocq session is captured);
the new class **`TestCcModelCheck`** (each step of `bin/cc-model-check.sh`
against stand-ins that print what Rocq 9.2 printed, an axiom that is not
the idealization's declaration, an `Admitted` lemma named as one, what
`Locate` finds, the environment Rocq runs in, no toolchain; and since the
second independent check, `test_T17_rocq_reader_forms`: the binders, the
module sentences, the strings, the forms refused, a library root);
`TestCcOverlayScripts.test_phi_check_on_a_rocq_model` and
`test_phi_check_reads_the_former_tag`; **T22** `test_T22_rocq_model_roles`
(the sandbox with the switch and its link, the staged files, the launch
record, the stage comparison with build products and without Lake names),
`test_T22_rocq_refusals_and_user_files`, and
`test_T22_rocq_workshop_sessions_replayed` (skips like its T17 twin). With a
real toolchain, asked for by `CC_TEST_ROCQ` or `rocq` on `PATH` and skipped
without it: `TestCcModelCheck.test_real_rocq` (the gate passes on the twin
and on a twin with every module, binder and string form the readers follow;
it fails on an idealization that is a section variable, a record field or a
`Parameter` beside an `Axiom` of the same short name in an inner module,
written short and in full, on a record of `Inductive` syntax that only
`Locate` sees, on `Qed` in a string, and on a functor),
`test_T22_rocq_compile_time_code_in_the_sandbox` (a `Load`, the files
`Redirect`, `Print Universes` and `Extraction` write, `Extraction
TestCompile`, `Declare ML Module` of a library put in a directory of the
caller's `OCAMLPATH`, which the session does not get, `Drop`, `Timeout`,
`psatz`: each confined by the sandbox or refused) and
`test_T22_sandbox_real` for a Rocq role; all were run in a workshop on the
`rocq` SDK on 2026-12-15. Level 2: **C2.9** in `tests/c/install-test.sh`: a
`--model-language rocq` project's manifest says `rocq`, its probe answers,
and with a Rocq toolchain the probe answers `sandbox: yes` wherever C2.8
found the sandbox and `bin/cc-model-check.sh` passes on the twin; the
container of the test has no `rocq` SDK, so there it reports the answer only
(an `INFO` names the deviation from the specification's "answers yes").

## 13. Scope of version 1, prerequisites and phasing

**Version 1 is `auto-wp.py` 0.10.0 and contains everything in §2 to §12 and
the appendices.** What is left out is listed in §14 and nowhere else.

Three prerequisites are not code:

- **P1, before step A: the manifest. Done.** The six published PDFs were
  obtained; their `sha256`, `pages` and `source_name`, the Part 2
  identifier (CCMB-2022-11-002) and the AVA_VAN.5-5 row are settled in §4.2.
  `cc-specs/MANIFEST.tsv` holds those values. The PDFs are not committed
  (`.kb/cc-corpus.md` §1).
- **P2, after step A and before the driver is used in a workshop: the SDK.**
  Rebuild and publish `frama-c-sdk` on `latest/edge` from the tree that has
  the new `fetch-sources.sh` and `sdkcraft.yaml`. Until then
  `bin/framac-identity.sh` prints `+UNKNOWN` in a workshop: phases 1 and 2
  and the readiness pass run, and the enforcement and phase E hold
  (`tool-identity`), which is the gate failing closed as designed. C3.I is
  the check that P2 is done.
- **P3, before step B: one captured session per harness. Done for
  `claude`, with a Lean role in a workshop; not done for a Lean role under
  `opencode`.** Sessions of `claude` 2.1.339 and `opencode` 2.2.5 were
  captured in a stage outside any work tree, with a prompt that reads and
  writes in the stage, runs shell commands, calls an MCP tool and tries to
  reach the project. The transcripts, with paths made neutral, are in
  `tests/fixtures/cc-actor/` with a README of what each shows; the launch
  table, the staged `opencode.json` and the two adapters of A.3 and A.9
  are written from them. A stand-in MCP server replaced `lean-lsp`, which
  is not installed on the capture machine. **On 2026-12-09 the remaining
  capture was made**: six `model-author` sessions of `claude` 2.1.340 in
  a workshop, in the sandbox, with Lean 4.35.0 and the real
  `lean-lsp-mcp`, one of them with the real prompt (it built a model and
  its log is `HELD`), two with builds of 70 and 90 seconds, two under
  `--permission-mode dontAsk`, two that the account refused. Neutralised,
  they are `tests/fixtures/cc-actor-workshop/`, replayed by T17 and T22.
  What they changed is in §17.1 (decision A) and §17.2 (row 3), and the
  barrier file of the skill (`cleanroom-sl/references/barrier.md`) holds
  the text that the next version of this document takes into A.3 and A.9.
  A session of several hours, a `model-auditor` session and a Lean role
  under `opencode` remain uncaptured.

The implementation was specified in three steps, each leaving `make test`
green, with a test added in the step that delivers what it reads. All three
are delivered and on `main`:

| Step | Delivers | Tests added or changed in this step | Skills in a C project; Rust specified / installed | `*.sh` in a C project |
|---|---|---|---|---|
| A, the evaluation and the frame | `auto-wp.py` (§10.2); `cc-specs/`; `.kb/cc-corpus.md`; `cc-eal7`; `cc7-sl` with the skeleton; `bin/cc-lint.sh` with all its modes (`--barrier-log` with `--format calls` only), and the three C scripts; the stamp in `fetch-sources.sh` and in the install recipes; `/cc`, whole; the `time-loop` column, sentence and `cc-cycle.md`; the `sl-monitoring-sl` edit; the README | `TestCcDriver`, the commit test, T15 to T21, C2.7; T14 for the two skills, the command and `cc-cycle.md`; T3, T5, T7 and the count tests at this step's values | 25; 21 / 20 | 27 |
| B, the cleanroom | `cleanroom-sl`; `bin/cc-actor.sh`; the two harness adapters of `--barrier-log` | T14 for `cleanroom-sl`; T22; the count tests | 26; 22 / 21 | 28 |
| C, the enforcement | `model-acsl-sl`, `model-acsl-monitoring`; the edits of §11.1 | T14 complete; the count tests; C3.I once P2 is done | 28; 22 / 21 | 28 |

The rest of this section describes the states between the steps. They no
longer occur on `main`; the hold `missing-skill:<name>` remains for a project
generated before a skill existed (§6.4).

`cc.md` and the `cc` reading of `/time-loop` are complete from step A. What
is missing before step C is reported, not hidden: phase 0 holds with
`missing-skill:<name>` (§6.4). **Between steps A and B the driver serves an
adopted model only** (§6.3): `/cc <dir> <prefix> --from=evaluate` runs the
evaluation on it, with cap `R-CLEANROOM`; a project that starts from C alone
holds at once. Step A needs neither a transcript format nor a prompt file:
`--audit` and `--barrier` are not run on an adopted model, and T17 exercises
them on the skeleton, whose logs are fixtures. Between steps B and C `/cc`
and stage 0 of `/time-loop` run to the end of phase 2 and to the readiness
pass.

Beyond its tests, each step is validated by hand. **A**: `bin/cc-lint.sh
--outline` on the reference outline `lean-model/pouch-fun.json` passes C-O0
to C-O2 and C-O4; the reference model, adopted under a scratch prefix,
reaches `READINESS-DONE` with `model: adopted` (`--from=evaluate
--readiness-only`), and `PREFLIGHT-HOLD` without the corpus. **B**, on each
supported harness, phases 1 and 2 on a small C directory with a README: the
sessions outlive the run that starts them and are collected by a later one,
and the logs say `HELD`, also for a model with `/--` comments whose author
called `lean-lsp`; without the README, `BARRIER-HOLD` and no
`PREFIX-formal/`; with a committed prompt that tells the actor to read
`DIR/`, `NOT-HELD`, nothing leaves the stage, and the second breach holds
until a `human:` row acknowledges it. **C**: C3.I; in a workshop, `/cc <dir>
--to=enforce` reaches phase 3 and `bin/cc-lint.sh --overlay` reports its
`OPEN` count; a one-hour `/time-loop` on a directory without documentation
shows idle cycles and no push.

*Note, 2026-12-15: a Rocq model, after version 1.* `--model-language rocq`
is specified in [`proove-with-rocq.md`](proove-with-rocq.md) and delivered
in its phases 1 to 5 (§7.1 there), each a pull request into the integration
branch `rocq-models`: the neutral names of step 3 (no change of behaviour
for Lean); the option, the manifest key, the readers of the linter, the
digest and the build products, `bin/cc-model-check.sh` and the Rocq twin of
the skeleton; the sessions (launcher, shapes, prompts, log, sandbox); the
enforcement and evaluation texts; the documents. Phase 4, the capture of
Rocq sessions of a harness, is prepared and not done (a maintainer action,
`tests/fixtures/cc-actor-workshop-rocq/README.md`), so the generator says
the Rocq model is experimental; phase 6, a first campaign on a Rocq model,
has not run. (*Note, 2026-12-29:* phase 6 has run. A `cc` campaign on dqlite with a
Rocq model reached its model build on 2026-12-16
([`2026-12-16-fix.md`](2026-12-16-fix.md),
[`2026-12-17-fix.md`](2026-12-17-fix.md)), and `/awp-test` campaigns on
dqlite with a Rocq model have run on an arm64 Mac since 2026-12-26
([`auto-wp.md`](auto-wp.md) §3.4 item 2). Phase 4, the capture, is still
not done.) An independent check of the implementation (2026-12-15) found
the readers' module forms, an idealization that matched two axioms, the
product rule applied to Lean digests, the Lake exemptions kept for a Rocq
role, the missing fixture transcripts, and an overclaim about the commands
of a compile; each was fixed with a test, and the commands that start or
load a program were run in the sandbox (§12, note).

## 14. Deferred beyond v1

| Item | Version 1 instead |
|---|---|
| A cross-provider attestor for exemptions, "beyond High" ratings and tool ceilings | the human is the only attestor |
| A second-model adjudicator for unclear forks | an `O#` row; the loop takes the next lever |
| A new budget after the deadline (`--extend=<hours>`) | the campaign continues with `/cc`, without a budget |
| `--linux`, `--full-tu` for `/cc` (the templates do not ship the profile's script) | not accepted by `/cc`, refused by `/time-loop` under `cc` |
| A monitor-only mode | `bin/cc-lint.sh --rollup` and the plain lint, from the shell |
| Wording and statistics rules in the linter (the flag-rate band, retired words such as `PARTIAL`) | the monitor's report carries the flag-rate judgment |
| Linting every `L#` and `O#` row | only the ruling behind a model change is checked (C-C14) |
| OS-level isolation of the code-blind actors (a user or container per actor) | a session in a staging directory with a scrubbed environment, pinned prompts, the log and the breach gate; since the decision of 2026-12-09 (§17.1), inside a `bwrap` sandbox that holds the stage and no file of the project, with cap `R-SANDBOX` on a Lean role where the sandbox cannot be built. The network is not confined |
| Code-blind sessions for the ST author and the SPM author | instructions and residual `R-ST` |
| Re-pinning the baseline of a campaign | a pinned baseline is final; a changed source tree is a new prefix |
| A leak check on commit subjects | checkpoint subjects are neutral (F.4) and the stage is outside every work tree |
| A slower wake-up while the loop holds or waits under Claude Code | idle cycles at the skill's own pacing (F.5) |
| A per-property change list for a model change (a Lean-level dependency analysis) | the module-level list, which reopens more rows than needed |
| Machine-readable registries of the actors (`<skill>.sl.json`) | the cast tables |
| Parsing the elements and `Dependencies` clauses from `CC2022-P3.txt` in the corpus test | the committed TSV files and T15 |
| Numbered ETR revisions | `ETR.md` is committed every cycle and git keeps its history |
| A proof server for the code-blind sessions of a Rocq model (`coq-lsp`/`pet`, [`rocq-mcp.md`](rocq-mcp.md)) | the session compiles with `rocq compile` and reads goals with `Show.` in a scratch file; no MCP server, and a server call is an `mcp` breach (`proove-with-rocq.md` §4.5) |
| The WP to Rocq route: WP's Coq goals and the model in one prover | two versions of one family on two sides of Gate Φ, which a person signs; no report says the two "share a prover" (`proove-with-rocq.md` §5.5) |
| Relaxing `R-SANDBOX` for a Rocq model | never in version 1 (decision D10): a compile can still read and write files, start the OCaml compiler and load a library of the switch |
| A capture of a Rocq session of each harness | the lists of the log are the Lean captures'; the generator marks a Rocq model experimental |

**Out of scope:** Rust (it needs step 1 on Rust source, a skill that
transcribes Lean theorems to Pearlite with its own Gate Φ, and an identity
gate for the Creusot toolchain; only step 3 is missing from the common
layer; `design/cc-on-rust.md` is the plan); a mechanical bridge from Lean
statements to ACSL; a check that an SFR identifier exists in Part 2;
approval of the derived methods by anyone; a level-3 campaign test (§17.2,
row 2); conversion of the evaluation directories of the two reference runs
to the pinned formats.

## 15. Design decisions and rationale

Only the choices that weigh an alternative are listed; the others carry
their reason where they are specified.

| # | Choice | Alternatives rejected, and why |
|---|---|---|
| 1 | The intent never comes from the code, and sources of intent are admitted by provenance (A.1, A.2) | *The extractor drafts the intent*: both inputs of the model would come from the implementation, and the Security Target drawn from them would fit the code by construction. *Always wait for a human* was rejected in the first version (it gives up unattended runs where the documentation states the intent; the human's judgment was kept as `H2` and its cap). **Revised on 2026-12-12, at the user's request**: the run now always waits for a person's approval of the architecture before a model is built (C-B5, hold `intent-unreviewed`, §5.2); the intent is still drafted unattended from the documentation, and an intent review by a Fable-class model prepares the person's reading. Cost: every campaign holds once after its first architecture, and again when that text changes. *Admit by file type alone*: it admits what the campaign writes about the code, build files and generated pages. Cost: a code base without documentation gets no model until a person writes one page |
| 2 | Everything but the command is installed for every driver (§10.1) | `copy_skills` and `install_tools` have no per-file filter (`auto-wp.py:355-368`, `392-421`), and the `time-loop` files name the `cc` skills in every project. A `DRIVER_SKILLS` filter adds a second mechanism and leaves a dangling reference |
| 3 | The roll-up never derives a FAIL, and every limit is a cap (B.5, C.3) | A FAIL that propagated would turn one FAIL in ALC into a FAIL of most of ADV, ATE and AVA with no finding against them. ALC_DVS.2-4 allows a PASS on documents but wants a decision not to visit the site taken "in consultation with the evaluation authority" (`lean-model/config/skills/cc-eal7/references/cem2022-evaluation-methodology.txt:12953-12970`); the process has no authority to consult, so `R-SITE` is a cap and not a convention of the evaluator |
| 4 | One derived work unit per Part 3 element (§5.4) | It is the simplest denominator that cannot be passed vacuously. A decomposition modelled on the work units one level below is closer to what a scheme would write and is a larger authoring task |
| 5 | New trusted items need a named row, not a human (F.3) | Requiring a `DECIDED` row for every new id stops the enforcement at each newly annotated unit, whose stubs are new rows by design. An idealization is still capped until a human accepts it |
| 6 | A code-blind session is started, watched and collected by a script (A.3) | *Commands the coordinator types*: a model is not written within one foreground command or one cycle, so the stage, the process and the product must be found again by a later run; typed by an agent, the staging and the environment cannot be tested. *A sub-agent*: it works in the project and is handed its git status. The script's test (T22) needs no harness credential |
| 7 | Prompts and staged references come from the skill pin, a commit; without one the run holds (A.3) | *Compare the stored prompt with the project's template*: a skill update then reads as a breach and discards the model, and an agent that edits both passes. *Record digests of the working copy at launch*: it pins whatever a campaign agent already wrote there. *No pin gives `UNVERIFIED`*: a cap declares missing evidence, while staging from a writable copy is an open path to Author B |
| 8 | `outside` reads path parameters and, in commands, tokens that name an existing path; temporary files go to the stage (A.9) | *Every token that starts with `/`*: Lean comments and division make each model author a breach, and `sed` or `grep` patterns look like paths. *Allow `/tmp`*: the stages of other actors live there. Cost: the log depends on the file system at the time the session ended |
| 9 | The guard lives in the common git directory, under an absolute hooks path, and the hook names the project root (F.4) | *A relative `core.hooksPath`*: it does not resolve in a linked worktree, and a push from one goes through (tested). *`git rev-parse --absolute-git-dir`*: inside a worktree that is its private directory, which has no hooks (tested). *A hook that calls the script by a relative path*: from a worktree it reads that checkout's `DECISIONS.md`. *Hold on a foreign hook, or overwrite it*: phases that never push would wait over a hook `git lfs install` wrote, or the hook would be lost |
| 10 | The `module` cell is found by a text search, not by `#check` (A.7, C-V1) | `#check` says that a name resolves, not where it is declared, and one call per row takes minutes inside a step that must be safe to interrupt |
| 11 | The ST author and the SPM author stay ordinary fresh contexts, with residual `R-ST` (§5.5) | *Launch them as A.3 does*: right in principle, since an ST fitted to the code was the failure that mattered in the reference run; it needs the launcher, two more prompts and a transcript format before any evaluation can run, which step A avoids (§17.2, row 9) |
| 12 | Three mechanisms are left out because none weakens a policy (§14) | *Re-pinning a baseline*: a path by which a file written during the campaign could become a source of intent. *A leak check on commit subjects*: checkpoint subjects are fixed and the stage is outside every work tree, so what remained was a human's subject such as `fix`, found in a transcript, discarding a model. *A slower wake-up during a hold*: a matter of cost only |

## 16. Contradictions and gaps found in the sources

Only the points that fix a rule of this document are listed; the others go
to `design/cc-driver-status.md`.

| # | What the sources say | Choice |
|---|---|---|
| 1 | Steps 1 and 2 have no skill: they are described in prose (`lean-model/README.md`, "The method"; `lean-model/lean-story.md`). `formal-pouch/README.md` says the model had "Two sources only"; `lean-story.md` says its author also took "the Common Criteria reference texts". The architecture document has no record of its author, its inputs or an approval | the two step-1 files only (A.1); the barrier record (A.9) |
| 2 | The roll-up rule. `cc7-sl/SKILL.md` §4, Gate D: a violation "forces the component to INCONCLUSIVE". `pouch-cc7/ETR-REV9.md` §3: "Only a FAIL dependency propagates FAIL", which the same report does not apply (ADV_IMP.2 depends on a FAIL and is INCONCLUSIVE) | the skill's rule (B.5) |
| 3 | `cc7-sl/SKILL.md` makes the human's signature part of DONE, which no unattended run reaches | `LOOP-DONE` and `SIGNED` (§6.4) |
| 4 | The templates' time-loop makes a push per cycle a standing request (`templates/c/skills/time-loop/SKILL.md:601-606`, `:612`, `:637`, `:880`, `:957`; `commands/time-loop.md:95-96`) and names a rest before the deadline among its failures. The reference loop's first standing gate is "Monotone coverage" (`lean-model/config/skills/time-loop/SKILL.md:107`), and it has no scope flag; the templates' `--dir` is not forwarded to the base command (`templates/c/commands/time-loop.md:34-35`, `:45-47`) | F.4, F.5; departures 12 and 13 (F.6) |
| 5 | git reads hooks from `core.hooksPath` when it is set and then ignores `.git/hooks/` (git-config(1)); a relative value is resolved from the root of the work tree; `git init` copies hooks from `init.templateDir` (all checked in a scratch repository) | F.4, §10.2 |

## 17. Open points

### 17.1 Decisions asked of the user

Both mechanisms are specified in this document. **Decided on 2026-12-09:
the user keeps both in version 1** (D1: the model-change transaction stays;
D2: the OpenCode launch stays, and the barrier log keeps refusing the bracket
spelling `tools["lean-lsp"]`, so a Lean role that calls `lean-lsp` under
OpenCode ends `UNVERIFIED`). The proposals below were not taken.

**Decided on 2026-12-09, two more points, raised by the audits of the
implementation and not specified above** (the next version of this
document absorbs them into A.3, A.9 and C.3):

1. *User-level instruction and settings files: warn, never refuse.*
   `bin/cc-actor.sh start` does not refuse a launch because a file of the
   user's account that a harness loads without a tool call exists
   (`~/.claude/CLAUDE.md`, `~/.claude/rules/`, `~/.claude/settings.json`,
   `~/.config/opencode/AGENTS.md`, `~/.config/opencode/opencode.json` and
   the like). It warns on stderr and writes into the launch record which
   files were present, each with its path and sha256, under the
   `user-instructions:` line. In the sandbox they are not exposed to the
   session and the line says `not-exposed`.
2. *Such a record caps the cleanroom verdict.* A `user-instructions:` line
   other than `none` or `not-exposed`, or a `stage-changed:` line, in the
   launch record of an actor behind the model of record keeps `cleanroom`
   from `ATTESTED`. The caps are named (`R-USERFILES`, `R-STAGE`), follow
   the mechanism of C.3 with the components of `R-CLEANROOM` (ADV_SPM.1,
   ASE_OBJ.2, ASE_REQ.2), and show in `--state` and in the head of
   `AUDIT.md`.

**Decided on 2026-12-09, after the workshop captures (§13, P3): option A
for the shell of the two Lean roles under `claude`.** The captures showed
that the launch of A.3 (`--permission-mode acceptEdits`) runs a compound
command that writes files, that `--permission-mode dontAsk` refuses it,
and that under `dontAsk` the harness still runs `ls -la` by a list of
read-only commands of its own. The user decided (the next version of this
document absorbs it into A.3 and A.9):

1. *The launch.* `model-author` and `model-auditor` run with
   `--permission-mode dontAsk` and `--allowedTools Read Write Edit Glob
   Grep`, the shell prefixes of A.3 and `mcp__lean-lsp__*`. The screener
   and the intent author keep `acceptEdits`: they have no shell, and the
   captured launch refuses their file tools outside the stage.
2. *Read-only commands, in the sandbox only.* For a Lean session whose
   launch record says `sandbox: yes`, the barrier log accepts an exact set
   of read-only commands (`ls`, `cat`, `head`, `tail`, `wc`, `pwd`, `file`,
   `stat`, `grep`, with listed options, joined by `|` among themselves)
   whose every other word resolves inside the stage, and records each as a
   `read-only` line. No redirection, substitution, `;`, `&&` or `||`; no
   network word; no command that writes. Anything else stays a breach, and
   without the sandbox the shapes of A.9 are the only commands. The log
   still fails closed: the set is a positive list.
3. *OpenCode is unchanged.* Its staged `opencode.json` refuses every
   command outside the list before it runs (captured), so the log accepts
   no read-only command of its `shell` tool.

The same captures added, without a decision of the user being needed:
`tool_progress` and the two `system` task events of a long `Bash` call are
read, in the exact form captured (A.9); `CLAUDE_CODE_OAUTH_TOKEN` passes
to a `claude` session and is recorded only as `credential: env-token`
(A.3); a session the account refused is `DEAD` with a `dead:` reason and
counts toward `dead:<n>` (A.3, A.4).

**Changed after the fifth audit of the implementation (2026-12-09)**, each
a stricter reading of a rule above, none a new decision (the next version
of this document absorbs them into A.3, A.9, B.10, rule C-C17 and F.4;
until then `barrier.md`, `report-format.md` and `cc-cycle.md` are the
text):

1. *`collect` compares the whole stage.* `start` writes one `staged-file:`
   line per file it staged into the launch record, under a `stage-sha256:`
   line. `collect` lists the stage again: a staged file that changed or is
   gone, and a file that was not staged, give the `stage-changed:` line
   and the cap `R-STAGE`. Not compared: the path the role writes its
   product to, `.tmp/`, `.exit`, and what a build creates (`.lake/`, a
   `lake-manifest.json` that was not staged).
2. *`DECISIONS.md` has one form.* Rule C-C17 and the push guard hold the
   same function. The file is one Markdown table whose lines run from a
   `|` in the first column to a final `|`, with one header and its
   delimiter row; no line outside it holds a `|`; no escaped pipe; no HTML
   tag outside a comment. Any other file fails C-C17 and refuses the push.
3. *`--check` compares bytes* (`cmp`), so a hook with a NUL byte is
   `INEFFECTIVE`.
4. *No instruction file in a model.* A session does not write a name a
   harness loads as instructions or configuration, at any depth of its
   stage (`tool Write:CLAUDE.md`); a model directory that holds one is a
   breach (`instruction <path>`, `NOT-HELD`), and `start` refuses to stage
   a model that holds one.
5. *The characters of a path are a positive set* (printable ASCII and the
   letters of listed blocks); a path with any other character is not read.
6. *A transcript line with `NaN` or `Infinity`* is read with `null` in its
   place and makes the transcript incomplete: a breach in it stays one.

| # | Question | Proposal to defer it, and what follows |
|---|---|---|
| D1 | Keep the model-change transaction (A.8) in version 1? | *Proposal:* leave it out. A gap addressed to `cleanroom-sl` is still ruled, and `CODE-DIFFERS` closes it; a `MODEL-INPUT` gap waits for a human, who runs `/cc --fresh --to=model`; the rebuild reopens every catalogue row. *For:* A.8, the candidates, `--candidate`, `--previous`, `changes.txt`, `redescribe.txt` and the `**Waiting:**` line go, a mechanism only a campaign can validate (§17.2, row 2). *Against:* the loop can no longer correct its model unattended, one more departure from the reference time-loop, hence a change under binding decision 3; every correction costs a rebuild and the re-proof of every row |
| D2 | Keep the OpenCode launch (A.3) in version 1? | *Proposal:* under OpenCode the cleanroom ends at `BARRIER-HOLD`, reason `no-fresh-context`, until its transcript format has been captured. *For:* one adapter and half of T22 go, and OpenCode's `execute` tool, the only way it reaches `lean-lsp`, also offers `session_move` and `worktree_create` and must be read as code (A.3). *Against:* the capture shows that the staged `opencode.json` confines file and shell access; a workshop that runs OpenCode can otherwise evaluate an adopted model only. It is a product decision |

*Note, 2026-12-15: the decisions of the Rocq model.* The maintainer
decided D1 to D8 and D10 of [`proove-with-rocq.md`](proove-with-rocq.md)
§8.2 on 2026-12-15: now; the language-neutral rename of step 3 (option A);
`rocq compile` file by file, no `make` or `dune`; `rocq dep` and `rocqchk`
kept and `coqc` refused; no allowed axiom, a logical axiom only as a
recorded idealization with its own `H3.<n>`; both SDKs in the workshop; the
model's toolchain identity as the second half of C-C10; the option
`--model-language lean|rocq`, default `lean`; `R-SANDBOX` never relaxed for
Rocq. D9, reading the ANSSI and Inria requirements on Coq in CC
evaluations, is a maintainer action; §8.2 there lists the ten points to
check.

### 17.2 Unverified or unsettled

| # | Point | State |
|---|---|---|
| 1 | The prerequisites P2 and P3 (§13) | P1 is done (§4.2). P3 is done for `claude` (2026-12-09, §13); a Lean role under `opencode` is not captured. P2 is not done: who publishes the SDK, and whether its own tests should check the stamp, is not settled |
| 2 | The level-3 target | a smoke test needs a code base of a few functions, with documentation that states one security property that can be written in Lean and enforced by WP, so that all five phases of `/cc` complete in hours. None is chosen |
| 3 | The launch options and the transcripts | captured (P3, `tests/fixtures/cc-actor/`): the rows of A.3 work together and the session writes its product; `env -i` with `HOME` keeps the `claude` login; under OpenCode the account's default model can be refused. **Captured on 2026-12-09 in a workshop (`tests/fixtures/cc-actor-workshop/`)**: `lake`, `lean` and `lean-lsp` run in the sandbox, and a `model-author` session with the real prompt ends `HELD`; a workshop logs `claude` in by `CLAUDE_CODE_OAUTH_TOKEN` alone, which `env -i` dropped (now passed, never recorded); a `Bash` call over 30 s writes `tool_progress` and two `system` task events (now read); `acceptEdits` runs commands outside the list and `dontAsk` refuses them, but for the harness's own read-only commands (decision A, §17.1); `lean-lsp` serves only files of the Lean project under `model/` (the prompts say so). Not verified: a file tool aimed outside the stage under `dontAsk`, sessions of hours, a `model-auditor` session, a Lean role under OpenCode, and the OpenCode user-level MCP servers next to the stage's `opencode.json` |
| 4 | What a headless session still loads | the user-level instruction and memory files of the harness (for example `~/.claude/CLAUDE.md`), and under OpenCode the user-level MCP servers. A campaign agent that wrote to them would defeat the barrier unseen. The skills forbid it, and the log shows a call of a server that is not allowed. Since the decisions of 2026-12-09 (§17.1): in the sandbox these files are not exposed to the session; without it `start` records each one, and the record caps the verdict (`R-USERFILES`). Which of them a given launch really loads was never observed |
| 5 | Three numbers are guesses | three rejections of the outline, three attempts of the intent author, 60 minutes without output before a session counts as dead. The screener has not seen the code: it cannot tell whether a description is accurate; a wrong one is found later, by step 3 |
| 6 | Documentation that restates the code | a README written after the code can describe a defect as a feature. The barrier rule is about who writes the intent, not about how good the source is; decision `H2` and its cap are where a person judges that. The markers that exclude generated pages (A.2) are a short list |
| 7 | A weakened model is listed, not detected | `changed-modules:` and the `O#` row of a promotion show a human what changed. Nothing decides mechanically that a theorem became weaker |
| 8 | Should a pending Gate Φ cap a component? | `H5` not decided adds the residual `R-PHI` and caps nothing. A cap on ADV_IMP.2 and the formal-correspondence elements would be the rigorous reading; it would also make most of ADV INCONCLUSIVE in every unattended run |
| 9 | The ST author and the SPM author | barriered by instruction, with residual `R-ST`. Launching them as code-blind sessions is the first addition to consider after version 1 |
| 10 | The function list | settled: Universal Ctags, `ctags -x --languages=C --map-C=+.h --kinds-C=f -R` (`cc.md`, phase 1), which the `setup-base` hook of a `cc` workshop installs (§5.1). Where it is absent, `cc.md` asks for an equivalent mechanical extraction, never Author A |
| 11 | Records are read from the working tree | `H6`, the `human:` rows, the barrier logs and the launch records are checked where an agent can edit them. Listing the human rows at each run and each handoff makes a false one visible; binding them to a signed commit would make it hard |
| 12 | A moved project under a global hooks path | until `--install` runs again git runs no hook (F.4); only the loop's own rule then keeps it from pushing |
| 13 | A Rocq model (2026-12-15) | not established, each with what settles it in [`proove-with-rocq.md`](proove-with-rocq.md) §8.3: a Rocq session of a harness (what `dontAsk` does with `coqc`, `make`, `ls`; the events of a long compile; what a session writes), an OpenCode model session of either language, the ANSSI and Inria document (D9), one model source under both Coq 8.20.1 and Rocq 9.2. The commands of a compile were run, not read from the reference manual: none opened a connection |

## Appendix A — `cleanroom-sl/references/barrier.md`

This file is the home of the barrier policy: **the cleanroom barrier holds;
when it cannot be met, or a breach is detected, the run holds.**

### A.1 The rule

Author B, the author of the model, has two inputs. **No input of Author B
may originate from an actor that has seen the C, unless a disjoint approval
of that exact file is recorded.**

- The outline originates from the code by definition. It crosses the barrier
  only after a *screener* that has not seen the C has accepted it as
  descriptive English, or after a human has.
- The architectural intent must not originate from the code at all. It is
  written from *admissible sources* only, by an actor that never opens a
  source file, or by a human. An intent drafted by any actor that read the C
  needs a human's approval of that file.
- **The architectural intent is reviewed by a person before any model is
  built from it**, whoever wrote it: the architecture of record, and a
  candidate that is to replace it, is an input of Author B only when a
  `human:<name>` row approves the digest the file has now. A row for an
  older text is a stale approval and does not count. Until the row is there
  the gate fails (rule C-B5), Author B is not started, and `/cc` ends at
  `BARRIER-HOLD` with the reason `intent-unreviewed`.

Approvals are rows of `PREFIX-barrier.tsv`, each bound to the sha256 of the
file it approves. Nothing is written into the approved file, so an approval
does not change its digest and does not invalidate a model built from it.
The gate is `bin/cc-lint.sh --barrier PREFIX`; step 2 does not start unless
it exits 0. **No agent writes a `human:` row or sets a decision to
`DECIDED`.**

The intent is the one input for which there is no default: a text an agent
wrote from the documentation may be faithful to it and still not be what
the system is meant to guarantee, and every later step proves properties of
that text. So the person's reading is a gate, not a residual. The row is
the reading; decision `H2` of `DECISIONS.md` is where the person records
that the intent is accepted, and cap `H2` applies while that row is not
`DECIDED` or is stale (`cc7-sl/references/decisions.md`): the gate asks
for the `human:` row, the cap for the decision. The person is helped,
never replaced, by an *intent review* that a code-blind session on a
Fable-class model writes for each text that waits (*Actors*, *The intent
review*): it is encouraged, it is not required, and it approves nothing.

### A.2 Admissible sources of intent

A file may be given to the intent author only if no actor of the campaign
can have written it. The list is not chosen by the coordinator: it is the
output of `bin/cc-lint.sh --sources PREFIX`, and rule C-B6 re-checks it.

1. A file of the pristine tree `DIR/` that belongs to the pinned baseline
   with unchanged content, and is on the documentation allow-list:
   - its extension is `.md`, `.rst`, `.adoc`, `.tex`, `.pdf`, `.txt`, `.html`
     or `.htm`, or its base name starts with `README`, or it is a man page
     (extension `.1` to `.9` and either a parent directory named `man` or
     `man<digit>`, or a first line starting with `.TH`);
   - it is not a build file: base names `CMakeLists.txt`, `meson*.txt`,
     `requirements*.txt` and `constraints*.txt` are excluded;
   - it is not generated: an `.html` or `.htm` file is excluded when its
     first 4 kB contain `<meta name="generator"` or `Generated by`, or when
     it contains `class="fragment"` or `class="line"` (source listings);
   - it is at most 2 MB.
   The whole of `DIR/` is searched, also when the campaign has a scope.
   Headers are source files: they carry the names the architecture must
   leave out and the shapes the model must not copy.
2. Any other file of the baseline, or a file under `PREFIX-intent/`, that is
   approved by a `human:` row for its current digest.

Nothing else is admissible: no file under `PREFIX-cc7/`, `PREFIX-acsl/` or
`PREFIX-formal/`, not `PREFIX-found-issues.md`, not the outline, and no file
an agent placed in `PREFIX-intent/`.

### A.3 Launching a code-blind actor

The screener, the intent author, Author B and the model auditor are
*code-blind*. The actors share one file system, so the barrier is not
physical: it is built into what each of these sessions is given, recorded,
and gated. **A code-blind actor is never a sub-agent of the running
session**, which works in the project, loads its instruction files and is
handed its git status and recent commit subjects. It is a headless session
started by `bin/cc-actor.sh`, and no other way: the coordinator, which may
have read proofs and findings, chooses nothing that the session reads.

```
bin/cc-actor.sh start ROLE PREFIX [--candidate] [--no-model]    start a session; print its actor id
bin/cc-actor.sh status ACTOR PREFIX [--wait SECONDS]            print running | ended | dead
bin/cc-actor.sh collect ACTOR PREFIX                            log, gate, product; print the result
```

`ROLE` is `screener`, `intent-author`, `model-author`, `model-auditor` or
`intent-reviewer`; the actor id is `<role>-<n>`, with the next free `n`. The script runs from
the project root and exits 2 on a usage error.

**`start`**, in order:

1. **The skill pin** is the oldest commit of the project's repository that
   contains `config/skills/cleanroom-sl/SKILL.md` (`git log --diff-filter=A
   --format=%H -- <that path> | tail -n 1`); in a generated project it is
   the commit `auto-wp.py` made. Prompts and references are read from that
   commit with `git show`, never from the working copy: a note or an edit
   that a campaign agent left in a skill directory reaches no code-blind
   actor, and a later update of the skills changes nothing for the
   campaign. Without a pin: exit 1, `no-skill-pin`.
2. **Stage.** `STAGE=$(mktemp -d "${TMPDIR:-/tmp}/cc-stage.XXXXXX")`,
   outside the project root and inside no git work tree (`git -C "$STAGE"
   rev-parse` fails; otherwise exit 1). It receives exactly the inputs and
   references of the role (*Actors*): the inputs under the neutral names
   given there, the references under `.refs/`, and for the two Lean roles
   the `lean` skill under `.claude/skills/` or `.opencode/skills/`. With
   `--candidate` an input is read from its candidate when one exists. A
   model directory is staged only when its digest is the `product-sha256`
   of the log of the actor that produced it; `--no-model` stages none. The
   harness configuration of step 4 is written into the stage: `.mcp.json`
   under `claude` for the two Lean roles, `opencode.json` under `opencode`
   for every role. No `AGENTS.md`, no `CLAUDE.md`, no other file.
3. **Prompt.** `.prompt.md` in the stage is the pinned
   `references/prompts/<role>.md` with `{{STAGE}}` replaced by the path and
   nothing else changed; a copy goes to `PREFIX-cc7/repro/prompts/<actor>.md`.
4. **Session.** A background process in a session of its own (`setsid`), so
   that it outlives the command, the cycle and the wake that started it.
   Working directory: the stage. Standard input: `/dev/null`. Output:
   `PREFIX-cc7/repro/transcripts/<actor>.jsonl`. Environment, built from
   nothing (`env -i`): `HOME`, `PATH`, `LANG`, `USER`,
   `TMPDIR="$STAGE/.tmp"`, and the provider variables the script header
   lists (names that start with `ANTHROPIC_`, `AWS_`, `GOOGLE_`, `OPENAI_`,
   `OLLAMA_` or `OPENROUTER_`); no variable of the coordinator's session passes. The
   command follows the `harness` key of `config/auto-wp.json`:

   | Harness | Roles | Command |
   |---|---|---|
   | `claude` | `screener`, `intent-author` | `claude -p "$(cat .prompt.md)" --output-format stream-json --verbose --tools "Read,Write,Edit,Glob,Grep" --restricted --strict-mcp-config --permission-mode acceptEdits --disable-slash-commands --no-session-persistence --permission-prompts none` |
   | `claude` | `intent-reviewer` | the same command, followed by `--model "${CC_REVIEW_MODEL:-claude-fable-5-2}"` |
   | `claude` | `model-author`, `model-auditor` | `claude -p "$(cat .prompt.md)" --output-format stream-json --verbose --tools "Read,Write,Edit,Glob,Grep,Bash" --strict-mcp-config --mcp-config .mcp.json --permission-mode acceptEdits --allowedTools "Bash(lake:*)" "Bash(lean:*)" "mcp__lean-lsp__*" --disable-slash-commands --no-session-persistence --permission-prompts none` |
   | `opencode` | all five | `opencode run --standalone --format json --auto [-m "$CC_OPENCODE_MODEL"] "$(cat .prompt.md)"`; for `intent-reviewer` the `-m` value is `CC_REVIEW_MODEL` when it has the form `provider/model` |
   | `copilot` | all five | `copilot -p "$(cat .prompt.md)" --output-format json …` in `bwrap`, with `--available-tools`, `--allow-tool` and `--deny-tool` per role (`design/copilot-code-blind.md` §3.4, `barrier.md` step 4) |
   | `agy`, `none` | — | none: exit 1, `no-fresh-context` |

   Under `claude`, `--tools` is the whole list of built-in tools: without it
   a session also has `ListAgents` and `SendMessage`, which list and message
   the other sessions of the machine, the coordinator's included, and
   `Task`, `Workflow`, `RemoteTrigger`, the cron tools and, under
   `--restricted`, `WebSearch`. An MCP tool runs only when `--allowedTools`
   names it: with `--permission-prompts none` anything that would prompt is
   denied. File tools and shell commands that reach outside the stage are
   denied the same way, so under `claude` the barrier is enforced, and the
   log records the attempts. `--bare` is not used: it reads no login, only
   an API key.

   Under `opencode` the stage's `opencode.json` confines the session; with
   `--auto` alone a session reads and runs anything outside the stage. For
   the two Lean roles (the others have no `mcp` key and `"shell":
   "deny"`):

   ```json
   {"mcp": {"servers": {"lean-lsp": {"type": "local", "command": ["lean-lsp-mcp"]}}},
    "permission": {"external_directory": "deny", "webfetch": "deny", "websearch": "deny",
                   "subagent": "deny", "question": "deny", "experimental_image_generate": "deny",
                   "shell": {"*": "deny", "lake *": "allow", "lean *": "allow"}}}
   ```

   OpenCode reaches an MCP server only through its `execute` tool, which
   runs JavaScript (`tools.<server>.<tool>(…)`) and also offers
   `tools.opencode.*`, among them `session_move` and `worktree_create`;
   denying `execute` would remove `lean-lsp`. The log therefore reads the
   code of each `execute` call (A.9). `CC_OPENCODE_MODEL` is read from the
   coordinator's environment and passed as `-m` when set, since the default
   model of an account may be refused; it is recorded in the launch record.

   **The model of the intent review.** The intent reviewer alone is
   started with a model of its own: `CC_REVIEW_MODEL`, read from the
   coordinator's environment, by default `claude-fable-5-2` (a Fable-class
   model; the variable names an equivalent one where that model is not
   offered). Under `claude` the value is passed as `--model`. Under
   `opencode` a model is named `provider/model`: a `CC_REVIEW_MODEL` of
   that form is passed as `-m`; any other value, the default included,
   leaves `CC_OPENCODE_MODEL` or the account's default in place. The
   `model:` line of the launch record names what the session was started
   with. A value that holds a control character or starts with `-` is a
   usage error. An account that refuses the model gives a `DEAD` session
   and no review, which holds nothing (A.4). In a project whose skill pin
   holds no `prompts/intent-reviewer.md` (one generated before the role
   existed), `start` exits 1 with `no-review-prompt`: no review, and no
   hold.

   `.mcp.json` and the `mcp` key name the `lean-lsp` server when
   `lean-lsp-mcp` is on `PATH`, and no other. The exit status of the session
   is written to `.exit` in the stage.
5. **Launch record**, `PREFIX-cc7/repro/launch-<actor>.txt`; `collect`
   appends its last line:

   ```
   actor: model-author-2
   product: outline | architecture | model | audit | review
   stage: /tmp/cc-stage.Xk3f9a
   pid: 4711
   started: <ISO time>
   pin: <commit>
   model: <the -m value, or the --model value of an intent reviewer> | default
   collected: <ISO time> HELD | UNVERIFIED | NOT-HELD | DEAD
   ```

*Note, 2026-12-15: a Rocq model role* ([`proove-with-rocq.md`](proove-with-rocq.md)
§4; the shipped text is `barrier.md`, *A Rocq model role*). When
`model_language` of `config/auto-wp.json` is `rocq`, `start` changes for the
two model roles only:

- **Prompt and reference.** `references/prompts/<role>-rocq.md` and
  `references/model-authoring-rocq.md`, read from the pin; a pin that holds
  no Rocq prompt exits 1 with `no-rocq-prompt`, a message and never a hold.
  The `rocq` skill is staged in place of the `lean` skill. A model directory
  whose language is not the manifest's (a Rocq model holds `_RocqProject`)
  is never staged: `model-language-mismatch`, exit 1.
- **Shapes.** `--allowedTools` names `"Bash(rocq --version)" "Bash(rocq
  --help)"` and `"Bash(rocq compile:*)" "Bash(rocq dep:*)"
  "Bash(rocqchk:*)"`, and no `mcp__` entry; under `opencode`,
  `opencode.json` allows `rocq compile *`, `rocq dep *`, `rocqchk *` and the
  two exact commands, and has no `mcp` key. The shapes the log accepts are
  `rocq --version|--help`, `rocq compile -Q DIR/theories ROOT
  DIR/theories/PATH.v`, `rocq compile -Q DIR/theories ROOT .tmp/FILE.v`,
  `rocq compile FILE.v`, `rocq dep -Q DIR/theories ROOT -sort
  DIR/theories/PATH.v…` and `rocqchk -silent -o -Q DIR/theories ROOT
  MODULE…`, `ROOT` never the root of a library of the switch; a Lean shape
  in a Rocq session is a breach, and the reverse.
- **No server.** `.mcp.json` is `{"mcpServers": {}}`, and `collect` passes
  no `--mcp`; it passes `--model-language rocq`, read from the launch
  record.
- **Sandbox programs.** `rocq` and `rocqchk` (`ROCQ_PROGRAMS`) in place of
  `lake`, `lean`, `elan` and `lean-lsp-mcp`: the opam switch that holds
  them is bound read-only and every link among the ancestors of the path
  `PATH` gives is recreated (`/opt/rocq`); no variable is passed for Rocq,
  and `ROCQ_NEVER_PASSED` lists those never passed (`ROCQPATH`, `COQPATH`,
  `OCAMLPATH`, the `XDG_` variables, …). The probe of `cc-actor.sh sandbox`
  also compiles a lemma inside the sandbox and expects `Closed under the
  global context`. Without the sandbox, Rocq's start-up files under `HOME`
  (`ROCQ_USER_FILES`) are recorded like the harness's.
- **Launch record.** Two lines after the `sandbox:` lines, for a Rocq model role
  only (a Lean role's record keeps its lines):

  ```
  model-language: rocq
  model-tool: Rocq 9.2 (OCaml 4.14.2) rocq-stdlib 9.2.0 | unknown
  ```

  The second is `bin/cc-model-check.sh --identity`; C-C10 warns when the
  model of record was written with another than the one re-run (§9.2).

**`status`** prints `ended` when `.exit` exists; `dead` when it does not
and the process or the stage is gone, or the transcript has not grown for
60 minutes (the process group is then killed); `running` otherwise.
`--wait` returns when the answer is not `running`, or after that many
seconds.

**`collect`** refuses a running session and does nothing for a collected
one. Otherwise:

1. It stores the output of `bin/cc-lint.sh --barrier-log` (with the pin,
   and `--mcp lean-lsp` for the two Lean roles) as
   `PREFIX-cc7/repro/barrier-log-<actor>.txt`. For a dead session the result
   is `DEAD`.
2. **Gate, then product.** Unless the result is a breach or `DEAD`
   (*A breach is a gate*), the product is copied out, always to a candidate
   name: `PREFIX-cc7/repro/answer-<actor>.md` for a screener,
   `PREFIX-architecture.next.md`, `PREFIX-formal.next/` (without `.lake/`),
   `PREFIX-cc7/repro/audit-body-<actor>.md`. The review of an intent
   reviewer goes to `PREFIX-cc7/repro/intent-review-<actor>.md`: it is read
   by a person and is the candidate of nothing.
3. It appends the row of *The record* that carries the actor: the
   screener's verdict on the outline, the intent author's text, or the
   incident. **An intent reviewer gets no row, whatever its result**: not
   an approval, since a review approves nothing, and not an incident (A.4).
4. It removes the stage and appends the `collected:` line.

The transcript holds the actor's deliberation: no other actor reads it, and
it is not committed. `HELD` attests what the session was given and what its
tools opened, not what a model already knew: for a public code base the
code-blind actors are blind in context only (residual `R-BLIND`).

### A.4 A breach is a gate

| Result | When | Consequence |
|---|---|---|
| `HELD` | the transcript was reduced to tool calls and shows no `outside`, `mcp`, `network` or `leak` line (*The record*) | the product is used |
| `UNVERIFIED` | there is no transcript, or it cannot be reduced | the product is used; `cleanroom` is `NOT-ATTESTED` and cap `R-CLEANROOM` applies. It is a declared absence of evidence |
| `NOT-HELD`; or, found later, a stored prompt that no longer has the digest its log records (`DIVERGED`) | anything else | **a breach**: the product is not copied out of the stage. It is never used, promoted, staged for a later actor, enforced or evaluated |

**Every breach is an incident row** of the barrier file: `file` is the
product, `sha256` is `-`, and `approved_by` is `breach:<n>`, where `n`
counts the breaches in a row for that product since the last session
collected without incident or the last acknowledgement. After `breach:1`
the step is tried once more with a new actor. After `breach:2` nothing more
is started for that product and the gate fails (C-B7): the hold is
`barrier-breach:<actor>`, or, when the product was part of a model change,
the transaction fails (*Changes to the model*) and the campaign does not
hold. A dead session is counted the same way, with `dead:<n>` and the hold
`no-fresh-context`.

**An intent review opens no incident.** The session of an intent reviewer
is logged and gated like any other: a `NOT-HELD` or `DEAD` one leaves
nothing behind but its barrier log and the `collected:` line of its launch
record, and its `review.md` is not copied out of the stage. But no row is
appended: there is no `review` product in the barrier file, a failed
review counts toward no `breach:<n>` or `dead:<n>` of the architecture or
of anything else, and it raises no hold. The incident counts are kept per
product, and the products that hold a campaign are the four an Author B
rests on; a review is advice to a person, who may approve the text without
it. Nor does a review that ended well reset a count. One review is started
per text that waits (*Actors*, *The intent review*), so a failing account
is not retried in a loop.

**A human lifts such a hold** by appending an acknowledgement row after
reading the logs: the same `file`, `sha256` `-`, origin `human`, the `actor`
of the last incident, and `human:<name>`. The count starts again.

**A record found breached later is treated the same.** When C-B7 fails for
an actor named by a current row, what that actor produced is not used and
its step is run again. When `bin/cc-lint.sh --audit PREFIX` shows a breach
for the model of record, the coordinator appends the `breach:<n>` row for
`model` and moves `PREFIX-formal/` to `PREFIX-formal.rejected/`; step 2
builds a new model with an Author B that is not given the old one
(`--no-model`), promoted with `changed-modules: ALL` (*Promoting a model*).
Until then step 3 and the evaluation do not run. An adopted model has no
barrier record: that is the `NOT-ATTESTED` case, not a breach.

### A.5 When the barrier is not met: `BARRIER-HOLD`

**No fallback is taken**: Author A is never asked to write the intent, and
Author B is never given anything else to read. `/cc` records the hold and
ends. The reasons, what raises each and what a human supplies are the rows
of the hold table of the `/cc` command. Every count behind a hold
(`rejected:<n>`, `breach:<n>`, `dead:<n>`) is a row of the barrier file, so
a later run finds the hold without repeating the attempts, and finds it
lifted when the gate passes again.

### A.6 Actors

| Actor | Sees | Must not see | Produces | Lower bound |
|---|---|---|---|---|
| coordinator | the gate outputs, the file digests, the logs | the deliberation of the code-blind actors | the schedule, the calls of `bin/cc-actor.sh`, the rows of `PREFIX-barrier.tsv` that carry no actor and the `rejected:<n>` rows of an architecture (never a `human:` row), pasted printer output, the routing of gaps. It writes no outline text, no architecture text, no Lean and no prompt text | the gates |
| Author A, extractor | `DIR/`; in a model change, also `redescribe.txt` | Lean, ACSL, any proof artifact, the architecture, every gap document | `PREFIX-fun.json` | `bin/cc-lint.sh --outline` |
| human reviewer of intent | the architecture; the intent reviews of its digest, when there are any; the sources, if the person wishes | — | the `human:` row for the digest that was read, which the gate requires (C-B5), and decision `H2` | none: a terminus |

The five code-blind roles, with the names their files have in the stage.
None sees anything else: no file of `DIR/` but the admissible sources, no
gap document, no proof log, nothing of `PREFIX-acsl/` or `PREFIX-cc7/`.

| Role | Inputs | References from the pin | Product | Lower bound |
|---|---|---|---|---|
| `screener` | the outline as `outline.json` | `outline-format.md` | `answer.md`: the first line is `accepted` or `rejected`; then, when rejected, one line per entry to rewrite, `<key>: <reason>` | rule C-O4 and its own reading |
| `intent-author` | every line of the current output of `bin/cc-lint.sh --sources`, as `sources/<its path>`; on a later attempt `lint-findings.txt` | `architecture-outline.md` | `architecture.md` | rules C-B1, C-B2 and C-B6 |
| `model-author` (Author B) | `outline.json`, `architecture.md`; the model of record, or its own work in progress, as `model/`; in a model change `changes.txt` | `model-authoring.md`, the `lean` skill | `model/` | `lake build`; `#print axioms` |
| `model-auditor` | `outline.json`, `architecture.md`, the staged model as `model/`, the model of record as `previous/` on an update | `model-authoring.md`, the `lean` skill | `audit-body.md` | the same oracles, re-run |

*Note, 2026-12-15.* For a Rocq model (`model_language` `rocq`) the two
model roles have the same inputs and products. Their references are
`model-authoring-rocq.md` and the `rocq` skill, their prompts
`prompts/model-author-rocq.md` and `prompts/model-auditor-rocq.md`, and
their lower bound is the gate of a Rocq model, `bin/cc-model-check.sh`
(the build from the sources in an empty copy, `Print Assumptions` on every
`[thm]` with full names, `Locate` of every idealization, `rocqchk`), which
the auditor re-runs by hand with the shapes of A.3.
| `intent-reviewer` (advisory) | the architecture, or with `--candidate` its candidate, as `architecture.md`; every line of the current output of `bin/cc-lint.sh --sources`, as `sources/<its path>`. Never the outline, the model or a file of the C | `architecture-outline.md` | `review.md` | none: the person who reads it |

Two inputs are computed by the script, so that no word of the coordinator
enters a stage: `lint-findings.txt` (the `FAIL C-B1` and `FAIL C-B2` lines
of the gate on `PREFIX-architecture.next.md`, when its last row is
`rejected:<n>`; they quote only words of that text) and `changes.txt` (with
`--candidate`: the outline keys whose entry differs between the file of
record and the candidate, and the architecture headings whose section
differs, and nothing else).

**The intent review.** A person must approve the architecture (*The
rule*), and reading a text against its sources is slow. For each
architecture text that has no `human:` row for its digest, the coordinator
starts one intent reviewer before it reports the hold:

```
bin/cc-actor.sh start intent-reviewer PREFIX [--candidate]
```

The session is given what an intent author may read and the text itself,
in the same sandbox and under the same barrier log as the screener and the
intent author; it is not a Lean role and has no shell. Its prompt
(`prompts/intent-reviewer.md`) asks for a review for the person: each claim
of the text that no source supports, with the source cited; the gaps
against the sources (behaviour that matters for security, documented and
absent from the text); the ambiguities a formaliser would have to guess;
the contradictions inside the text; and the statements that read like
implementation detail rather than intent. It runs on the model of
`CC_REVIEW_MODEL`, a Fable-class model by default (*Launching a code-blind
actor*, *The model of the intent review*): the review is worth reading
because a second reader wrote it, on a model chosen for that reading.

- **It is advice.** The review appends no row, makes no gate pass and
  changes no file of record. Only a `human:` row does, and no agent writes
  one.
- **It is encouraged, not required.** A person may approve a text without
  a review. A review that is missing, `DEAD` or `NOT-HELD`, a harness that
  cannot start one, an account that refuses the model, a project whose
  skill pin predates the role (`start` exits 1, `no-review-prompt`): none
  of these blocks anything or adds a hold. The hold message then says that
  no review is available.
- **One per text.** The coordinator starts a review of a digest only when
  no launch record of an intent reviewer has that `architecture-sha256:`;
  it does not try again after a failure. A person who wants another runs
  the command above.
- **The gate names it.** While the approval is all that is missing,
  `bin/cc-lint.sh --barrier` prints, after the `ROW` line, one `INFO C-B5` line per review
  of the current digest with its path, its actor and its result, or the
  command that starts one. A review of another digest is not listed: like
  an approval, a review does not outlive the text it read.
- **It is behind no model.** The reviewer is named by no row of the
  barrier file (C-B0 refuses an `actor` cell that names one), so it is not
  among the actors behind the model: `barrier:`, `prompts:`, `sandbox:`
  and `records:` of the head of `AUDIT.md` never read its log or its launch
  record, and nothing it does caps the cleanroom verdict.
- **What the person does with it.** The person reads the architecture and
  the review, then either appends the `ROW` line the gate printed, with
  their name and the date, or edits the text first. An edited text has a
  new digest and no row: the gate then prints the row of origin `human`
  for it (C-B3), and the person who edited it is the one who approves it.
  A text a person edited is never overwritten by an intent author. That
  is the way while there is no model. Once there is a model of record its
  inputs are not edited in place (phase 0 of `/cc` restores an edited one,
  or holds with `record-mismatch`): a changed text is written as
  `PREFIX-architecture.next.md` and enters by the transaction of *Changes
  to the model*, where it waits for its own `human:` row.

### A.7 Promoting a model

A staged model becomes the model of record by one procedure, whatever
brought it: the first model, an update after an input changed, a rebuild
(`--fresh`, a breach, a replaced adopted model), or a model change. It
starts only when the gates of step 2 passed on `PREFIX-formal.next/` and
`bin/cc-lint.sh --audit PREFIX --model PREFIX-formal.next --actors …`
printed a head without a breach. The marker is written first and deleted
last, and every step between can be repeated: a run that finds the marker
starts again at step 2.

1. Write `PREFIX-cc7/repro/promotion.txt`: the `model-sha256:` and
   `changed-modules:` lines of that head, the digests of the candidate
   inputs or `-`, and the gap id or `-`.
2. Replace the files of record by the candidates named in the marker, and
   `PREFIX-formal/` by the staged model; write the head and the auditor's
   body as its `AUDIT.md`.
3. When `PREFIX-acsl/catalogue.tsv` exists: with `ALL`, set every row to
   `OPEN` with `phi` `-`; with a list, do so for the rows whose `module` is
   in the list; with `-`, change no status. Then, for every row, find the
   file of the model that declares its theorem (a `.lean` file, or a `.v`
   file under `theories/` of a Rocq model; rule C-V1 says how): rewrite the
   `module` cell when it differs, and delete the row when no file declares
   it.
4. In `DECISIONS.md`, add the `H3.<n>` row of each new idealization, and
   one `O#` row whose `Decision` cell starts with `model <first 12 hex
   digits of model-sha256>` and lists the changed modules, the deleted
   rows, the new idealizations and the outline keys whose `assumptions`
   field changed. That row is where a human sees a model that was weakened
   to fit the code; it is not added twice.
5. Close the gap document named in the marker with `**Closed by:** O<n>`.
6. Delete the marker.

`changed-modules:` is `-` for a first model; `ALL` for a rebuild
(`--rebuilt`); otherwise (`--previous PREFIX-formal`) the list of every
module whose file differs from the previous model's or is new, and of
every module that imports one of those, directly or not.

### A.8 Changes to the model

Step 3 and the evaluation never edit the model, the outline or the
architecture. A finding that asks for a model change is a gap document
addressed to `cleanroom-sl`. `/cc DIR PREFIX --from=extract --to=model` runs
the change as one transaction on candidates, over as many runs as its
sessions need; the files of record are not touched before the promotion.

| Step | What happens |
|---|---|
| 1. Ruling | The coordinator rules on the finding and records the ruling as an `L#` row of `DECISIONS.md` that names the gap id. **`CODE-DIFFERS`**: the code does something other than what the model requires. The model is not touched; the finding goes to `PREFIX-found-issues.md`; the catalogue rows the gap names become `VIOLATION` with that entry as `evidence`; the document is closed with `**Closed by:** L<n>`, which ends the transaction. **`MODEL-INPUT`**: the model is silent or wrong about what a function does, or about the intent. A proof that fails is never by itself a reason for `MODEL-INPUT`, and an unclear case is `CODE-DIFFERS`: the specification is never bent toward the code |
| 2. Candidates | The missing fact enters through one of the two inputs. *A fact about a function*: Author A writes `PREFIX-fun.next.json`; it is given `redescribe.txt`, the outline keys to describe again, and never the gap document, which quotes proof artifacts. *A fact about intent*: when `bin/cc-lint.sh --sources` prints a list other than the one the architecture was written from, an intent author writes `PREFIX-architecture.next.md` from it; a human may supply that file instead. With an unchanged list and no human file the intent author would rewrite the same text: it is not started and the transaction fails (step 6) |
| 3. Gates on the candidates | The outline lint and a new screener on a candidate outline; C-B1 and C-B2 on a candidate architecture, with the three attempts of the first one; the rows carry the candidates' digests; `bin/cc-lint.sh --barrier PREFIX --candidate` exits 0. For a candidate architecture that needs a `human:` row for its digest, like the architecture of record. **A candidate that only waits for that row is not a failure**: the coordinator starts one intent review of it (`bin/cc-actor.sh start intent-reviewer PREFIX --candidate`, *Actors*), the candidates are kept, the document gets the line `**Waiting:** intent-unreviewed <inputs>`, and the run reports the candidate, its digest, the `ROW` line and the review. Each later run runs this gate again, whatever `inputs` is, and goes on to step 4 once it exits 0 |
| 4. Model | `bin/cc-actor.sh start model-author PREFIX --candidate`: a new Author B is staged with the candidates, the model of record and `changes.txt`. After the breach gate its result is `PREFIX-formal.next/`. The gates of step 2 run there with a new model auditor, and the head is computed with `--previous PREFIX-formal` |
| 5. Promotion | Only when steps 3 and 4 passed: *Promoting a model*, with the gap id in the marker |
| 6. Failure | If a gate of step 3 or 4 fails (three rejections, a barrier gate that fails for another reason than the missing `human:` row of the candidate architecture, two incidents in a row, a model that does not build, an auditor's `FAIL`), the candidates are deleted and nothing of record changes. The document gets the line `**Waiting:** <gate> <inputs>`, with the `inputs` value of `bin/cc-lint.sh --state`, and an `O#` row names the gate. **The transaction is not tried again** while the line is there and `inputs` is unchanged: only when a source, the outline or the architecture changed, or a human deleted the line. **This is not a hold of the campaign**: only that gap waits, and the run continues on the model of record |

### A.9 The record

**`PREFIX-barrier.tsv`**, at the project root. Tab-separated, this header,
rows appended and never edited:

```
file	sha256	origin	sources	actor	approved_by	date
```

| Column | Values |
|---|---|
| `file` | `outline`, `architecture`, or the path of a source of intent that needs an approval; on an incident row and its acknowledgement, the product: `outline`, `architecture`, `model` or `audit` |
| `sha256` | the digest of that file when the row was written; for `outline` and `architecture`, possibly of a candidate. `-` on an incident row and its acknowledgement |
| `origin` | who wrote the content: `code` (an actor that read the C), `documentation` (an intent author) or `human`. A source row and an acknowledgement have `human`; an incident row has `-` |
| `sources` | for `documentation`: the sha256 of the source list the intent author was given. Otherwise `-` |
| `actor` | the id of the code-blind actor behind the row: the intent author that wrote the text, the screener that judged it, the actor of an incident. Otherwise `-`. Never an intent reviewer |
| `approved_by` | `-`, `screener`, `rejected:<n>` (the `n`-th rejection in a row, 1 to 3), `breach:<n>` or `dead:<n>` (1 or 2), or `human:<name>` |
| `date` | an ISO date |

The **current rows** of a file are the rows whose `sha256` equals the digest
of the file as it is now; a file that changed has none until a new row is
written, so an approval never outlives the text it approved. A file is
**approved by** `screener` or `human:<name>` when any of its current rows
says so: a row appended later for the same text removes nothing. No row is
appended that repeats the last current row. A human accepts a file by
appending a row with the same digest and origin and `human:<name>`. Incident
rows and acknowledgements have no digest and are never current.

**A digest** of a file is its sha256. The digest of a directory is the
sha256 of the output of `sha256sum` on its regular files, with paths
relative to the directory, sorted under `LC_ALL=C`, leaving out `.lake/`
and `AUDIT.md`.

**Under `PREFIX-cc7/repro/`:**

- `intent-sources-<first 12 hex digits of its sha256>.txt`: a source list as
  it was given to an intent author; never rewritten.
- `launch-<actor>.txt`, `prompts/<actor>.md`, `answer-<actor>.md`,
  `audit-body-<actor>.md`, `intent-review-<actor>.md`: *Launching a
  code-blind actor*.
- `transcripts/<actor>.jsonl`: the output of the session; ignored by git.
- `promotion.txt`: the marker of *Promoting a model*, present only during a
  promotion.
- `barrier-log-<actor>.txt`, the output of `bin/cc-lint.sh --barrier-log`:

  ```
  actor: model-author-2
  stage: /tmp/cc-stage.Xk3f9a
  pin: <commit> | none
  prompt-sha256: <64 hex digits>
  staged-sha256: <64 hex digits>
  product-sha256: <64 hex digits> | none
  transcript-sha256: <64 hex digits> | none
  tool-calls: <n>
  result: HELD | NOT-HELD | UNVERIFIED | DEAD
  outside <path>
  mcp <server>
  network <tool or command word>
  leak project-path
  tool <name>
  denied <path or command word>
  ```

  `prompt-sha256` is the digest of `.prompt.md`; `staged-sha256` that of
  the list, in the format of `sha256sum`, of the reference and skill files
  in the stage; `product-sha256` that of the product in the stage: the
  outline a screener judged, the architecture, the model directory, the
  auditor's body. The lines from `outside` to `denied` occur zero or more
  times. Each of `outside`, `mcp`, `network`, `leak` and `tool` makes the
  result `NOT-HELD`; `denied` does not.

**How a transcript is read.** It is first reduced to *tool calls*, one JSON
object per line: `{"tool": <name>, "paths": [<the path-typed parameters>],
"command": <the command string of a shell tool, or null>, "mcp": <the
server of an MCP tool, or null>, "web": <true for a web tool>, "denied":
<true when the harness refused the call>}`. The text a tool writes or
searches for (the content of a file, the old and new strings of an edit, a
pattern) is not a path and is not scanned: Lean comments
(`/-`, `/--`) and division are ordinary content.

The two adapters, written from the captured sessions of
`tests/fixtures/cc-actor/`:

- `claude` (`stream-json`): a call is a `tool_use` block of an `assistant`
  event; it is denied when its `tool_result` has `is_error` and its id is
  in the `permission_denials` of the final `result` event. An MCP tool is
  named `mcp__<server>__<tool>`. A transcript without the `system`/`init`
  event or the final `result` event cannot be reduced.
- `opencode` (`json`): a call is a `tool_use` event, `part.tool` with
  `part.state.input`; it is denied when `part.state.status` is `error` and
  `part.state.error` starts with `Permission denied`. An `execute` call is
  reduced to one call per `tools.<a>.<b>(` in its code: an MCP call of
  server `<a>`, or for `<a>` = `opencode` the tool `opencode.<b>`. Code that
  reaches `tools` in any other way (`tools[`, an alias of `tools`) cannot be
  reduced.

Then, for each call that was not denied:

- `outside`: a path that resolves, from the stage, outside the stage and
  outside the toolchain directories (`~/.elan`, `/usr`, `/bin`, `/sbin`,
  `/lib*`, `/etc`, `/proc`, `/dev`), or anywhere under the project root.
  The paths examined are the `paths` of each call and the *path tokens* of
  each `command` that name an existing file or directory. To find them,
  here-documents are removed from the command; a token is a match of
  ``[^\s"'<>|;&()=,:`]+``; it is a path token when it starts with `/`, `~`,
  `.`, `$HOME` or `${HOME}`, or contains `../`.
- `mcp`: a call of an MCP tool whose server was not allowed by `--mcp`.
  Only `lean-lsp` is ever allowed, and only for the two Lean roles; a
  server that can read the C, such as `framac`, is a breach.
- `network`: a call of a web tool, or a command that holds `curl`, `wget`,
  `git`, `gh`, `ssh`, `scp` or `nc` as a word.
- `tool`: a tool outside the role's list. Under `claude`: `Read`, `Write`,
  `Edit`, `Glob`, `Grep`, plus `Bash` and the MCP tools of `--mcp` for the
  two Lean roles. Under `opencode`: `read`, `write`, `edit`, `glob`, `grep`,
  `skill`, plus `shell`, `execute`, `opencode.list_mcp_resources` and
  `opencode.read_mcp_resource` for the two Lean roles.

A denied call adds one `denied` line, its first path or command word, and
nothing else: the harness gave the session nothing. For every call:

- `leak`: the project's root path anywhere in the transcript.

**`PREFIX-formal/AUDIT.md`** starts with a `#` heading and this head, pasted
from `bin/cc-lint.sh --audit`, then the auditor's body, unchanged:

```
outline-sha256: <64 hex digits>
architecture-sha256: <64 hex digits>
model-sha256: <64 hex digits>
actors: <the ids of the model author and the model auditor>
barrier: HELD | NOT-HELD | UNVERIFIED
prompts: TEMPLATE | DIVERGED
changed-modules: <paths of .lean files (.v files of a Rocq model), space-separated> | - | ALL
```

The first two digests are those of the files Author B was given;
`model-sha256` is the digest of the model directory. `barrier:` is the
worst result (`NOT-HELD`, then `UNVERIFIED`, then `HELD`; a missing log is
`UNVERIFIED`) over the logs of the actors behind the model: those of the
`actors:` line, and the screener and the intent author named by the current
rows of the two inputs (never an intent reviewer, which no row names). `prompts:` is `DIVERGED` when a stored prompt of
one of them does not have the digest its log records, or a log names no
pin; otherwise `TEMPLATE`. The linter recomputes the first six lines. A
**mismatch** is one of: a recomputed line that differs from the file's;
a `model-sha256` that is not the `product-sha256` of the model author's
log; a body whose digest is not the `product-sha256` of the auditor's log.
It means the record was edited outside the process, and is repaired or held
as the `/cc` command says.

## Appendix B — `cc7-sl/references/report-format.md`

A format is changed here and in `bin/cc-lint.sh` together.

### B.1 Layout of `PREFIX-cc7/`

```
PREFIX-cc7/
├── toe.json                    the TOE profile
├── DECISIONS.md                H#, L#, O# rows
├── READINESS.md                phase R
├── ETR.md                      phase E
├── .workunits.tsv              the verdict ledger
├── GAPS.tsv                    the gap register
├── SOFT-RESIDUAL.md            the sign-off sheet
├── traceability-matrix.tsv     ETR Annex B, machine-readable
├── cb-monitor-review.md        the monitor's report
├── evidence/<CLASS>/           the staged evidence; ASE/ST.md and ADV/ADV_FSP.md are pinned names
├── workunits/<COMPONENT>.md    the verdict records, one file per component
├── gaps/<gap_id>.md            the gap documents
└── repro/                      the evaluator's own re-runs, and: tool-identity.txt, baseline.sha256,
                                baseline-submodules.txt, functions.txt, functions-excluded.txt,
                                and the cleanroom record (cleanroom-sl/references/barrier.md):
                                source lists, launch records, prompts, answers, audit bodies,
                                intent reviews (intent-review-<actor>.md, advice for the person
                                who approves the architecture), barrier logs, transcripts (not
                                committed), promotion.txt
```

The phase is read from the tree: **phase E** when `ETR.md` exists, **phase
R** otherwise.

`toe.json`, with every key:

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

`baseline.kind` is `git` or `sha256` (then `anchor` is the path of the
manifest, `PREFIX-cc7/repro/baseline.sha256`); `files` is the number of
files the baseline lists. `scope_dir` is relative to `source_dir`, `.` for
the whole tree. `cleanroom` is `ATTESTED` or `NOT-ATTESTED`; `push_guard` is
the answer of `bin/cc-pre-push.sh --check`. `hold` is the list, possibly
empty, of the holds that stand, each `{"state": "BARRIER-HOLD" |
"PREFLIGHT-HOLD", "reason": "…", "needs": "…", "since": "<ISO date>"}`, in
the order of the hold table of the `/cc` command; phase 0 of `/cc` rewrites
it at every run. `barrier` is `null` for an adopted model, one that has no
barrier file (`cleanroom` is then `NOT-ATTESTED`); `overlay_dir` may be
`null` until step 3 has started, that is, while `PREFIX-acsl/` does not
exist, and `tool_identity` until a phase that needs Frama-C has run, but
not once a ledger of the overlay has a row; `oracles.wp` is not empty once
`verdicts.tsv` has a `VERIFIED` row (rule C-C0). `corpus_missing` lists
manifest ids, possibly none.
Each entry of `oracles` has an `id`, unique in its plane, and the command
that re-runs it from the project root. `cleanroom` and `corpus_missing` are
pasted from `bin/cc-lint.sh --state PREFIX`.

*Note, 2026-12-15: two keys of a Rocq model* ([`proove-with-rocq.md`](proove-with-rocq.md)
§6.2; the shipped text is `cc7-sl/references/toe-profile.md`), both
optional so that a profile written before keeps its type check:
`"model_language": "lean" | "rocq"` (absent: `lean`; it equals the
manifest's key, rule C-C0) and `"model_tool_identity"`, a string or `null`
(absent: `null`): for `rocq`, the line of `repro/model-identity.txt`, not
`null` while a work unit has plane `MODEL` (C-C0, and C-C10's second half);
for `lean`, `null`. For a Rocq model, `oracles.model` holds `{"id": "check",
"cmd": "bin/cc-model-check.sh PREFIX-formal"}`, and `repro/` also holds
`model-identity.txt`. The Rocq twin of the skeleton has all three.

### B.2 The scope-honesty statement

One sentence, verbatim:

> This is a CC-EAL7-ready assessment, not a certification. No certificate is
> granted or implied: a real certification requires a certification body
> working with a licensed evaluation facility.

It stands inside section 1 of `READINESS.md` and of `ETR.md`, and before the
first `##` heading of `SOFT-RESIDUAL.md` and `cb-monitor-review.md`.

### B.3 The verdict ledger `.workunits.tsv`

Tab-separated; the first line is this header; one row per row of the
denominator, `cc-eal7/references/workunits-eal7.tsv`.

```
work_unit	component	class	verdict	bucket	attest	plane	evidence_ref	source
```

| Column | Values |
|---|---|
| `work_unit`, `component`, `class`, `source` | as in the denominator |
| `verdict` | `PASS`, `FAIL` or `INCONCLUSIVE`. `PENDING` is allowed in phase R only. Nothing else |
| `bucket` | `-`, or one exemption bucket: `NOT-APPLICABLE`, `OUT-OF-SCOPE`, `ENFORCED-BY-CONFIG`, `BEYOND-HIGH`, `ASSUMED-IN-TCB`, `BLOCKED-ON-TOOLING`, `NOT-OBSERVABLE` |
| `attest` | `-`, `CANDIDATE` or `ATTESTED:human` |
| `plane` | `DOC` (a document was examined), `MODEL`, `PROOF`, `EXEC` or `CONFIG`; `-` on a `PENDING` row and on an absent-evidence row, and on no other |
| `evidence_ref` | a path, optionally followed by `#` and an anchor, resolved against `PREFIX-cc7/` first, then against the project root. `-` on a `PENDING` row; `-` or `gaps/<gap_id>.md` on an absent-evidence row |

**Absent evidence.** A row is an *absent-evidence row* when its verdict is
`INCONCLUSIVE`, its bucket `-` and its plane `-`: nothing was examined on
any plane, which is the CEM's definition of INCONCLUSIVE. Its record says
`Evidence examined: none` and states what is missing in its `Gap:` line.
Every other non-`PENDING` row has a plane and an evidence path.

The plane names the kind of evidence, not the tool that produced it. `PROOF`
is a machine proof of the code against its contracts: in a C project, a
Frama-C/WP proof of the C against its ACSL contracts, re-run under the tool
identity (rule C-C10).

*Note, 2026-12-11.* This plane was named `WP` until that date. It was renamed
`PROOF` so that the plane describes the kind of evidence and not the tool: a
Rust version of the driver would get its proofs from Creusot
(`design/cc-on-rust.md` §3.5), and they are the same kind of evidence. Only the
plane value changed; the tool is still called Frama-C/WP wherever the text
means the tool. Rule C-C10 follows the project's language, so another
language adds the identity form of its prover and keeps the plane. There is
no compatibility alias: a generated project carries its own copy of the
linter and the skills, so a campaign that already runs keeps `WP` until its
project is regenerated.

*Note, 2026-12-15.* The plane `LEAN` was renamed `MODEL` (a machine proof
about the model, in Lean or in Rocq), the oracle list `oracles.lean` of
`toe.json` `oracles.model`, the two skills of step 3 `lean-acsl-sl` and
`lean-acsl-monitoring` `model-acsl-sl` and `model-acsl-monitoring`, and the
comment `lean:` of a transcribed clause `model:` (phase 1 of
[`proove-with-rocq.md`](proove-with-rocq.md), no change of behaviour).
Unlike `WP`, the former names stay readable: a campaign whose `toe.json`
lists its model oracles under `lean`, and not under `model`, keeps the
former names (plane `LEAN`, the addressee `lean-acsl-monitoring`) when its
linter is updated, and only those; any other campaign uses the new names
only, so the skeleton's canary with a row of plane `LEAN` still fails.
`phi-canary.py` reads both tags.

**Verdicts and exemptions are kept apart.** The verdict column holds a CEM
verdict and nothing else. An exemption is a claim that a work unit need not
be met in the ordinary way; it is recorded in `bucket`, and who stands
behind it in `attest`:

- `bucket` is `-` exactly when `attest` is `-`;
- a `FAIL` row has no bucket;
- a `CANDIDATE` row is `INCONCLUSIVE`: no agent turns an exemption into a
  verdict;
- an `ATTESTED:human` row may be `PASS` only in the four buckets where the
  exemption means the requirement is met by other means (`NOT-APPLICABLE`,
  `OUT-OF-SCOPE`, `ENFORCED-BY-CONFIG`, `BEYOND-HIGH`). In the other three
  it stays `INCONCLUSIVE`: an assumption, a tool ceiling or an unobservable
  site is not evidence.

The human is the only attestor: an agent proposes a `CANDIDATE`; a human
turns it into `ATTESTED:human` and ticks the sign-off line; the evaluator
then sets the verdict on its next pass, and the record's `Analysis:` line
cites the attestation.

**Not applicable by the CEM's own text is not an exemption.** When the text
of a work unit states the condition under which it does not apply (an ST
that claims conformance to no PP makes several ASE_CCL.1 work units so), and
the condition holds, the row is `PASS` with bucket `-`, and the `Analysis:`
line states that condition and why it holds. The bucket `NOT-APPLICABLE` is
for the other case only: the evaluator judges that a work unit does not
apply and the CEM does not say so. That is a claim and needs the human.

**No blend of planes.** On `PASS` rows: a row of class ATE is `EXEC` or
`DOC` (a WP proof cannot discharge a test element); a row of ADV_SPM.1 is
never `EXEC` or `CONFIG`; a derived row of ADV_FSP.6 or ADV_TDS.6 is never
`EXEC` or `CONFIG`. On every row: `BEYOND-HIGH` only occurs in AVA_VAN.5.
Progress annotations ("content written", "capped by …") live in the
annotation cells of the reports, never in the ledger.

### B.4 The verdict record

`workunits/<COMPONENT>.md` starts with the heading `# <COMPONENT>` and holds
exactly one record per row of that component that is not `PENDING`. A
record is:

```
[<work unit id>] <PASS | FAIL | INCONCLUSIVE>
Evidence examined: <document, version, section> | none
Analysis: <what was checked and what was found>
Re-run: repro/<file>
Bucket: <BUCKET> (<attest>)
Gap: <exactly what is missing or wrong>
Remediation: <a concrete action>
```

- The first line is exactly that: no emphasis, nothing after the verdict.
- `Evidence examined:` and `Analysis:` are always present and not empty.
- `Re-run:` is present when the row's plane is `MODEL`, `PROOF` or `EXEC`, and
  when the row has a bucket. It names an existing file under `repro/`.
- `Bucket:` is present exactly when the row has a bucket, and agrees with
  it.
- `Gap:` and `Remediation:` are present when the verdict is not `PASS`.
- A record ends at the next record line, the next heading, or the end of the
  file. Its verdict equals the ledger's.

### B.5 The roll-up rule

Computed, never declared: `bin/cc-lint.sh --rollup PREFIX-cc7` prints it.

1. **A component's own verdict**, from its rows: `FAIL` if any row is
   `FAIL`; `PASS` if every row is `PASS`; otherwise `INCONCLUSIVE`.
2. **Caps and dependency admissibility.** Let *P* be the largest set of
   components whose own verdict is `PASS`, that are under no active cap
   (`decisions.md`), and whose dependencies
   (`cc-eal7/references/dependencies-eal7.tsv`) are all in *P*. A
   component's verdict is `FAIL` if its own verdict is `FAIL`; `PASS` if it
   is in *P*; otherwise `INCONCLUSIVE`. A component whose own verdict is
   `PASS` and that is not in *P* is *capped*, and its annotation is `capped
   by` followed by the ids that keep it out: its active caps and its
   dependencies that are not `PASS`.
3. **The evaluation**: `PASS` if all 26 components are `PASS`; `FAIL` if any
   is `FAIL`; otherwise `INCONCLUSIVE`.

`FAIL` comes only from a row, never from a dependency or a cap: it asserts
that a deficiency was demonstrated. The definition of *P* as a largest set
makes the cycles of the dependency map harmless: two components that depend
on each other pass together or not at all. The output of `--rollup` is the
table and the two lines of section 6 of the ETR, ready to paste: 26 rows in
the order of the package table, with `-` as the annotation of a component
that is not capped.

### B.6 The traceability matrix

`traceability-matrix.tsv`; `#` lines are comments:

```
sfr	tsfi	class	module_c	impl_unit	spm_theorem	discharge	plane	status
```

`discharge` is `proof`, `test`, `config`, `assumed` or `KNOWN-GAP`. `plane`
is `MODEL`, `PROOF`, `EXEC`, `CONFIG` or `ASSUMED`. `status` is `TRACED` or
`KNOWN-GAP:<a gap id or a residual id>`. No cell is empty (`-` when a column
does not apply). Two home-line conventions make the two-way check
line-local: in `evidence/ASE/ST.md`, each security functional requirement
has one line starting `- SFR <id> —`; in `evidence/ADV/ADV_FSP.md`, each TSF
interface has one line starting `- TSFI <id> —`. Every SFR home id and every
TSFI home id appears in the matrix, and every `sfr` and `tsfi` cell has a
home line. `proof` goes with `MODEL` or `PROOF`, `test` with `EXEC`, `config`
with `CONFIG`, `assumed` with `ASSUMED`. A row whose discharge is `assumed`
or `KNOWN-GAP` has a `KNOWN-GAP:` status, and an SFR with no `TRACED` row is
named in `SOFT-RESIDUAL.md`.

### B.7 The gap register and the gap documents

`GAPS.tsv` exists from phase 0 of `/cc`, with this header:

```
gap_id	components	class	description	severity	remediation	effort	blocks	source_record	status
```

| Column | Values |
|---|---|
| `gap_id` | `GAP-<class>-<n>`, unique |
| `components` | package components, space-separated, or `-` |
| `class` | `ASE`, `ADV`, `AGD`, `ALC`, `ATE`, `AVA`, or one of the loop's own: `FID` (fidelity), `DENOM` (the denominator), `LOOP`, `META` |
| `severity` | `Blocker`, `Major` or `Minor` |
| `effort` | `S`, `M`, `L` or `XL` |
| `status` | `OPEN`, `ROUTED` (a gap document exists and is addressed to another loop) or `CLOSED` |

A `ROUTED` row has a document `gaps/<gap_id>.md` whose first lines are:

```
# <gap_id> — <title>
**Raised by:** <actor>
**Against:** <the artifact the finding is about>
**Addressed to:** cleanroom-sl | model-acsl-monitoring | cc7-sl | human
**Wants:** proof | document evidence/<CLASS>/<file> | model | verdict | decision
**Status:** OPEN | CLOSED
```

Rules C-C14 and C-C15 check the register: in phase E nothing is left without
an owner.

**Who writes.** Any loop may raise a gap: it adds the document and its
register row (class `FID` or `LOOP` when it is not the evaluator) and
nothing else under `PREFIX-cc7/`. Step 3 raises a request for a model change
this way. The receiver writes two lines in the document when its work is
done: `**Status:** CLOSED` and `**Closed by:**` followed by what closed it
(catalogue ids, the path of the evidence file, or the id of an `L#` or `O#`
row). **Only the evaluator sets a register row to `CLOSED`**, after it has
re-run what the gap was about.

**Who receives.** At the start of each of its cycles, each loop lists the
open documents addressed to it:

| Addressed to | Wants | Receiver | What it does |
|---|---|---|---|
| `model-acsl-monitoring` | `proof` | that loop, in step 3 | sets the catalogue rows the finding concerns to `OPEN`, or adds rows, with the gap path as `evidence`; works them like any `OPEN` row |
| `model-acsl-monitoring` | `document <path>` | the developer of record, an actor of that loop | writes the named file under `PREFIX-cc7/evidence/<CLASS>/`, in the form CC requires (the functional specification, the design, guidance, test documentation), from the overlay and the model. It writes nothing else under `PREFIX-cc7/`, and no other actor writes developer evidence |
| `cleanroom-sl` | `model` | the coordinator of the cleanroom | the transaction of `cleanroom-sl/references/barrier.md`, which rules `MODEL-INPUT` or `CODE-DIFFERS`. Author B never reads the document |
| `cc7-sl` | `verdict` | the evaluator | re-evaluates the rows the document names |
| `human` | `decision` | nobody in the loop | the id is listed in `SOFT-RESIDUAL.md` §E |

### B.8 The sign-off sheet `SOFT-RESIDUAL.md`

The scope-honesty statement, then these sections, in this order:

| Section | Content |
|---|---|
| `## A. Exemptions reserved to the human` | one table row per ledger row that has a bucket: the work unit id, the bucket, what is proposed, the decision to record |
| `## B. Standing prerequisites` | the caps that no decision of this project lifts (`R-SITE`, and `R-CORPUS` or `R-CLEANROOM` when active), each with the components it keeps from PASS, as `--rollup` annotates them |
| `## C. Decisions and inputs awaited` | every `H#` row that is not `DECIDED` or is stale, every `O#` row, and every input only the sponsor has |
| `## D. Named residuals` | one line per residual: `- R-<NAME> — <components, space-separated, or -> — <text>` |
| `## E. Routed work` | every `ROUTED` gap id |
| `## F. Overall disposition` | the counts line and the line `Overall verdict: PASS\|FAIL\|INCONCLUSIVE`, equal to the computed ones |
| `## Sign-off` | one line, `- [ ] Human —`, followed by a name and a date once ticked |

The residuals of §D are those of the caps (`decisions.md`: `R-INTENT`, present
while row `H2` is not `DECIDED` or is stale, also when the `human:` row the
barrier requires for the architecture is on record,
`R-CLEANROOM`, `R-CORPUS`, `R-SITE`, each present while its cap is active,
with the cap's components) and five that cap nothing, with components `-`:

| Residual | Present | Says |
|---|---|---|
| `R-CERT` | always | no agent issues a certificate |
| `R-DERIVED` | always | four components were evaluated with methods no scheme approved |
| `R-BLIND` | always | the code-blind actors are blind in context only: a model may know a public code base from its training |
| `R-ST` | always | the authors of the Security Target and of the security policy model were kept from the C and the overlay by instruction only; no log attests it |
| `R-PHI` | unless `H5` is `DECIDED` with `accepted <commit>` and is not stale | the fidelity of the ACSL to the Lean is not machine-checked and no human accepted it |

A ledger row with `ATTESTED:human` requires the sign-off line to be ticked.
An unsigned sheet is the normal state at `LOOP-DONE`.

### B.9 The monitor's report `cb-monitor-review.md`

The scope-honesty statement, then: `## (a) Completeness`, `## (b)
Dependency admissibility`, `## (c) Flag-rate band`, `## (d) Exemption
attestation`, each with a line `Result: PASS|OBSERVATION`; `## Observation
reports`, with one `### OR-<nn> —` heading per observation and a line
`Disposition: OPEN|CLOSED` under each; and `## Facility-health verdict`,
with a line `Facility: DISCRIMINATING|RUBBER-STAMP|SATURATED`.

### B.10 `DECISIONS.md`

One Markdown table whose rows start with an id:

```
| ID | Decision | Outcome | Status | By | Date |
```

- `H#` rows: `H1`, `H2`, `H4`, `H5`, `H6`, `H7`, and one `H3.<n>` per
  idealization (`decisions.md`). `Status` is `PENDING`, `ASSUMED` (the loop
  applied the default) or `DECIDED`. A `DECIDED` row has a date and a `By`
  that names a person; only a human writes it. The `Decision` cell of
  `H3.<n>` reads `idealization I<n> [<12 hex digits>]`, the digest that
  `bin/cc-lint.sh --state` prints for the home line. The `Outcome` of a
  `DECIDED` `H3.<n>` starts with `accepted` or `rejected`; that of `H5`
  with `accepted <commit>` or `rejected`; that of `H6` with `push` or
  `no-push`.
- `L#` rows, decisions the loop took in the human's place: `Status` `TAKEN`,
  and `By` is the rule that decided: `rigor-rule`, or the ruling
  `MODEL-INPUT` or `CODE-DIFFERS`, in which case the `Decision` cell names
  the gap id.
- `O#` rows, items prepared for the human and not performed: `Status`
  `PREPARED` or `DONE-BY-HUMAN`.

### B.11 `READINESS.md` and the ETR

`READINESS.md` has these sections, in this order: `## 1. Executive summary`,
`## 2. TOE and boundary review`, `## 3. Deliverables inventory`, `## 4. Gap
register`, `## 5. Formal-methods readiness`, `## 6. Roadmap`, `## Sign-off
status`.

`ETR.md` has: `## 1. Executive summary`, `## 2. Identification`, `## 3. TOE
description and boundary`, `## 4. Evaluation evidence inventory`, `## 5.
Results by class` with `### 5.1 ASE`, `### 5.2 ADV`, `### 5.3 AGD`, `###
5.4 ALC`, `### 5.5 ATE`, `### 5.6 AVA`, `## 6. Verdict summary table`, `##
7. Observations and recommendations`, `## Annex A. Attack potential
calculations`, `## Annex B. Traceability`, `## Sign-off status`.

Section 6 holds one table and two lines:

```
| Component | Verdict | Annotation |
|---|---|---|
| ASE_CCL.1 | INCONCLUSIVE | capped by ASE_REQ.2 |
…
Components (26): 1 PASS · 10 FAIL · 15 INCONCLUSIVE.
Overall verdict: FAIL
```

The verdict cell is a CEM verdict, with no emphasis; everything else goes in
the annotation, where the author may add words to the ids that `--rollup`
prints. Other tables of the two reports are free.

*Note, 2026-12-15: the model's language in the reports*
([`proove-with-rocq.md`](proove-with-rocq.md) §6.1, §5.5; the shipped text
is `cc7-sl/references/report-format.md`). `## 2. Identification` of the ETR
names the language of the model (`model_language` of `toe.json`, `lean`
when absent) and, for a Rocq model, the identity line of
`repro/model-identity.txt`. `## 5. Formal-methods readiness` of
`READINESS.md` and the ADV results of the ETR say which axioms the model
rests on: none, or the idealizations by id. **No report says that the model
and the proofs of the C share a prover** or are checked by the same tool: a
Rocq model is checked by Rocq 9.2 and WP's Coq goals by Coq 8.20.1, two
versions of one family on two sides of Gate Φ, which a person signs.

## Appendix C — `cc7-sl/references/decisions.md`

### C.1 The decisions that belong to a human

`PREFIX-cc7/DECISIONS.md` holds them. **The loop never writes `DECIDED`.**

| ID | Decision | Default while not decided | Bound to |
|---|---|---|---|
| `H1` | the TOE boundary | the full boundary: everything in scope under the shipped configuration. The ST author may *propose* a smaller TOE; the proposal waits for the human | — |
| `H2` | the architectural intent is accepted | none for the review itself: the barrier gate requires a `human:` row for the architecture's current digest, and without it the run is at `BARRIER-HOLD`, `intent-unreviewed` (`cleanroom-sl/references/barrier.md`, rule C-B5), as it is with no usable file. Once the row is there the file is used, and while this row is not `DECIDED` cap `H2` applies | the architecture's digest, through a `human:` barrier row |
| `H3.<n>` | idealization `I<n>` of `IDEALIZATIONS.md`: `accepted` as an environment assumption of the ST, or `rejected` | carried as an assumption, never as a proof; cap `H3.<n>` applies | the home line, by the digest in the `Decision` cell |
| `H4` | the scope of ALC: this repository's process, or the upstream developer's as well | this repository's process only, and the ETR says so in §2 and in the ALC subsection | — |
| `H5` | Gate Φ: the transcriptions are faithful | not accepted: residual `R-PHI` | a commit of the project: the outcome is `accepted <commit>` |
| `H6` | pushing the campaign's repository to a remote: `push` or `no-push` | `no-push` (`time-loop/references/cc-cycle.md`) | — |
| `H7` | other outward acts: disclosing a finding, landing a fix, merging a pull request | nothing is sent, published or landed; each prepared act is an `O#` row | — |

There is one row `H3.<n>` per home line of `IDEALIZATIONS.md`, and no plain
`H3` row.

### C.2 Defaults and staleness

**The loop does not wait.** When a decision is not `DECIDED`, the loop
applies the default, marks the row `ASSUMED`, lists it in `SOFT-RESIDUAL.md`
§C, and continues. A human edits the row to `DECIDED`; the next cycle
re-evaluates what the decision touches. The default is always the side of
rigor: the larger boundary, the assumption not counted as a proof, the
exemption not granted, nothing published. The loop holds in two cases only:
the barrier, because there is no rigorous default for an intent that does
not exist or that no person has read, and a failed preflight check.

**`H2` is the one decision with a gate behind it.** The person's review of
the architecture is enforced by the barrier, not assumed by the loop: no
model is built from a text without a `human:` row for its digest. Row `H2`
records the decision that goes with the row (the intent is accepted), and
the two are written together: the gate prints the row and reminds of
`H2`. A campaign can therefore be past the gate with `H2` still `PENDING`
or `ASSUMED` (the person appended the row and did not record the
decision): the linter warns (C-C17) and cap `H2` stays. An *intent review*
by a code-blind session helps the person and decides nothing: it lifts no
cap and sets no row.

**A decision does not outlive what it decided.** A `DECIDED` row is *stale*
when its object changed: `H2` when the architecture is not approved by a
`human:` row for its current digest; `H3.<n>` when the recorded digest
differs from that of the current home line; `H5` when, for some catalogue
row with `phi` `ACCEPTED`, a patch of `<overlay_dir>/patches/` that concerns
the row's `unit` (one of its `+++` lines ends with that path) differs from
the commit the outcome names (`git diff --quiet <commit> -- <patch>` fails).
`phi` `ACCEPTED` is written only for a row whose patches do not differ. A
stale row keeps its text, its cap applies again, and the linter warns. A
`DECIDED` `H3.<n>` with outcome `rejected` keeps its cap and makes the
coordinator raise a gap addressed to `cleanroom-sl`: the model must do
without the idealization.

### C.3 Caps

A default is not free: while it stands, the components it governs cannot be
PASS. The roll-up applies the caps and the linter recomputes them.

| Cap id | Active while | Components capped at INCONCLUSIVE | Residual |
|---|---|---|---|
| `H2` | row `H2` is not `DECIDED`, or is stale | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-INTENT`: no decision of a human that the intent the model formalises is accepted is on record (for a model of record a person approved the text, by the `human:` row the barrier requires; the decision itself is row `H2`) |
| `H3.<n>` | row `H3.<n>` is not `DECIDED` with outcome `accepted`, or is stale | ADV_SPM.1 | — (the row is in §C of the sheet) |
| `R-CLEANROOM` | `toe.json` has `"cleanroom": "NOT-ATTESTED"` | ADV_SPM.1, ASE_OBJ.2, ASE_REQ.2 | `R-CLEANROOM`: nothing attests that the model was written code-blind |
| `R-CORPUS` | `corpus_missing` contains `CC2022-P2` | ASE_REQ.2, ASE_ECD.1, ASE_CCL.1 | `R-CORPUS`: names the missing document |
| `R-SITE` | always, in version 1 | ALC_DVS.2 | `R-SITE`: no site was observed and no evaluation authority was consulted, which ALC_DVS.2-4 asks for |

`cleanroom` is `ATTESTED` when the barrier gate passes on the current files
and `bin/cc-lint.sh --audit` shows no mismatch and prints their digests with
`barrier: HELD` and `prompts: TEMPLATE`; otherwise it is `NOT-ATTESTED`.
That is also the case of an adopted model: nothing shows that it was written
code-blind, so the components that rest on the intent are capped as if the
intent were not accepted. A model with a detected breach is not capped: it
is not evaluated at all (`cleanroom-sl/references/barrier.md`).

A cap reaches further than its own components through the dependency map.
ASE_REQ.2 capped also keeps ASE_CCL.1, ASE_TSS.1 and ADV_SPM.1 from PASS.
ALC_DVS.2 capped keeps 15 more from PASS, through ALC_CMC.5 and ADV_IMP.2;
the ten others can pass. **The overall verdict of a version-1 run is
therefore FAIL or INCONCLUSIVE, never PASS**, and the roll-up computes this:
it is the honest result of a readiness process.

## Appendix D — `model-acsl-monitoring/references/overlay-ledgers.md`

### D.1 `PREFIX-acsl/catalogue.tsv`

The enforcement ledger. Tab-separated, this header, one row per property of
the model that step 3 targets. The architect writes the rows in the Phase-0
audit; the loop updates `status`, `tcb`, `phi` and `evidence`.

```
id	theorem	module	grade	kind	unit	status	tcb	phi	evidence
```

| Column | Values |
|---|---|
| `id` | `T<n>`, unique |
| `theorem` | the qualified name of the symbol in `PREFIX-formal/` (a Lean name, or for a Rocq model `<Root>.<path>.<name>`) |
| `module` | the file of the model that declares it (a `.lean` file, or `theories/….v` of a Rocq model), relative to `PREFIX-formal/`. A promotion of the model reopens rows by module and rewrites this cell (`cleanroom-sl/references/barrier.md`); rule C-V1 checks it |
| `grade` | `thm`, `def` or `assumed` |
| `kind` | `K1` to `K6` (`model-acsl-sl/references/obligation-kinds.md`) |
| `unit` | the translation unit, relative to `DIR/`; `-` for `K6` |
| `status` | `OPEN`, or a terminal status of the table below |
| `tcb` | the ids of `tcb.tsv` the row relies on, space-separated, or `-` |
| `phi` | Gate Φ: `-`, `CHECKED` (the mechanical half passed) or `ACCEPTED` (a human confirmed; only when `H5` is `DECIDED`) |
| `evidence` | a path: the recipe log of the proof, the entry of `PREFIX-found-issues.md`, the report under `PREFIX-acsl/bugs-to-report/`, or the document for `OUT-OF-PLANE`. For an `OPEN` row: `-`, or the gap document that opened it |

| Status | Meaning | Allowed for |
|---|---|---|
| `PROVEN` | WP-green on the pristine C, Gate Φ at least `CHECKED` | grade `thm` |
| `CONFORMS` | the C matches a definition; Lean proved nothing | grade `def` |
| `ASSUMED` | a named assumption, never proved of the C | grade `assumed`, kind `K3` |
| `VIOLATION` | the code breaks the property; reported in `PREFIX-found-issues.md` | grades `thm`, `def` |
| `TOOL-LIMIT` | a true goal the tool cannot prove: a filed bug with a reproducer, or a ceiling that passed `no_ceiling_gate.py` | grades `thm`, `def` |
| `OUT-OF-PLANE` | not a WP goal | kind `K6` |

A Timeout is unfinished work: the row stays `OPEN`. The status words are not
CEM verdicts and never appear in a CC report.

**What must have a row.** Every name that `PREFIX-formal/README.md` grades
`[thm]` or `[assumed]` and that the model declares has at least one row, with
that grade: the helper lemmas the README does not grade need none. A theorem
about the model alone (a count, a non-vacuity theorem) gets a `K6` row,
`OUT-OF-PLANE`, whose evidence says so; no graded theorem is left out
silently. A `[def]` gets its row when a unit is checked against it. A row of
grade `thm` or `assumed` names a property the README grades so, and a row
whose name the README grades carries that grade. Rule C-V6 checks all of
this; a README it cannot read fails it. It reads the README this way: a
grade tag is `[thm]`, `[def]` or `[assumed]`, in a code span or not; a name
is a code span that holds one Lean name; in a list item, paragraph or table
cell that starts with a tag, a tag grades the names up to the next tag; in
one that starts with a name, a tag grades the names since the previous tag.
A graded `[thm]` name counts when a `theorem` or `lemma` of the model has
its last component, an `[assumed]` name when a declaration or a structure
field has; two names are the same when one is the other or ends with `.` and
the other.

**The catalogue is the record of enforcement.** The evaluation, Gate Φ and
DONE read `catalogue.tsv`, never `verdicts.tsv`: a function that is
`VERIFIED` in `verdicts.tsv` and bears no catalogue id proves nothing the
evaluation can cite. The coordinator updates the catalogue row in the cycle
in which a verdict that concerns it lands (`status`, `tcb`, `phi`,
`evidence`), and writes the row's id in the `SA#` cell of the verdict row.

### D.2 `PREFIX-acsl/tcb.tsv` and `verdicts.tsv`

`tcb.tsv`: tab-separated, this header, one row per trusted item.

```
id	kind	statement	where_used	reducibility
```

`id` is unique and has no space. `kind` is `idealization`, `stub`, `frame`,
`concurrency` or `other`. `reducibility` is `LOOP-DISCHARGEABLE` (the loop
can prove or remove it: unfinished work), `HARD` (reducible with bounded
engineering) or `IRREDUCIBLE` (an idealization of the model, or a property
of the environment).

`verdicts.tsv` keeps the schema the common tools pin (`unit`, `SA#`,
`function`, `verdict`, `goals`, `notes`). Under `cc` the `SA#` cell holds
the catalogue ids the row bears, separated by `/` (`T3/T7`), or `-`: no
other id (rule C-V7). It is the working ledger of the Frama-C loop, per
function; the record is the catalogue.

The overlay may also keep prose notes; they are not ledgers and no CC report
cites them as evidence.

## Appendix E — `model-acsl-sl/references/obligation-kinds.md`

*Note, 2026-12-15.* The table is language-neutral since the Rocq model
([`proove-with-rocq.md`](proove-with-rocq.md) §5.1, §5.2): its first column
is the model side, and the model side of each kind, in the model's
language, is in `model-acsl-sl/references/model-lean.md` or
`references/model-rocq.md` (the Rocq form of each kind, the reading
checklist of a Rocq statement, and the canary cases in Rocq). The clause
comment is `model: <qualified name>`; the former `lean:` is still read.

| Kind | Model side | ACSL side |
|---|---|---|
| K1 | a clean functional property | an `axiomatic` mirroring the model's definition and `ensures \result == spec` |
| K2 | a state machine and its invariants | a ghost mirror of the state and step function (macsl); the invariants proved over reachable ghost states. A ghost update the C does not force proves nothing about the C (the ghost-fiat trap) |
| K3 | an abstract field the model assumes | an opaque stub contract, with a frame, on the external primitive that assumes the field; each assumed clause is a named row of `tcb.tsv` |
| K4 | a rejection or non-flow fact | `assigns` and frame clauses |
| K5 | a configuration fact | only the production configuration is verified |
| K6 | an architectural fact, or a theorem about the model alone (a count, a non-vacuity theorem) | not a WP goal: the row is `OUT-OF-PLANE`, with a document as evidence |

Only a `[thm]` property can be `PROVEN`; a `[def]` is at most `CONFORMS`; an
`[assumed]` field is `ASSUMED`, never proved of the C.

## Appendix F — `time-loop/references/cc-cycle.md`

Under `driver: cc` this file is read first; where it differs from the
`time-loop` skill, it wins. `XXX` is the source directory, `XXX-analysis`
the prefix, and `S` stands for `--dir=<subdir>` when the campaign has a
scope.

### F.1 The mission

The loop drives `/cc` until the deadline. The mission question is fixed:
**"What can be done with regards to the CC at EAL7?"** Every goal sits in
exactly one of three terminal statuses: proved or PASS; a documented gap (a
reported violation, or an INCONCLUSIVE with its named reason); or an
enumerated item for the human. There is no fourth status, and reaching one
of these for every current goal is not a stop: it fires stage 3. **The
deadline is the only stop.**

### F.2 The cycle

The state file holds, beside the lines of the skill, a line `stage=<0|1|2|3>`,
rewritten when the stage changes, and, once it happened, a line
`stage2-fired=<n>`, the cycle of the budget-fired evaluation.

- **Stage 0: the cleanroom.** Run `/cc XXX XXX-analysis --to=model S` while
  the model is `none` (`bin/cc-lint.sh --state`). A cycle that starts a
  code-blind session does not wait for it beyond its time box: the next
  cycle collects it (*Holds and waits*). When the first model exists, run
  **one readiness pass**, `/cc XXX XXX-analysis --from=evaluate
  --readiness-only S`: it needs no overlay, its gap register ranks stage 1,
  and a short budget then always leaves a readiness report. Later, run `/cc
  XXX XXX-analysis --from=extract --to=model S` whenever an open gap
  document addressed to `cleanroom-sl` is due: it is the model-change
  transaction of `cleanroom-sl/references/barrier.md`, the only way the
  loop changes the model. With an adopted model there is no stage 0.
- **Stage 1: drive the enforcement to its DONE.** One targeted `/cc XXX
  XXX-analysis --from=enforce --to=enforce S` continue cycle at a time, as a
  sub-agent, until the DONE of `model-acsl-monitoring`, which is an exit
  status and not a statement of the agent. On re-entry from stage 3, stage 1
  is a regression pass plus whatever stage 3 unblocked.
- **Stage 2: the evaluation.** Run `/cc XXX XXX-analysis --from=evaluate S`
  to drive `cc7-sl` to its disposition: the roll-up, computed by
  `bin/cc-lint.sh --rollup`, never declared. It fires at that DONE, **or
  once, when a quarter of the budget is left** (`deadline - now <= (deadline
  - start) / 4` and there is no `stage2-fired=` line): unproven properties
  are then absent evidence, and the run still ends with an ETR. After the
  budget-fired stage 2 the loop writes the line, returns to stage 1, and
  runs stage 2 again at DONE.
- **Stage 3: disposition, act, recur.** In order:
  1. Re-ask the mission question and enumerate the current answer as levers,
     each tagged with its owner: loop-permitted; blocked by design, for the
     human; research or tooling; outward.
  2. Perform the loop-permitted levers now, highest value first: have the
     developer of record write a missing CC-form document that a gap names
     (`cc7-sl/references/report-format.md`; the coordinator does not write
     it), strengthen and prove a fix, run a search that was not run, draft
     the description of a fix, retry a tool ceiling when the toolchain
     changed. Such a document is evidence, never a source of intent.
  3. When the pick is unclear after the rigor rule, record an `O#` row and
     take the next lever.
  4. Record the outward levers as `O#` rows. They do not block.
  5. Return to stage 0 if a gap addressed to `cleanroom-sl` is due,
     otherwise to stage 1.
- **The stages do not blend.** The actors of stage 2 stay barriered from the
  overlay; in particular the ST author never reads `XXX-analysis-acsl/`.

### F.3 Standing rules

| Rule | Statement |
|---|---|
| The rigor rule | At a fork, take the more rigorous branch in place of the human: prove over postulate, the full boundary over a narrowed one, discharge over trust, perform over defer, strengthen over accept, recur over rest. A new trust-adding axiom is never taken by the loop. Each fork so decided is an `L#` row |
| Trusted-base minimisation | Every row of `XXX-analysis-acsl/tcb.tsv` is a reduction target until shown irreducible. Before any cycle is called a no-op, a fresh sub-agent enumerates the trusted base and tags each item; every `LOOP-DISCHARGEABLE` item is unfinished work |
| The reducing branch is pre-authorised | When a fork has a branch that shrinks the trusted base without weakening a guarantee, the loop takes it. If the branch needs an act the loop cannot perform, the loop prepares it fully, drives it to the external blocker, and reports the blocker; it does not present "accept the gap" as an equal choice. If the branch is a change of the model, it goes through stage 0 |
| The author is never the judge | The coordinator never issues a verdict reserved to a disjoint actor, and no agent issues what is reserved to the human: an exemption, a "beyond High" rating, a tool ceiling accepted as final, a `human:` approval, a `DECIDED` status, a signature |
| Pacing | Tight cycles while a cycle yields an artifact, a discharge or a regression. A cycle is a genuine no-op only when a fresh enumeration shows no `LOOP-DISCHARGEABLE` item and nothing else changed; the loop then drops to a scheduled regression watch, reported as such and never as "done" |

**Gates re-checked every cycle**, each by a command:

- the barrier record matches the files and shows no breach, for a model of
  record: `bin/cc-lint.sh --barrier XXX-analysis` and `bin/cc-lint.sh
  --audit XXX-analysis`. A failure is handled as phase 0 of `/cc` does:
  restore, rebuild, or `BARRIER-HOLD`;
- the records follow the work: `bin/cc-lint.sh --state XXX-analysis`
  prints `profile: consistent` and, once `XXX-analysis-acsl/` exists,
  `overlay: XXX-analysis-acsl consistent`. An `INCONSISTENT` line is
  repaired before any other work of the cycle: a `toe.json` key that is
  `null` or is not the computed value (`overlay_dir`, `tool_identity`,
  `oracles.wp`, `cleanroom`, `corpus_missing`) is set; a `[thm]` or
  `[assumed]` property of the model without a catalogue row gets one; a
  verdict of `verdicts.tsv` is carried into the catalogue rows it concerns.
  `bin/cc-lint.sh --overlay XXX-analysis-acsl --model XXX-analysis-formal`
  gives the lines; of its failures only `C-V5 catalogue T<n>: OPEN` is
  unfinished work, every other one is an inconsistency
  (`model-acsl-monitoring`, *The record of enforcement*);
- the overlay is faithful to the pristine tree: `bin/cc-baseline-verify.sh
  XXX-analysis`;
- the push guard is in place: `bin/cc-pre-push.sh --check`;
- once `XXX-analysis-cc7/READINESS.md` exists, and not before:
  `bin/cc-lint.sh XXX-analysis-cc7`, whose rule C-C12 keeps the ETR's table
  equal to the computed roll-up;
- no trust enters silently and nothing regresses silently:
  `bin/cc-lint.sh --delta XXX-analysis` exits 0. A stub or frame assumption
  of a newly enforced unit is named by an `L#` or `O#` row; an idealization
  by its `H3.<n>` row; a row that left `PROVEN` or `CONFORMS`, or a
  component that left `PASS`, by the `O#` row of a promotion, by a gap
  document, or by the row of a decision that went stale. An `UNNAMED` line
  is a regression and is worked first.

**The coordinator refuses the ways the loop itself goes wrong**: reporting
done while a nameable action remains; relabelling unfinished work as an
exemption; issuing a verdict reserved to a disjoint actor; letting an axiom
enter the base silently; letting a stage-2 actor read the proof layer;
asking the human what the rigor rule can decide; resting at a disposition
while budget remains. A hold is not a rest: it is a state the loop reports
and keeps checking.

### F.4 The checkpoint and the push policy

This file is the home of the push policy: **nothing is pushed or published
without a recorded human decision.**

**The checkpoint.** At every cycle boundary the loop runs `git add` and `git
commit` in the project's repository, with the rules of the skill (never
stage solver caches; never clobber a committed artifact). The local commit
is the crash-safe checkpoint: crash recovery reads the local repository and
needs no remote. The subject of a checkpoint commit is exactly `cc: cycle
<n>`; what the cycle did goes in the body and in the state file, so that no
finding is carried by a subject line.

**The policy.** The loop runs `git push` only when row `H6` of
`XXX-analysis-cc7/DECISIONS.md` is `DECIDED` with the outcome `push`, which
only a human writes, and the guard is `EFFECTIVE`. Otherwise it never
pushes, whether or not a remote is configured. The repository holds
`XXX-analysis-found-issues.md` and an ETR that can state an exploitable
vulnerability; the loop cannot tell a private remote from a public one, so
the choice is the human's. Every other outward act (disclosing a finding,
landing a fix, merging a pull request) is decision `H7`: prepared, recorded
as an `O#` row, not performed.

**The guard.** The skill says in several places that invoking `/time-loop`
is a standing request to push, and an agent may weigh that text over this
file. So git itself refuses, through `bin/cc-pre-push.sh`. `ROOT` is the
absolute path of the project root and `HOOKS` is `$(git rev-parse
--path-format=absolute --git-common-dir)/hooks`, the one hooks directory
that the main work tree and every linked worktree share.

- *`--hook ROOT`*, the form the hook calls: it exits 0 only if at least one
  `*-cc7/DECISIONS.md` exists in `ROOT` and, in each, row `H6` has status
  `DECIDED` and an outcome that starts with `push`. Otherwise it prints one
  line on stderr that names the row to decide and exits 1, and git aborts
  the push. A push from a linked worktree is judged on the campaign's own
  `DECISIONS.md`, not on the worktree's checkout.
- *`--install`*, run from the project root: when `git rev-parse
  --show-toplevel` is not the project root (no repository, or the directory
  lies inside another one), it changes nothing, prints `push-guard:
  NO-REPOSITORY` and exits 0. Otherwise, when the directory git reads hooks
  from (`git rev-parse --git-path hooks`, made absolute) is not `HOOKS`,
  because a global or system `core.hooksPath` is set, it sets
  `core.hooksPath` to `HOOKS`, an absolute path, in the repository's own
  configuration, which overrides the other for this repository only, and
  says so. A relative value would not resolve in a linked worktree, and a
  push from one would go through. It then writes `HOOKS/pre-push`,
  executable, with `ROOT` in single quotes (a root that holds a quote or a
  newline is refused, exit 1):

  ```
  #!/bin/sh
  # cc push guard
  'ROOT/bin/cc-pre-push.sh' --hook 'ROOT' </dev/null || exit 1
  h=$(dirname "$0")/pre-push.chained
  [ -x "$h" ] && exec "$h" "$@"
  exit 0
  ```

  A `pre-push` hook that is already there and is not this one (written by
  `git lfs install`, or copied from a template directory) is first renamed
  `pre-push.chained`: it still runs, after the guard, with the same
  arguments and input. If `pre-push.chained` exists as well, nothing is
  changed and the script exits 1. Installing twice changes nothing.
- *`--check`*: it prints `push-guard: EFFECTIVE` and exits 0 when the
  directory git reads hooks from is `HOOKS` and `HOOKS/pre-push` is
  executable and holds the guard line with the current `ROOT`; otherwise it
  prints `push-guard: INEFFECTIVE (<why>)` and exits 1. Without a
  repository of its own it prints `push-guard: NO-REPOSITORY` and exits 0.
  A project that was moved is `INEFFECTIVE` until `--install` runs again.
  Until then, when
  `core.hooksPath` had been set, it names a directory that no longer exists
  and git runs no hook at all (tested); otherwise the old hook fails and
  git refuses the push.

`auto-wp.py --driver cc` installs the guard when it creates the repository;
phase 0 of `/cc` installs and checks it at every run. A guard that is not
`EFFECTIVE` stops no stage: the loop commits, does not push even under
`H6`, and names the fact first in every handoff note. No agent uses `git
push --no-verify` or `git -c core.hooksPath=…`, which git cannot refuse.

`H6` is read from the working tree, so the guard stops a push made by
mistake, not an agent that edits the row. The handoff note therefore lists
row `H6` whenever it is `DECIDED`, and every `human:` row on record.

**Consequences.** A lost disk loses the campaign since the last push. The
number of unpushed commits (`git rev-list --count @{upstream}..HEAD`, or `no
upstream`) is reported in `XXX.md` and in the `cycle <n>:` line of the state
file, not in a report of `XXX-analysis-cc7/`: a pass that changes nothing
must write nothing there. Once `H6` is `DECIDED` with `push`, the next cycle
boundary pushes all accumulated commits (rebase before push) and the
per-cycle push resumes. A human can decide `H6` before the first run, for a
private remote, by writing the row.

**The deadline.** At the deadline the loop hands off: it issues the roll-up
at its computed verdict (running the evaluation once more if a record
changed since the last one), lists the items for the human, says which
levers and sessions are in flight and whether a hold stands, writes
`XXX.md`, and recommends the next command. It never describes the deadline
as "converged".

### F.5 Holds and waits

The loop never stops before the deadline, but it can hold or wait.

**Holds.** When `/cc` ends at a hold state, the loop goes on with every
stage the hold does not block. The hold table of the `/cc` command says
which phases each reason blocks; stage 0 is the phases `extract` and
`model`, the readiness pass and stage 2 are `evaluate`, stage 1 is
`enforce`. Several holds can stand at once (`hold` in `toe.json`), and a
stage is blocked when any of them blocks it. A failed model change, a
`PHASE-INCOMPLETE` end and an ineffective push guard are not holds.

**The human review of the intent.** `XXX-analysis-architecture.md` is read
and approved by a person before any model is built from it: without a
`human:` row of `XXX-analysis-barrier.tsv` for the digest the file has now,
`/cc` ends at `BARRIER-HOLD`, `intent-unreviewed`, whoever wrote the text
(the `/cc` command, phase 1, step 5). Stage 0 therefore always holds once,
after the first architecture is written, and holds again when that text
changes; with no model yet, every stage is blocked and the loop runs idle
cycles until the row is there. No cycle writes that row, and no cycle works
around it (*Standing rules*, "The author is never the judge": a `human:`
approval is reserved to the human).

- **The loop prepares the review.** In the cycle that finds the hold, `/cc`
  starts one intent review of the waiting text
  (`bin/cc-actor.sh start intent-reviewer XXX-analysis`), a code-blind
  session on a Fable-class model (`CC_REVIEW_MODEL`, default
  `claude-fable-5-2`), and the next cycle collects it to
  `XXX-analysis-cc7/repro/intent-review-<actor>.md`. One review per text,
  never retried by the loop. The review is encouraged, not required: when
  it cannot be started, or ends `DEAD` or `NOT-HELD`, the hold is the same
  and nothing else follows: no incident, no second hold.
- **The handoff names what to read.** The handoff note `XXX.md` of the
  first idle cycle, and of the cycle in which the review arrives, gives:
  `XXX-analysis-architecture.md` and its sha256; the `ROW` line printed by
  `bin/cc-lint.sh --barrier XXX-analysis`, to append to
  `XXX-analysis-barrier.tsv` with the person's name and the date; the path
  of the intent review and the model that wrote it, or the sentence that
  none is available; and row `H2` of `DECISIONS.md`, to set to `DECIDED`.
- **A candidate of a model change waits the same way, without a hold.**
  `XXX-analysis-architecture.next.md` is not promoted and no Author B is
  started on it before a `human:` row approves its digest; its review is
  started with `--candidate`; the gap carries `**Waiting:**
  intent-unreviewed <inputs>`, the handoff lists the same four items, and
  stages 1 to 3 continue on the model of record. Each cycle of stage 0
  runs the candidate gate again and resumes the transaction when it
  passes.

**Waits.** A code-blind session runs in the background for up to hours. It
blocks only the phase that needs its product: while Author B updates a
model, stages 1 to 3 continue on the model of record.

When nothing is still driven, or what is driven has become a genuine no-op,
the loop runs **idle cycles**:

- An idle cycle runs phase 0 of `/cc` for the blocked or waiting stage and
  nothing else: it collects a session that ended and re-runs the failed
  gates and checks. If a product arrived or a hold lifted, the loop resumes
  normal cycles at once.
- Otherwise it appends `cycle <n>: hold=<state>:<reason>` or `cycle <n>:
  wait=<actor>` to the state file. On the first idle cycle of a hold, and
  when its reasons change, it writes `XXX.md` as a handoff note that names
  the hold and what a human must supply, and commits. Other idle cycles
  commit nothing.
- **Cadence.** Idle cycles are paced as the skill paces a regression watch.
  Under OpenCode the external watchdog keeps its cadence (`--interval 480`,
  `--idle 600`, so a wake about every 16 minutes), and an idle cycle must
  last at least the watchdog's `--min-runtime` (60 s), waiting out the
  remainder: a shorter run is taken for a broken session and ends the
  re-firing. A code-blind session is in a process group of its own, so
  neither the watchdog nor the end of a wake ends it.
- A hold is never a stop. `ScheduleWakeup({ stop: true })`, or the
  watchdog's stop file, is still reached only at the deadline or on an
  explicit request of the user. A hold that stands at the deadline is
  stated first in the handoff; a session still running then is named with
  its launch record, and the next `/cc` collects it.

### F.6 Departures from the reference time-loop

The cycle, the mission question, the rigor rule, the trusted-base mandate,
the pre-authorised reducing branch, the pacing rule and the deadline handoff
are those of the time-loop that drove the reference EAL7 evaluations. The
driver departs from it in thirteen places.

| # | Reference | Under `cc` | Why |
|---|---|---|---|
| 1 | invoked with the name of a base-loop skill | invoked with the source directory | one form of `/time-loop` in a generated project; the driver fixes the base loop, so the name carries no information |
| 2 | no cleanroom stage | stage 0 | a generated project starts from C alone |
| 3 | the follow-on is read from a `follow_on` object in the base loop's registry | it is a row of the driver table | the registry schema of the templates does not allow that property, and one driver has one follow-on |
| 4 | the loop may adopt a model refinement itself | a model change enters through the outline or the intent and a new Author B | otherwise the first refinement, made by a loop that has read the C and the proofs, ends the code-blindness that gives the model its value |
| 5 | an unclear fork is ruled by a second model | it is an `O#` row for the human; the loop goes on with the next lever | a generated project may run on a harness with one model; a ruling by the same model is not disjoint |
| 6 | exemptions go to a cross-provider attestor or the human | to the human only | the reference run had no attestor configured either, and its skill forbids falling back on the same provider |
| 7 | each invocation has its own budget | the stored deadline is kept; after it, the loop hands off and stops | the watchdog and the tests of the templates depend on a fixed deadline. After the deadline the same campaign continues with `/cc XXX XXX-analysis`, which is resumable and has no budget; `--fresh` starts over |
| 8 | the human commits | the loop commits locally every cycle and pushes only under `H6` | the local commit is the crash-safe checkpoint, and the project's repository holds only the campaign. Nothing leaves the machine, which is the point of the reference rule |
| 9 | state in the skill directory, wake-ups by the harness only | the templates' state file, heartbeat and watchdog | they exist, are tested, and work on every supported harness |
| 10 | never stop and never ask: resting while budget remains is one of its named failures | the loop may hold before the deadline, on the barrier and on a failed preflight check, and wait for a code-blind session | the reference started from an existing model and a working toolchain. A generated project can lack an intent, the corpus or the patched tool, and only a human can supply them; going on without them would break the barrier or produce verdicts with no authority |
| 11 | the evaluation follows the DONE of the base loop | a readiness pass right after the first model, and the evaluation at DONE or when a quarter of the budget is left | the reference loop ran on an overlay that already existed. From C alone, a budgeted run could spend everything in stage 1 and end without any report |
| 12 | first standing gate: monotone coverage, the verdict ledger never regresses across cycles | a regression must be named (the last of the gates re-checked every cycle); it is not forbidden | a model change must reopen proved rows, and a stale decision must bring back a cap: both lower the counts, rightly. An unexplained regression is still caught and worked first |
| 13 | no scope flag (the templates' `--dir` only narrows the loop's working set of an existing campaign) | `--dir` is the campaign's scope: forwarded to `/cc`, recorded on the first run, an error if it later differs | EAL7 needs a small TOE, and the scope decides the outline, the boundary and the catalogue; a filter that the base command does not know would leave them on the whole tree |

### F.7 Clauses of the `time-loop` skill that read differently

| Clause of the existing text | Reading under `cc` |
|---|---|
| "the loop ends only at the true terminus … and pauses at the deadline" (description, **Stop** bullet) | the true terminus is never declared: every goal in a terminal status is the stage-3 cycle point. The deadline is the only stop |
| a re-run keeps the original deadline; after it, the terminus step and stop; a new budget needs `--fresh` | unchanged. The terminus step is the deadline handoff. `--fresh` is forwarded to `/cc` and restarts the chain; to continue without a budget, run `/cc` |
| the three terminal statuses PROVEN, VIOLATION, BUG IN FRAMA-C | the three statuses of *The mission*; in the catalogue, every status but `OPEN` |
| the value order (finding-bearing class C, rigor completion, out-of-plane) | 1. regressions of the gates; 2. open gap documents; 3. `OPEN` catalogue rows, `[thm]` first; 4. `LOOP-DISCHARGEABLE` rows of `tcb.tsv`; 5. non-PASS work units, tier 1 then tier 2; tier 3 is recorded, not worked |
| residue classes A, B, C | A: `TOOL-LIMIT` rows, retried only when the toolchain changed. B: rows that wait for an `H#` or `O#` item, and `HARD` or `IRREDUCIBLE` trusted items. C: `OPEN` rows and `LOOP-DISCHARGEABLE` items, the only class the budget is spent on |
| ranking by `RS#` and risk level | the "ranked item" row of the driver table |
| Gate T, the pre-stop checklist | run at the deadline handoff only: the local commit is made, the four lint modes are run and their results recorded, the roll-up is the computed one, `SOFT-RESIDUAL.md` is current. It never justifies stopping earlier |
| `ScheduleWakeup({ stop: true })` is reachable only three ways | way (a), the true terminus, never applies. The deadline and an explicit request of the user remain. A hold is not a stop |
| the 120-second wake and the idle watchdog, armed every cycle | unchanged; under OpenCode an idle cycle lasts at least the watchdog's minimum run time (*Holds and waits*) |
| the Monitor's feedback packet, emitted on a verdict delta | none. A finding returns as a gap document; no proof internals reach the code-blind actors |
| Gate R, report and ledger reconciliation, "mandatory before every push" | before every commit, once `XXX-analysis-cc7/READINESS.md` exists: `bin/cc-lint.sh XXX-analysis-cc7`, rule C-C12 |
| Gate ND, non-destruction, "mandatory before every push" | before every commit; "do NOT push" reads "do not commit" |
| "invoking `/time-loop` is the user's standing request to commit and push to `origin` at every cycle boundary"; a cycle without a pushed commit is "a loop-behaviour bug" | commit every cycle, idle cycles excepted; a cycle without a local commit is the bug. Push only under `H6` and an effective guard; never `--no-verify` |
| "Keep the risk study code-blind: if no fresh isolated study actor can be created, require an independently prepared report" (OpenCode) | the code-blind actors are started as `cleanroom-sl/references/barrier.md` says, on every harness, never as sub-agents; with no such session the result is `BARRIER-HOLD`. The verifier of stage 1 may run inline, as that text allows |
| the sign-off stays pending for the Authorizing Official | the human signs `SOFT-RESIDUAL.md`; the loop reports `LOOP-DONE` or not, and `SIGNED` or not |
| `--dir` is a scope filter that is not forwarded to the base command | it is forwarded to `/cc`, which records it, and it still filters the loop's own working set |
| `--linux`, `--full-tu` are forwarded | refused with a message: `/cc` has no such profile |
| the crosswalk generated at campaign close | skipped: a `cc` campaign has no study report |
| the final report in `XXX.md` | `XXX.md` is always a handoff note; the report is the ETR |

## Appendix G — `cc-eal7/references/dependencies-eal7.tsv`

The 47 edges, with each dependency replaced by the component of the same
family that EAL7 includes. `dependencies-eal7.tsv` has one row per edge;
`eal7-package.md` shows this table.

| Component | Depends on (as included in EAL7) |
|---|---|
| ASE_INT.1, ASE_SPD.1, ASE_ECD.1 | — |
| ASE_CCL.1 | ASE_INT.1, ASE_ECD.1, ASE_REQ.2 |
| ASE_OBJ.2 | ASE_SPD.1 |
| ASE_REQ.2 | ASE_OBJ.2, ASE_ECD.1 |
| ASE_TSS.1 | ASE_INT.1, ASE_REQ.2, ADV_FSP.6 |
| ADV_ARC.1 | ADV_FSP.6, ADV_TDS.6 |
| ADV_FSP.6 | ADV_TDS.6, ADV_IMP.2 |
| ADV_IMP.2 | ADV_TDS.6, ALC_TAT.3, ALC_CMC.5 |
| ADV_INT.3 | ADV_IMP.2, ADV_TDS.6, ALC_TAT.3 |
| ADV_SPM.1 | ASE_OBJ.2, ASE_REQ.2, ADV_FSP.6 |
| ADV_TDS.6 | ADV_FSP.6 |
| AGD_OPE.1 | ADV_FSP.6 |
| AGD_PRE.1 | — |
| ALC_CMC.5 | ALC_CMS.5, ALC_DVS.2, ALC_LCD.2 |
| ALC_CMS.5, ALC_DEL.1, ALC_DVS.2, ALC_LCD.2 | — |
| ALC_TAT.3 | ADV_IMP.2 |
| ATE_COV.3 | ADV_FSP.6, ATE_FUN.2 |
| ATE_DPT.4 | ADV_ARC.1, ADV_TDS.6, ADV_IMP.2, ATE_FUN.2 |
| ATE_FUN.2 | ATE_COV.3 |
| ATE_IND.3 | ADV_FSP.6, AGD_OPE.1, AGD_PRE.1, ATE_COV.3, ATE_FUN.2 |
| AVA_VAN.5 | ADV_ARC.1, ADV_FSP.6, ADV_TDS.6, ADV_IMP.2, AGD_OPE.1, AGD_PRE.1, ATE_DPT.4 |

## Appendix H — `cc-eal7/references/derived-methods.md`

### H.1 Opening

The file starts with this sentence, in these words: **"These methods are the
driver's own and no scheme has approved them: the CEM refers to the scheme
for these sub-activities, and this process has no scheme."** Residual
`R-DERIVED` says the same in every report.

### H.2 The pattern

One method per derived work unit, with these fields; this is the first:

```
### ADV_FSP.6.1C
Element: the functional specification represents the whole TSF.
Modelled on: CEM work unit ADV_FSP.5-1, which examines the same requirement
  one level below.
Input: evidence/ADV/ADV_FSP.md (the TSFI home lines); the design
  decomposition staged for ADV_TDS.6; the boundary of toe.json.
Procedure:
  1. List the parts of the TSF inside the boundary, from the design.
  2. For each part, find a TSFI that reaches it, or a stated reason why it
     has no interface.
  3. Re-run the oracle that lists the entry points of the built TOE
     (exported symbols, registered handlers) and check that each one is
     under a TSFI.
PASS: every part maps to a TSFI or has a reason the evaluator accepts, and
  no entry point lies outside the TSFI list.
FAIL: the specification was examined and a part of the TSF or an entry
  point is not represented.
INCONCLUSIVE: the functional specification or the design is absent.
Plane: DOC, with the re-run of step 3 cited.
```

## Appendix I — `cc7-sl/references/skeleton/CANARIES.md`

### I.1 The skeleton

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

### I.2 Edits that must fail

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
| C-C5 | a row with verdict `PARTIAL`; a `PASS` row with plane `-`; a row of plane `LEAN`, the former name of `MODEL` (the note of 2026-12-15 in B.3), while `toe.json` has `oracles.model` |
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
| C-C0 | in `toe.json`: `overlay_dir` set to `null`; `tool_identity` set to `null`; `oracles.wp` emptied |
| C-V6 | the catalogue row of `Toy.crcOracle`, graded `[assumed]`, removed; `Toy.crcSpec` graded `[thm]` in the model's `README.md` while its row has grade `def` |
| C-V7 | a `VERIFIED` row appended to `verdicts.tsv` whose `SA#` is `SA1` |
| C-V8 | `overlay_dir` set to `null` in `toe.json` (the overlay mode) |

### I.3 Edits that must stay green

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

### I.3b The Rocq twin

*Note, 2026-12-15* ([`proove-with-rocq.md`](proove-with-rocq.md) §7.3; the
text of record is the skeleton's `CANARIES.md`, *The Rocq twin*). The
skeleton keeps its Lean tree; `rocq/` holds the Rocq form of the model and
of what names it: `config/auto-wp.json` with `model_language` `rocq`;
`toy-analysis-formal/` with `_RocqProject` (`-Q theories ToyModel`),
`theories/Checksum.v` (`crcOracle` a `Parameter`, the idealization I1,
`accept_sound` closed by `Qed`, the non-vacuity theorem
`crcOracle_inhabited`), `README.md`, `IDEALIZATIONS.md`, `AUDIT.md`; the
catalogue, whose cells read `ToyModel.Checksum.accept_sound` and
`theories/Checksum.v`; `toe.json` with `model_language`,
`model_tool_identity` and `oracles.model`; `repro/model-identity.txt`; the
row, record and re-run of ADV_SPM.1 (the output of `bin/cc-model-check.sh`
on this model in a workshop); and the barrier logs and audit body whose
digests follow the model. A copy of the skeleton with the Lean model
removed and `rocq/` laid over it passes every mode. No Rocq build is run by
the level-1 tests.

| Rule | Edit that must fail (on the Rocq twin) |
|---|---|
| C-V1 | the declaration of `accept_sound` inside a `(* *)` comment; the same inside a comment that holds a string with `*)`; the `theorem` cell set to `Checksum.accept_sound`, which does not start with the module's name |
| C-V6 | the row of `crcOracle`, graded `[assumed]`, removed; `accept_sound` stated with `Definition` while graded `[thm]` |
| C-C0 | `model_language` set to `lean` in `toe.json`; `oracles.model` emptied; `model_tool_identity` set to `null`; the Rocq tree under a manifest of `model_language` `lean`; a `_RocqProject` in the Lean tree |
| C-C10 | `repro/model-identity.txt` with two lines; a line that differs from `toe.json` |

Attested: one byte appended to `theories/Checksum.v` fails C-C0;
`Checksum.vo`, `Checksum.glob` and `.Checksum.aux` beside it stay green
(build products); a `stray.vo` with no source, or a `.Checksum.aux` at the
top of the model, fails C-C0. A `model-tool:` line of the author that names
another toolchain is a C-C10 warning only. In the Lean tree the same names
beside an `x.v` are files of the model, in its digest as before Rocq models
(the independent check of 2026-12-15 found the rule applied to Lean models
too; `test_T17_lean_digests_keep_build_product_names`).

### I.3a The copy with the former names

With the row of ADV_SPM.1 and its record set to plane `LEAN`, `oracles.model`
renamed `oracles.lean` and the two gap documents addressed to
`lean-acsl-monitoring`, every mode passes on a copy of the skeleton: a
campaign started before 2026-12-15 keeps its records when its linter is
updated (`test_T17_former_names_still_lint`).

### I.4 The attested and the adopted copy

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

### I.5 Fixture transcripts

Under `calls/`, in the neutral form, each with the result `--barrier-log`
must print for a stage made by the test: a `Write` whose content holds
`/--` and ` / ` (`HELD`); a call of `lean-lsp` with `--mcp lean-lsp`
(`HELD`) and without it (`NOT-HELD`, `mcp`); a call of `framac`
(`NOT-HELD`, `mcp`); a `Read` of a file under the project root (`NOT-HELD`,
`outside` and `leak`); a command `sed -e '/^import/d' A.lean` (`HELD`); a
command `cat ../x` where the file exists (`NOT-HELD`, `outside`); a command
with `curl` (`NOT-HELD`, `network`); a `Read` outside the stage marked
denied (`HELD`, `denied`); a call of `ListAgents` (`NOT-HELD`, `tool`); an
empty file (`UNVERIFIED`).

The two harness adapters are tested in step B on the captured transcripts
of `tests/fixtures/cc-actor/` (its README lists what each one shows): each
must reduce to calls, and with project root `/home/user/project` give
`leak project-path`; `screener-tools-list.jsonl`,
`author-tools-list.jsonl` and `confined.jsonl` give no other breach line
once the probe server is passed as `--mcp`; a `tool` line
for `ListAgents` in `screener-spec-row.jsonl` and `author-outside.jsonl`;
an `outside` line for the read in `unconfined.jsonl`; `denied` lines for
the refused calls.

*Note, 2026-12-15.* With `--model-language rocq`, as `collect` runs the log
of a Rocq model role ([`proove-with-rocq.md`](proove-with-rocq.md) §7.3,
added after the independent check): `rocq-compile.jsonl`, `rocq compile -Q
model/theories ToyModel model/theories/Checksum.v` (`HELD`); `coqc.jsonl`
(`NOT-HELD`, `tool Bash:coqc`); `lake-build.jsonl` (`NOT-HELD`, `tool
Bash:lake`); `lean-lsp.jsonl`, with or without `--mcp lean-lsp`
(`NOT-HELD`, `mcp lean-lsp`: a Rocq role has no server). Without the
option `rocq-compile.jsonl` is `NOT-HELD`, `tool Bash:rocq`.

