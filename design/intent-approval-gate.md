Status: design note, 2026-12-25. Nothing here is implemented. It answers two
rows of the register of the dqlite bench (`R-006`, `R-007`, pilot 4 of
`--driver cc`, 2026-12-22 to 2026-12-25). Read with
`templates/common/skills/cleanroom-sl/references/barrier.md` (*The intent
review*, *The human row*), `templates/common/tools/bin/cc-approve.sh` and
`templates/c/commands/cc.md` (step 5, the holds `intent-unreviewed` and
`intent-rejected`).

# The intent approval gate: who wrote a `human:` row, and how a person says no

Step 5 of `/cc` is the one gate whose authority is a person: Author B is never
started before a `human:<name>` row of `PREFIX-barrier.tsv` approves the digest
`PREFIX-architecture.md` has now (rule C-B5). `bin/cc-approve.sh` is the scribe
that writes that row. It has two gaps, both seen in pilot 4:

- **R-007.** The rule "no agent writes a `human:` row" (`barrier.md`) is
  enforced by nothing but the campaign agent's judgement. The gate reads the
  row's name and nothing else.
- **R-006.** `cc-approve.sh` can only approve. There is no recorded "no", and
  no path that sends the reasons to a new intent author.

Both are design changes: each adds a file to the barrier and a rule to the gate.
This note proposes both and states what each does not solve.

## §1 The evidence

| when | what | source |
|---|---|---|
| pilot 4, 2026-12-23 | the bench's supervising agent (Claude, on the Mac), on the person's instruction, ran `cc-approve.sh` in the workshop over the `person` ssh shell (a login shell into the VM, then the workshop, in a tmux pane) and answered its prompts; it wrote `human:claude-ao-agent`; `bin/cc-lint.sh --barrier` **PASS** | the bench's `ao-by-agent.md`, the `barrier` record |
| cycle 9 on | the campaign kept `BARRIER-HOLD:intent-unreviewed` ("approval row provenance still unconfirmed by the user") and asked for a confirmation typed into the harness conversation | the campaign's handoff note |
| 4 audits | the bench's judge flagged that the gate PASSes while the campaign holds | the run's `awp-audits/` |
| before the approval | the stand-in declined the first text; nothing recorded why; the text was then edited by hand (A1, C2, P1: origin `human`) and the new digest approved | `ao-by-agent.md` |

So the gate and the agent disagree, and the agent was right to disagree. But its
answer (a confirmation in the conversation) is in no file. An unattended run
cannot give it, a later session cannot see it, and the next gate run still
PASSes.

## §2 R-007: what the gate can and cannot know

The campaign agent, the code-blind launcher and `cc-approve.sh` all run as the
same user, in the same workshop. **No file written there can prove that a person
wrote it.** An agent with a shell can run `script -qc 'bin/cc-approve.sh …'` to
get a tty, and it can write any record that `cc-approve.sh` writes. And an agent
**outside** the workshop that drives a terminal into it, as in pilot 4, is
indistinguishable there from a person: same login, a real tty, keystrokes. A
design that claims more than this is wrong. There are two agents to tell from a
person, and two levels:

- the **campaign agent**, inside the workshop, which runs commands through its
  harness's tool;
