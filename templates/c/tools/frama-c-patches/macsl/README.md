# frama-c-patches/macsl: macsl ported to Frama-C 34.0

`bin/fetch-sources.sh` clones macsl (`github.com/canonical/macsl`) at the
commit it pins (`MACSL_COMMIT`, `b7a472e`), then applies every
`0*.patch` of this directory with `git apply`, in order. The `frama-c-sdk`
SDK builds macsl from that tree.

| Patch | What |
|---|---|
| `0001-frama-c-34.0.patch` | macsl `b7a472e` against Frama-C 34.0 (Selenium): `Fileloc.t` for `Cil_types.location`, the plug-in's `Self.gen_loc` for `Cil_datatype.Location.unknown`, `Ast_types.C.is_void`/`is_fun`, `Cil.mkBinOp_exn`, the plug-in name `Macsl` (34.0 requires an uppercase initial; the options stay `-macsl…`), and `(frama-c (= 34.0))` in `dune-project`. Made by auto-wp on 2026-12-15. |

Why here: macsl at the pinned commit does not compile against 34.0, and its
repository had no branch for 34.0 (decision D7 of
`design/frama-c-34-plan.md` of the auto-wp repository: port the pinned
commit). When `canonical/macsl` has a commit for 34.0, set `MACSL_COMMIT`
to it and delete the patch.

Apply by hand: `git -C macsl checkout b7a472e && git -C macsl apply
../frama-c-patches/macsl/0001-frama-c-34.0.patch` (or `git am`, which keeps the
message).
