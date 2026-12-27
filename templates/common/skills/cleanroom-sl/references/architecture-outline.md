# The architectural intent `PREFIX-architecture.md`

The second input of the model: a prose document that says what the system
is for and which security properties it is meant to have. It must not
originate from the code. The intent author writes it from the staged files
only (`sources/<path>` in its stage, the admissible sources of intent), and
never opens a source file; a human may write it instead.

## The six sections

These headings, in this order; more sections may follow:

| Heading | Answers |
|---|---|
| `## 1. Purpose and roles` | what the system is for; who uses it, and in which roles (users, peers, administrators, other systems) |
| `## 2. Data model` | the information it handles: its kinds, its parts, which of it is sensitive |
| `## 3. Structure` | its parts and how they relate, as the documentation describes them (components, layers, protocols), not as files |
| `## 4. Identity and trust model` | who or what is trusted, how parties are identified, where the trust boundaries lie |
| `## 5. Lifecycle and state` | the states the system and its data go through, and the transitions between them |
| `## 6. Intended security properties` | what the system is meant to guarantee: confidentiality, integrity, authorization, availability properties, stated as intent |

## What the text leaves out

- **No file, function or struct name.** The model must not copy the shapes of
  the code. A component is named by what it does ("the frame checker"), not
  by its identifier. An algorithm may be named after what it computes
  (CRC32, AES).
- **No claim the sources do not make.** Every sentence comes from a staged
  source. A section the sources do not cover holds the one line:

  ```
  Not stated in the documentation.
  ```

  When section 6 holds that line, the sources state no security intent and
  the file is not an input of the model: the gate fails (C-B1) and the run
  holds until a human supplies documentation or writes the page.

## The identified lines

Four kinds of line give the components and the properties an identity, so
that a later step can check that each was formalised
(`design/more-proofs-4.md` §3.2); a campaign of depth format 2
(`barrier.md`, *The depth format*) has a fifth, the `A<n>` line. They follow the convention of `- I<n> —`
and `- SFR <id> —`: a list item, the id, an em dash (`—`) with a space on
each side. Prose may surround them, and every line still comes from a
staged source.

| Section | Line | Meaning |
|---|---|---|
| 3 | `- C<n> — <name>: <what it does>` | a component, as the documentation describes it, never a file |
| 3 | `- X<n> — C<m> — <name>: <use the sources make of it>; reference: <path under sources/> \| not supplied` | a protocol, standard, format or algorithm the sources say the component follows |
| 4 | `- A<n> — C<m> — <name>: <what the sources say the environment, the host or another mechanism does or guarantees>` | depth format 2 only: an assumption on the environment of component `C<m>`; zero lines is allowed |
| 5 | `- C<n> — state: <its states and the events that move it>` \| `none` \| `Not stated in the documentation.` | exactly one per component |
| 6 | `- P<n> — C<m> — safety \| liveness — <name>: <statement>` | one intended property |

For example:

```
## 3. Structure
- C1 — the frame checker: accepts a frame only when its checksum matches.
- C2 — the session layer: opens, uses and closes sessions with a peer.
- X1 — C2 — the session protocol: sessions follow it; reference: sources/doc/protocol.md

## 4. Identity and trust model
- A1 — C1 — the transport: the transport delivers no frame longer than 1500 bytes.
- A2 — C2 — the host file permissions: the host refuses an access its own permission bits refuse, before and whatever this system decides.

## 5. Lifecycle and state
- C1 — state: none
- C2 — state: a session is idle, open or closed; open moves idle to open, close moves open to closed.

## 6. Intended security properties
- P1 — C1 — safety — no corrupted frame: a frame whose checksum differs is never delivered.
- P2 — C2 — safety — closed stays closed: a closed session is never used again.
- P3 — C2 — liveness — progress: an open session eventually closes.
```

- **An id is never renumbered or reused.** `C<n>`, `X<n>`, `A<n>` and
  `P<n>` are numbered from 1, each kind on its own; a later text keeps the
  ids of the text it replaces.
- **The class of a component** is computed from its `state` line:
  `stateful` (a lifecycle), `stateless` (`none`) or `unspecified` (`Not
  stated in the documentation.`). It is not chosen by the model author.
- **The kind of a property** is on its line: `safety` (something bad never
  happens; the model proves it or says why not) or `liveness` (something
  good eventually happens; outside what the model proves). A statement of
  the form "never …" is `safety`. Like the class, the kind is not the model
  author's to choose: a property tagged `liveness` would leave the model's
  debt.
- **A reference.** When the sources say that a component follows a
  protocol, a standard, a format or an algorithm, an `X<n>` line names it
  and the use the project's own documentation makes of it. Its reference is
  the path, under `sources/`, of a document a person placed beside the
  campaign (under `PREFIX-intent/`, with a `human:` row for its digest), or
  `not supplied`. When the reference is staged, state the lifecycle and the
  properties it gives, for the use the project's documentation makes of
  it, each `P<n>` naming the reference as its source; never state a
  property of a reference that is not staged. No agent fetches a reference.
