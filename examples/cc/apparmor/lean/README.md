# AppArmor — formal model (Author B)

A Lake project in pure Lean 4 (no Mathlib), written from `outline.json`
and `architecture.md` only. Build with `lake -d model build`.

## Module map

| Module | Content |
|---|---|
| `AppArmor.lean` | root, imports every module |
| `AppArmor/Purpose.lean` | §1 Purpose and roles: roles, deployments, confined / unconfined labels |
| `AppArmor/DataModel.lean` | §2 Data model: masks, errno values, file permissions and exec qualifiers, rule kinds and qualifiers, permission sets, profiles, labels (stacks), namespaces, audit records, environment scrubbing |
| `AppArmor/Structure.lean` | §3 Structure: components, network parts, per-profile decision by mode, label (stack) decision, DAC-then-hook composition, owner conditional |
| `AppArmor/Identity.lean` | §4 Identity and trust: label names as peer objects, namespace tree and visibility, MAC-admin per namespace, mutual-consent cross-check, profile change rights |
| `AppArmor/Lifecycle.lean` | §5 Lifecycle and state: module state, policy store (add / replace / remove), tasks and detach-on-removal, exec transitions with fallbacks and stacking, no-new-privs, hats, revalidation, namespace lifetimes, stack mode reporting |
| `AppArmor/Properties.lean` | §6 Intended security properties P1–P12 and the documented limits |
| `AppArmor/Contracts/Basic.lean` | the `Contract` structure and the contract shapes |
| `AppArmor/Contracts/Models.lean` | executable models used by the semantic contracts (permission accumulation, mode application, permission check, prepend, mangling, …) |
| `AppArmor/Contracts/Part1.lean` … `Part7.lean` | one `Contract` per outline function, outline order (183 + 100 + 100 + 100 + 100 + 83 + 79) |
| `AppArmor/Contracts/All.lean` | `allContracts`, `total_count : allContracts.length = 745` |
| `AppArmor/Oddities.lean` | the 136 oddities, labelled, and their formal readings |
| `AppArmor/Idealizations.lean` | idealizations I1–I6 and their non-vacuity theorems |

Contract names and oddity texts were checked against `outline.json`
(745 keys, 136 oddities, no duplicates, no unknown names, oddity texts
identical).

## Grades

`[thm]` Lean proved it · `[def]` Lean only states it · `[assumed]` an
abstract field step 3 will assume of the code. `#print axioms` on every
`[thm]` below shows at most `propext`, `Classical.choice`, `Quot.sound`.

### §1 Purpose and roles (`AppArmor`)

- `[def]` `Role`, `Deployment`, `Confined`, `Unconfined`
- `[thm]` `unconfined_label_unconfined` — the unconfined profile's label is unconfined
- `[thm]` `not_confined_of_unconfined`

### §2 Data model (`AppArmor`)

- `[def]` `Mask` and its operations; `Perms`, `Perms.denied` (deny wins over allow); `FilePerm`, `XMode`, `XQual`, `RuleKind`, `Qual`, `Mode`, `AuditMode`, `Profile`, `unconfinedProfile`, `Label`, `childName`, `stackName`, `nsQualified`, `nullPrefix`, `NsLifetime`, `Namespace`, `AuditRecord`, `AuditTag`, `dangerousVar`, `execEnv`, `Errno.*`
- `[thm]` `Mask.sub_refl`, `Mask.sub_trans`, `Mask.inter_sub_left`, `Mask.inter_sub_right`, `Mask.diff_sub`, `Mask.sub_union_left`, `Mask.empty_isEmpty`
- `[thm]` `execEnv_scrub_clean` — a scrubbed environment holds no loader variable

### §3 Structure (`AppArmor`)

- `[def]` `Component`, `NetPart`, `Denies`, `ProfileAllows` (by mode; prompt modelled with no answer), `LabelAllows` (every profile of the stack), `Access` (DAC ∧ AppArmor), `FileReq`, `ownerFilter`
- `[thm]` `ownerFilter_sub` — owner-conditional rules only restrict
- `[thm]` `access_needs_dac`

### §4 Identity and trust model (`AppArmor`)

- `[def]` `labelName`, `peerObj`, `NsTree`, `NsTree.Above`, `NsTree.Sees`, `AdminCaps`, `MayManage`, `CrossReq`, `CrossCheck`, `MayChangeProfile`, `StackCrossesAtMostOne`
- `[thm]` `NsTree.sees_self`, `NsTree.sees_child` — a parent sees its descendants
- `[thm]` `unconfined_may_change` — an unconfined task may enter any loaded profile

### §5 Lifecycle and state (`AppArmor`)

- `[def]` `ModuleState`, `ModuleAccess`, `Store`, `Store.lookup`, `Store.has`, `Store.add`, `Store.replace`, `Store.remove`, `Task`, `Task.resolve`, `detach`, `ExecResult`, `execStep`, `bestMatch`, `unconfinedExecQual`, `execStack`, `Narrows`, `NnpAllows`, `HatState`, `hatReturn`, `Revalidate`, `nsRemovable`, `ReportedMode`, `stackMode`
- `[thm]` `Store.add_dup_fails` — add fails on an existing name
- `[thm]` `Store.remove_not_has`
- `[thm]` `detach_no_reattach` — a removed profile is not re-attached to running tasks by a reload
- `[thm]` `stack_narrows` — adding profiles to a stack narrows
- `[thm]` `hatReturn_wrong_token` — return from a hat needs the secret
- `[thm]` `persistent_only_explicit`

### §6 Intended security properties (`AppArmor`)

