# Security policy

## Report a vulnerability

Report it privately through GitHub's private vulnerability reporting on
[canonical/awp](https://github.com/canonical/awp): the *Security* tab, then
*Report a vulnerability*. Do not open a public issue or pull request for it.

Say what is affected (a file, a generated project, an SDK), how to
reproduce it, and what an attacker gains. The report opens a private
advisory, where the discussion continues.

## Supported versions

The latest [release](https://github.com/canonical/awp/releases) and `main`
are supported. There are no maintained branches: a fix lands on `main` and
reaches a release in the next version. A published release is never changed
in place; its assets are made by `.github/workflows/release.yml`
([CONTRIBUTING.md](CONTRIBUTING.md), *Make a release*).

## Threat model in brief

auto-wp generates a project in which an agent works for hours on code it
did not write. The design assumes that the agent, or a prompt injection in
the code under study, may do anything its permissions allow.

**Agents run in a container, not on the host.** The harnesses run with
broad permissions (for example Claude Code with
`--dangerously-skip-permissions`). That is acceptable only inside the
generated project's Workshop container or a test LXD container. Do not run
a campaign on your host. The container shares the project directory with
the host, which the agent can change. Heavy verification jobs run under a
resource guard (`heavy`: a slot pool, a memory limit per process, a high
OOM score) so that a runaway prover is the first process killed.

**Credentials.** Do not copy your host login into a container. The
campaign tests use a token made only for them
([`design/tests.md`](design/tests.md) §7): it is streamed through stdin into a
tmpfs file in the container, read by the launcher into the harness's
environment, and the file is removed. It never appears on a command line
or in LXD's configuration, and check K2 verifies it was written nowhere.
The token is still visible to the agent and to every command the agent
runs, so treat it as exposed to the container: use a dedicated token and
revoke it after a long run. No SSH key or git credential is forwarded.

**The code-blind sessions of the `cc` driver (experimental).** The
sessions that must not see the code run inside
[bubblewrap](https://github.com/containers/bubblewrap): their file system
holds no file of the project and none of the user's home beyond the
harness login. Their tool calls are logged and judged. Where the sandbox
cannot start, the sessions still run, the launch record says so, and the
model they build is never attested.

## Supply chain of the harnesses and toolchains

No installer of a harness or a toolchain is piped into a shell. Each is
pinned to a release, and its
version is set in one place, the `<TOOL>_VERSION=` line of
`templates/common/harness/<tool>.sh`, which Renovate updates; the manual
install lines of the generated README reuse it.

- **Claude Code:** the signature of the release manifest is checked
  against Anthropic's release signing key (fingerprint
  `31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE`), then the binary and
  the installed file against the manifest's sha256.
- **OpenCode and the GitHub Copilot CLI:** the GitHub release asset is
  checked against the `SHA256SUMS` published with the same release. This
  catches a corrupted or swapped download, not a compromised release.
- **rustup-init:** checked against the `.sha256` static.rust-lang.org
  publishes beside it; the Rust toolchain is pinned.
- **opam:** the release binary is checked against a sha256 written in the
  instructions.
- **Toolchain downloads of the SDKs** are pinned by checksum in their
  build recipes (`sdks/`).

The level-3 test helper `tests/lib/workshop.sh` still uses the vendors'
pipe installers to probe a harness.

## awp's own installer

From 0.12.0 on, each [release](https://github.com/canonical/awp/releases)
carries `install.sh` (Linux, macOS, a WSL distro) and `install.ps1`
(Windows 11), with the source archive `awp-<version>.tar.gz` and
`SHA256SUMS`. `.github/workflows/release.yml` renders them from
`install/*.in` and attests their provenance; no release is made by hand
([`design/easy-install.md`](design/easy-install.md) §4, §5).

**Nothing has to be piped into a shell.** For convenience, the
[README](README.md#quick-start) offers a one-line install that pipes the
installer into a shell (`curl -fsSL …/install.sh | bash`, `irm
…/install.ps1 | iex`). Every install can also be done without that, by
either of two routes in [docs/manual.md](docs/manual.md), for each
platform:

- **The careful path:** download the installer with `SHA256SUMS` from the
  same release, check exactly its line (no line at all fails), optionally
  check its provenance (below), read it, and run the file, first with
  `--dry-run` (`-DryRun`). The file that was checked and read is then the
  file that runs, and the run has an exit status; on the pipe route no
  check of the script itself is possible.
- **By hand:** the commands the installer runs, typed from a clone
  (`bin/setup-linux.sh`, `bin/setup-wsl.sh`,
  `bin/create-multipass-instance.sh`); `git clone --branch <tag>` gives
  the same release's code, a plain clone `main`.

The one-liner and the careful path run the same file of the same release,
and install the same release; the one-liners never reference a branch.
To check where an installer was built:

```bash
gh attestation verify install.sh --repo canonical/awp \
  --signer-workflow canonical/awp/.github/workflows/release.yml \
  --source-ref refs/tags/v0.12.0
```

`--source-ref` names the tag of the release you downloaded: without it, an
attestation of the same workflow run on any other ref would pass.

What is pinned:

| item | pinned to | checked by |
|---|---|---|
| awp | the release's tag, commit and the sha256 of its archive, written into both scripts | the script, before it extracts anything (exit 4 and the file deleted on a mismatch) |
| `install.sh`, as `install.ps1` runs it in the distro | its sha256, written into `install.ps1` | `install.ps1`, before `bash` is started |
| Multipass, when Homebrew is not there | a release version and the sha256 of its package | the script, then `pkgutil --check-signature` (the leaf certificate exactly `Developer ID Installer: Canonical Group Limited (X4QN7LTP59)`) and `spctl` (notarization) |
| LXD, Workshop | the snap channels `6/stable` and `latest/stable` | snapd's own signatures |
| the WSL distro | `Ubuntu-26.04` | WSL |

What the checks are worth:

| check | against | it shows | it does not show |
|---|---|---|---|
| a digest written into the script | a value in the script itself | integrity: the file is the one the script was rendered with | authenticity: whoever can replace the script can replace the digest |
| `SHA256SUMS` of the same release | a file served from the same place | the download is whole, and one asset was not swapped alone | authenticity: whoever can replace an asset can replace this file |
| the provenance attestation | Sigstore's public root | the bytes were built by `release.yml` of `canonical/awp` at that tag | that the tagged code is good |

So a person trusts TLS, GitHub and the accounts that can publish a release
of `canonical/awp`; the digests add that what the script downloads is what
that release was built with. This catches a corrupted or swapped download,
not a compromised release. Only the attestation is checked against a root
outside the release.

The installers download nothing from a branch, only from the release whose
tag they carry, never use `curl -k`, and never run a vendor's pipe
installer (they do not install Homebrew). Not pinned, as on the manual
route: snap revisions, apt packages, the SDKs (`latest/edge`) and the Ubuntu
images. The installers contain no secret and ask for none; the only secrets
typed during an install are the person's own, into the prompts of `sudo`
and of the distro's first run.

## Known residual risks

- **The network is not confined.** Neither the container nor the `cc`
  sandbox restricts outgoing traffic: a harness must reach its provider, so
  the sandbox shares the host's network (`bwrap --share-net`). Two
  consequences:
  - **Exfiltration.** Code the agent runs, including Lean code elaborated
    by `lake build`, can open a connection and send out what it can read.
    In the container that is the whole project; in the `cc` sandbox it is
    what the session was given (the outline, the architecture, the model),
    never the C.
  - **The cleanroom is attested for the file system only.** A code-blind
    session finds no file of the project, but it could fetch the project's
    public source code from the internet. A tool call that reaches the
    network is a `network` or `tool` line of the barrier log and makes the
    session `NOT-HELD`; a connection opened by code the session runs (a
    build, `lean_run_code`) is not seen by the log. A Rocq model
    (`--model-language rocq`) has a smaller build-time residual: in runs of
    Rocq 9.2 no command opened a connection, but a compile can read a file
    (`Load`), write one (`Redirect`, `Print Universes`, extraction), start
    the OCaml compiler (`Extraction TestCompile`) and load an OCaml library
    of the switch (`Declare ML Module`; from a directory of `OCAMLPATH` such
    a library ran a process, and no session gets that variable). The
    sandbox confines each of them
    (`test_T22_rocq_compile_time_code_in_the_sandbox`, run in a workshop on
    2026-12-15; the reference manual was not read for this). The sandbox and
    the cap `R-SANDBOX` stay the same for both languages
    (`design/proove-with-rocq.md` §4.3, decision D10).

  Closing the gap needs the sandbox to run without a network
  (`--unshare-net`) and to reach only the model provider's API through a
  proxy the launcher runs, which refuses every other host and records the
  attempts. This is not implemented. Meanwhile, an LXD network ACL or a
  host firewall can restrict the container's egress; the scripts do not
  set one up.
- **The token is readable by the agent** while the harness runs (see
  above).
- **Frama-C runs with local patches** that have not been reviewed upstream;
  see [docs/limitations.md](docs/limitations.md).
- **The `cc` sandbox was verified on a development host and in
  workshops** (Workshop 0.9.0, and 0.9.11 in an arm64 Multipass VM on a Mac), not in an LXD
  container ([docs/limitations.md](docs/limitations.md)).
