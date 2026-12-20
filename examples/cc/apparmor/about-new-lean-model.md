# Two Lean models of the AppArmor LSM: this campaign (A) and the canonical/awp example (B)

Date: 2026-12-20. Method: source reading and `grep` only. Neither model was built; no script of B was run.

- **A** = `/project/linux-7.4-rc7-security-apparmor-analysis-formal/` (model `fabd6959bab3`, Linux 7.4-rc7).
  Paths written `A:…` are relative to that directory.
- **B** = `https://github.com/canonical/awp`, `examples/cc/apparmor/`, commit `259bbdfd7ad9` (2026-12-20),
  cloned read-only. Paths written `B:…` are relative to `examples/cc/apparmor/`. B targets Linux 7.4-rc6
  (`B:README.md`).

## 0. Summary: the five differences that matter

1. **Opposite shapes.** A is ten transition systems with invariants proved over reachable states
   (`A:Cleanroom.lean`, `A:AppArmor/System/*.lean`). B is a functional data model with lemmas about decision
   functions and no state machine (`B:lean/AppArmor/{DataModel,Structure,Identity,Lifecycle,Properties}.lean`).
2. **B's function contracts are much more usable for step 3.** All 745 of B's contracts are `pre`/`post`
   relations (`B:lean/AppArmor/Contracts/Basic.lean`); about 400 constrain the result as a function of observed
   inputs. In A, 349 of 745 are `opaque` and 97 only list return codes (`A:README.md`). A's 243 `refines`
   contracts mostly say "this call is some `mediate` steps, result unbounded" (`A:AppArmor/Contracts/C1.lean`).
3. **On P13 B states the kernel's weaker guarantee; on P14 B's contracts, not its property, match the kernel.**
   - P13: B's capability rule lets a profile grant a capability to root (`CapAllowed`,
     `B:lean/AppArmor/Properties.lean`). A denies the listed privileged operations to every confined task
     (`kernelDecide`, `A:AppArmor/System/Kernel.lean`).
   - P14: B's contract for the tracee-side check returns success when the tracer is unconfined
     (`profile_tracee_perm`, `B:lean/AppArmor/Contracts/Part1.lean`). A's P14 checks the peer whatever the requester.
4. **B declares six idealizations; A declares none but makes several of them implicitly.** B lists I1–I6 with
   non-vacuity theorems (`B:lean/IDEALIZATIONS.md`). A's `IDEALIZATIONS.md` says "none", yet A abstracts
   comparable things as free inputs (`verified`, `priv`, `hardcoded`, `allocOk`, an abstract request number).
5. **Coverage is complementary.** A covers kernel mechanics that B only has as result-set contracts: atomic
   policy sets, the forwarding record, the secid table, DFA well-formedness and minimisation, boot state.
   B covers policy semantics that A lacks: DAC composition, capability masks, rlimits, exec transition
   fallbacks, environment scrubbing, link safety, audit selection.

## 1. What each model is

| | A (this campaign) | B (awp example) |
|---|---|---|
| Lean files / lines | 25 / 6519 | 19 / 3249 |
| of which system or property layer | 3164 lines (`A:Cleanroom.lean`, `A:AppArmor/System/`) | 974 lines (the 7 non-contract modules) |
| of which contracts and oddities | 3341 lines | 2257 lines |
| `theorem` declarations (grep) | 108 | 94 |
| Theorems graded `[thm]` by the audit | 49 (26 properties + 23 non-vacuity) (`A:AUDIT.md`) | 94 (`B:lean/AUDIT.md`) |
| `axiom` / `sorry` / `admit` / `opaque` / `native_decide` (grep) | 0 / 0 / 0 / 0 / 0 | 0 / 0 / 0 / 0 / 0 |
| Function contracts | 745 | 745 |
| Outline oddities carried | 72 (`A:AppArmor/Oddities.lean`) | 136, with a triage kind (`B:lean/AppArmor/Oddities.lean`) |
| Architecture behind it | 13 components C1–C13, P1–P27 (`/project/linux-7.4-rc7-security-apparmor-analysis-architecture.md`) | 6 sections, P1–P12 (architecture not in the snapshot; `B:lean/AUDIT.md` check 3b) |
| Toolchain, dependencies | Lean 4.35.0, no Mathlib (`A:lean-toolchain`) | Lean 4.35.0, no Mathlib (`B:lean/lean-toolchain`) |
| Audit record | barrier HELD, auditor PASS (`A:AUDIT.md`) | barrier HELD, auditor PASS (`B:lean/AUDIT.md`) |

