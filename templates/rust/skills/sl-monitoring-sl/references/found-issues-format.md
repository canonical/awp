# The found-issues ledger: its format

Every campaign that finds defects keeps one findings ledger,
`PREFIX-found-issues.md` (C drivers) or `XXX-analysis-found-issues.md`
(the Rust time-loop): one consolidated file, updated in place, that records
each finding under a name that never changes, `FI-<n>`. This file states its
format. It extends the status legend of `frama-c-monitoring`
(`references/campaign-close.md`, *Status legend at the top of
`<prefix>-found-issues.md`*); it does not replace it.

## The file

```markdown
# toy: found issues

## Status legend

- **FINDING / `FI-<n>`**: a defect (a bug); one section per finding, numbered below.
- **latent**: a real but unreachable weakness; a CONFIRMED `FI-<n>` whose Status text says latent.
- **WITNESSED**: a discharged proof, proven safe, not a bug.
- **REVIEWED-CAREFUL**: safe by inspection, not a bug.
- **DISCHARGED-by-delegation**: safe because it calls a WITNESSED primitive, not a bug.
- **CANDIDATE**: an `FI-<n>` found, not yet confirmed or refuted.
- **CONFIRMED**: an `FI-<n>` shown on the code (a final status).
- **REFUTED**: an `FI-<n>` shown not to hold (a final status); its section stays.

## Index

| FI | status | where | first cycle | last cycle |
|---|---|---|---|---|
| FI-1 | CONFIRMED | toy/frame.c:frame_grow | 93 | 100 |
| FI-2 | REFUTED | toy/codec.c:codec_get32 | 71 | 74 |

## FI-1 — a 32-bit size wrap makes the frame buffer grow for ever (toy/frame.c:frame_grow)

- **Status:** CONFIRMED, remote and before authentication.
- **Found:** cycle 93 (stage 1), by the verifier.
- **Trigger:** a request whose length field is 0xFFFFFFF0.
- **Evidence:** the WP goal `frame_grow_terminates` (Unknown on the real code), the probe `probes/frame-wrap.c`.
- **Reach:** remote, before authentication (cc: the TOE interface `TSFI-2`).
- **History:**
  - cycle 93: candidate (the WP goal).
  - cycle 100: confirmed on the build copy (the probe hangs).

## FI-2 — a shift into the sign bit (toy/codec.c:codec_get32)

- **Status:** REFUTED: the operand is unsigned after the promotion.
- **Found:** cycle 71 (stage 1), by the verifier.
- **Trigger:** a byte 0x80 or more in the most significant position.
- **Evidence:** the WP goal `codec_get32_rte` (Valid once the cast is modelled).
- **Reach:** -
- **History:**
  - cycle 71: candidate (an RTE goal Unknown).
  - cycle 74: refuted (the cast was missing from the model of the unit).

## WITNESSED — toy/crc.c

The unit's RTE goals are Valid (12/12): proven safe, not a bug.
```

## The rules

- **The legend** comes first, before the first section: the five section
  statuses of `campaign-close.md`, one line each, then the three statuses of
  an `FI-<n>`. `bin/framac-gen-report.sh --lint` fails a file without it
  (C).
- **The heading** of a finding is `## FI-<n> — <title>` (the C spelling,
  an em dash) or `## FI-<n>: <title>` (the Rust spelling). The title may end
  with `(<file>:<function>)`. One defining heading per number.
- **Numbers never change.** `FI-<n>` is numbered in first-found order, from
  `FI-1`, with no gap; a number is never reused or renumbered, and its title
  is not rewritten. The ETR, `GAPS.tsv`, the `evidence` cell of a catalogue
  row and a reader cite a finding by its `FI-<n>`.
- **The Status line** starts with one word, `CANDIDATE`, `CONFIRMED` or
  `REFUTED`, then free text. The final statuses are `CONFIRMED` and
  `REFUTED`. `latent` is a `CONFIRMED` finding that is not reachable, said
  in the Status text.
- **A later cycle updates the same entry** by a targeted `Edit`: a History
  line, and the Status line when the status changes. A refuted finding
  stays, with status `REFUTED`. A follow-up section (`## FI-<n> addendum …`,
  `### FI-<n> addendum …`) is the legacy form: fold it into History.
- **The Index is the only table.** One row per `FI-<n>`, with the status
  word of its section. A cycle updates it by a targeted `Edit`, never by a
  whole-file `Write` (Gate ND rule 1, `time-loop`'s
  `references/checkpoint-gates.md`).
- **Positive results stay in the file,** as `campaign-close.md` says, in
  sections headed by their legend status (`WITNESSED`, `REVIEWED-CAREFUL`,
  `DISCHARGED-by-delegation`), never as an `FI-<n>`. The Rust time-loop
  keeps them in `verdicts.tsv`, so its file has `FI-<n>` sections only.
- **The file is code-aware:** `barrier.md` makes it inadmissible to a
  code-blind actor. What is derived from it for one (a gap document, a
  feedback packet) cites `FI-<n>` ids, never the text.