- `[thm]` P1 `p1_mandatory`
- `[thm]` P2 `p2_default_deny`, `p2_deny_precedence`
- `[thm]` P3 `p3_never_beyond_dac`, `p3_caps_never_raise`, `p3_rlimit_lowers`; `[def]` `maskCaps`, `lowerHard`
- `[thm]` P4 `p4_root_restricted`; `[def]` `CapAllowed`
- `[thm]` P5 `p5_stack_intersection`, `p5_stack_never_more_permissive`, `p5_stack_hard_lowers`, `p5_scrub_if_any`; `[def]` `stackHard`
- `[thm]` P6 `p6_missing_target_fails`, `p6_stack_any_fail`, `p6_no_unique_match_denied`, `p6_nnp_only_narrowing`, `p6_nnp_allows_stacking`
- `[thm]` P7 `p7_cross_needs_both`
- `[thm]` P8 `p8_link_no_widen`; `[def]` `LinkOk`
- `[thm]` P9 `p9_scrub_removes`
- `[thm]` P10 `p10_needs_admin`, `p10_other_ns_unchanged`; `[def]` `PolicyOp`, `updateNs`
- `[thm]` P11 `p11_enforce_denial_logged`, `p11_complain_logs`; `[def]` `Logged`
- `[thm]` P12 `p12_unconfined_allows`, `p12_unconfined_only_dac`
- `[thm]` limits: `limit_complain_allows_all`, `limit_no_revocation` (the latter holds by definition of `openLabelAfterReplace`)

These theorems are about the model of §2–§5. They become statements about
the code only through the contracts and idealizations below.

### Contracts (`AppArmor.C`)

- `[def]` `Contract`, `allContracts` — **all 745 contracts are `[def]`**: each states `pre`/`post` the code may conform to.
- `[thm]` `total_count : allContracts.length = 745`, and `part1_count` … `part7_count`.
- `[assumed]` the caller-side facts of a call context (`Ctx`, `Assume`: valid pointers, locks, RCU, sleepable context, references, current task, boot, bounds, zero refcount, hook context, initialised data) — the `pre` of every context-observed contract; step 3 assumes them of the callers.

Strength of the contracts, by shape (see `Contracts/Basic.lean`):

| Shape | What `post` constrains |
|---|---|
| `mk` with a model (`accum`, `applyModes`, `CheckPost`, `prependModel`, `mangle`, `dfaRun`, `xToLabel`, `privRestricted`, `mayManagePolicy`, …) | the result equals / satisfies the model |
| `gated`, `allOf`, `wraps` | result as a function of the inner checks (0 iff all pass; unconfined gives 0) |
| `errno`, `count`, `zero`, `ptr` | the set of possible results (0 / count / listed negative errors / pointer outcome) |
| `getRef`, `putRef`, `release`, `getNot0` | reference count effect |
| `unpack` | read head restored on failure, advanced within bounds on success |
| `void`, `pred`, `kunit` | **only the precondition**; the result is not constrained (effects described in the outline only). Step 3 should treat these as signature-level contracts. |

Proved facts about the contract models:

- `[thm]` `needs_allOk`, `errno_satisfiable`, `getRef_satisfiable`, `putRef_frees_last` (the shapes are satisfiable)
- `[thm]` `accum_allow_narrows`, `accum_allow_within_addend`, `accum_deny_keeps`, `accum_deny_wins`, `accumRaw_allow_narrows` (accumulation is an intersection; deny wins)
- `[thm]` `applyModes_allow` (modes never change allow / deny)
- `[thm]` `prepend_never_underflows`, `mangle_no_slash`, `getNot0_never_revives`
- `[thm]` `mmap_private_no_write`
- `[thm]` `param_denied_unprivileged`, `isSubset_self`, `merge_contains`, `nextConfined_le`
- `[thm]` `select_enforce_denied`, `tableSize_aligned`, `unpackX_in_bounds`
- `[thm]` `dfaRun_nomatch`, `consistent_denied_iff`, `xindexIsSubset_refl`
- `[thm]` `xToLabel_missing_fails`, `privRestricted_narrows`
- `[thm]` `mayManagePolicy_needs_admin`

### Oddities (`AppArmor.Odd`)

- `[def]` `oddities` — the 136 oddities with a triage `kind`
- `[thm]` `oddities_count : oddities.length = 136`
- `[thm]` `odd_dfa_map_xindex_collision` — bit 0x80 and old index 1 give the same index
- `[thm]` `odd_lookupn_empty_is_unconfined` — a 0-length prefix compare accepts the empty name as `unconfined`
- `[thm]` `foldl_skip`, `odd_match_mnt_flags_high_bits` — flags above bit 31 are never matched

### Idealizations (`AppArmor.Ideal`)

- `[assumed]` I1–I6, see `IDEALIZATIONS.md`
- `[thm]` `I1_nonvacuous` … `I6_nonvacuous`

## Notes for step 3

- No-new-privileges: the architecture (§5, §6.6) allows under nnp only
  transitions that *narrow* (judged by profile set; adding a profile to
  the stack narrows) — `NnpAllows` / `Narrows`. The outline's exec hook
  (`apparmor_bprm_creds_for_exec`) instead requires the new label to be an
  *unconfined subset* of the recorded nnp label (`NnpExecPost`). The two
  agree on staying in the same confinement but differ on stacking at exec;
  the contract follows the outline, the property follows the architecture.
- `unpack_tags` / `unpack_tag_headers`: the contracts admit the result 1,
  as the outline describes; see the oddities of the same names.
- The model has no `axiom`; no `sorry`.