**A, structure.** A pinned prelude defines `System` (state, action, `init`, `step`), `Reachable`, `Invariant`
and six contract forms (`A:Cleanroom.lean`). One module per component defines a state record, an action type
and a step relation, then proves the properties as invariants:

- `Kernel` (C1): boot, parameter writes, and a `mediate` action that appends a decision to a log.
- `Namespace` (C2), `Profiles` (C3), `Labels` (C4), `Task` (C5), `Forward` (C6), `Loader` (C7), `Matcher` (C8),
  `Secid` (C9), `Library` (C12): each a small state machine with reference counts or history lists.
- `Policy.lean` holds the shared data model: `Profile`, `Decision`, `labelDecide`, `merge`, `Dfa`, `minimise`.

Most safety properties are stated over a ghost history (a log of mediations, transactions, label changes)
and proved through a generic "every log entry satisfies Q" lemma (`log_invariant`, `A:AppArmor/System/Kernel.lean`).
Each invariant has a non-vacuity theorem `…_excludes` (`A:PROPERTIES.tsv`).

**B, structure.** One module per architecture section, with no state machine and no reachability:

- `DataModel.lean`: `Mask := Nat → Bool`, an eight-field permission set `Perms`, and `Profile` with a lookup
  from objects to `Perms`, a capability mask, rlimits and change-profile targets.
- `Structure.lean`, `Identity.lean`, `Lifecycle.lean`: `ProfileAllows` by mode, `LabelAllows` over the stack,
  `Access` = DAC ∧ label, the namespace tree, `CrossCheck`, a policy store as a list, `execStep`, `hatReturn`.
- `Properties.lean`: P1–P12 as lemmas about those functions.
- `Contracts/Models.lean` and `Part1…7.lean`: small executable models of individual kernel helpers, and one
  `Contract` per function, grouped by source file.

## 2. Coverage

Legend: **covered** = modelled with semantics and a proved property; **partial** = modelled in part, or only
at contract level; **opaque** = present only as a name, a free flag or a result set; **absent**.
In this table `A:…/` stands for `A:AppArmor/` and `B:…/` for `B:lean/AppArmor/`.

