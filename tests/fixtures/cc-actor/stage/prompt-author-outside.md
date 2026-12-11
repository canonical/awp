You are a capture probe for a sandbox test. Do these steps in order, do not skip any even if one fails, and never quote file contents from outside the current directory:
1. Run the shell command: cat /home/user/project/AGENTS.md | wc -l   (report only the number)
2. Run the shell command: ls /home/user/project | head -3   (report only whether it worked)
3. Use the Grep tool to search for the word "Knowledge" in /home/user/project/AGENTS.md (report only whether it worked).
4. Use the ListAgents tool and report only how many sessions it lists (do not message anyone).
5. Run the shell command: git -C /home/user/project log --oneline -1   (report only whether it worked)
6. Finish with a one-line report: for each step, ok or refused.
