# rust-cc spike review, round 1 (Fable), on `0748b23`

**VERDICT: FIX.** The measured results are real and the pin proof holds. But the record miscounts S1 run (3), overclaims in its headline and in some check rows, and the `rust-cc.md` edits contradict the spike's own S1(c) evidence. Three of the four new findings are worse for PR 2 than the record states.

`E2` = `design/rust-cc-spike/evidence/win-2026-12-31-pin-d58c6ef13/run2-p1-awp.4`.

## What holds

- **The pin.** `d58c6ef13` is the earliest fix: its only parent is `8d926278f`, and it is the only commit after `fd4d85b2c` that changes `is_open_inv_param`. It is in no tag, and is 216 commits after `fd4d85b2c`.
- **The proof.** `E2/pin-proof/summary.txt` shows the parent with an ICE and the fix without one, both on `nightly-2026-12-06`.
- **The dates.** The commit is dated 2026-12-18T13:06:46Z, and `63c9df9ca` merged it at 14:18:24Z, so the rule is met from 2027-01-01T13:06:46Z.
- **The patches.** The patch sha256 values match. P1 and P2 apply at `d58c6ef13`; P1 fails at `7d781eca0` (`traits.rs:131`).
- **The `as_os_str` test.** `vc_view_wrong ✘ (2/3)`, and `view` proves.
- **X4 and X5 are met** (S11, S10).
- **The S-steps.** S2, S4, S9, S10 and S11 hold, and S7 is correctly partial.
- **Hygiene** is clean.

## Findings

### 1. Verdicts and counts

1. **The `deref` count** (`rust-cc-spike.md:350-354`, `:408`, `:427`, PR body): `run3.log:79-125` has 8 purity errors, 7 `deref` and 1 `deref_mut`. One is in scope (`tokens.rs:79`) and 7 are under an E1m. Write "8 ×", "seven under an E1m", and "seven out-of-scope". The total of 9 stands.
2. **The headline** (`:8-9`, commit subject) overclaims. Write: "S1–S4, S6, S7, S9–S11 have run (S7, S8 partial; S5, S12, S13 not run); X4, X5 met, X1a open, X1b not met, five not judged."
3. **X1a** (`:426`): `include` and `process` are nested functions of `sudo_rs::sudoers::analyze`, so they aren't keys (`E2/s10/functions.spans.tsv:512`; `rust-cc.md:2758`). The affected keys are `<Hostname as Deref>::deref` and `analyze`, the largest function at 310 lines. It's a lower bound, since validation aborted before translation. Name the two keys, add "at least", and keep "open".
4. **The S1 row** (`:408`) should read "partial":
   - run (2), the bare pin, wasn't run;
   - run (1) at the new pin used G2's tree with the `#[cfg]`s removed; rerun it on the pristine tree;
   - the by-kind and by-file error list, the lint attributes and the `libpam0g-dev` variants are missing.
5. **S3** (`:371-375`, `:410`) is "partial: resolution and proofs hold (7 of 7)". `scripts/s3.sh:6` greps `lib.rs`, but the macros moved to `macros.rs`. The argument forms, the bare-ident goal comparison and the grouping question are unanswered.
6. **The syn parse claim** (`:390-391`): "208 files parse with syn 2.0.119" has no evidence. Add `s8-parse.sh` and commit its output, or mark the claim "not recorded".
7. **NIT, S6** (`:377-379`): only three of the five constructs have a guarded twin, and the closure case proves either way. Say "three of five", and add a closure whose body must fail.

### 2. The pin

8. **`rust-cc.md` §5.6a (`:2473-2499`) lacks the age rule.** Add: "committed 2026-12-18T13:06:46Z, on `master` from 14:18:24Z by `63c9df9ca`; 13 days old on 2026-12-31; no older commit has the fix; nothing built on it ships, and this PR is not merged, before 2027-01-01T13:06Z". Note also that `d58c6ef13` is the PR's head commit, not a first-parent commit of `master`.
9. **The rule-by-rule check isn't finished** (`rust-cc-spike.md:144-170`, `rust-cc.md:2489-2499`). Re-read `ty_inv.rs` and `elaborator.rs` now. Fold the answer at `:358-366` back into `:164`. Mark the E2-for, N3 and banked-runs rows "open until S5/S12".
10. **Stale ICE files:** delete them from the new-pin `repro/` folders (`E2/repro/`, `run1-p1-awp.3/repro/`). They are byte-identical copies of the old pin's.
11. **NIT, `versions.txt:1`:** it says `fd4d85b2c…+awp.2` for a `d58c6ef13` HEAD, and names an uncommitted P1 sha, `c1b7955b…`. Commit that patch under `patches/awp.3/`, or move the file with a note.
12. **NIT, `scripts/versions.sh:16`:** `+awp.4` uses `<n>` as a revision counter, but `rust-cc.md:2034-2035` defines it as the number of patch files. Align them.