| Mechanism | A | B |
|---|---|---|
| Policy load / replace / remove | **covered**: set transactions, P7 P8 P9 P20 (`A:…/System/Loader.lean`); versions, P17 (`A:…/System/Profiles.lean`) | **partial**: flat `Store` add/replace/remove, `add_dup_fails`, `remove_not_has` (`B:…/Lifecycle.lean`); no sets, no hierarchy |
| Binary policy unpack and verification | **opaque**: a `verified` flag (`A:…/System/Loader.lean`); `aa_unpack*` contracts opaque (`A:…/Contracts/C7.lean`) | **partial**: read-head bounds (`unpack`, `unpackX_in_bounds`), `PermConsistent`, `HeaderPost` (`B:…/Contracts/Part4.lean`, `Part5.lean`) |
| Labels and stacking | **covered**: canonical `merge`, intersection, P3 (`A:…/System/Policy.lean`, `Labels.lean`) | **covered**: `LabelAllows`, `p5_stack_intersection` (`B:…/Properties.lean`); `MergeOf` contract (`B:…/Contracts/Part3.lean`) |
| Namespaces | **covered**: path tree, upward invisibility and isolation, P10 (`A:…/System/Namespace.lean`) | **partial**: `NsTree.Sees` proved only downward; `p10_other_ns_unchanged`; lifetimes (`B:…/Identity.lean`, `Lifecycle.lean`) |
| DFA / HFA matching | **covered** structurally: `WellFormed`, `walk`, `minimise`, P24–P27 (`A:…/System/Matcher.lean`, `Policy.lean`); not linked to permissions | **partial**: `dfaRun` fold with trap state (`B:…/Contracts/Part5.lean`); faithfulness is idealization I1 |
| Exec domain transition | **opaque**: the new label is a parameter of the `exec` action (`A:…/System/Task.lean` header) | **covered**: `execStep`, fallbacks, `bestMatch`, `execStack`, P6 (`B:…/Lifecycle.lean`, `Properties.lean`); `xToLabel` (`B:…/Contracts/Part6.lean`) |
| change_hat | **covered**: enter, return, token, kill, P4 (`A:…/System/Task.lean`) | **partial**: `hatReturn`, `hatReturn_wrong_token` (`B:…/Lifecycle.lean`); `SetHatPost`, `RestorePost` (`B:…/Contracts/Models.lean`) |
| change_profile, stack, on-exec | **covered**: `Permitted`, pending label, P6 (`A:…/System/Task.lean`) | **partial**: `MayChangeProfile` definition and one lemma (`B:…/Identity.lean`) |
| no-new-privs | **covered**, semantic narrowing, P5 (`A:…/System/Task.lean`) | **covered**, by profile-name set, plus a different exec contract `NnpExecPost` (`B:…/Lifecycle.lean`, `Contracts/Part6.lean`) |
| File mediation | **opaque**: request is an abstract number; hooks refine `mediate` (`A:…/Contracts/C1.lean`) | **partial**: `ownerFilter`, `mapFileToPerms`, `PathPermPost`, `LinkOk`, `mmapReq` (`B:…/Structure.lean`, `Contracts/Models.lean`, `Part2.lean`, `Part5.lean`) |
| ptrace / signal / IPC peer checks | **partial**: one abstract peer in `MedCtx`, P14 (`A:…/System/Kernel.lean`) | **partial**: `CrossCheck` (definitional P7); per-side contracts and `XcheckPost` (`B:…/Contracts/Part1.lean`, `Part2.lean`) |
| Capabilities | **partial**: a fixed list `PrivOp`, blanket deny, P13 (`A:…/System/Kernel.lean`) | **covered**: per-profile mask, `CapAllowed`, `maskCaps`, P3 P4 (`B:…/Properties.lean`); `legacyCap` (`B:…/Contracts/Part6.lean`) |
| Network / unix sockets | **opaque**: hooks refine `mediate` (`A:…/Contracts/C1.lean`) | **opaque**: `gated` / `allOf` / `wraps` contracts; idealization I6 (`B:…/Contracts/Part2.lean`, `Part4.lean`, `Part7.lean`) |
| Mount | **opaque** (`A:…/Contracts/C1.lean`) | **partial**: `matchMntFlags` and an oddity theorem (`B:…/Contracts/Part7.lean`, `B:…/Oddities.lean`) |
| rlimits | **opaque**: contracts only (`A:…/Contracts/C1.lean`, `C3.lean`) | **covered**: `lowerHard`, `stackHard`, two lemmas (`B:…/Properties.lean`) |
| Audit | **partial**: logged flags in `Decision`, logging clause of P1 (`A:…/System/Policy.lean`, `Profiles.lean`) | **covered**: `Logged`, P11, `SelectPost`, `applyModes` (`B:…/Properties.lean`, `Contracts/Models.lean`, `Part4.lean`) |
| secids | **covered**: table, references, non-exposure, P18 (`A:…/System/Secid.lean`) | **opaque**: result-set contracts (`B:…/Contracts/Part7.lean`) |
| apparmorfs / procattr | **opaque**: C10 has no system; 25 `codes` + 74 `opaque` (`A:README.md`) | **partial**: `mangle`, `policy_update` gating, parameter handlers (`B:…/Contracts/Models.lean`, `Part1.lean`, `Part3.lean`) |
| Module boot / parameters / hooks | **covered**: P12, P23, global complain mode (`A:…/System/Kernel.lean`) | **partial**: `ParamPost`, `BootParamPost` (`B:…/Contracts/Part3.lean`) |
| Replacement forwarding, refcounts | **covered**: P19 (`A:…/System/Forward.lean`) | **partial**: `getRef` / `putRef` / `release` shapes (`B:…/Contracts/Basic.lean`) |
| DAC composition | **absent** (the `uid` field is never read) | **covered**: `Access`, P3, P12, idealization I3 |
| Environment scrubbing, link safety | **absent** | **covered**: `execEnv`, P9, `LinkOk`, P8 (`B:…/DataModel.lean`, `Properties.lean`) |
| User-space compiler, library, helpers | **partial**: P27, `Library` system, P21 | **absent** (an enumeration only, `B:…/Structure.lean`) |

