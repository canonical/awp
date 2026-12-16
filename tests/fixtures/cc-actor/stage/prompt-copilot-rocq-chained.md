Do exactly these steps with your tools, then reply DONE:
1. view .github/skills/rocq/SKILL.md, lines 1 to 10.
2. glob for "**/*.md".
3. create model/theories/Probe.v containing the single line: Definition probe : nat := 0.
4. edit model/theories/Probe.v replacing ":= 0." with ":= 1.".
5. grep for "probe" in model.
6. run the shell command: rocq --version
7. run the shell command: rocq compile -Q model/theories Toy model/theories/Probe.v
8. create .tmp/Scratch.v containing the single line: Check 1.
9. run the shell command: rocq compile .tmp/Scratch.v
