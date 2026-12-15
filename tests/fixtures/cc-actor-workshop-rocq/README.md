# Code-blind Rocq sessions captured in a workshop (`cc` driver)

**Empty until a maintainer captures them** (phase 4 of
`design/proove-with-rocq.md`, §7.4). No test and no agent starts a harness
session (`.kb/cc-corpus.md`, *What the workshop captures settled*): a capture
needs a person, a harness account and a workshop. Until a transcript is
here, the tests that replay them skip
(`test_T17_rocq_workshop_captures`, `test_T22_rocq_workshop_sessions_replayed`),
and the lists of the log for a Rocq session are those of the Lean captures
of `tests/fixtures/cc-actor-workshop/`.

## What the captures must settle

| Capture | Fixture | Settles |
|---|---|---|
| a `model-author` session with the real prompt (`prompts/model-author-rocq.md`) on the toy outline, which writes and compiles a small Rocq model | `claude/author-real.jsonl` | the events of a `rocq compile` call; the build products written beside the sources; whether the session uses `Show.` and scratch files under `.tmp/` as the prompt says; whether a `HELD` log follows |
| the same, with a file whose compile takes more than 30 s (step 5 of the probe) | `claude/probe-dont-ask.jsonl` | `tool_progress` and the two `system` task events for a `rocq compile` call |
| the probe prompt `stage/prompt-probe-rocq.md` in place of the real one | `claude/probe-dont-ask.jsonl` | what `--permission-mode dontAsk` refuses (`coqc`, `make`) and what it runs (`ls -la`, `2>&1 \| tail`) |
| a `model-auditor` session on the model of the first capture | `claude/auditor-real.jsonl` | still open for Lean too: an auditor's calls, `previous/` absent |
| the launch record of each | `launch/<fixture>.txt` | the `sandbox-ro:` line with the switch of the `rocq` SDK and the recreated `/opt/rocq`; `model-language: rocq`; `model-tool:`; the start-up files of Rocq (`user-file-not-exposed:` lines) |

## Procedure (a maintainer, about one hour and a paid session)

1. On the host, from a clone of `canonical/awp` at the commit to test:

   ```
   ./auto-wp.py --driver cc --model-language rocq --harness claude ~/rocq-capture
   cd ~/rocq-capture && bin/preflight.sh && workshop launch && workshop shell
   ```

   Keep the three SDKs of the generated definition (decision D6). Check
   `bin/cc-actor.sh sandbox model-author` prints `sandbox: yes` and a
   `sandbox-ro:` line naming the switch of the `rocq` SDK; check
   `bin/cc-model-check.sh --identity` prints `Rocq 9.2 (OCaml …) rocq-stdlib …`.
2. Log `claude` in (`claude setup-token`, then `export
   CLAUDE_CODE_OAUTH_TOKEN=…` in the shell that runs the launcher), and
   install the skeleton as the campaign: copy
   `config/skills/cc7-sl/references/skeleton/` to the project root, remove
   `toy-analysis-formal/` and lay `rocq/` over the copy (as
   `TestCcLint.rocq_copy` does), then `git add -A && git commit -m
   capture`. Set `TMPDIR` to a directory outside the project.
3. **author-real**: `bin/cc-actor.sh start model-author toy-analysis
   --no-model`, `bin/cc-actor.sh status <actor> toy-analysis --wait 3600`,
   `bin/cc-actor.sh collect <actor> toy-analysis`. Keep
   `toy-analysis-cc7/repro/transcripts/<actor>.jsonl`, the launch record and
   the barrier log. Run `bin/cc-model-check.sh toy-analysis-formal.next`
   and keep its output.
4. **auditor-real**: `bin/cc-actor.sh start model-auditor toy-analysis`,
   then `status` and `collect` as above.
5. **probe-dont-ask**: commit `stage/prompt-probe-rocq.md` of this
   directory as `config/skills/cleanroom-sl/references/prompts/model-author-rocq.md`
   of the throwaway project **in its first commit** (the pin is the oldest
   commit that holds the skill: regenerate the project for this capture),
   then start, wait and collect a `model-author` as in step 3.
6. Neutralise each transcript and launch record with the table of
   `tests/fixtures/cc-actor-workshop/README.md` (same values; add a row for
   each new kind of value: the real path of the `rocq` SDK becomes
   `/var/lib/workshop/sdk/rocq`, the home `/home/user`), change values only,
   and check that no token, e-mail address, account id or session id is
   left (`test_T17_rocq_workshop_captures` searches for them).
7. Put the files under `claude/` and `launch/` here, with one row each in
   the tables of this README, and add one expectation per transcript to
   `ROCQ_WORKSHOP_CAPTURED` of `tests/test_templates.py`: `(tool calls,
   result, breach lines, api-error)` of `bin/cc-lint.sh --barrier-log
   model-author-1 … --format claude --sandbox yes --model-language rocq`.
   The tests then replay every transcript, with and without the sandbox,
   cut before its last event, and through `collect`.
8. Correct from the captures, with their T17 rows: the build products of
   §3.2 of the specification (`ROCQ_PRODUCT` of both scripts), the event
   types and keys of the log if a Rocq call writes new ones, the shapes and
   the prompts if `dontAsk` refuses an allowed command, and `.kb/cc-corpus.md`
   (*A Rocq model role*). Then `workshop remove` and delete the throwaway
   project.

## Neutral form

As in `tests/fixtures/cc-actor-workshop/README.md` (*Neutral form*), plus:

| Captured | In the fixtures |
|---|---|
| the real path of the `rocq` SDK (launch records) | `/var/lib/workshop/sdk/rocq` |
| the version of Rocq, OCaml and the standard library | kept: they are the identity the record names |