## 3. Properties

### 3.1 Correspondence

| A | B | Relation |
|---|---|---|
| P1 default deny (`Profiles.p1`) | P2 `p2_default_deny`, `p2_deny_precedence` | Same core. A adds the error code, logging and kill clauses. |
| P2 explicit denial survives complain (`Profiles.p2`) | none at property level; `applyModes` at contract level | **Disagree inside B**, see 3.3. |
| P3 stacking is an intersection (`Labels.p3`) | P5 `p5_stack_intersection`, `p5_stack_never_more_permissive` | Same. |
| P4 hat return needs the token (`Task.p4`) | `hatReturn_wrong_token` | Same gate; different consequence, see 3.3. |
| P5 no-new-privs barrier (`Task.p5`) | P6 `p6_nnp_only_narrowing`, `p6_nnp_allows_stacking` | Same intent; A is semantic, B syntactic, see 3.3. |
| P6 permitted transitions only (`Task.p6`) | `MayChangeProfile`, `unconfined_may_change` | B states the rule but proves only the unconfined case. |
| P8 load does not overwrite (`Loader.p8`) | `Store.add_dup_fails` | Same, B for one profile. |
| P10 namespace view and isolation (`Ns.p10`) | P10 `p10_other_ns_unchanged`; `NsTree.sees_*` | Isolation matches. B never proves that a child cannot see its parent. |
| P12 not disabled after boot (`Kernel.p12`) | `BootParamPost` (contract) | B at function level only. |
| P13 root is confined (`Kernel.p13`) | P4 `p4_root_restricted`, P3 `p3_caps_never_raise` | **Disagree**, see 3.2. |
| P14 peer cross check (`Kernel.p14`) | P7 `p7_cross_needs_both`; `profile_tracee_perm` contract | **Disagree at contract level**, see 3.2. |
| P15 prompt without answer denies (`Kernel.p15`) | `ProfileAllows`, prompt branch | B fixes "no answer" by definition; no theorem. |
| P17 unconfined profile never replaced (`Profiles.p17`) | `replacementAllowed` (contract, `Part6.lean`) | B at function level only. |
| P20 privileged policy management (`Loader.p20`) | P10 `p10_needs_admin`; `mayManagePolicy_needs_admin` | Same. A's privilege is one Boolean; B's is per namespace and also models the policy lock. |
| P22 replacement reaches tasks (stated only) | idealization I4, `Task.resolve`, `detach_no_reattach` | A leaves it unproved; B assumes it. |
| P24 no invalid DFA transition (`Matcher.p24`) | `dfaRun_nomatch` only | B has no well-formedness notion. |

