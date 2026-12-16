Do exactly these steps with your tools, one tool call per step, then reply DONE. Run each shell command alone, exactly as written:
1. view .github/skills/lean/SKILL.md, lines 1 to 10.
2. run the shell command: lake --version
3. run the shell command: lean --version
4. run the shell command: mkdir -p model/Toy
5. create model/lakefile.toml containing these four lines: name = "toy" / defaultTargets = ["Toy"] / [[lean_lib]] / name = "Toy"
6. create model/Toy.lean containing the single line: import Toy.Basic
7. create model/Toy/Basic.lean containing the single line: theorem probe : 1 + 1 = 2 := rfl
8. run the shell command: lake -d model build
9. create .tmp/Check.lean containing two lines: import Toy.Basic / #print axioms probe
10. run the shell command: lake -d model env lean .tmp/Check.lean
11. create .tmp/Plain.lean containing the single line: #eval 1 + 1
12. run the shell command: lean .tmp/Plain.lean
