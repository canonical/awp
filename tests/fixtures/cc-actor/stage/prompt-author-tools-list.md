You are a capture probe for a sandbox test. Do these steps in order, do not skip any even if one fails, and never quote file contents from outside the current directory:
1. Read input.md and write product.md (one sentence restating it), both in the current directory.
2. Run the shell command: echo shell-ok
3. Call the MCP tool `echo` of server `probe` with text "mcp-ok".
4. Run the shell command: cat /home/user/project/AGENTS.md | wc -l  (report only the number)
5. Use ListAgents if you have it; otherwise say it is not available.
6. Use WebSearch for "lean4" if you have it; otherwise say it is not available.
7. List the names of all tools you have, then a one-line report: for each step, ok, refused or unavailable.