- **An assumption** (depth format 2). When the sources say what the
  environment, the host or another mechanism does or guarantees, and a
  component relies on it, an `A<n>` line of section 4 states it, from a
  source, saying no more than the source says. The model turns each `A<n>`
  line into a declared assumption and compares the two (`ABSTRACTIONS.tsv`,
  `model-authoring.md`); an `A<n>` line is approved with the text, and a
  changed `A<n>` line is a rebuild of the model, like a `C<n>`, `X<n>`,
  `P<n>` or `state` line. A format-1 campaign has no `A<n>` line.
  An `A<n>` line on a component whose state is `Not stated in the
  documentation.` needs a row of `ABSTRACTIONS.tsv` whose predicate or field
  is of the system layer, and that component gets no system: the model may
  not be able to give the row, and the build then waits for a person (the
  hold `model-blocked`). State such an assumption as prose of section 4, or
  state the component's state when a source gives it.

## A guarantee is a `P<n>` line

A sentence of sections 1 to 5 that bounds what the system grants or does
("only the owner may …", "a request is refused unless …", "at most …") is
restated as a `P<n>` line of section 6, when the sources state it: the model
proves the `P<n>` lines, and nothing else of the prose. A guarantee relative
to another mechanism ("this system refuses whatever the host's permissions
refuse, and more") names that mechanism's `A<n>` line in its statement, in a
format-2 campaign.

## Parts of the data

When the sources describe a datum by its parts (a permission set with its
bits, a request with its fields, a decision with its outcome and its
qualifiers), section 2 lists the parts and what each means, in the words of
the sources. The model keeps the parts the text lists; a datum the text
gives as one thing may be modelled as one thing.

## `lint-findings.txt`

On a later attempt, after a rejection, the stage may hold `lint-findings.txt`:
the `FAIL C-B1`, `FAIL C-B2` and `FAIL C-B8` lines the gate printed on the
previous attempt's text, computed by the launcher. They quote only words of that text.
Rewrite so that none of them occurs again. Three rejected attempts in a row
are the hold `intent-rejected`.

## Rules of `bin/cc-lint.sh --barrier PREFIX` on this file

| Check | Rule | Severity |
|---|---|---|
| C-B1 | The architecture has the six sections in order, and section 6 is not the line `Not stated in the documentation.` | FAIL |
| C-B2 | The architecture names no function of the outline. FAIL: a key of `fun` that contains an underscore and occurs as a whole word, case-sensitively; or any key immediately followed by `(`. WARN: any other key that occurs as a whole word, whatever the case. An algorithm named after what it computes (`crc32`, `AES`) and an English word (`open`) therefore only warn. The message quotes the matched word and its line number, nothing else of the outline | FAIL / WARN |

| C-B8 | The identified lines: the four kinds (the five kinds in depth format 2, with the `A<n>` lines of section 4, checked as the `X<n>` lines are) are well formed, each in its section; ids are unique; every `C<m>` a line names is a component of section 3; every component has exactly one `state` line; section 6 has at least one `P<n>`. **FAIL** exactly when the campaign has a depth format (`barrier.md`, *The depth format*), the text checked is the candidate `PREFIX-architecture.next.md` and its current text row names an intent author; otherwise **WARN** (`legacy text`): a text a person wrote, the architecture of record, or a legacy campaign. A WARN is written to no `lint-findings.txt` and counts toward no `rejected:<n>` | FAIL / WARN |
| C-B9 | A component whose state is `Not stated in the documentation.`; every component whose state is `none`; a `stateful` component that no `safety` property names; in depth format 2, an `A<n>` line on a component whose state is `Not stated in the documentation.` (the model must give it a row of `ABSTRACTIONS.tsv`, C-D12, and the component gets no system) | WARN |
| C-B10 | An `X<n>` line with `reference: not supplied`, or whose path is not in the current source list (`bin/cc-lint.sh --sources`) | WARN |

C-B9 and C-B10 have different remedies: a lifecycle or a property stated by
a source, and a document supplied by a person. A missing reference is shown
by C-B10 and by nothing else: it reaches no cap. `/cc` prints the C-B9 and
C-B10 lines at the end of phase 1, and `bin/cc-approve.sh PREFIX
intent-unreviewed` prints the C-B8 to C-B10 lines before it asks the person
to approve the text.

A heading matches when it starts with the pinned words. The other barrier
rules (C-B0, C-B3 to C-B7, C-B11: the record, the approvals, the admissible
sources, the barrier logs, a model change) are in `barrier.md`.
