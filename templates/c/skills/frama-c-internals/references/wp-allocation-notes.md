# WP and allocation: what 34.0 does with `\fresh`, `allocates`, `frees` and `T_alloc`

Read when a proof needs a callee's result to be a new block (an allocator
the code calls), or when a stub of an allocator, a `free`, or a freshness
clause is considered. The interim rule that auto-wp applies (one
`allocator` row per allocator, an instance per call site, rule C-V13) is in
`model-acsl-monitoring/references/overlay-ledgers.md`, *Fresh allocations*,
and the forms in `model-acsl-sl/references/obligation-kinds.md`, *A fresh
allocation*; the specification is `design/wp-allocation-freshness.md` of
auto-wp.

> Every statement below is **read from the 34.0 source** (paths under
> `plugins/wp/src/` unless said otherwise) and is *expected*, not measured,
> where WP was not run. SDK test 18 (the reproducer) pins the stock
> behaviour; until it is in the SDK the kind `allocator` is reserved.

## What is translated, and what is not

- `\fresh`, `\allocable`, `\freeable` and `\dangling` are not translated:
  `LogicSemantics.ml:881-884` raises "Allocation, initialization and
  danglingness not yet implemented".
- An `allocates` or `frees` clause of a callee makes WP treat the call as
  "assigns everything", with the warning "Unsupported frees/allocates
  clause" (`cfgCalculus.ml:162-169`); as a goal it is skipped (`:179-187`).
- A prototype with neither clause reads `allocates \nothing` in the ACSL
  and Frama-C modes of the kernel
  (`src/kernel/internals/typing/populate_spec.ml:547-555`). The `allocator`
  row contradicts that default on purpose; it is the reason it is trust.
- `\base_addr` is translated by every model: `MemTyped.ml:629` and
  `MemBytes.ml:831-834` build the address `(base p, 0)`, and the
  `Typed+ref` layer maps it (`MemVar.ml:461-462`; refused for a reference,
  `:463`). Two ranges are separated when their bases differ
  (`MemAddr.ml:405-425`, `r_disjoint`).

## The allocation table at a call

- The typed model has one allocation table chunk (`T_alloc`,
  `MemTyped.ml:112`), rewritten when a scope is entered or left
  (`MemTyped.ml:1098-1111`); the only callers of that rewrite are the
  scope rules (`cfgWP.ml:1446-1447`). No rule allocates a base for a
  callee's result.
- `cc_havoc` (`cfgWP.ml:1282-1284`) havocs the callee's `assigns` domain,
  the value footprint of the assigned locations (`MemTyped.ml:177-208`),
  which never holds `T_alloc`. For a callee with `assigns` and no
  `allocates`/`frees` **the table is the same before and after the call**.
  "Assigns everything" havocs every chunk, `T_alloc` included
  (`Sigma.havoc_any`, `is_framed _ = false`, `MemTyped.ml:164`), and with
  it all caller memory.
- So **no stub makes a heap block invalid and keeps the rest of the
  state**: a `release(p)` with `assigns \nothing` leaves `\valid(p)` true;
  an `ensures !\valid(p)` contradicts the caller's `requires \valid(p)` on
  the one table; a `frees p` havocs everything. Only the scope rule does
  it, for locals. A `check \valid_read(o)` before a call therefore cannot
  exclude a block released earlier: that is the residual assumption of an
  allocator row.
- The quantified clause `\forall q; \old(\valid_read(q)) ==>
  \separated(\result, q)`, beside `\valid(\result + …)` on a stub with no
  `allocates`, is **expected to be contradictory** at `q == \result` (one
  table: the result is valid before the call and separated from itself).
  An SMT prover need not find it; a contradictory stub proves its callers.

## Sizes, casts, and the `assigns` exemption

- Under `Typed` sizes are cells, not bytes: `length_of_object` is 1 for
  every scalar and pointer (`MemTyped.ml:240-252`), and `valid`/`separated`
  multiply a range by it (`MemTyped.ml:1072-1084`, `:1124-1127`).
- A logic pointer cast goes through `M.cast` (`LogicSemantics.ml:474-480`);
  in the default `Typed` (`Fits`, `Factory.ml:334`) it raises "Cast with
  incompatible pointers types" unless `Layout.fits` holds
  (`MemTyped.ml:891-902`, `:925-937`); a `void` object is an `int` cell
  (`ctypes.ml:316-318`). A `char` view `(char *)\result + (0 .. n-1)` of a
  `void *` result is expected not to translate, and since a callee's
  `ensures` are translated together (`cc_contract_hyp`,
  `cfgWP.ml:1354-1356`) the whole call falls back to "Call assigns
  everything" with a severe warning (`cfgWP.ml:1422-1434`): sound, but the
  callers keep nothing after the call. Under `bytes` the view reads in
  bytes.
- An `assigns` goal exempts a write to a location not valid in the state
  the clause is read from (`LogicSemantics.ml:1105-1110`; the pre-state for
  a function, `cfgWP.ml:490-506`). With one table a stub that ensures
  `\valid(\result …)` makes the new block valid in the pre-state too, so a
  write into it is **expected to break `assigns *count`** when the clause
  names only caller memory (item 13 of the patch set's README). Not
  excluded by the reading: an `assigns` clause read at `Post` (`cc_effect`,
  `cfgWP.ml:499-501`; `normAtLabels.ml:213-225`) that names the returned
  block; SDK test 15(c) records whether it closes.

## Measured on Frama-C 32.1 (the host's install, not 34.0)

- A code annotation comment holds one code annotation: `/*@ check a: …;
  check b: …; */` fails with "Only one code annotation is allowed per
  comment", so the checks and admits of an instance are one comment each.
- A function contract wants `terminates` before `assigns` and `ensures`
  ("wrong order of clause in contract: terminates after post-condition,
  assigns or allocates").
- `-wp-report-json` writes, for a named check `live_AL1_1` of `g`, a record
  with `"goal": "typed_g_check_live_AL1_1"`, `"property":
  "g_check_live_AL1_1"`, `"function": "g"`, `"smoke": false` and
  `"passed"`; an `admit` generates no goal, so a report or a goal count
  never counts it as proved.

## The allocation model (not designed)

The patch set's README (`templates/c/tools/frama-c-patches/README.md`,
*Specs not implemented here*, first item) lists the seven changes a sound
model needs together. Only that model removes the `allocator` rows, their
residual assumption and the open `assigns` goals; then each instance's
`admit` becomes a `check` and the row leaves `tcb.tsv`.
