# Workshop SDKs for auto-wp — specification

This document specifies three Workshop SDKs that package the proof
environments auto-wp's skills need:

| SDK | Provides | Used by |
|---|---|---|
| `frama-c-sdk` | Frama-C 34.0 with WP, built from source with auto-wp's `frama-c-patches/`, the macsl plugin, Why3 1.8, Coq 8.20.1 for WP, Alt-Ergo, Z3, `bear` | the C layer: `frama-c`, `frama-c-launch`, `frama-c-monitoring`, `framac-sl`, `time-loop` |
| `rocq` | Rocq, for interactive and stand-alone proofs | the common skill `rocq` |
| `lean` | Lean 4 through elan, Lake, ripgrep, the Lean LSP MCP server | the common skill `lean` |

They replace the hours-long, hand-run toolchain build (`tests/c/provision.sh`
step 3, `frama-c-launch`'s first-run build, `frama-c/references/install.md`)
with a prebuilt, versioned unit that a workshop installs in minutes. The
name of this file keeps the `autowp-c-base` of the test base container it
supersedes. The SDKs are implemented in `sdks/` (see `sdks/README.md`);
§11 records how the implementation differs from this design and what the
tests showed. The open points are in §10.

## 1. Workshop in brief

Facts this spec relies on, from the Workshop documentation (its source,
`github.com/canonical/workshop/docs/`, read on 2026-10-31; the hosted pages
under `canonical-workshopubuntucom.readthedocs-hosted.com` need a login):

- A **workshop** is an LXD container described by a definition in the
  project, `.workshop/<name>.yaml`, with a `base` (for example
  `ubuntu@24.04`) and a list of `sdks`, each with an optional `channel`.
  `workshop launch` builds it; `workshop shell` opens a login shell as the
  unprivileged user `workshop`; the project directory is mounted at
  `/project/`, and changes show on both sides.
- An **SDK** is built and published with **SDKcraft** from a
  `sdkcraft.yaml` (`name`, quoted `version`, `summary`, `description`,
  `license`, `platforms` such as `ubuntu@24.04:amd64`, `plugs`, `slots`,
  `parts`) and a `hooks/` directory. The workshop's `base` must match one of
  the SDK's platforms.
- **Parts** use the Craft Parts mechanism of Snapcraft (`dump`, `rust`,
  `go`, `python` plugins and the others; `stage-packages` and `stage-snaps`
  are not supported). Parts produce a prebuilt payload; the SDK is
  installed in the workshop under **`/var/lib/workshop/sdk/<name>/`**, which
  hooks see as **`$SDK`**.
- **Hooks**, shell scripts linted with ShellCheck when the SDK is packed:
  - `setup-base` runs as root at install and on every refresh, and becomes
    part of the workshop's base snapshot: the place for `apt-get install`
    (apt is preconfigured with `-y` and no recommends) and for
    `/etc/profile.d/<name>.sh`;
  - `setup-project` runs as `workshop` after the project is mounted and
    interfaces are connected, is not snapshotted, and writes under
    `/home/workshop/` and `~/.profile`;
  - `check-health` reports `workshopctl set-health okay|error|waiting`;
  - `save-state` / `restore-state` carry state across a refresh through
    `$SDK_STATE_DIR`.
- **Interfaces**: a `mount` plug with a `workshop-target` keeps a directory
  on the host across refreshes (the host side is chosen by Workshop, not the
  SDK); `tunnel` slots expose ports; `gpu`, `ssh`, `secret` exist.
- **Workflow**: `sdkcraft try` packs `<name>_<arch>_<base>.sdk` into a local
  try area, used from a definition as `- name: try-<name>`;
  `sdkcraft test` runs spread tests; `sdkcraft login`, `register`,
  `upload … --release <track>/<risk>` publish to the SDK Store, from which a
  definition takes `- name: <name>` with a `channel`. Requirements: LXD
  6.8+, `snap install --classic sdkcraft` and `workshop`.
- The Workshop best practices: Debian packages in `setup-base`, not in
  parts; pinned or custom-built binaries in parts; system-wide variables in
  `/etc/profile.d/`, user ones in `~/.profile`; environment variables
  prefixed with the SDK name.

On this host, when this section was written (2026-10-31, before the builds
of §11), `workshop` 0.1.29 was installed (snap, classic) and the bridge
`workshopbr0` existed; `sdkcraft` was not installed. That `workshop` had no
`sdk-find` command, which the current documentation lists, so the store
could not be searched for existing Frama-C, Rocq or Lean SDKs (open
point 1).

## 2. Common decisions

- **Three independent SDKs.** Each one installs and works alone; none
  depends on another. A workshop combines them as a project needs: a C
  campaign takes `frama-c-sdk`, plus `rocq` or `lean` only if
  its skills reach for them.
- **Platforms.** `ubuntu@24.04:amd64`, the base the auto-wp tests and
  READMEs use, and `ubuntu@26.04:amd64`, the current LTS. Each SDK builds
  one `.sdk` per base (SDKcraft's multi-platform `platforms:` syntax, §11).
  The `arm64` platforms of both bases were added on 2026-11-05; CI builds
  them, but no workshop has run them yet (open point 6).
- **Immutable toolchains.** Each SDK's toolchain is read-only under `$SDK`
  and owned by root. Users run it; they do not `opam install` or
  `elan toolchain install` into it. What must change per user or per
  project lives in the home directory, through `setup-project` and `mount`
  plugs.
- **Built in parts, not in hooks.** The long builds (Coq, Why3, Frama-C,
  macsl, Rocq) run once in `sdkcraft`'s build, so `workshop launch` installs
  a prebuilt tree instead of rebuilding for hours (the reason for this
  spec). Only apt packages go in `setup-base`, per the best practices.
- **opam is not relocatable, so it is built at a fixed path.** An opam
  root and its switch embed absolute paths. The parts build with
  `OPAMROOT=/opt/<name>/opam` and ship that tree; at run time,
  `setup-base` links `/opt/<name>` to `$SDK`, so the embedded paths
  resolve whatever `$SDK` is (implemented and tested, §11; the path was
  `/opt/autowp-<name>` before the renaming of 2026-11-05, §8).
- **Environment.** `setup-base` writes `/etc/profile.d/<name>.sh`. Each SDK
  puts only its own entry points on `PATH`, and prefixes its variables
  (`FRAMA_C_SDK_…`, `ROCQ_SDK_…`, `LEAN_SDK_…`). §3.4 explains why
  `frama-c-sdk` does not export its `coqc`.
- **Versioning.** The SDK `version` is the main upstream version (`34.0`,
  the Rocq version, the Lean toolchain version). Store tracks follow it
  (`32/stable` and `32/edge` keep the Frama-C 32.1 SDK for the projects
  generated before the move to 34.0); `latest/edge` gets every build.
- **Source of truth.** The SDK sources live in the auto-wp repository under
  `sdks/<name>/`, so the Frama-C SDK takes `frama-c-patches/` from
  `templates/c/tools/` by a local part source, the same files a generated
  project ships. A change to the patches is then one commit for both.

## 3. `frama-c-sdk`

### 3.1 Contents

| Component | Version | How |
|---|---|---|
| OCaml | 5.4.1 | opam switch `framac-coq8` in `$SDK/opam` (Frama-C 34.0 needs 5.2 or later; Coq 8.20.1 needs below 5.5) |
| Coq | 8.20.1 | opam, installed **before** Why3 (`frama-c/references/install.md` §3) |
| Why3 | `>=1.8.2 <1.9`, with its Coq realizations | opam |
| Alt-Ergo, Z3 | Alt-Ergo 2.6.4, pinned; Z3 at opam's version at build time, recorded in the SDK | opam |
| Frama-C | 34.0 (Selenium), release archive `frama-c-34.0-Selenium.tar.gz`, sha256 `173af10e…0617` (computed by auto-wp; opam has no `frama-c.34.0` yet) | built from source with `frama-c-patches/` applied, exactly as `bin/fetch-sources.sh` does, then `dune build @install` and `dune install` of `frama-c frama-c-wp frama-c-rtegen frama-c-region frama-c-server qed` |
| macsl | `canonical/macsl` at `b7a472e2b6b944ffb2f70e66802ad5e162d74605`, with `frama-c-patches/macsl/0001-frama-c-34.0.patch` | `dune build` in the switch; the `.cmxs` installed under `$SDK/macsl/` |
| patched sources | the `framac-src/` tree | shipped read-only at `$SDK/src/frama-c-34.0/`, for the skills that read Frama-C's source (`frama-c-internals`, the patch scripts) |

### 3.2 `sdkcraft.yaml` (sketch)

```yaml
name: frama-c-sdk
version: "34.0"
summary: Frama-C 34.0 with WP, macsl and provers, as used by auto-wp
description: |
  Frama-C 34.0 built from source with auto-wp's frama-c-patches, the
  macsl plugin, Why3 1.8 with Coq 8.20.1 realizations, Alt-Ergo and Z3,
  in a read-only opam switch.
license: LGPL-2.1-only          # Frama-C's; the bundle's other licences are listed in the README
platforms:
  ubuntu@24.04:amd64:

plugs:
  why3-cache:
    interface: mount
    workshop-target: /home/workshop/.cache/frama-c-sdk

parts:
  framac:
    plugin: nil
    source: https://www.frama-c.com/download/frama-c-34.0-Selenium.tar.gz
    source-checksum: sha256/173af10e7f42f3a614b606c8a1c239cc47b769ce15041b25f606a2b8769c0617
    build-packages: [opam, build-essential, pkg-config, m4, unzip, rsync,
                     libgmp-dev, zlib1g-dev, libgraphviz-dev]
    override-build: |
      # opam root at the path $SDK/opam will have in the workshop (§2)
      ...see §3.3...
  patches:
    plugin: dump
    source: ../../templates/c/tools/frama-c-patches
    organize: { "*": share/frama-c-patches/ }
  macsl:
    after: [framac]
    plugin: nil
    source: https://github.com/canonical/macsl.git
    source-commit: b7a472e2b6b944ffb2f70e66802ad5e162d74605
    override-build: |
      ...dune build in the framac-coq8 switch, install the .cmxs to macsl/...
```

The exact plugin keys follow Craft Parts; the sketch shows the structure,
not tested syntax (open point 3).

### 3.3 Build steps (`override-build` of `framac`)

The recipe of `frama-c/references/install.md` and `tests/c/provision.sh`,
with the opam root at its final path:

1. `export OPAMROOT=/var/lib/workshop/sdk/frama-c-sdk/opam`;
   `opam init --disable-sandboxing -y --bare`;
   `opam switch create framac-coq8 ocaml-base-compiler.5.4.1 -y`.
2. `opam install -y coq.8.20.1`, then
   `opam install -y "why3>=1.8.2" "why3<1.9" alt-ergo.2.6.4 z3`; check
   `"$(why3 --print-libdir)/coq/BuiltIn.vo"`.
3. `opam install -y yaml ppx_deriving_yaml ocamlgraph ppx_inline_test unionFind dune`.
4. Unpack the archive, apply the patches in the order of
   `bin/fetch-sources.sh` (`frama-c-patches/apply.sh` for the numbered
   patches, which are 0001, 0002 and 0008 to 0015 on 2026-12-12;
   `cabs2cil-c23-auto.patch` with `git apply`, the tree as
   `GIT_CEILING_DIRECTORIES`; `cbits.mlw.patch` with `patch -F0`; the
   `Cbits.v.realization` appended to `coqwp/Cbits.v`), and check that each
   is in the tree (the git patches and `cbits.mlw.patch` reverse without
   fuzz; `Cbits.v` ends with the realization). The SDK build reuses
   `bin/fetch-sources.sh` itself, so the two cannot drift.
5. `opam install -y --deps-only ./` in the patched tree (opam has no
   `frama-c.34.0` package yet: the dependencies come from the tree's own
   `opam` file); `dune build @install`; `dune install --prefix "$(opam var prefix)"` of
   the six packages.
6. Remove what the runtime does not need (opam's download cache,
   `_build/`), then move the opam root into `$CRAFT_PART_INSTALL/opam`.

### 3.4 Runtime

- **`setup-base`** installs `bear`, `build-essential`, `pkg-config`, `git`
  and `ripgrep` with apt (packages the campaign runs, not build
  dependencies of the SDK), and writes `/etc/profile.d/frama-c-sdk.sh`:
  - `OPAMROOT=$SDK/opam`, `FRAMA_C_SDK_SWITCH=framac-coq8`;
  - `PATH` gains `$SDK/bin`, which holds small wrappers `frama-c`,
    `why3`, `alt-ergo`, `z3` that run the tool with the
    switch's environment (`opam exec --switch=framac-coq8 -- <tool>`);
  - `FRAMA_C_SDK_MACSL=$SDK/macsl/macsl.cmxs`,
    `FRAMA_C_SDK_SRC=$SDK/src/frama-c-34.0`.

  `coqc` is deliberately **not** on `PATH`: the switch's Coq is 8.20.1,
  pinned for WP, while `rocq` provides a Rocq for stand-alone proofs.
  Exporting both would make `coqc` depend on SDK order. WP finds its Coq
  through Why3's configuration, not `PATH`.
- **`setup-project`** runs `why3 config detect` as `workshop`, which writes
  `~/.why3.conf` for this user; the `why3-cache` mount keeps Why3's and
  WP's caches across refreshes.
- **`check-health`** runs, as `workshop`: `frama-c -version` is `34.0`;
  `frama-c -wp-list-provers` lists Alt-Ergo, Z3 and Coq; `land_le_l` is in the
  installed `cbits.mlw`; the macsl `.cmxs` loads
  (`frama-c -load-module "$FRAMA_C_SDK_MACSL" -version`). Any failure
  sets `error` with the failing command's output.

### 3.5 What changes in auto-wp

- **`bin/fetch-sources.sh`**: when `FRAMA_C_SDK_SRC` is set and
  `framac-src/` is absent, link `framac-src` to it instead of downloading;
  same for `macsl/`. Without the SDK, behaviour is unchanged.
- **`frama-c-launch`'s toolchain confirmation**: accept the SDK as a
  conformant toolchain when `check-health` would pass, and skip the build.
- **`frama-c/references/install.md`**: a first section, "In a workshop:
  add `frama-c-sdk` to the definition", before the build-from-source
  recipe, which stays for hosts without Workshop.
- The project's own packages (GRUB's build dependencies, gzip's `configure`
  needs) are not in the SDK. A generated project carries them as a
  project-local SDK, `.workshop/autowp-project/` with a `setup-base` that
  runs `apt-get install` of the list the README has today.

## 4. `rocq`

| Component | Version | How |
|---|---|---|
| Rocq | 9.x, the current release at build time, pinned in `sdkcraft.yaml` (open point 4) | opam switch `rocq` in `$SDK/opam`, packages `rocq-prover` and `rocq-stdlib` |
| MathComp | optional, `rocq-mathcomp-ssreflect` (open point 4) | opam |
| Rocq MCP server | the server the `rocq` skill's `rocq_query` tools talk to | to be identified (open point 5) |

- **Build**: as §3.3 steps 1 and 6, with `OPAMROOT=/var/lib/workshop/sdk/rocq/opam`.
- **`setup-base`**: `/etc/profile.d/rocq.sh` puts `rocq`, `coqc`,
  `coqtop`, `coqdep` wrappers on `PATH`, and sets `ROCQ_PYTHON_BIN` to the
  system `python3` (the skill's capability table checks it). apt:
  `python3`, `ripgrep`.
- **`setup-project`**: registers the MCP server with Claude Code for the
  `workshop` user, if open point 5 gives one.
- **`check-health`**: `coqc --version`; compile a one-lemma `.v` file
  with no `Admitted`.

## 5. `lean`

| Component | Version | How |
|---|---|---|
| elan | pinned release | `dump` of the release tarball |
| Lean 4 | one pinned toolchain (`leanprover/lean4:v4.x.y`) | installed with elan at build time |
| Lake | the toolchain's | — |
| ripgrep | apt | `setup-base` (the skill's `lean_local_search` needs it) |
| lean-lsp-mcp | v0.21 or later (the version the `lean` skill documents) | `python` part into `$SDK/venv`, or `uv tool` |

Lean differs from the two opam SDKs: a project's `lean-toolchain` file
selects its toolchain, and Mathlib is a per-project Lake dependency of
several GB. So the toolchains cannot all be read-only:

- **`ELAN_HOME=~/.elan`**, kept across refreshes by a `mount` plug
  `elan` (`workshop-target: /home/workshop/.elan`). `setup-project` seeds
  it from the toolchain shipped in `$SDK/elan` when it is empty, so the
  pinned toolchain is there offline; a project that asks for another one
  downloads it into the mount.
- **Mathlib's cache** gets its own mount plug
  (`workshop-target: /home/workshop/.cache/mathlib`), so `lake exe cache get`
  downloads it once per host, not once per refresh.
- **`setup-base`**: `/etc/profile.d/lean.sh` with `ELAN_HOME` and
  `PATH="$ELAN_HOME/bin:$PATH"`, and `LEAN4_PYTHON_BIN` (the skill's
  capability table).
- **`setup-project`**: seeds `~/.elan`; registers lean-lsp-mcp with Claude
  Code for the `workshop` user.
- **`check-health`**: `lean --version`, `lake --version`; `lake new` and
  `lake build` of a scratch project in a temporary directory.

## 6. Using them from auto-wp

*Superseded on 2026-11-05 by `auto-wp.md` §3.7 and §3.4, which are the
specification of this side; this section is kept as the original sketch.
What changed: the project-local SDK is `.workshop/autowp-packages/`
(listed as `project-autowp-packages`, with an `sdk.yaml`, not a
`sdkcraft.yaml`); `rocq` and `lean` are listed by default (open point 8);
the entries are Store names on `channel: latest/edge` until stable channels
exist; the README has three quick starts (Workshop, Multipass for macOS,
LXD as the fallback) with a shared harness step; and
`bin/fetch-sources.sh`, `frama-c-launch`, `bin/framac-onboard.sh`,
`frama-c/references/install.md` and the macsl canary were changed as §3.5
asks (`auto-wp.md` §4.5 lists each with its status).*

`auto-wp.py` writes a workshop definition into each generated project,
`.workshop/autowp.yaml`:

```yaml
name: autowp
base: ubuntu@24.04
sdks:
  - name: frama-c-sdk        # --c projects
    channel: 32/stable
  - name: rocq          # optional
  - name: lean          # optional
  - name: project-autowp-project   # the project's own apt packages (§3.5)
```

`--c` projects list `frama-c-sdk`; `--rust` projects list none of the
three until a Creusot SDK exists (open point 7). Whether `rocq` and
`lean` are listed by default is open point 8.

The README then gains a Workshop quick start next to the LXD one:

```
cd {{DIR}}
workshop launch
workshop shell
```

followed by step 2 of today's README (clone the code, install Claude Code,
`tmux`, `claude`), with `/project` in place of `/home/ubuntu/{{DIR}}`.
Workshop mounts the project, as `bin/launch_lxc.sh` does today, so the
safety notes on writes into the host directory stay as they are.

## 7. Tests

Each SDK has spread tests run by `sdkcraft test` on the packed SDK:

- **`frama-c-sdk`**: the `check-health` checks; WP proves a three-line
  function with `-wp-rte` (`Valid` on every goal); a goal that needs the
  `wp-cbits-bound-lemmas` patch proves (a function from the patch's
  README), which a stock Frama-C fails; macsl loads.
- **`rocq`**: compile a lemma; `Print Assumptions` shows no axiom.
- **`lean`**: `lake new` and `lake build`; lean-lsp-mcp starts and
  answers its `--help`.

In auto-wp:

- `tests/c/provision.sh` gains a Workshop mode that launches a workshop
  with `frama-c-sdk` instead of building the toolchain, so
  `make provision-c` takes minutes. The LXD base stays for hosts without
  Workshop. This mode is not implemented (§11).
- `test_auto_wp.py` checks the generated `.workshop/autowp.yaml` per
  language.
- `make sdk-framac`, `make sdk-rocq`, `make sdk-lean` run `sdkcraft try`
  and `sdkcraft test` in `sdks/<name>/`; they are not part of `make test`.

As built (§11), the checks are in `sdks/test-sdk.sh` and in each SDK's
`tests/` directory, and only `lean` has spread tasks. The `make sdk-*`
targets call `sdks/build-sdk.sh`, which runs `sdkcraft try` and then
`sdks/test-sdk.sh`.

## 8. Publishing

- Register the three names in the SDK Store with `sdkcraft register`.
- SDK names share one namespace with snap names in the Store. `autowp-framac`
  could not be registered, so on 2026-11-05 the four SDKs were renamed
  `frama-c-sdk`, `rocq`, `lean` and `creusot` (each name is registered before
  `sdkcraft upload`, which otherwise fails with "Name … not found in the sdk
  namespace"). Each SDK's directory is `sdks/<name>/`, its try name
  `try-<name>`, its install path `/opt/<name>`, its profile
  `/etc/profile.d/<name>.sh`, and its variables `<NAME>_SDK_*` (e.g.
  `FRAMA_C_SDK_MACSL`, `CREUSOT_SDK_SRC`).
- CI on the auto-wp repository builds on pull requests and uploads to
  `latest/edge` on merge (the pattern of `canonical/template-sdk`).
  Promotion to `<track>/stable` is by hand, after the auto-wp level 3 test
  (`make smoke-c` or `make smoke-c-gzip`) passes on the edge revision.
  *Status 2026-12-12:* `.github/workflows/sdks.yml` packs the four SDKs for
  amd64 and arm64, by hand or on a push to `main` that touches `sdks/` or
  `templates/c/tools/`, and keeps each `.sdk` as a workflow artifact. It
  does not run on pull requests and uploads nothing: the upload is by hand
  (`sdkcraft upload <file>.sdk --release latest/edge`).
- Each SDK's README lists the bundled components and their licences
  (Frama-C LGPL-2.1, Why3 LGPL-2.1, Coq/Rocq LGPL-2.1, Alt-Ergo's
  licence, Z3 MIT, Lean Apache-2.0, macsl's licence).
- **Alt-Ergo is bundled under a non-commercial licence** (decision of
  2026-10-31). Alt-Ergo 2.6.4, from opam as from GitHub, is under the
  *OCamlPro Non-Commercial Purpose License, version 1*: use "solely for
  research", excluding any use in connection with a product or service that
  is sold, licensed, leased, loaned or rented, or "used in a profit-making
  context"; copying and redistribution allowed without fee for that purpose
  if the copyright notice and the licence go with every copy, and recipients
  get the same terms. (The free `alt-ergo-free`, CeCILL-C, stops at 2.4.3.)
  The SDK is not sold, but the restriction is on use, so it passes to every
  user. Hence: `frama-c-sdk` ships OCamlPro's `LICENSE.md` and the
  licence text in `$SDK/share/licenses/alt-ergo/` (from
  `files/share/licenses/alt-ergo/`), its `description` and `sdks/README.md`
  say "Alt-Ergo: research use only", and commercial users are pointed to
  OCamlPro. The `license` field of `sdkcraft.yaml` names the main
  component's and the Alt-Ergo one as an SPDX expression. *2026-11-05:* the
  Store accepted `creusot` with
  `LGPL-2.1-or-later AND LicenseRef-OCamlPro-Non-Commercial-1.0`, so the
  question of whether it accepts such a component is settled; the upload of
  `frama-c-sdk` (same Alt-Ergo, same form of licence field) was still
  running when this was written. *2026-11-06:* the four SDKs each had a
  revision for both bases on `latest/edge` (`gzip-test.md` §7.3).

## 9. Documents to update

- `auto-wp.md`: the `.workshop/` definition in §3 (what `auto-wp.py` writes
  and the README quick start), the `sdks/` directory in §4, the tests in §5.
- `tests.md`: the Workshop mode of `provision.sh`; the SDK tests.
- `templates/c/README.md`, `templates/rust/README.md`: the Workshop quick
  start.
- `frama-c/references/install.md`, `frama-c-launch/SKILL.md`: §3.5.

## 10. Open points

1. **Existing SDKs.** The installed `workshop` (0.1.29) has no `sdk-find`,
   so the store was not searched. If Rocq or Lean SDKs already exist there,
   using them may be better than publishing new ones; Frama-C with these
   patches is specific to auto-wp either way.
2. **The `$SDK` path.** *Resolved* (§11): a tried SDK is installed under
   its own name, not `try-<name>`, and the `/opt/<name>` link makes
   the opam builds independent of the path anyway.
3. **Craft Parts syntax.** *Resolved* (§11): `nil` with `override-build`
   works; a source outside the SDK directory does not, so `prepare.sh`
   copies it into `vendor/`.
4. **Rocq contents.** Which Rocq version, and whether to include MathComp
   (the `rocq` skill mentions it) or other libraries. *Version resolved*
   (§11): Rocq 9.2.0 with `rocq-stdlib` 9.2.0. MathComp is not included;
   whether to add it or other libraries stays open.
5. **Rocq MCP server.** The `rocq` skill documents `rocq_query` and other
   MCP tools but does not name the server or how to install it. Without it
   the skill runs its "scripts + `coqc`" profile. *Specified 2026-11-24* in
   `rocq-mcp.md`: an adapter over coq-lsp's Petanque. The SDK installs the
   adapter, but it has no live backend yet (`rocq-mcp.md`, open point O-2),
   so the skill still runs that profile.
6. **arm64.** All three toolchains build on arm64; the cost is CI time and
   a test host. *Built, not verified:* since 2026-11-05 each `sdkcraft.yaml`
   declares `noble-arm64` and `resolute-arm64`, and
   `.github/workflows/sdks.yml` packs them on an arm64 runner. No arm64
   workshop has run them. They were not uploaded then; on 2026-12-14 the
   Store lists arm64 revisions on `latest/edge` for the four SDKs and both
   bases (`sdk info <name> --arch arm64`), still not tested in a workshop
   (`auto-wp.md` §4.5 and §7 items 2 and 3). (*Note, 2026-12-29:* since 2026-12-26 the arm64 `frama-c-sdk` rev 27, `rocq` rev 20 and `lean` rev 18, base `ubuntu@26.04`, have run `cc` campaigns in workshops of generated projects in Multipass VMs on an arm64 Mac, `auto-wp.md` §3.4 item 2.)
7. **Creusot.** *Resolved:* the fourth SDK, `creusot`, is specified in
   `workshop-autowp-rust-base-spec.md`, built, tested and on the Store.
8. **Default SDKs.** *Resolved 2026-11-05* (`auto-wp.md` §3.7.1): both
   `--c` and `--rust` projects list `rocq` and `lean` by default; a user
   who wants neither deletes two lines of `.workshop/autowp.yaml`.
9. **Claude Code in the workshop.** The README installs it in step 2. An
   SDK or a project-local SDK could do it in `setup-project`, but the login
   must stay interactive and in the container (the rule of the current
   README).
10. **Size.** The Frama-C switch with Coq, Why3 and the provers is several
    GB before pruning; the SDK Store's size limits are not documented in
    what was read.
11. **Alt-Ergo licence files in the built SDK.** `files/share/licenses/alt-ergo/`
    and the notice in `description` were added after the 2026-10-31 builds;
    the next `make sdk-framac` puts them into the `.sdk`. The check
    `alt-ergo-licence` of `sdks/frama-c-sdk/tests/run.sh` now looks for the
    two files in the installed SDK.

## 11. Implementation and test results (2026-10-31)

The SDKs are in `sdks/frama-c-sdk/`, `sdks/rocq/` and
`sdks/lean/`, with `sdks/test-sdk.sh` and the `make sdk-*` targets.
Tools: `sdkcraft` 0.9.4 (snap), `workshop` 0.9.9, LXD 6.10.1.

**Differences from the design above:**

- **opam path.** Built at `/opt/<name>/opam` and linked to `$SDK` by
  `setup-base` (§2), not built at `/var/lib/workshop/sdk/<name>/opam`.
- **`env.sh`.** Written by hand in the build: `opam env` prints the whole
  build-time `PATH`, which would replace the user's `PATH` at run time; the
  SDK's `env.sh` only prepends the switch's `bin/`.
- **Coq 8.20.1 is pinned with `opam pin add coq 8.20.1`.** With a plain
  `opam install coq.8.20.1`, the next `opam install` that upgraded `dune`
  (Alt-Ergo 2.6.4 needs a newer one) also upgraded Coq to 9.3.0, and the
  build would have shipped the wrong Coq. The same fix went into
  `tests/c/provision.sh` and the `frama-c` skill's install instructions; the
  build now checks `coqc --version` before and after the Frama-C pin.
- **Why3's Coq realizations are the opam package `why3-coq`.** `why3`
  alone does not build `BuiltIn.vo`, so WP had no Coq; the build checks
  for it. `tests/c/provision.sh` and the `frama-c` skill had the same gap.
- **`graphviz`** (the program, not only `libgraphviz-dev`) is a system
  dependency of the opam `frama-c` package; without it the pin stops with
  opam exit code 10. Added to the build packages, `tests/c/provision.sh`
  and the skill's package list.
- **Frama-C is installed with `opam pin add --kind=path frama-c .`** from the
  patched tree, as Frama-C's `INSTALL.md` describes, instead of `dune
  install` of a package list: it installs every plugin and its dependencies.
- **Patches.** `sdkcraft` builds in a container that only sees the SDK
  directory, so `prepare.sh` copies `bin/fetch-sources.sh` and
  `frama-c-patches/` into `vendor/` (not committed); the part runs
  `bin/fetch-sources.sh` itself.
- **lean-lsp-mcp** is installed in `setup-base` into a venv at
  `/opt/lean/venv` (a pinned pip install), not as a part: a Python
  venv is not relocatable either.
- **`check-health`** runs its checks with `runuser -u workshop -- bash -lc`;
  `sudo -u workshop --login bash -c` re-quotes a multi-line script and broke
  it (`cd: too many arguments`).
- **Two bases.** `sdkcraft.yaml` uses named platforms
  (`noble: {build-on: [ubuntu@24.04:amd64], build-for: [ubuntu@24.04:amd64]}`
  and `resolute` for `ubuntu@26.04`) instead of `base:` plus `platforms:
  amd64:`; `sdkcraft try` builds both. On 26.04 (GCC 15.2, Python 3.14,
  opam 2.5.0) every apt package name is the same and no build step changed.
- **No `why3-cache` plug** in `frama-c-sdk`: WP keeps its caches in the
  project.

**Findings about Workshop:**

- `workshop` 0.1.29 (a sideloaded revision on this host) could not launch
  any workshop on LXD 6.10: `"nvidia.driver.capabilities" is not supported
  for "container"`. It was refreshed to 0.9.9 from `latest/stable`.
- A tried SDK appears in `workshop info` under its own name (`lean`),
  tracking `~/.local/share/workshop/try/<name>`.
- A workshop reaches `ready` only when every SDK's `check-health` sets
  `okay`; a health error aborts the launch.
- The first `sdkcraft try` on a host builds a base build instance in an LXD
  project `sdkcraft` (about 15 minutes); a forced stop of a build instance
  leaves a stale disk device, and `sdkcraft clean` is then needed.

**Test results** on the 32.1 SDK (`sdks/test-sdk.sh`; each SDK on a workshop of each base,
`BASE=ubuntu@24.04` and `BASE=ubuntu@26.04`, same results on both; packed
sizes differ by less than 0.1 % between bases):

| SDK | Packed size | Result |
|---|---|---|
| `lean` | 684 MB | launch, `ready`; `lean`, `lake`, `rg`, `lean-lsp-mcp` run; `lake new` + `lake build` of a project runs "Hello, world" |
| `rocq` | 400 MB | launch, `ready`; Rocq 9.2 proves a lemma, `Print Assumptions` closed |
| `frama-c-sdk` | 929 MB | launch, `ready`; `frama-c -version` 32.1; `-wp-detect` lists Alt-Ergo, Z3, Coq; WP with `-wp-rte` proves every goal of a small function; macsl loads; the switch's `coqc` is not on `PATH` |
| all three in one workshop (24.04, and again on 26.04) | | launch, `ready`; every check above passes with the three SDKs installed together, and `coqc` is Rocq 9.2 from `rocq`, not the 8.20.1 of `frama-c-sdk` |

**auto-wp side (2026-11-05).** Written, specified in `auto-wp.md` §3.7,
§3.4 and §4.5, and checked by its level 1 tests: `auto-wp.py` 0.2.0 writes
`.workshop/autowp.yaml` and `.workshop/autowp-packages/`; the READMEs have
the Workshop, Multipass and LXD quick starts; `bin/fetch-sources.sh` links
`framac-src` to `FRAMA_C_SDK_SRC`; `frama-c-launch` and
`bin/framac-onboard.sh` accept the SDK's switch; `install.md` has its "In a
workshop" section; the macsl canary and catalog default to
`FRAMA_C_SDK_MACSL`. The planned Workshop mode of `tests/c/provision.sh`
(`tests.md` §5.1) is still **not implemented**. A generated project's
workshop was first launched on 2026-11-05 and ran its first campaigns on
2026-11-06, through the Workshop mode of the level 3 tests
(`WORKSHOP=1 tests/c/gzip-test.sh`, `make smoke-c-gzip-ws`; results in
`gzip-test.md` §7.3).

**Publishing (§8), in progress on 2026-11-05.** The amd64 SDKs for both
bases are being uploaded and released to `latest/edge`; `creusot` is
confirmed on the Store (publisher Fabrice Derepas), `frama-c-sdk`, `rocq`
and `lean` were still uploading and unconfirmed when this was written. On
2026-11-06 the four SDKs each had a revision for both bases on
`latest/edge`, and a generated `--c` project reached `ready` with every
SDK from the Store (`gzip-test.md` §7.3). The arm64 builds were not
uploaded then; they are on `latest/edge` since, untested (open point 6). (*Note, 2026-12-29:* since 2026-12-26 the arm64 `frama-c-sdk` rev 27, `rocq` rev 20 and `lean` rev 18, base `ubuntu@26.04`, have run `cc` campaigns in workshops of generated projects in Multipass VMs on an arm64 Mac, `auto-wp.md` §3.4 item 2.)

**Later changes (checked against the code on 2026-12-12).**

- **arm64.** Each `sdkcraft.yaml` also declares `noble-arm64` and
  `resolute-arm64`, and CI packs them (§8, open point 6).
- **Patch set and stamp.** `frama-c-patches/` holds the numbered patches
  0001, 0002 and 0008 to 0016. `bin/fetch-sources.sh` writes the digest of
  the patch set it applied to `framac-src/.awp-patches.sha256`. The SDK
  build copies it to `$(frama-c -print-share-path)/awp-patches.sha256`, the
  stamp that `bin/framac-identity.sh` reads (2026-12-09). The SDK must be
  rebuilt and published whenever `frama-c-patches/` changes.
- **Alt-Ergo is pinned to 2.6.4** in `frama-c-sdk`: Why3 1.8 does not
  detect 2.6.5.
- **Packing inside a container.** `sdks/build-sdk.sh` then packs in place
  with `sdkcraft pack --destructive-mode`, for the container's own platform
  only, and does not run the test (`sdks/README.md`).
- **MCP adapters.** `frama-c-sdk` and `rocq` each ship a read-only MCP
  adapter. `setup-base` installs it into a venv outside the switch
  (`/opt/frama-c-mcp/venv`, `/opt/rocq-mcp/venv`), and the profile names
  it (`FRAMAC_MCP_BIN`, `ROCQ_MCP_BIN`). The designs and their status are
  in `frama-c-mcp.md` and `rocq-mcp.md`.
