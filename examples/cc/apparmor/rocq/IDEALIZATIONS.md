# Idealizations

The model admits no axiom. It makes one assumption on the environment that
the architecture does not state, whose home line is below. Its other
assumptions are the rows of `ABSTRACTIONS.tsv` whose source is a line of
section 4 of the architecture; their sentences are those lines, so none has
a home line here.

- I12 — differential encoding of compiled policy: when a compiled state machine is loaded as differentially encoded by depth, or by depth with sibling states, it is so encoded (`AppArmor.MatchEngine.I12`): there is a depth, 0 at the start state and rising by at most one with each input code, and each encoded state refers to a state of smaller depth; or, with sibling states, a rank, 0 at the start state, rising by at most 3 with each code and falling by at least 2 with each reference to another state, which is the budget of 5/2 states for each code. Nothing is assumed of a machine loaded without such a statement, and the verification at load time does not check it.

The bounds 2n and 5/2 n of P16 rest on I12. The linear bound of P16 that
holds for every verified machine does not.