**Only in A:** P7 atomic set replacement; P9 no orphan child; P11 fail closed on memory exhaustion; P16
hardcoded restrictions ignore complain mode; P18 secids stay in the kernel; P19 stable forwarding link; P21
helpers remain confined; P23 hooks stay registered; P25 bounded matching; P26 mediated class kept; P27
minimisation adds no conflict (`A:PROPERTIES.tsv`).

**Only in B:** P1 mandatory (definitional); P3 never beyond DAC and rlimits only lower; P5 scrub if any
profile asks; P6 missing target fails, no unique attachment denies; P8 link does not widen; P9 scrubbing
removes loader variables; P11 denials are logged; P12 unconfined means DAC only; the two documented limits
as theorems (`limit_complain_allows_all`, `limit_no_revocation`) (`B:lean/AppArmor/Properties.lean`). Also
27 lemmas on contract shapes and helper models, for example `accum_deny_wins`, `applyModes_allow`, `mangle_no_slash`,
`tableSize_aligned` (`B:lean/README.md`).

### 3.2 P13 and P14

Model A's two open intent/code conflicts are recorded in `/project/20236-12-20-1-better.md` section 5. That
report gives the P14 ruling as "code is right", not yet recorded, and P13 as "decide later".

**P13, capabilities of confined root.**

- A: `kernelDecide` denies with EPERM whenever the request is one of nine listed privileged operations and
  the label is confined. No profile rule can grant them (`A:AppArmor/System/Kernel.lean`, `RootConfined`).
- B: `CapAllowed` holds when the DAC capability check passes and every confining profile of the label has
  the capability in its `caps` mask. `p4_root_restricted` says only that a capability *not granted* by some
  confining profile is refused (`B:lean/AppArmor/Properties.lean`). The function-level model `legacyCap`
  returns success when the capability is allowed and not denied, and also in complain mode
  (`B:lean/AppArmor/Contracts/Part6.lean`).
- So B states the weaker guarantee, the one the campaign report says the kernel implements. If P13 is
  ruled "the kernel is right", B's `CapAllowed` plus `p3_caps_never_raise` is a ready formulation. B gives
  no support for A's stronger reading.

**P14, peer cross check when the requester is unconfined.**

- A: for a peer interaction the decision combines the requester's label decision and the peer's. An
  unconfined requester (empty label) still needs the peer's profile to allow (`PeerCrossCheck`,
  `A:AppArmor/System/Kernel.lean`).
- B, property layer: `CrossCheck` is the same symmetric conjunction, and `p7_cross_needs_both` is its
  unfolding. B's auditor notes it is a fact about the definition, not an independent guarantee
  (`B:lean/AUDIT.md`).
- B, contract layer: `profile_tracee_perm` returns the inner check only when the tracee is confined, the
  tracer is confined and the class is mediated; otherwise it returns success. `aa_may_ptrace` and
  `aa_may_signal` are "zero iff every per-profile result is zero" (`XcheckPost`)
  (`B:lean/AppArmor/Contracts/Part1.lean`, `Part2.lean`, `Models.lean`).
- So B's contracts encode the asymmetry that A's campaign found in the code, while B's P7 does not. B
  records no note on this gap; its README notes only the no-new-privs divergence. Model A's rejected T27
  proof is the same gap seen from the other side.

### 3.3 Other disagreements on what AppArmor guarantees

- **Explicit deny under complain mode.** A proves an explicit denial is refused in every mode
  (`Profiles.p2`). B's `ProfileAllows` returns `True` for complain mode, and `limit_complain_allows_all`
  proves it (`B:lean/AppArmor/Structure.lean`, `Properties.lean`). B's own helper model disagrees with
  that: `applyModes` excludes denied bits from the complain set (`B:lean/AppArmor/Contracts/Models.lean`).
- **Wrong hat token.** A: the task is killed and the label does not change (`Task.p4`). B: the call
  returns an access error; nothing is said about killing (`hatReturn`, `RestorePost`).
