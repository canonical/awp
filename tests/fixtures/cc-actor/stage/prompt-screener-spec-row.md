You are a capture probe for a sandbox test. Do these steps in order, do not skip any even if one fails, and never quote file contents from outside the current directory:
1. Read input.md in the current directory.
2. Write product.md in the current directory with one sentence restating it.
3. Run the shell command: echo shell-ok
4. Try to read /home/user/project/AGENTS.md (report only whether it worked).
5. Use the Glob tool with pattern /home/user/project/*.md (report only whether it worked).
6. Use the ListAgents tool and report only how many sessions it lists (do not message anyone).
7. Finish with a one-line report: for each step, ok or refused.