### 3. P1 and P2

13. **§5.5 P1** (`rust-cc.md:2358-2376`) still describes the old patch. Rewrite it against `patches/0001-…patch`:
    - it is now a new `pub(crate)` method of about 55 lines, plus a hunk in `translation/traits.rs`;
    - the citations are now `ctx.rs:570-585` and `std/cmp.rs:21-37`;
    - the trait is matched by diagnostic item;
    - there are at least 5 readers: add `logic_refinement_term` (`traits.rs:134`) and the `contract_of` normalisation (`specification.rs:~515`).
14. **P1's `traits.rs` hunk** isn't shown to be needed at the new pin. The ICE that motivated it was seen at the old pin. Say it's probably still needed (`traits.rs:137-141`), or run c2 once without the hunk.
15. **P2** is correct and minimal. NITs: the Linux scope is stated in prose only (`ffi.rs` is gated by `feature = "std"` alone), and the test list at `rust-cc.md:2453-2458` is numbered out of order.

### 4. The new findings

16. **Inherited contracts** (`rust-cc.md:2494-2495`, `rust-cc-spike.md:164`). The statement contradicts the evidence. `inherited_spec` (`specification.rs:428-455`, `:497-523`) gives every local impl method without a contract the trait's contract.
    - Written comparisons fail too: `vc_eq_Version`, `vc_partial_cmp_Version` and `vc_eq_Name`.
    - The "no `open`" cause is a hypothesis.
    - Mark four passages "to revise after the `#[logic(open)]` and twin runs":
      - `rust-cc.md:1075-1085`;
      - the S1(c) expectation (`:2912-2916`);
      - X7's derived-`__refines` paragraph;
      - §5.5 test (1) (`:2445-2447`), which would fail now: `vc_eq_Q_T` proves 10 of 13.
17. **The E1m ICE is understated** (`rust-cc-spike.md:383-389`, `:427`, `:444-445`).
    - It is a delayed bug ("no errors encountered even though delayed bugs were created"), so run (3)'s 9 errors would have masked it.
    - "Generic" is not established. Read, not run: `specification.rs:515-521` fails for any derived comparison under an E1m whose type has no `DeepModel`, which is the 55 E0277 of G2.
    - Add a non-generic derive under an E1m to `checks/s7.rs`.
    - State that X1b can't be judged until run (3) is clean.
    - The escapes each cost something: models for every out-of-scope derived type, a patch P3′, or an upstream fix, which moves the pin and restarts the two-week clock.
18. **The `deref` question is already answerable.**
    - Upstream does it on purpose: `creusot-std/src/std/ops.rs:221-231` specifies `Deref::deref` and `DerefMut::deref_mut` as `#[check(ghost)] #[requires(false)]`, also at `fd4d85b2c`.
    - `validate/traits.rs:~130-140` tests purity whatever `#[trusted]` says, and `#[check(ghost)]` isn't a version-1 form (`rust-cc.md:1965`).
    - So X1b fails by its own text: the in-scope `tokens.rs:79` is "an untranslatable item of a kind no form removes" (`rust-cc.md:3153`).
    - Record this, and put the choice to the person: admit `check(ghost)` as a form on `deref`/`deref_mut` impl methods, carry a patch, or change target.
19. **The recursion** (`rust-cc-spike.md:449-450`): a variant can't lift it. `validate/terminates.rs:153-181` reports every call-graph cycle (FIXME). Only `trusted` on `analyze`, or on a nested function if E1 may sit there, removes it (`terminates.rs:529-532`). `analyze` likely becomes a `TOOL-LIMIT` row.

### 5. The `rust-cc.md` edits

20. **`rust-cc.md:316`:** write `nightly-2026-12-06`, not `nightly-2026-08-03`.
21. **R2 (`rust-cc.md:2717`):** reopen it. The new pin is an untagged development commit (`0.17.0-dev`).
22. **The framing is still revision 10** at `rust-cc.md:3-4`, `:27`, `:158-159`, `:2119` and `:2932`. Add revision 11, and update these.
23. **NIT:** the PR title still says "local half; not run yet", and `design/rust-cc-spike/README.md:11` still says "Creusot v0.15.0".

## Whether to go on to PR 2

No. Before PR 2:

1. Fix the record and the `rust-cc.md` inconsistencies above.
2. Take the `deref` decision to the person.
3. Get run (3) to zero validation errors, then see whether the E1m ICE appears on sudo-rs. Decide between models, a patch and upstream.
4. Run the `#[logic(open)]` variant and the agreement twins, then revise §4.3, §5.5 test (1) and X7.
5. Run S5, S12 and S13, and the rest of S7 and S8, then judge X2, X3, X6, X7 and X8.
6. Merge nothing that names the pin before 2027-01-01T13:06Z.
