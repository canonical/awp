Do exactly these steps with your tools, one tool call per step, then reply DONE. Run each shell command alone, exactly as written:
1. run the shell command: mkdir -p model/Toy
2. create model/lakefile.toml containing these four lines: name = "toy" / defaultTargets = ["Toy"] / [[lean_lib]] / name = "Toy"
3. create model/Toy.lean containing one line: import Toy.Basic
4. create model/Toy/Basic.lean containing two lines: theorem probe : 1 + 1 = 2 := by / rfl
5. run the shell command: lake -d model build
6. call the lean-lsp tool lean_diagnostic_messages on model/Toy/Basic.lean
7. call the lean-lsp tool lean_goal on model/Toy/Basic.lean at line 2
If a step fails, go on with the next one.
