# Workshop SDKs for auto-wp

Four [Workshop](https://ubuntu.com/workshop/docs/) SDKs that package the
proof environments auto-wp's skills need. The designs are
`../design/workshop-autowp-c-base-spec.md` (Frama-C, Rocq, Lean) and
`../design/workshop-autowp-rust-base-spec.md` (Creusot).

| SDK | Version | Contents |
|---|---|---|
| `frama-c-sdk/` | 34.0 | Frama-C 34.0 built from source with `templates/c/tools/frama-c-patches/`, macsl, Why3 1.8, Coq 8.20.1 (pinned) for WP, Alt-Ergo, Z3, CVC5 1.2.0; `bear` and the C build tools at run time |
| `rocq/` | 9.2.0 | Rocq 9.2.0 and its standard library, with `coqc`, `coqtop`, `coqdep` |
| `lean/` | 4.35.0 | elan 4.2.4 with the toolchain `leanprover/lean4:v4.35.0`, Lake, ripgrep, lean-lsp-mcp 0.32.0 |
| `creusot/` | 0.17.0-d58c6ef13-awp.9 | Creusot at `d58c6ef13` with awp's patches (`templates/rust/tools/creusot-patches/`, in `share/awp-creusot.stamp`) (cargo-creusot, creusot-rustc), Rust `nightly-2026-12-06`, Creusot's Why3 1.8.2 and why3find switch, Alt-Ergo 2.6.4, Z3 5.3.2, CVC4 1.8 (amd64 only), CVC5 1.4.1, no Colibri2, the patched Creusot sources `creusot-std` is taken from |

**Alt-Ergo licence.** `frama-c-sdk` and `creusot` bundle
Alt-Ergo 2.6.4 under the *OCamlPro Non-Commercial
Purpose License*: use is allowed **solely for research**, not "in
connection with a product or service which is sold, … or used in a
profit-making context". The licence and OCamlPro's notice are shipped in
`$SDK/share/licenses/alt-ergo/`; anyone redistributing the SDK must keep
them. Commercial use needs a licence from OCamlPro (contact@ocamlpro.com).
Without Alt-Ergo, WP and Creusot still have Z3 and CVC5 (Creusot also CVC4
on amd64), with one caveat for Creusot: the proofs of awp's `creusot-std`
patch (`0015-creusot-std-str-iterators.patch`) were made with Alt-Ergo, Z3
and CVC5, Alt-Ergo finding 130 of their 132 steps, and no replay without
Alt-Ergo has been run. Whether an evaluation is research under the licence
text is for the user and OCamlPro to decide.

**CVC5 licence.** `frama-c-sdk` ships CVC5 1.2.0 as the upstream
`static-gpl` release binary, which links CLN and GLPK and is therefore
under GPL-3.0. The release's `COPYING` and the GPL-3.0 text are shipped in
`$SDK/share/licenses/cvc5/`. `creusot` ships CVC5 1.4.1 the same way (the
release's `COPYING` and `licenses/`).

**Creusot's other provers and Creusot itself.** `creusot` ships Z3 5.3.2
(MIT; the release's `LICENSE.txt` in `$SDK/share/licenses/z3/`) and, on
amd64, CVC4 1.8 (modified BSD; the release is a bare binary, so the
`COPYING` of CVC4's source tag `1.8` is shipped in
`$SDK/share/licenses/cvc4/`). Creusot is LGPL-2.1-or-later and the SDK's is
modified by awp's patches: `$SDK/share/licenses/creusot/` holds Creusot's
licence and a notice naming the base commit and each patch with its sha256
and date; the patch files are offered under LGPL-2.1-or-later, as Creusot
is.

All four are built for `ubuntu@24.04` and `ubuntu@26.04` on amd64 and
arm64 (one `.sdk` per base and architecture; arm64 below) and are
independent of each other.

## Build and test

Needs LXD 6.8 or later, `sdkcraft` and `workshop`
(`sudo snap install --classic sdkcraft workshop`). From the repository root:

```
make sdk-lean        # minutes
make sdk-rocq        # about an hour on the first build
make sdk-framac      # hours on the first build (Coq, Why3, Z3, CVC5, Frama-C)
make sdk-creusot     # about 40 minutes (Creusot's ./INSTALL, both bases)
make test-sdks       # the four together in one workshop
```

Each target packs the SDK with `sdkcraft try`, which puts
`<name>_amd64_ubuntu@24.04.sdk` and `<name>_amd64_ubuntu@26.04.sdk` (on an
amd64 host) in the try area, then runs `test-sdk.sh`: it
launches a throwaway workshop that uses the SDK as `try-<name>`, checks that
the workshop reaches `ready` (every SDK's `check-health` passed), runs the
tools, and removes the workshop (`KEEP=1` keeps it). The workshop's base is
`ubuntu@24.04` unless `BASE=ubuntu@26.04` is set, e.g.
`BASE=ubuntu@26.04 sdks/test-sdk.sh lean`.
The targets first check that LXD and `sdkcraft` are installed, and stop
with the command to install whichever is missing.

**Inside a workshop** (or any container), `sdkcraft try` fails with
"Failed to enable snapd service": its build container would be a container
in a container, where snapd cannot load AppArmor profiles. There the same
`make sdk-*` targets (through `sdks/build-sdk.sh`) pack in place instead,
with `sdkcraft pack --destructive-mode`, for the container's own platform
only (`noble` in an `ubuntu@24.04` workshop), into `tests/out/sdks/`, and
do not run the test, which needs a nested workshop. The build installs its
build packages in the container with apt and rewrites `/opt/<sdk>`: the
script moves the workshop's own `/opt` entries for that SDK aside during
the build and puts them back afterwards, also on Ctrl-C. Test the result on
a host with `sdkcraft try <file>.sdk && sdks/test-sdk.sh <name>`, or publish
it with `sdkcraft upload <file>.sdk --release latest/edge`.
`frama-c-sdk/prepare.sh` first copies `bin/fetch-sources.sh` and
`frama-c-patches/` from `templates/c/tools/` into `frama-c-sdk/vendor/`,
because `sdkcraft` builds in a container that only sees the SDK's directory.
`bin/fetch-sources.sh` writes the digest of the patch set it applied to
`framac-src/.awp-patches.sha256`, and the build copies it to the installed
share directory as `awp-patches.sha256`, the stamp `bin/framac-identity.sh`
reads. Rebuild and publish the SDK whenever `frama-c-patches/` changes.

### arm64 (Apple Silicon, arm64 servers)

Each SDK also declares `noble-arm64` and `resolute-arm64`. `sdkcraft` does
not cross-build, so an amd64 host packs only the amd64 platforms. CI builds
both: `.github/workflows/sdks.yml` packs every platform on a GitHub runner of
its own architecture (`ubuntu-24.04` for `noble` and `resolute`,
`ubuntu-24.04-arm` for the arm64 ones), by hand (choosing SDKs and
architectures) or on a push to `main` that touches `sdks/` or
`templates/c/tools/` (a push that changes only a `README.md` under `sdks/`
or `*.md` notes under `templates/c/tools/` starts nothing), and keeps each `.sdk` as a workflow artifact for 30
days. CI uploads nothing to the Store. `bin/download-sdk-from-github.sh RUN_ID`
downloads every `.sdk` of a run, one after the other, into the current
directory (it needs a GitHub token in `GITHUB_TOKEN`, and about 10 GiB of
free space for a full run); `--grep PATTERN` downloads only the artifacts
whose name matches the regular expression (`--grep frama-c`), and `--help`
says the rest; test an artifact, then
`sdkcraft upload <file>.sdk --release latest/edge`. Workshop
itself only runs on Linux: on a Mac, use it inside an arm64 Ubuntu VM
(Multipass, UTM, Lima; `bin/create-multipass-instance.sh` creates a
Multipass one), and test the arm64 SDKs there with `test-sdk.sh`. Give
such a VM a large disk: Workshop's LXD ZFS pool in a VM is a loop file of
about 20% of the VM's free disk (5 GiB at least), so a 35G VM got a 5 GiB
pool, too small for `frama-c-sdk` and `rocq`; 120G or more avoids that
(seen 2026-12-29 with Multipass 1.17.2). Copy files into the VM with
`multipass transfer`: `multipass exec` cut its standard input at about
2 MiB there.
Differences on arm64: Creusot's Alt-Ergo 2.6.4 is built from opam (there is
no arm64 binary), and CVC4 is not shipped (no arm64 build exists; CVC5
supersedes it), so `cargo creusot new` projects use Alt-Ergo, Z3 and CVC5.

## Using them

The four SDKs are published on the SDK Store, channel `latest/edge`, for
both bases and both architectures (`sdk info <name>` for the host's
architecture, `sdk info <name> --arch arm64`; seen 2026-12-14:
`frama-c-sdk` 32.1, `creusot` 0.15.0-f15b985, `rocq` 9.2.0 and `lean`
4.35.0, built 2026-12-12; the licence field
`LGPL-2.1-or-later AND LicenseRef-OCamlPro-Non-Commercial-1.0` of `creusot`
was accepted; `latest/edge` has since moved `frama-c-sdk` to 34.0, and
track `32` keeps 32.1, below). The amd64 revisions are the ones the tests
launch.

On arm64, what has run and what has not (2026-12-26 onwards):

- **Run in a workshop:** the arm64 `frama-c-sdk`, `rocq` and `lean` on
  `ubuntu@26.04`. Generated projects ran `cc` campaigns for days with them
  on an Apple Silicon Mac, in Multipass VMs made by
  `bin/create-multipass-instance.sh` (Ubuntu 24.04 VM, 6 CPUs, 24G RAM,
  150G disk; LXD 6.10.3, Workshop 0.9.11): `cc` on dqlite (C, model in
  Rocq) and on OpenSSL ML-DSA (C, model in Lean), with Claude Code as the
  harness. The projects' `bin/preflight.sh` found these `latest/edge`
  revisions for `ubuntu@26.04` arm64: `frama-c-sdk` revision 27 (34.0),
  `rocq` revision 20 (9.2.0) and `lean` revision 18 (4.35.0).
- **Not run in a workshop:** the arm64 `creusot` and the `ubuntu@24.04`
  base on arm64. arm64 Linux hosts other than these Mac VMs have not been
  tried, and no arm64 run of `test-sdk.sh` is recorded.

In a project, `.workshop/<name>.yaml`:

```yaml
name: dev
base: ubuntu@24.04             # or ubuntu@26.04
sdks:
  - name: frama-c-sdk          # C projects
    channel: latest/edge
  - name: creusot              # Rust projects
    channel: latest/edge
  - name: rocq
    channel: latest/edge
  - name: lean
    channel: latest/edge
```

then `workshop launch` and `workshop shell`. The project is at `/project`.
This is what `auto-wp.py` writes into a generated project as
`.workshop/autowp.yaml` (`../design/auto-wp.md` §3.7), with a project-local
SDK for the project's own apt packages. Stable channels per track
(`32/stable`, `0.15/stable`, `latest/stable`) come after the auto-wp
level 3 tests pass on an edge revision. One track exists ahead of that
rule: `32` for `frama-c-sdk`, which keeps the Frama-C 32.1 revisions for
the projects generated before the move to 34.0 (decision D2 of
`../design/frama-c-34-plan.md`; such a project sets
`channel: 32/stable` for `frama-c-sdk` in its `.workshop/autowp.yaml`).

**Unpublished changes** are tested with `sdkcraft try` (the `make sdk-*`
targets above), which puts the packed SDK in the host's try area; a
definition then names it `try-<name>` with no channel, as `test-sdk.sh`
does. The try route is for developing the SDKs, not for users of a
generated project. On arm64 it is also the way to test a build of an SDK
or base that has not run there (above) before relying on the Store's
revision.

- `frama-c`, `why3`, `alt-ergo`, `z3`, `cvc5`, `dune` and
  `ocamlfind` are wrappers in `/opt/frama-c-sdk/bin` that run the tool in
  the SDK's opam switch; `frama-c-sdk-exec <cmd>` runs any other command
  there. There is no `frama-c-gui` since 34.0: the GTK GUI is gone, and
  34.0's `frama-c-gui` builds Ivette, which needs Node. The switch's `coqc` (8.20.1) is not on `PATH`, so it does not shadow
  `rocq`'s. `FRAMA_C_SDK_MACSL` is the macsl plugin for
  `-load-module`, `FRAMA_C_SDK_SRC` the patched Frama-C sources.
- `coqc` and `rocq` come from `rocq`.
- `lean`, `lake` and `elan` come from `~/.elan`, which the first launch
  seeds from the SDK and a mount keeps across refreshes; Mathlib's cache in
  `~/.cache/mathlib` is kept the same way. `lean-lsp-mcp` is on `PATH`; add
  it to Claude Code with `claude mcp add lean-lsp -- lean-lsp-mcp`.
- `cargo creusot` comes from `creusot`. rustup and Cargo live in
  `~/.rustup` and `~/.cargo`, which the first launch seeds with the
  nightly and a small crate cache, and mounts keep across refreshes; a
  crate's own `rust-toolchain.toml` and `rustup target add` work there.
  `setup-project` points `creusot-std` at the SDK's Creusot sources in
  `~/.cargo/config.toml`. Why3 and the provers are not on `PATH`
  (`cargo creusot` finds them), so they do not clash with `frama-c-sdk`'s.
  `CARGO_NET_OFFLINE=true` lets a project prove without crates.io once its
  crates are cached.

## How the opam SDKs are built

An opam root embeds absolute paths, so it cannot be moved after it is
built. `frama-c-sdk` and `rocq` build their switch at
`/opt/<name>/opam` in the build container and ship that tree; at run
time, `setup-base` links `/opt/<name>` to the SDK's install directory
(`$SDK`), so every embedded path resolves. The switch is read-only: users run
its tools but do not `opam install` into it. Each SDK's `env.sh` prepends the
switch's `bin/` to `PATH` and never replaces it.
