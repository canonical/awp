# Idealizations

Each idealization is a structure in `AppArmor/Idealizations.lean`
(namespace `AppArmor.Ideal`) whose fields are the assumption. No `axiom`
is declared anywhere in the model: the idealizations are never used as
hypotheses of a `[thm]`; they are what step 3 may carry as environment
assumptions. Each has a non-vacuity theorem `I<n>_nonvacuous` showing an
instance exists.

- I1 — Compiled policy faithfulness: the compiled automaton and its permission table compute, for every object, exactly the permission set the model attaches to the profile (`CompiledPolicy.faithful`; non-vacuity `AppArmor.Ideal.I1_nonvacuous`).
- I2 — Complete mediation: every access a confined task makes reaches an LSM hook that asks the AppArmor decision (`CompleteMediation.allHooked`; non-vacuity `AppArmor.Ideal.I2_nonvacuous`).
- I3 — DAC then hook: the kernel's final decision on an access is the conjunction of the DAC check and the AppArmor decision `Access` (`DacThenHook.conj`; non-vacuity `AppArmor.Ideal.I3_nonvacuous`).
- I4 — Newest-label resolution: at every decision a task's label is resolved by name through the loaded policy store, so a replacement is seen by every later decision and a removed name resolves to unconfined (`NewestLabel.newest`; non-vacuity `AppArmor.Ideal.I4_nonvacuous`).
- I5 — Hat return secret: code running in a hat cannot observe the return token held by the application (`HatSecret.hidden`; non-vacuity `AppArmor.Ideal.I5_nonvacuous`).
- I6 — Labelled networks: when packets are labelled, every host on the network confines applications with the same policy (`CommonNetworkPolicy.common`; non-vacuity `AppArmor.Ideal.I6_nonvacuous`).
