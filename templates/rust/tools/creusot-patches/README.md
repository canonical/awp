# creusot-patches — awp's carried patches to Creusot

**Which Creusot this describes.** The table below describes the Creusot of a `creusot` SDK whose
installed stamp, `/opt/creusot/share/awp-creusot.stamp`, lists these files with these sha256 (one
`creusot-patch <file> <sha256>` line each). **An SDK with no stamp runs none of them**: the
`creusot` SDK at Creusot `f15b985`, which the `latest/edge` channel serves, predates these patches.
Until a project tracks a channel whose SDK carries this stamp, this folder is a record of what a
later SDK carries, not of the Creusot the project runs; read the installed stamp, never this file,
to know which patches a run had.

**Pinned version.** Every file is a `git diff` against Creusot
`d58c6ef13673db600733aa44a0baf1eb4af5b9e9` (2026-12-18, on `master`; no release holds it: it is
the first commit that fixes a crash of the translation on `#[cfg]` attributes on function
parameters). `apply.sh` applies them in the order of their numbers with `git apply` (no fuzz) and
checks that each one is in the tree; the `creusot` SDK runs it on its checkout before building
(`sdks/creusot/sdkcraft.yaml`). The numbers 0008 to 0013 are not carried by this set: 0008 (an
elaboration of iterator bounds) waits until the checks it needs exist for every driver, and 0009
to 0013 are numbers of the design that were never patches. The numbers are kept so that
cross-references stay stable.

**A campaign never writes in this directory.** In a generated project it is an input of the
gates: it is hashed, and a run of the test bench seals it. A campaign's new or changed patch goes
to `creusot-patches.proposed/` at the project root, laid out the same way, and only a person
promotes it here, between runs (`creusot-monitoring` skill, "Propose Creusot patches"). After a
promotion the project's patch set no longer matches the installed SDK until an SDK built from it
is installed.

**Licence.** The patch files in this directory are offered under LGPL-2.1-or-later, as Creusot
is. (awp itself is GPL-3.0; these files are modifications of Creusot and are shipped, applied,
inside the `creusot` SDK, whose `share/licenses/creusot/` holds Creusot's licence and the notice
of these modifications.)

## The patches

