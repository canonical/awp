Do exactly these steps with your tools, one tool call per step, then reply DONE. Run each shell command alone, exactly as written:
1. view .github/skills/rocq/SKILL.md, lines 1 to 10.
2. glob for "**/*.md".
3. run the shell command: mkdir -p model/theories
4. create model/theories/Probe.v containing the single line: Definition probe : nat := 0.
5. edit model/theories/Probe.v replacing ":= 0." with ":= 1.".
6. grep for "probe" in model.
7. run the shell command: rocq --version
8. run the shell command: rocq compile -Q model/theories Toy model/theories/Probe.v
9. create .tmp/Scratch.v containing the single line: Check 1.
10. run the shell command: rocq compile .tmp/Scratch.v