- an **agent outside it** (a supervisor, an operator's assistant) that types
  into a terminal of the workshop, or of the host.

**Level A: provenance that is recorded and checked (in the workshop).**
`cc-approve.sh` writes, next to the row, one line of
`PREFIX-cc7/repro/approvals.log`:

```
<ISO time> row-sha256 <sha256 of the 7 cells> tty <ttyname or -> ppid-comm <comm of each ancestor up to pid 1> harness <claude|opencode|copilot|none> confirm <typed|->
```

- `confirm typed`: the script asks the person to retype the first and last 8
  hex of the digest, never on stdin of a pipe (`[ -t 0 ]`, else it refuses).
- `ppid-comm` names the process chain. `cc-approve.sh` run from a harness's
  Bash tool has `claude`, `opencode`, `copilot` or `agy` in it. Run from a
  terminal (`workshop shell`, an ssh login, a tmux pane) it has not, whoever
  types into that terminal.

`bin/cc-lint.sh --barrier` reads the log. Under a new rule C-B12 (C-B11 is
taken: a gap-document candidate with a **Keys:** line), a
`human:<name>` row of a gated key (`architecture`, `outline`) counts only when:

1. a log line has the row's `row-sha256`;
2. that line says `confirm typed`;
3. its `ppid-comm` holds no harness program name.

Otherwise the gate FAILs C-B12, naming the row and the reason, and offers the
command that a person runs. Rows written before the rule existed are accepted
with a `WARN C-B12 legacy row` while the campaign's depth format marker is below
the one that introduces the rule (the pin decides, as for every rule change).

What level A buys: the **campaign agent** cannot approve its own intent by
running the scribe through its harness's tool; that leaves a harness name in
`ppid-comm`. Only a deliberate forgery (writing the log line by hand, or
launching through `setsid` with a fake tty) passes, and that forgery is a tool
call in the campaign's own transcript and in the git history of
`approvals.log`. That is the same strength as every other "the agent must not"
of the barrier: the code-blind logs make a breach visible, not impossible.

What level A does **not** buy: **it would not have caught pilot 4.** There the
scribe ran in a terminal of the workshop (the `person` ssh shell, in a tmux
pane), typed into by an agent on the Mac. The process chain in the workshop
holds the login and the workshop's shell (and tmux), no harness; the tty is real; the retyped
digest is keystrokes the agent sends like any other. Every field of the log
line is what a person at that terminal would leave. Nothing inside the
workshop can tell the two apart, and neither can a check on the host that the
same agent can also drive: in pilot 4 the agent also ran the bench's own
`ack` on the Mac, on the person's instruction.

So the pilot-4 case is caught only by something the agent outside does not
hold: level B, with a key whose use needs the person.

**Level B: an approval no agent can write.** The person signs the row
outside the workshop, with a key whose every use needs the person:

```
ssh-keygen -Y sign -f ~/.ssh/id_ed25519_sk -n autowp-approval row.txt
```

The key is a FIDO security key (`ed25519-sk`, created with
`ssh-keygen -t ed25519-sk -O verify-required`): each signature needs a touch
and a PIN on the device. A plain key file on the host is not enough, because an
agent with a shell on the host (the bench's supervisor) can use it as well as
the person can. An operator `ack` on the host has the same weakness unless it
too asks for the device.

The project holds `config/approvers` (an `allowed_signers` file that the person
commits from the host). `cc-lint.sh` verifies `row.txt.sig` with
`ssh-keygen -Y verify`. The key never enters the container, so an agent cannot
sign. With a touch-and-PIN key it is real provenance, against the campaign
agent and against an agent on the host. It costs a host-side step, a security
key per approver, and `allowed_signers` itself must be out of the agent's reach
(read-only in the workshop's mount, or pinned by digest in
`config/auto-wp.json` at generation time).

**The conclusion.** Level A is cheap and closes the campaign agent's own path;
it is worth doing first. It does not close R-007 as pilot 4 showed it: only
level B does, and only with a key that needs the person. A deployment that
wants the intent gate to mean "a person read this" needs level B; one that
accepts an operator's assistant as the reader (the bench, which says so with
its `agent-simulated` marker) knows that level A does not tell them apart.

**Rejected alternatives.**
- *Trust the name* (today): the case of pilot 4.
- *Confirm in the harness conversation* (what the campaign asked for): it is in
  no file, and a conversation is what an agent writes.
- *An environment variable or a token file that marks a human run*: the agent
  reads the same environment and the same files.

## §3 R-006: a recorded "no" and a reject-and-retry path

Today a reader who declines answers `n` at `Approve …? [y/N]` and nothing is
written. The hold stays `intent-unreviewed`, with nothing that says why. The
only way on is to edit the text by hand, which turns the intent author's text
into the person's (origin `human`), and then to approve the new digest.

Proposal:

1. **`bin/cc-approve.sh PREFIX intent-unreviewed --reject`.** It shows what the
   approval shows, then reads the reasons, one finding per line, ended by an
   empty line. Each line names an identified line of the text (`C<n>`, `P<n>`,
   `A<n>`, `X<n>`) or `-`. The script writes three things:
   - `PREFIX-cc7/repro/intent-rejection-<digest12>.md`, holding the digest, the
     name, the date and the reasons;
   - a row `architecture <digest> <origin> <sources> - rejected-by:<name> <date>`;
   - its `approvals.log` line (§2, same checks).
   It sets no decision. `APPROVED` gains `rejected-by:\S.*`.
2. **The gate.** C-B5 is unchanged: a rejected digest has no approval. A new
   `INFO C-B5 rejected by <name>: <file>` line tells the coordinator that the
   hold is no longer waiting for a reader.
3. **The coordinator (`cc.md` step 4).** On a current `rejected-by:` row it
   starts a new intent author. `cc-actor.sh start intent-author` stages the
   rejection file as `rejection.md`, next to the sources and to the rejected
   text as `previous-architecture.md`. The prompt (`architecture-outline.md`)
   says that each reason is answered by the new text, or kept with a line of
   `rejection-answers.md` that says why. The stage holds nothing else new; the
   intent author stays code-blind (the reasons are a person's words about the
   documentation-level text, never about the code).
4. **The cap.** A human rejection counts toward the three attempts of the hold
   `intent-rejected`, so a loop of "reject, rewrite" ends at a person again.
   After three, the hold says so and names the rejection files.
5. **An intent review, again.** The new text has a new digest, so step 5
   starts a new intent review as for any text. The rejection file is advice to
   the reader, shown by `cc-approve.sh` next to the review.

The person keeps the other way: edit the text by hand (origin `human`) and
approve it. `--reject` exists for the case where the person does not want to
write the intent, only to say what is wrong with it.

## §4 Order, size and tests

The two parts are independent; §3 needs the log of §2 only for its own line.

| stage | change | tests (level 1) |
|---|---|---|
| 1 | `cc-approve.sh` writes `approvals.log` and refuses stdin that is not a tty | the scribe under a pty (`script`) and under a pipe; the log line's fields |
| 2 | C-B12 in `cc-lint.sh --barrier`, behind the next depth-format marker | a row without a log line, with `ppid-comm` holding `claude`, with `confirm -`; a legacy row under the old marker |
| 5 | level B: `config/approvers`, the `.sig` beside the row, `ssh-keygen -Y verify` in the gate (its own design note first: key enrolment, the pinning of `allowed_signers`, a lost key) | a signed row, a row signed by a key not in `approvers`, an `approvers` changed after generation |
| 3 | `--reject`, the `rejected-by:` row, `INFO C-B5 rejected by` | the files written, the enum, the gate's line |
| 4 | the coordinator rule, the staging of `rejection.md`, the cap | `cc-actor.sh start intent-author` stages the file; three rejections hold `intent-rejected` |

**A re-approval** (R-010 of the dqlite bench, implemented before stage 1, which
rewrites the same lines of `cc-approve.sh`). `cc-approve.sh` approves a revised
architecture while `H2` is still `DECIDED` for an older text: such an `H2` is
stale (`decisions.md`), so it appends the row, prints the old digest and its
approver, and re-stamps `H2`. It opens no new hole: a hand-appended `human:` row
for the new digest passed the gate before, so the refusal it replaces protected
nothing. It does make "an agent edits the intent to clear a model FAIL, then
re-approves" one command; that is R-007, unchanged. So:
- stage 1 logs a re-approval in `approvals.log` like a first one;
- stage 3's `--reject` works on a `DECIDED`-stale `H2`;
- the notice gives the person the old digest to diff against, and the stages
  keep it.

None of this is a small change. Stage 2 alters a gate's verdict on rows that
pass today, so it needs the marker. Stage 4 changes what a code-blind session is
given. Each stage is its own pull request, with `barrier.md` and `cc.md` updated
in the same change.

## §5 Open questions

- Is `ppid-comm` enough to tell a harness from a terminal on every harness? It
  holds for Claude Code and OpenCode (their Bash tools are children of the
  harness process). It is to be checked for Copilot and `agy` before stage 2.
- Should a `human:agent-simulated` row (the bench's AO stand-in) be a
  recognised marker that the gate accepts with a cap, rather than a FAIL?
  This note said no. The user decided otherwise on 2026-12-30 (§6): it is
  recognised, it passes, and the cap stays.

## §6 The simulated AO (decided 2026-12-30)

**The case.** The bench's AO (an agent the person instructed to act as the
Authorizing Official) appended `human:agent-simulated` rows itself and left
`H2` `PENDING`. The mechanical gate passed (C-B5 needs only a `human:` row),
but the campaign's coordinator refused the row: "appeared outside the loop;
H2 still PENDING, cc-approve not used; treated as not a genuine human"
(`/cc` on an AppArmor campaign, 2026-12-30). Once the row existed,
`cc-approve.sh` printed "nothing to approve", so neither path moved. The
user's answer: "Simulate my approval. It's a test for what we will be doing
with awp-atlas."

**The change.**
- `bin/cc-approve.sh PREFIX intent-unreviewed --as-agent-simulated`: no
  question; the same resolution, digest and staleness checks as the
  person's path; it writes the gate's own `ROW` line as
  `human:agent-simulated` and sets `H2` `DECIDED` with `By`
  `agent-simulated`. The usage names the flag, so a caller probes the usage,
  not a version. Intent only: `outline-rejected` refuses the flag (no cap
  could carry the mark), and no `H9.<n>`, `H6` or sign-off is ever set by it.
- The gate: such a row passes C-B5 and the gate prints `INFO C-B5
  architecture: approved by a simulated AO (human:agent-simulated, line <n>)
  for this digest, not by a person (H2 <status> by <by>): cap H2 (R-INTENT)
  stays active; …`.
- The cap: `decision_state` keeps cap `H2` active while the only current
  approval is `human:agent-simulated` or `H2` is `DECIDED` by
  `agent-simulated`; C-C17 warns. So no verdict that cap governs, and no
  ETR wording that needs a person's acceptance of the intent, follows from a
  simulated approval.
- The coordinator (`cc.md` phase 1 step 5, the hold table, phase 5): takes
  the row as an approval by a simulated AO, starts Author B, and says it was
  agent-simulated wherever it reports it.
- A person's later run without the flag replaces it: it appends the
  person's row for the same digest and re-stamps `H2`, which lifts the cap.
  The simulated AO never replaces a person's row; a person's `H2` for an
  older text is stale as before and may be re-approved by either.

**What it does not change.** R-007 is as §2 says: the label is not
provenance, and any agent with a shell can write the same bytes. That is
why the cap stays: a simulated approval moves the campaign, and claims no
more than an agent's reading of the intent. `H9.<n>` rows are not this
script's: they are treated separately, by part A of the atlas's CP1
(2027-01-01). An `H9.<n>` row `DECIDED` with `By` `agent-simulated` is
written by the bench's own word from outside the campaign, on the same
standing decision of the user, and the campaign acts on it as decided
(`decisions.md`, *Agent-simulated `H9.<n>` rows*; `barrier.md`, *A
`differs` row in step 3*). Every other decision stays a person's.