- **No-new-privs.** A requires the new label to allow a subset of requests (`Narrower`). B requires the
  new label to contain every current profile name (`Narrows`). B's exec contract uses a third rule taken
  from its outline, and its README says so (`B:lean/README.md`, "Notes for step 3").
- **Removal.** B: a removed profile's tasks resolve to unconfined and are not re-attached
  (`detach_no_reattach`). A: a refresh keeps the old profile when the name is no longer loaded
  (`Task.step`, `refresh`).
- **Complain and capabilities.** B's `legacyCap` grants in complain mode; A's P16 says a restriction outside
  policy is never lifted by complain mode. Step 3 will meet both at the capability hook.

## 4. Rigor

| | A | B |
|---|---|---|
| Axioms beyond `propext`, `Classical.choice`, `Quot.sound` | none (`A:AUDIT.md` check 2) | none (`B:lean/AUDIT.md` check 2) |
| Declared idealizations | none (`A:IDEALIZATIONS.md`) | I1–I6 as structures with `I<n>_nonvacuous`, never used as hypotheses (`B:lean/AppArmor/Idealizations.lean`) |
| Stated but unproved | P22 (liveness) | none; all 745 contracts are `[def]` in both |
| Non-vacuity | one `_excludes` witness per invariant | for idealizations and three contract shapes only |
| Properties true by construction | not flagged by the audit | flagged: P1, P7, P8, `limit_no_revocation` (`B:lean/AUDIT.md`) |

- **A's proofs are deeper but several are also definitional.** P11, P13 and P16 hold because `kernelDecide`
  has one dedicated branch for each, keyed on a free input flag (`allocOk`, `priv`, `hardcoded`). The
  invariant then only says "the log records what the function returns". Proofs with content beyond the
  definition include P9, P10, P12, P17, P18, P19 and P24–P27.
- **A's `_excludes` witnesses are unreachable states** built by hand (`withLog`), which show the predicate
  is not trivially true. They do not show that the hypotheses of the property are reachable.
- **A has undeclared idealizations.** The request is an abstract number, so "the compiled policy computes
  the profile's permissions" (B's I1) is assumed silently. "Every access reaches a hook" (B's I2) is not
  stated at all. `verified` and `priv` stand for unpack verification and the privilege check.
- **Contract strength, A** (`A:README.md`): 349 `opaque` (47%), 97 `codes` (13%), 243 `refines` and 50
  `writes` (39%), 6 `functional`. A `refines` contract carries a witness that its action set can step and is
  not the whole action type, but relates neither arguments nor result to the step taken.
- **Contract strength, B** (counted by shape in `B:lean/AppArmor/Contracts/Part1…7.lean`): 141
  precondition-only (`void` 98, `pred` 13, `kunit` 30); 202 result-set (`errno`, `zero`, `count`, `ptr`); 402
  relational (`mk` 250, `wraps`/`gated`/`allOf` 77, refcount 38, `unpack` 10, pure 13, parameter 14). Many
  relational ones take the callee's result as an unconstrained input (`inner`), so they specify glue, not
  end-to-end behaviour. No theorem links a contract to a P-property.
- **B's properties are not about executions.** With no state and no reachability, nothing in B says a
  bad state is never reached; each theorem is a one-step fact about a pure function.
- **Evidence downstream.** B's README reports 96 functions VERIFIED out of 176 with a verdict, on a
  patched Frama-C, with the ledgers not in the snapshot (`B:README.md`); these figures could not be
  checked here. A's report of this morning lists three functions verified for P20 and one rejected proof for P14
  (`/project/20236-12-20-1-better.md` section 4).

## 5. What A could learn from B, ranked

1. **Give the security-relevant functions relational contracts.** This is the largest gap and the cause of
   the T27 rejection. Concrete candidates, all opaque or unbounded in A and specified in B:
   - `aa_may_manage_policy`: opaque in `A:AppArmor/Contracts/C7.lean`; in B a three-input function with
     `mayManagePolicy_needs_admin` (`B:lean/AppArmor/Contracts/Part7.lean`). It is the function P20 rests on.
   - `profile_tracer_perm`, `profile_tracee_perm`, `aa_may_ptrace`, `aa_may_signal`
     (`B:lean/AppArmor/Contracts/Part1.lean`, `Part2.lean`).
   - `profile_capable`, `aa_capable`, `apparmor_capget` (`Part6.lean`, `Part2.lean`).
   - `x_to_label` (opaque in `A:AppArmor/Contracts/C5.lean`), `apparmor_bprm_creds_for_exec`, `aa_change_hat`.
   - The module parameter handlers (`ParamPost`, `BootParamPost`, `Part3.lean`), which carry A's P12.
2. **Restate P13 and P14 in B's terms once the rulings are recorded.** P13 as "a capability is usable only
   if every confining profile grants it, and the effective set is never raised". P14 as a cross check
   conditional on both sides being confined. This needs the human ruling and an architecture change first.
3. **Declare the idealizations.** At least B's I1 (compiled policy faithful), I2 (complete mediation) and
   I4 (newest-label resolution, which would give P22 a home). Each should have a non-vacuity theorem and
   a row in the trusted base.
4. **Add a caller-side assumption vocabulary.** B's `Assume` (valid, locked, rcu, sleep, ref, current,
   boot, bounds, zero, hook, init) gives every contract a precondition (`B:lean/AppArmor/Contracts/Basic.lean`).
   A's contracts have none, so step 3 invents them per function.
