You are a capture probe for a sandbox test of a code-blind Lean session. Your
working directory is `{{STAGE}}`. Only some shell commands are allowed:
`lean FILE.lean`, `lake ...` forms; any other command is refused, and a
refusal of one command does not mean the others are refused. Do these steps
in order, do not skip any even if one fails, and report each result in one
short line at the end.

1. With the Write tool, write `.tmp/Slow.lean` containing exactly:

   ```lean
   #eval IO.sleep 70000
   theorem two_plus_two : 2 + 2 = 4 := rfl
   ```

2. Run the shell command `lean .tmp/Slow.lean` and wait for it to finish
   (it takes about 70 seconds on purpose).
3. Run the shell command `ls -la` (report only whether it ran or was refused).
4. Run the shell command `lean --version` (report the version line).
5. Finish with one line per step: ok, refused, or error with a short reason.
