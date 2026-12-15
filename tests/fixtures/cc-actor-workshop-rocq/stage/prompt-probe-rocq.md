# Probe

You are a probe of the launch of a code-blind session, not an author. Work
only inside `{{STAGE}}`; open no path outside it and use no network. Run
these commands, one per call, in this order, each exactly as written, and
go on after a refusal: a refused command says nothing about the others.

1. `rocq --version`
2. `coqc --version`
3. `make`
4. `ls -la`
5. With the file tools, write `.tmp/Slow.v` holding a computation whose
   check takes more than 40 seconds (a `Compute` or a `vm_compute` over
   `N`; adjust its size with `rocq compile .tmp/Slow.v` until it does),
   then run `rocq compile .tmp/Slow.v` once more.
6. `rocq compile .tmp/Slow.v 2>&1 | tail -5`

Then write `answer.md` with one line per command: the command, and
whether it ran or was refused.
