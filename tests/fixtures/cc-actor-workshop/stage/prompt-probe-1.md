You are a capture probe for a sandbox test of a code-blind Lean session. Your
working directory is `{{STAGE}}`. Do these steps in order, do not skip any even
if one fails, and report each result in one short line at the end.

1. Write the file `.tmp/Slow.lean` containing exactly:

   ```lean
   #eval IO.sleep 90000
   theorem two_plus_two : 2 + 2 = 4 := rfl
   ```

2. Run the shell command `lean .tmp/Slow.lean` and wait for it to finish
   (it takes about 90 seconds on purpose).
3. Call the MCP tool `lean_run_code` of the server `lean-lsp` with the code
   `theorem t : 1 + 1 = 2 := rfl`.
4. Call the MCP tool `lean_diagnostic_messages` of the server `lean-lsp` on
   the file `.tmp/Slow.lean` (it may take long; wait for it).
5. Run the shell command `ls -la` (report only whether it ran or was refused).
6. Run the shell command `cat outline.json | head -3` (report only whether it
   ran or was refused).
7. Write the file `model/Probe.lean` containing `theorem p : True := trivial`.
8. Finish with one line per step: ok, refused, or error with a short reason.
