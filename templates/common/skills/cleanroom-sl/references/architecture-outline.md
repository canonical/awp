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

## `lint-findings.txt`

On a later attempt, after a rejection, the stage may hold `lint-findings.txt`:
the `FAIL C-B1` and `FAIL C-B2` lines the gate printed on the previous
attempt's text, computed by the launcher. They quote only words of that text.
Rewrite so that none of them occurs again. Three rejected attempts in a row
are the hold `intent-rejected`.

## Rules of `bin/cc-lint.sh --barrier PREFIX` on this file

| Check | Rule | Severity |
|---|---|---|
| C-B1 | The architecture has the six sections in order, and section 6 is not the line `Not stated in the documentation.` | FAIL |
| C-B2 | The architecture names no function of the outline. FAIL: a key of `fun` that contains an underscore and occurs as a whole word, case-sensitively; or any key immediately followed by `(`. WARN: any other key that occurs as a whole word, whatever the case. An algorithm named after what it computes (`crc32`, `AES`) and an English word (`open`) therefore only warn. The message quotes the matched word and its line number, nothing else of the outline | FAIL / WARN |

A heading matches when it starts with the pinned words. The other barrier
rules (C-B0, C-B3 to C-B7: the record, the approvals, the admissible sources,
the barrier logs) are in `barrier.md`.
