# creusot SDK

The Creusot toolchain the auto-wp Rust skills expect: `cargo-creusot` and
`creusot-rustc` built at commit `d58c6ef13` **with awp's patches**
(`templates/rust/tools/creusot-patches/`: what each one changes and assumes
is in its README; the installed set is listed, with each file's sha256, in
`/opt/creusot/share/awp-creusot.stamp`), the Rust `nightly-2026-12-06` they
need, Creusot's Why3 and `why3find` switch, Alt-Ergo, Z3, CVC5 and, on amd64,
CVC4 (no Colibri2), and the patched Creusot sources that `creusot-std` is
taken from, in a read-only opam switch.

Build it with `make sdk-creusot`: `prepare.sh` first copies the patches, the
committed list of `creusot-std`'s trusted items (`creusot-std-trusted.tsv`,
checked against the patched tree by the build) and CVC4's licence into
`vendor/`. The build applies the patches, replays the proofs of the patched
`creusot-std` module with the provers it ships, and writes the stamp.
`ui-check.sh` runs Creusot's own `ui` suite on the patched tree (CI's
`creusot-ui` job): the tests that differ must be those of
`tests/ui-expected.txt`, each failing as in `tests/ui-expected.diff`.

**The cargo config is replaced.** `cargo creusot config` no longer exists at
this Creusot: `setup-project` writes `~/.cargo/config.toml` as one fixed
content (the `[patch.crates-io]` entry that points `creusot-std` at the
SDK's sources), at every setup and refresh, and `check-health` checks its
sha256. Any other key in that file is dropped; put project settings in the
project's own `.cargo/config.toml`.

> Alt-Ergo 2.6.4 is bundled under the OCamlPro Non-Commercial Purpose License
> (research use only); see `share/licenses/alt-ergo/` in the SDK. Creusot is
> modified here: see `share/licenses/creusot/`. The licences of Z3, CVC4 and
> CVC5 are in `share/licenses/`.

## Query proof results with creusot-mcp

`creusot-mcp` is a read-only MCP query surface over the committed `why3find`
proof artifacts (`design/creusot-mcp.md`). The SDK's `setup-base` hook installs
it into a pinned venv, and `/etc/profile.d/creusot.sh` puts it on `PATH` and
exports `CREUSOT_MCP_BIN=/opt/creusot-mcp/venv/bin/creusot-mcp`.

To register it with Claude Code inside the workshop:

```bash
workshop shell
claude mcp add --transport stdio --scope user creusot -- "$CREUSOT_MCP_BIN"
```

To register it with OpenCode instead (the same user scope, written to
`~/.config/opencode/opencode.json`):

```bash
opencode mcp add creusot --global -- "$CREUSOT_MCP_BIN"
```

The `creusot`, `creusot-sl` and `creusot-monitoring` skills then run their
MCP-first workflow and degrade to the scripted path when the server's
`creusot_status` canary is unavailable.

**The MCP never banks a verdict and never edits source.** `cargo creusot` /
`verify.sh` remain the sole authority; the server only reads and summarizes the
artifacts they produce.

**Current state (Mode A).** The venv installs the standard-library Mode A
reader over the committed `proof.json` / `why3session.xml` / `verdicts.tsv`
(leaf `{prover, time}`, node `{tactic, children}`, a `null` leaf = failed):
`creusot_status`, `creusot_remaining`, `vc_goal`, `vc_tree`, `vc_provenance`,
`vc_locate`, `creusot_diff`. No prover and no Why3 process is ever spawned, and
every result carries `provenance` and respects the in-flight guard (the
summarizing tools refuse while a `why3find prove` run is active). The
interactive Why3 (Mode B) path is advisory only and returns a structured error
pending the version-lockstep open point (O-1). See
[`mcp/MANIFEST.md`](mcp/MANIFEST.md) for the implemented-vs-blocked breakdown.