| File | What it does | What every campaign on this SDK assumes | sha256 | Changed | Upstream |
|---|---|---|---|---|---|
| `0001-derived-comparison-bounds.patch` | For a local `#[derive(PartialEq)]` impl (`#[automatically_derived]`) and its methods, Creusot's environment gets `P: DeepModel` for each type parameter `P`, the bound Creusot's own derive writes, and the inherited contract's refinement is normalised in it. **Derived equality on generic types is supported when the type's `DeepModel` is written in the crate**: the derived `eq` proves its inherited contract, a caller gets `result == (a.deep_model() == b.deep_model())`, and a wrong model is caught. **A generic type deriving `PartialOrd` or `Ord` stops the crate with E0277, as at the pin**: with the same bounds Creusot's termination check stopped with an internal error, so ordering is left out until that is fixed and reviewed. A non-generic derive is unaffected (no type parameter). The patch also matches the trait by the `eq` lang item, which at the pinned nightly is `Eq`'s, not `PartialEq`'s as the patch's comment says: that test is inert at the pin (no `Eq` item of `creusot-std` asks a bound, and a generic `#[derive(PartialEq, Eq)]` translates) and goes at the patch's next change | nothing: bounds only, discharged at each call (the call asks `Q<X>: DeepModel`, whence `X: DeepModel` through the model impl's own bound). Under `#[trusted]`, a generic derived `eq`'s inherited contract is normalised, so it is **assumed**: a written model the derived `eq` does not match gives callers a false contract, which the campaign's record of trusted items must list | `2c993e7822f2771f9139c5a1a71e7175eaed1e16967dfd6ff637d8744f21f6bc` | 2027-01-02 | drafted, not filed |
| `0002-creusot-std-osstring-deep-model.patch` | `DeepModel` for `OsString` and `OsStr` (`Seq<u8>`, an opaque logic function), and a trusted specification of `OsString::as_os_str` | **one order-embedding of `OsStr` into `Seq<u8>`**, the platform's bytes, the same for `OsString` through `as_os_str` (`#[check(terminates)]`, `ensures(result.deep_model() == self.deep_model())`). Through it every `DeepModel`-bounded specification of `creusot-std` applies to them: equality (each type and across the two), `PartialOrd`/`Ord` as the lexicographic order of `Seq<u8>`, `Borrow<OsStr>`, `HashMap`/`HashSet` keyed by either, `cmp::max`/`min`, `Reverse`, `binary_search`, the `RangeBounds` family. **Linux only** (Unix compares the bytes) | `1125e85f030a6b0007e8820fb5cedcb5a7db0e9498ef5a166886132421ca64b9` | 2026-12-31 | a `creusot-std` PR is planned (it needs `cfg(unix)`) |
| `0003-dyn-fn-opaque.patch` | `dyn Fn` and `dyn FnOnce` become usable: a `dyn` value's resolution is an opaque predicate | every `dyn Fn`/`dyn FnOnce` value has **no type invariant** and an **opaque resolution**, and every `dyn Fn` gets upstream's **seven trusted laws** of `Fn` (satisfiable); a call through it proves only under a contract that states its `precondition` and `postcondition`. `dyn FnOnce` gets no law | `e5b02af1d0357308a5a14b374960940d1884bd3061b911e1c37f64f975e90a27` | 2026-12-31 | none |
| `0004-trusted-inherited-contract.patch` | For a `#[trusted]` item only, an inherited contract that holds only `ensures` and does not normalise is dropped, with no internal error; one with a `requires` keeps the error | nothing. **The drop is silent**: such an item's inherited `ensures` may be absent, and a proof that needs it fails (fail-closed) | `39b6bbb564bb47f5e859714526dd917c5c2f4e45ef7543fb3242dfdba6f62578` | 2026-12-31 | an issue is drafted, not filed |
| `0005-str-valtree-constant.patch` | A `&str` constant in a pattern translates as the string literal it is | nothing | `71f23017073fdec83736aa1e249171aab666a741604d8cb574a0f171c0f16a17` | 2026-12-31 | drafted, not filed |
| `0006-char-switch.patch` | A `match` on a `char` translates (integer branches with `Char.of_int` constants) | nothing | `0a19d1faae0e25ed4a625b7dad97eef87ca473500ca5df5b8f7f84d3ce54ab23` | 2026-12-31 | drafted, not filed |
| `0007-reveal-local-opaque-types.patch` | A local `impl Trait` return type whose defining function is not trusted is replaced by its hidden type in callers | nothing trusted. It **gives up opacity for local, untrusted opaque types** (decided): a caller's proof then depends on the callee's body, which is verified. Two refusals, accepted: the caller must be in the defining module or a descendant of it, and no reveal for a logic or specification definer | `cb9eb3125f43a8de89945bd7ff4e12d1c48a3854f7da79a270ee61cdf51fdaed` | 2026-12-31 | drafted as an opt-in, not filed |
| `0014-trusted-const-opaque.patch` | A trusted constant is declared as an opaque constant with no setter (before it, a `.coma` Why3 cannot parse could be written) | nothing: it hides a value that `#[trusted]` already hides (see *Tool assumptions of the pin* for the constant's type invariant) | `f686f0d051cb9785c1062afff6f1a5b867b04315d62844abff9fbf5293b0ebae` | 2026-12-31 | drafted, not filed |
| `0015-creusot-std-str-iterators.patch` | `IteratorSpec` models of `str::Chars`, `Split<'_, char>` and `RSplitN<'_, char>`, and the specifications of `str::chars`, `split`, `rsplitn`, in `creusot-std`; with the module's golden `.coma` files and its 14 proof files | **trusted items**, all platform-independent (`core::str`): the opaque views of the three iterators; their `next` and `size_hint` behave as their models say; `chars` gives the string's characters, `split` and `rsplitn` the pieces of the open logic `split_char` and `rsplitn_char` (with a sealed pattern bound, `char` only); these three constructors are `#[check(ghost)]`. Two existing assumptions are newly reached: `Skip`'s `nth` at `Chars`, and `Fuse`'s `completed`. The open logic and its lemmas are **proved**, by the 14 proof files, which the SDK's build replays | `c47abed90c84ba58c76191775cf2cbf9071c9b7606223b23135dcb7b9b98fd14` | 2027-01-01 | drafted, not filed |

**Patch 0015's proofs and Alt-Ergo.** The 14 proof files were made with Alt-Ergo, Z3 and CVC5 only
(no Colibri2, no CVC4, which the SDK does not ship on every architecture): Alt-Ergo found 130 of
their 132 proof steps, Z3 one and CVC5 one. **No replay without Alt-Ergo has been run**, so whether
Z3 and CVC5 alone prove them is unknown. Alt-Ergo, bundled in the SDK, is licensed for research use
only; any use in connection with a sold product or service or in a profit-making context needs a
licence negotiated with OCamlPro beforehand. Whether your evaluation is research under that text is
for you and OCamlPro to decide (`share/licenses/alt-ergo/` in the SDK).

## Tool assumptions of the pin

These are Creusot's at `d58c6ef13`, not the patches', and hold for every campaign on this SDK:

- **Every constant's type invariant is assumed.** In each module that uses a constant, trusted or
  not, Creusot states that the constant satisfies its type's invariant (`axiom const_X_spec: inv
  const_X`), and an untrusted constant's own check assumes that statement before checking it, so it
  cannot fail. Upstream fixed the check of an untrusted constant after the pin (`7d781eca0`); for a
  trusted constant the assumption stays. Patch 0014's trusted constants rely on it. A campaign lists
  the constants in its scope whose type has a non-trivial invariant, each as an assumed item of its
  trusted base.
