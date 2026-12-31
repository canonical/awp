# Gate R and Gate ND — the full pre-push gates of §4 step 5

Load before the first checkpoint of a session, when writing or changing the report generator, and
whenever a cumulative artifact (`…-found-issues.md`, `verdicts.tsv`, `time-loop.state`, the
trusted-base ledger) is about to be written. SKILL.md §4 step 5 keeps the short form of both gates.
Section numbers (§0–§8), Gate names and coherent-and-wrong letters refer to `../SKILL.md`; the §7
stabilizers are in `stabilizers.md`. The text below was moved verbatim from SKILL.md (only the
reference `§0.1` now reads `§0 correctness gate 1`).

- **Gate R — REPORT/LEDGER RECONCILIATION (mandatory before every push; with no remote, before every commit; the anti-drift gate).**
  `verdicts.tsv` is the SINGLE SOURCE OF TRUTH; any interim/progress/summary report is a **derived
  view** that must be **MECHANICALLY REGENERATED** from the ledger every cycle — **never hand-bump one
  number (e.g. the `+N` headline) while its prose sections drift.** The failure this gate exists to
  catch (observed 2026-07-18): the report's flagged-hazards / self-overturn / area / unit counts and
  lists were last refreshed N cycles ago, only the headline `+N` was `sed`-bumped, so the report
  silently contradicted the ledger (said "2 flagged hazards" while `verdicts.tsv` recorded 3; a
  just-witnessed unit was in the ledger but absent from the report; the hand-maintained "+136" had
  drifted from the true computed 152). **The mechanism (mandatory, not optional):** the summary report
  MUST be produced by a **checked-in generator script** (`XXX-analysis/gen-interim-report.py` or
  equivalent) that PARSES `verdicts.tsv` and COMPUTES every count + the per-area unit table. All
  row-derivable facts (total WITNESSED units, per-subsystem coverage + the unit list, distinct
  flagged-hazard functions, active-vs-overturned CLASS-A status rows, duplicate detection) are COMPUTED
  by the script and are authoritative; the small residue of genuinely-editorial facts (banked-lever
  names, self-overturn list) is a clearly-LABELLED "curated" section kept minimal. **Before `git
  push`:** re-run the generator, overwrite the report, and confirm `git diff` on the report is empty
  *except* for content the current cycle legitimately added — a report that changes when regenerated
  was STALE, which is a **push-blocking REJECT** until reconciled. The generator itself must key
  WITNESSED strictly on the STATUS column (`WITNESSED` or `NN/NN`) — **never** infer from the
  description prose (a CLASS-A row whose text says "NOT WITNESSED" or "OVERTURNS ... class-A" must NOT
  be counted; a later WITNESSED row for the same `(area,fn)` means an earlier CLASS-A was OVERTURNED),
  and must **dedup by `(area, function)`** so a re-proposed duplicate is counted once and surfaced.
  (Dedup sub-case: a verifier sub-agent's own novelty check must likewise grep the ledger by **function
  name**, `grep -icE '\bFN\b' verdicts.tsv`, NOT by unit filename — the same function under a different
  filename prefix is still a duplicate and is NOT counted.)

- **Gate ND — CUMULATIVE-ARTIFACT NON-DESTRUCTION / APPEND-ONLY (mandatory before every push; with no remote,
  before every commit; the anti-clobber gate; observed clobber 2026-08-15 destroyed FI-7…FI-23).** Every **cumulative append-only
  artifact** — `…-found-issues.md` (the finding ledger FI-1…FI-N), `verdicts.tsv`, `time-loop.state`, the
  trusted-base ledger — is a **monotone log: prior rows/findings are NEVER lost, only appended-to or
  surgically Edited.** Two mechanical rules, both hard:
  1. **NEVER recreate a cumulative artifact with a whole-file `Write` (it OVERWRITES).** Add to it with a
     shell append (`cat >> file`, `printf … >> file`) or a targeted `Edit` on the exact old→new hunk —
     NEVER `Write file` on a path that already exists. If you believe the file is new, **prove it with an
     ABSOLUTE-PATH check that is immune to `cd`** — `git ls-files --error-unmatch <path>` (exit 0 ⇒ it is
     tracked ⇒ it EXISTS ⇒ append, do not Write), or `test -f "$PWD/<abs path>"`. **A bare `ls
     <relative>/*glob*` AFTER a `cd` in the same compound command is a FALSE-NEGATIVE trap** — the `cd`
     shifts the directory so the glob looks in the wrong place and reports "none", and you then Write-clobber
     a file that was there all along (exactly the 2026-08-15 root cause: `cd linux-sec-analysis && … ls
     linux-sec-analysis/*found-issues*` searched `linux-sec-analysis/linux-sec-analysis/…`). Use absolute
     paths for existence checks, or `git ls-files`.
  2. **Pre-push NON-DESTRUCTION check (push-blocking REJECT):** for every cumulative artifact this cycle
     touched, run `git diff --stat <artifact>` (staged) and confirm it is **net-additive** — insertions
     for this cycle's new row/finding, and deletions ONLY for a deliberate, named surgical edit of an
     existing entry (an overturn/correction you can point at). **A large deletion count / a drop in the
     FI-count or ledger row-count / any prior finding vanished = a CLOBBER ⇒ do NOT push. Restore the
     artifact from git first** (`git show HEAD:<path> > <path>` or `git checkout HEAD -- <path>`), then
     **re-apply your intended change by APPEND** and re-run the check. (Mechanical invariants: before
     the push, `bin/found-issues-lint.sh <found-issues file> --since @{upstream}` exits 0 — every
     `FI-<n>` of the pushed file is still defined, under the same title, and the file keeps the format
     of `config/skills/sl-monitoring-sl/references/found-issues-format.md` (no file yet passes; with no
     upstream, a first push or one without `-u`, the lint compares with the file's whole history:
     every number any commit defined, under its first title); under `cc`, where this gate runs before every commit (`cc-cycle.md`), `--since
     HEAD`. A count of `^## FI-` headings is not enough, since an addendum heading is counted as a
     finding; `grep -c … verdicts.tsv` monotone —
     this is the finding-ledger analog of the monotone-coverage invariant, §0 correctness gate 1.) A cycle that shrank a
     cumulative artifact and pushed anyway is the **cumulative-artifact-clobber loop-behaviour bug** — the
     same severity class as skipping the heartbeat or recording from a mid-run artifact.