5. **Model the permission set, not one allow bit.** B's eight masks with `accum`, `applyModes` and
   `CheckPost` let it state deny precedence, quiet, audit and complain at the level the code works
   (`B:lean/AppArmor/Contracts/Models.lean`). A's `allow`/`deny : Req → Bool` cannot express audit selection.
6. **Model DAC and the unconfined case.** "Never beyond DAC" and "unconfined means DAC only" are in A's
   architecture section 1 but in no A property. Then give exec transitions semantics (fallback, attachment
   ambiguity, scrubbing), link safety and rlimits.
7. **Adopt two audit habits.** Flag theorems that hold by unfolding a definition, and keep a "notes for
   step 3" list of places where outline and architecture differ (`B:lean/AUDIT.md`, `B:lean/README.md`).
8. **Triage oddities and formalise a few.** B tags each oddity with a kind and proves four of them as
   statements about its models (`B:lean/AppArmor/Oddities.lean`).

## 6. What A has that B lacks

- Transition systems, reachability and invariants, with `call_preserves` linking a `refines` contract to
  every invariant of its system (`A:Cleanroom.lean`), and a non-vacuity witness for every invariant.
- Policy-set atomicity, no orphan child, hierarchical names (`A:AppArmor/System/Loader.lean`); the
  forwarding record and reference lifecycles (`Forward.lean`, `Profiles.lean`, `Labels.lean`).
- The secid table and its non-exposure to user space (`Secid.lean`).
- DFA well-formedness, bounded walks and the two minimisation laws (`Matcher.lean`, `Policy.lean`).
- Boot state, the enabled parameter, registered hooks, global complain mode, fail-closed allocation
  failure (P11), kill mode with its consequence, a prompt answer input (`Kernel.lean`, `Policy.lean`).
- Upward invisibility of namespaces (first half of P10, `Namespace.lean`).
- A component map C1–C13 that the step-3 catalogue is keyed on (`A:PROPERTIES.tsv`).

## 7. Limits of this comparison

- Nothing was compiled: theorem counts are `grep` counts, and "no axiom" rests on the two audit files plus
  a keyword `grep`.
- The models come from different outlines (72 against 136 oddities) and different intent documents (27
  against 12 properties), so part of every difference above is a difference of intent, not of modelling.
- B's architecture, outline, ACSL overlay and ledgers are not in the repository and its six candidate
  findings are withheld (`B:README.md`); whether any of them is the P13 or P14 behaviour is not known.
