# Common Criteria (`cc` driver) campaign on the Linux AppArmor LSM

This directory is a snapshot of a campaign that AWP generated with
`--driver cc` and ran as `/time-loop linux/security/apparmor 96`. The
target is `linux/security/apparmor` from Linux 7.4-rc6. The campaign
asks one question: **what can be done with regard to the Common
Criteria at EAL7?** The answer is a CC-EAL7-ready assessment, not a
certification. No certificate is granted or implied.

**The campaign was still running when this snapshot was taken.**

| Item | Value |
|---|---|
| Campaign start | 2026-12-12 17:42 UTC |
| Campaign deadline | 2026-12-16 17:42 UTC (96 h budget) |
| Last wake recorded in the interim report | 2026-12-14 14:37 UTC (44.9 h elapsed, 51.1 h remaining) |
| Snapshot taken | 2026-12-14 14:52 UTC |
| Campaign project commit | `1df913b` (2026-12-14T14:38:08+00:00) |
| Loop stage at snapshot | stage 1 (enforcement); the budget-fired evaluation (stage 2) had not run yet |

The snapshot holds three things:

- `lean/`: the code-blind Lean 4 model of record, as a Lake project.
- `rocq/`: the code-blind Rocq model of record of a second campaign on
  the same scope (see [The Rocq model](#the-rocq-model-rocq)).
- `README.md`: this file.

It holds nothing else: no kernel source, no ACSL overlay, no logs, and no
prover caches. Names such as `architecture-3.md` refer to files of the
campaign project, which are not part of this snapshot.

## What was done

The `cc` driver (experimental; see [docs/usage.md](../../../docs/usage.md),
*Drivers*, and [design/cc-driver-impl.md](../../../design/cc-driver-impl.md))
takes a C code base through the three-step cleanroom and then through a
simulated CC:2022 EAL7 evaluation. Under `/time-loop` the loop drives `/cc`
in stages until the deadline. The deadline is the only stop.

1. **Cleanroom step 1, English extraction.** Extractor sessions wrote an
   outline of every function of the 25 `.c` files in scope: 745 functions
   and 136 "oddities" (surprising behaviours noted for later triage). An
   architectural intent was then written from documentation that a person
   approved. Revision 3 of that document is the architecture of record
   (decision H2).
2. **Cleanroom step 2, the code-blind Lean 4 model.** A model author
   wrote `lean/` from the outline and the architecture only. That author
   never saw the C code. It ran as a separate headless session inside a
   `bwrap` sandbox, and the barrier record was checked each cycle. A
   separate model auditor rebuilt the model and checked its axioms, its
   coverage and its grades (`lean/AUDIT.md`: `barrier: HELD`,
   `sandbox: yes`, `Auditor: PASS`).
3. **Cleanroom step 3, enforcement by Frama-C/WP.** Each translation unit
   was annotated with ACSL in `//@` comments on a copy of the pristine C.
   Pure WP (`frama-c -wp -wp-rte`) then proved that the C enforces the
   property the Lean model states for each function. The method:
   - no EVA, which keeps the trusted base small;
   - the **Bytes** memory model, chosen as the most faithful model for
     kernel code that casts pointers;
   - Alt-Ergo and Z3, and Coq for a few goals;
   - every ACSL clause carries a `lean:` comment naming the Lean source it
     transcribes (Gate Φ).

   A function is recorded **VERIFIED** only if all of the following hold:
   - every goal is proved in one complete run;
   - a deliberately false canary goal stays unproved (non-vacuity);
   - WP smoke tests find no "Doomed" (annotation-unreachable) code;
   - the faithfulness check passes: stripping the `//@` lines gives back
     the pristine source byte for byte.

   Every unproved callee contract, caller obligation and tool axiom is
   recorded in the trusted-base ledger `tcb.tsv`. For some parsers an
   independent harness (Oracle B) cross-checks the alarm set, and a seeded
   defect must be caught.
4. **CC evaluation layer (`cc7-sl`).** Disjoint actors reach verdicts on
   the 210 EAL7 work units against the CC:2022 corpus. Those actors are
   an ST author, an evaluator, a tester, a vulnerability analyst, a
   Lean-to-ACSL correspondence auditor and a certification-body monitor.
   Their outputs are a readiness report, a gap register and a simulated
   ETR.

   A readiness pass ran on 2026-12-12, on the model alone. Its verdict was
   "not EAL7-ready", with 15 gaps in the register and a projected outcome
   of INCONCLUSIVE at best on the full boundary. At the time of the
   snapshot, the full evaluation had not run yet. It fires either when
   enforcement is done or when a quarter of the budget is left.

The loop never pushes or publishes anything. A git push guard blocks
pushes, and decision H7 of the campaign says nothing is sent, published or
landed.

## Results at the snapshot

The headline numbers come from the campaign's interim report. A script
generates that report from the verdict ledgers: `verdicts.tsv` and
`verdicts-provisional.tsv`, where the latest row for each (unit,
function) key wins. Most rows are **PROVISIONAL**: they were produced
with the patched Frama-C frontend (decisions L1 and O5), not with a stock
release.

| View | Functions with a verdict | VERIFIED | RESIDUE(C) | PARSE-BLOCKED |
|---|---|---|---|---|
| `verdicts.tsv` | 14 | 8 | 6 | 0 |
| `verdicts-provisional.tsv` | 176 | 96 | 80 | 0 |
| combined | 176 | 96 | 80 | 0 |

RESIDUE(C) means that a goal is still unproved: a timeout, a
memory-model limitation or an open contract. It does not mean a
violation. Candidate violations are recorded separately (see *Findings*).

All 25 in-scope `.c` files have ledger rows. Per area:

| Area | Combined per-function verdicts | Status |
|---|---|---|
| `lsm.c` LSM hooks | 35 of 39 VERIFIED | Verified: the file-path hooks (`apparmor_path_*`, including `path_rename` 91/91), the file and inode hooks (`file_permission`, `file_lock`, `mmap_file`, `file_mprotect`, `inode_getattr`), the mount hooks (`sb_mount`, `sb_umount`, `sb_pivotroot`, `move_mount`), and the entry points `apparmor_capable`, `apparmor_cred_prepare`, `apparmor_ptrace_access_check`, `apparmor_ptrace_traceme` and `apparmor_task_kill`. Open: `aa_get_buffer`, `aa_put_buffer`, `do_setattr`, `mnt_idmap` |
| ptrace gate (`task.c`) | 3 of 6 VERIFIED | Verified: `aa_may_ptrace` with `profile_tracer_perm` and `profile_tracee_perm` (233/233), and `aa_set_current_onexec`. Open: `aa_replace_current_label`, `aa_restore_previous_label`, `aa_set_current_hat` |
| signal gate (`ipc.c`) | 0 of 2 VERIFIED | `aa_may_signal` is at 185/186 goals; the `lsm.c` hook `apparmor_task_kill` is VERIFIED |
| `secid.c` | 8 of 8 VERIFIED | secid allocation and the secctx conversions |
| `policy_ns.c`, `lib.c`, `audit.c` | 2/2, 3/3, 1/1 VERIFIED | namespace visibility (`aa_ns_visible`), permission accumulation and mode application, audit-type selection |
| `domain.c` | 3 of 4 VERIFIED | `profile_transition`, `x_to_label`, `change_profile_perms`. Open: `find_attach` |
| `af_unix.c` | 6 of 8 VERIFIED | bind and fs-path permissions. Open: `profile_peer_perm`, `aa_sunaddr` |
| `apparmorfs.c` | 5 of 12 VERIFIED | write-access check and multi-transaction helpers. Open: query paths, `ns_mkdir_op`, `ns_rmdir_op` |
| `label.c`, `match.c`, `policy.c`, `crypto.c`, `file.c`, `resource.c`, `capability.c`, `mount.c`, `af_inet.c` | partly VERIFIED (5/8, 3/6, 2/4, 2/4, 3/9, 2/6, 1/3, 1/2, 1/8) | mixed |
| policy unpack parsers (`policy_unpack.c`) | 4 of 15 VERIFIED | Verified: `aa_inbounds`, `aa_unpack_X`, `verify_dfa_accept_index`. The `aa_unpack_*` readers carry Oracle-B harnesses with the seeded defect caught, but remain RESIDUE(C) with 2 to 4 open goals each (memcpy validity and separation) |
| `ipc.c`, `net.c`, `path.c`, `policy_compat.c`, `procattr.c` | 0 VERIFIED | RESIDUE(C) |
| `policy_unpack_test.c` | no per-function row | PARSE-BLOCKED |

**Trusted base.** The ledger `tcb.tsv` has 192 entries, bucketed by how
reducible each one is:

- IRREDUCIBLE: 50, including the six idealizations H3.1 to H3.6 of the
  model;
- REDUCIBLE: 55;
- MIXED: 13;
- LOOP-DISCHARGEABLE: 17;
- OPEN: 7;
- the rest are smaller buckets.

The 55 REDUCIBLE entries and the reducible parts of the 13 MIXED entries
block the terminus of the loop. That is, they are unfinished work, not
accepted assumptions.

**Open human decisions.** A questions document (Q1 to Q15) is addressed to
the authorizing official. It asks, for example:

- whether to accept particular trusted-base items and the memory model's
  pointer/integer axioms;
- whether goals that are dead only because of the build configuration are
  acceptable;
- whether the six idealizations of the model stand;
- whether the ACSL transcriptions are faithful to the Lean (H5, Gate Φ);
- whether two of the candidate findings are code bugs or intended
  semantics.

The trusted-base ledger and the questions document are not reproduced
here.

## The Lean model (`lean/`)

`lean/` is a pure Lean 4 Lake project. It has no Mathlib and no
dependencies, and its toolchain is `leanprover/lean4:v4.35.0`. It contains
no `axiom` and no `sorry`. It was copied from the files that git tracks in
the campaign project, without build outputs.

```
lean/
├── .gitignore              ignores .lake/
├── lakefile.toml           package apparmor-formal 0.1.0, one lean_lib AppArmor
├── lake-manifest.json      no packages
├── lean-toolchain          leanprover/lean4:v4.35.0
├── README.md               module map, grades ([thm]/[def]/[assumed]) of every name, notes for step 3
├── AUDIT.md                the model auditor's record
├── IDEALIZATIONS.md        I1–I6
├── AppArmor.lean
└── AppArmor/
    ├── Purpose.lean
    ├── DataModel.lean
    ├── Structure.lean
    ├── Identity.lean
    ├── Lifecycle.lean
    ├── Properties.lean
    ├── Oddities.lean
    ├── Idealizations.lean
    └── Contracts/
        ├── Basic.lean
        ├── Models.lean
        ├── Part1.lean … Part7.lean
        └── All.lean
```

| Module | What it models |
|---|---|
| `AppArmor.lean` | Root; imports every module |
| `AppArmor/Purpose.lean` | §1 Purpose and roles: roles, deployments, confined and unconfined labels |
| `AppArmor/DataModel.lean` | §2 Data model: permission masks, errno values, file permissions and exec qualifiers, rule kinds, permission sets (deny wins over allow), profiles, labels (stacks), namespaces, audit records, environment scrubbing |
| `AppArmor/Structure.lean` | §3 Structure: per-profile decision by mode, label (stack) decision over every profile, DAC-then-hook composition, the owner conditional |
| `AppArmor/Identity.lean` | §4 Identity and trust: label names as peer objects, the namespace tree and visibility, MAC-admin per namespace, the two-sided cross check (`CrossCheck`), profile change rights |
| `AppArmor/Lifecycle.lean` | §5 Lifecycle and state: module state, the policy store (add, replace, remove), detach on removal, exec transitions with fallbacks and stacking, no-new-privs, hats and the return token, namespace lifetimes |
| `AppArmor/Properties.lean` | §6 The intended security properties P1–P12 (for example `p2_default_deny`, `p7_cross_needs_both`, `p10_needs_admin`) and the documented limits, as theorems over the model |
| `AppArmor/Contracts/Basic.lean` | The `Contract` structure and the contract shapes (model-equal, gated, errno, refcount, unpack, signature-only, …) |
| `AppArmor/Contracts/Models.lean` | Small executable models used by the semantic contracts: permission accumulation, mode application, permission check, prepend, name mangling, DFA run, and others |
| `AppArmor/Contracts/Part1.lean` … `Part7.lean` | One `Contract` per outline function, in outline order (183 + 100 + 100 + 100 + 100 + 83 + 79), grouped by source file as each header lists |
| `AppArmor/Contracts/All.lean` | `allContracts` and `total_count : allContracts.length = 745` |
| `AppArmor/Oddities.lean` | The 136 outline oddities with a triage kind, plus formal readings of some of them (for example `odd_match_mnt_flags_high_bits`) |
| `AppArmor/Idealizations.lean` | The idealizations I1–I6 as structures (never used as hypotheses of a theorem), each with a non-vacuity theorem `I<n>_nonvacuous` |

The two text files beside the sources:

- **`AUDIT.md`** is the model auditor's record. It gives the SHA-256 of
  the outline, the architecture and the model; the barrier and sandbox
  status; and four checks:
  - the build is green with no warnings;
  - `#print axioms` on all 94 `[thm]` theorems shows only `propext`,
    `Classical.choice` and `Quot.sound`;
  - coverage: 745 contracts matching the outline exactly, one module per
    architecture section, and 136 oddities;
  - idealizations.

  It also records observations. One of them: `p1_mandatory`,
  `p7_cross_needs_both` and `p8_link_no_widen` hold by unfolding a
  definition, so they are facts about the model's definitions, not
  independent guarantees.
- **`IDEALIZATIONS.md`** lists the six things the model assumes but does
  not model:
  - I1: the compiled policy (DFA and permission table) is faithful;
  - I2: mediation is complete (every access reaches a hook);
  - I3: the kernel decides with DAC first, then the hook;
  - I4: labels are resolved to the newest loaded version;
  - I5: the hat return secret is not observable from the hat;
  - I6: hosts on a labelled network share one policy.

  These are the H3.1–H3.6 rows of the trusted base.

## The Rocq model (`rocq/`)

`rocq/` comes from a second campaign on the same directory, generated by
a later AWP (depth format 2, Rocq instead of Lean) and run with the same
command, `/time-loop linux/security/apparmor 96`.

| Item | Value |
|---|---|
| Target | `linux/security/apparmor` from Linux 7.3.10 |
| Campaign start | 2026-12-22 00:51 UTC |
| Campaign deadline | 2026-12-26 00:51 UTC (96 h budget) |
| Model of record | `model-sha256` `6cf371b259cb…` in `AUDIT.md`; its files last changed at cycle 148 (2026-12-22 22:47 UTC) |
| Snapshot taken | 2026-12-25, while stage 1 (enforcement) was running |

The model is Rocq 9.2 with its standard library only: 26 files, about
32,000 lines. It was written from the architectural intent and the English
outline, by a model author that never saw the C code. It was copied from the
files that git tracks in the campaign project, without build outputs; the
copy is byte-identical to them.

```
rocq/
├── .gitignore              ignores the build outputs (*.vo, *.glob, …)
├── _RocqProject            -Q theories AppArmor, and the files in build order
├── README.md               module map, grades ([thm]/[def]) of every name, notes for step 3
├── AUDIT.md                the model auditor's record (Auditor: PASS)
├── IDEALIZATIONS.md        I12, the one assumption on the environment
├── ABSTRACTIONS.tsv        what the model abstracts, each row tied to a line of the architecture
├── PROPERTIES.tsv          the security properties P1–P67
├── RELIES.tsv              depth format 2: how each contract relates to the properties (195 implies, 274 differs)
└── theories/
    ├── Cleanroom.v         the prelude: systems, and the forms of a contract
    ├── DataModel.v, PermissionCheck.v, MatchEngine.v, PolicyLoader.v, Namespaces.v,
    ├── LabelStore.v, Release.v, Confinement.v, CrossCheck.v, Delegation.v,
    ├── TrustedHelper.v, PolicyCompiler.v, SecidTable.v     the system layer, C1–C11
    ├── Oddities.v          the 56 oddities of the outline
    └── Contracts/          Base, Perms, Hooks, Match, Unpack, Loader, Spaces, Labels,
                            Tasks, Files, and All (`allContracts`, 745 contracts)
```

`AUDIT.md` records seven checks, among them:

- the 26 files compile with Rocq 9.2, with no output;
- `Print Assumptions` on the 562 names graded `[thm]` prints `Closed under
  the global context`, and `rocqchk` reports no axiom;
- 745 contracts, one per function of the outline, and 56 oddities.

The model admits no axiom. Its one assumption on the environment is I12
(the differential encoding of compiled policy), a predicate used as a guard,
with a non-vacuity theorem.

To check the Rocq model on its own:

```bash
cd rocq
rocq makefile -f _RocqProject -o Makefile.rocq
make -f Makefile.rocq
```

## Findings

The campaign recorded six candidate findings in AppArmor's authorization
and mediation logic. They are kept private pending upstream reporting and
are not part of this example.

## Contributions to the kernel

The following contributions to the Linux kernel were done thanks to the
Lean model in [`lean/`](lean/):

- <https://lore.kernel.org/linux-security-module/20261213165752.1477921-1-fabrice.derepas@canonical.com/>
- <https://lore.kernel.org/linux-security-module/20261213181201.1545866-1-fabrice.derepas@canonical.com/>
- <https://lore.kernel.org/linux-security-module/20261213184004.1571290-1-fabrice.derepas@canonical.com/>
- <https://lore.kernel.org/linux-security-module/20261214142426.40663-1-fabrice.derepas@canonical.com/>

## How to reproduce

Generate a `cc` project and start the harness in a workshop, as in the
other examples and [docs/usage.md](../../../docs/usage.md). The CC:2022
corpus must be imported once (see
[cc-specs/README.md](../../../cc-specs/README.md)).

```bash
cc-specs/import-cc-specs.py --download
./auto-wp.py --c --harness <harness> --driver cc linux-apparmor   # harness choices: docs/usage.md
cd linux-apparmor
workshop launch
workshop shell
```

In the workshop, unpack the Linux 7.4-rc6 sources as `linux/`, start the
harness, and type:

```
/time-loop linux/security/apparmor 96
```

The single-pass alternative is `/cc linux/security/apparmor
linux-security-apparmor-analysis`; `--from` and `--to` select phases.

To check the Lean model on its own:

```bash
cd lean
lake build
```

With the pinned toolchain, the build finishes with "Build completed
successfully (21 jobs)".
